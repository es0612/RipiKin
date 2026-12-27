import AVFoundation

/// OS の読み上げ（`AVSpeechSynthesizer`）で英文を読む。
@MainActor
final class SystemSpeaker: NSObject, SpeechSpeaking {
    private let synthesizer = AVSpeechSynthesizer()
    /// いま話している発話と、その終わりを待っている呼び出し元
    private var current: (id: ObjectIdentifier, continuation: CheckedContinuation<Void, Never>)?

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    func speak(_ text: String, rate: Double) async {
        stop()
        do {
            try PracticeAudioSession.activate()
        } catch {
            AppLog.speech.error("読み上げの音声設定に失敗: \(String(describing: error), privacy: .public)")
        }

        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = Self.utteranceRate(multiplier: rate)
        let id = ObjectIdentifier(utterance)
        // 通話などの割り込みで「言い終わった」が届かないことがある。長さに応じた上限で待ちを解く
        let watchdog = Task { [weak self] in
            try? await Task.sleep(for: .seconds(5 + Double(text.count) * 0.3))
            guard !Task.isCancelled else { return }
            self?.finish(id)
        }
        await withCheckedContinuation { continuation in
            current = (id, continuation)
            synthesizer.speak(utterance)
        }
        watchdog.cancel()
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
        finish(nil)
    }

    /// `AVSpeechUtterance.rate` は 0〜1 の絶対値で、ふつうの速さは 0.5。倍率をそのまま入れると最大の速さになる
    nonisolated static func utteranceRate(multiplier: Double) -> Float {
        let rate = AVSpeechUtteranceDefaultSpeechRate * Float(multiplier)
        return min(max(rate, AVSpeechUtteranceMinimumSpeechRate), AVSpeechUtteranceMaximumSpeechRate)
    }

    /// 待っている呼び出し元を 1 回だけ再開する。`id` が nil なら、いまの発話を無条件に終える。
    /// 止めた発話の通知が遅れて届いたとき、次の発話の待ちを解かないように `id` を見る
    private func finish(_ id: ObjectIdentifier?) {
        guard let current, id == nil || id == current.id else { return }
        self.current = nil
        current.continuation.resume()
    }
}

extension SystemSpeaker: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in self.finish(id) }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor in self.finish(id) }
    }
}

/// 読み上げと聞き取りで共通の音声設定。再生を含むので、消音スイッチが入っていても英文が聞こえる
enum PracticeAudioSession {
    /// - `defaultToSpeaker`: 何もつないでいないとき、耳に当てる受話口ではなくスピーカーから鳴らす
    /// - `allowBluetoothA2DP`: Bluetooth のイヤホンから鳴らす。無いと出口の候補に入らず、スピーカーから鳴る（#28）
    ///
    /// イヤホンのマイクを使う `allowBluetoothHFP` は足さない。通話用の接続になり、英文の音質が落ちるため。
    /// 声は iPhone のマイクで拾う
    static var options: AVAudioSession.CategoryOptions { [.defaultToSpeaker, .allowBluetoothA2DP] }

    static func activate() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .default, options: options)
        try session.setActive(true)
        let outputs = session.currentRoute.outputs.map(\.portType.rawValue).joined(separator: ",")
        AppLog.speech.debug("音の出口: \(outputs, privacy: .public)")
    }
}
