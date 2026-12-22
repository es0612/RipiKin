import AVFoundation
import Foundation
import os
import Speech

/// `SFSpeechRecognizer`（en-US）で聞き取る。端末内の認識が使えればそれを使い、声を外に送らない。
///
/// 正解の文をヒント（`contextualStrings`）として渡さない。渡すと、言えていない単語まで
/// 正解に寄せて認識され、採点が甘くなるおそれがあるため。
final class SystemSpeechListener: SpeechListening {
    enum ListeningError: Error {
        case recognizerUnavailable
        /// マイクの入力が使えない（経路の切り替え直後、マイクの無い環境など）
        case noInput
        case recognitionFailed(domain: String, code: Int)
    }

    /// 音声スレッドや認識のコールバックで起きることを、1 本の流れにまとめて受け取る
    private enum Event: Sendable {
        case heard(String, isFinal: Bool)
        case failed(domain: String, code: Int)
        case tick
        case stopRequested
    }

    private struct Active: Sendable {
        let id: UUID
        let continuation: AsyncStream<Event>.Continuation
    }

    private static let locale = Locale(identifier: "en-US")
    /// 録音を止めたあと、最終結果を待つ上限
    private static let finalResultTimeout: TimeInterval = 1.5

    private let active = OSAllocatedUnfairLock<Active?>(initialState: nil)

    func prepare() async -> ListeningAvailability {
        let speechStatus = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0) }
        }
        guard speechStatus == .authorized, await AVAudioApplication.requestRecordPermission() else {
            AppLog.speech.info("聞き取りの許可なし: speech=\(speechStatus.rawValue)")
            return .denied
        }
        guard let recognizer = await Self.availableRecognizer() else {
            AppLog.speech.info("英語の音声認識が使えない")
            return .unavailable
        }
        return .ready
    }

    /// 作った直後の認識器は、使える端末でも `isAvailable` が false のことがある
    /// （iOS 26.5 シミュレータで、起動後の最初の 1 回が 3 回中 3 回）。使えるようになるまで少し待つ
    private static func availableRecognizer() async -> SFSpeechRecognizer? {
        guard let recognizer = SFSpeechRecognizer(locale: locale) else { return nil }
        for _ in 0..<20 {
            if recognizer.isAvailable { return recognizer }
            try? await Task.sleep(for: .milliseconds(100))
        }
        return recognizer.isAvailable ? recognizer : nil
    }

    func stop() {
        active.withLock { _ = $0?.continuation.yield(.stopRequested) }
    }

    func listen() async throws -> String {
        guard let recognizer = await Self.availableRecognizer() else {
            throw ListeningError.recognizerUnavailable
        }
        try PracticeAudioSession.activate()

        // 音声スレッド（append）とこの関数（endAudio）の両方から触る。Speech はその使い方を前提にしている
        nonisolated(unsafe) let request = SFSpeechAudioBufferRecognitionRequest()
        request.requiresOnDeviceRecognition = recognizer.supportsOnDeviceRecognition
        request.shouldReportPartialResults = true
        request.addsPunctuation = false

        let engine = AVAudioEngine()
        let input = engine.inputNode
        // 無効な形式のまま tap を付けると、捕まえられない例外でアプリが落ちる。先に確かめて投げる
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else { throw ListeningError.noInput }

        let (events, continuation) = AsyncStream.makeStream(of: Event.self)
        let id = UUID()
        active.withLock { $0 = Active(id: id, continuation: continuation) }

        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            request.append(buffer)
        }
        let task = recognizer.recognitionTask(with: request) { result, error in
            if let result {
                continuation.yield(.heard(result.bestTranscription.formattedString, isFinal: result.isFinal))
            } else if let error {
                let error = error as NSError
                continuation.yield(.failed(domain: error.domain, code: error.code))
            }
        }
        // 途中結果が届かない間も、言い終わりの判定を進めるための刻み
        let ticker = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(100))
                continuation.yield(.tick)
            }
        }
        // どの抜け方でも、必ずマイクを離す
        defer {
            active.withLock { if $0?.id == id { $0 = nil } }
            ticker.cancel()
            continuation.finish()
            engine.stop()
            input.removeTap(onBus: 0)
            task.cancel()
            // 認識器が聞き取りの途中で解放されないよう、ここまで生かしておく
            withExtendedLifetime(recognizer) {}
        }

        engine.prepare()
        try engine.start()
        AppLog.speech.debug("聞き取り開始: 端末内=\(request.requiresOnDeviceRecognition)")

        var detector = EndOfSpeechDetector(startedAt: Self.now)
        var heard = ""
        var audioEndedAt: TimeInterval?

        // マイクをすぐ離し、あとは最終結果を待つだけにする
        func endAudio(_ reason: String) {
            guard audioEndedAt == nil else { return }
            AppLog.speech.debug("録音を終える: \(reason, privacy: .public)")
            request.endAudio()
            engine.stop()
            input.removeTap(onBus: 0)
            audioEndedAt = Self.now
        }

        loop: for await event in events {
            switch event {
            case .heard(let text, let isFinal):
                // 終わり際に空の結果が届くことがある。聞こえていた途中結果を消さない
                if !text.isEmpty { heard = text }
                detector.textChanged(text, at: Self.now)
                if isFinal { break loop }
            case .failed(let domain, let code):
                AppLog.speech.info("認識のエラー: \(domain, privacy: .public)/\(code)")
                // 途中まで聞こえていれば、それを採点に使う
                if !heard.isEmpty || audioEndedAt != nil || Self.isNoSpeech(domain: domain, code: code) { break loop }
                throw ListeningError.recognitionFailed(domain: domain, code: code)
            case .stopRequested:
                endAudio("停止")
            case .tick:
                if let audioEndedAt {
                    if Self.now - audioEndedAt >= Self.finalResultTimeout { break loop }
                } else if let reason = detector.finishReason(at: Self.now) {
                    endAudio(String(describing: reason))
                }
            }
        }
        AppLog.speech.debug("聞き取り終了: \(heard, privacy: .public)")
        return heard
    }

    /// 「何も聞こえなかった」もエラーとして届く
    private static func isNoSpeech(domain: String, code: Int) -> Bool {
        domain == "kAFAssistantErrorDomain" && code == 1110
    }

    private static var now: TimeInterval { ProcessInfo.processInfo.systemUptime }
}
