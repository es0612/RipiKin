import Foundation
import Observation

/// 練習の 1 周（聞く → 話す → 結果）の状態 (#3)
@MainActor
@Observable
final class PracticeViewModel {
    enum Phase: Equatable {
        /// 文字は伏せたまま。聞くか、まねするのを待つ
        case ready
        /// マイクの許可を確かめている
        case preparing
        case listening
        case result(AttemptResult)
    }

    struct AttemptResult: Equatable {
        let grade: GradeResult
        /// 聞き取った英文（「答えを見る」なら空）
        let heard: String
        let outcome: AttemptOutcome
    }

    /// 採点しなかったときに出す知らせ
    enum Notice: Equatable {
        case nothingHeard
        case permissionDenied
        case listeningUnavailable
        case listeningFailed

        var message: String {
            switch self {
            case .nothingHeard: "聞き取れませんでした。もう一度まねするか、答えを見てください"
            case .permissionDenied: "マイクと音声認識を許可すると、まねした声を採点できます"
            case .listeningUnavailable: "英語の音声認識が今は使えません。少し待ってからもう一度押してください"
            case .listeningFailed: "聞き取りを始められませんでした。もう一度押してください"
            }
        }
    }

    /// 「ゆっくり」の速さ（試作と同じ）
    static let slowRate = 0.7

    private(set) var phase: Phase = .ready
    private(set) var notice: Notice?
    private(set) var isSpeaking = false
    private(set) var picked: PickedSentence
    private(set) var progress: PracticeProgress

    @ObservationIgnored private let sentences: [PracticeSentence]
    @ObservationIgnored private let store: ProgressStore
    @ObservationIgnored private let speaker: any SpeechSpeaking
    @ObservationIgnored private let listener: any SpeechListening
    /// 途中でやめた読み上げ・聞き取りが後から終わっても、今の画面を変えないための番号
    @ObservationIgnored private var speakingID = 0
    @ObservationIgnored private var listeningID = 0

    /// `sentences` は空にしない（例文はアプリに入っている）
    init(
        sentences: [PracticeSentence] = SentenceBank.all,
        store: ProgressStore = ProgressStore(),
        speaker: any SpeechSpeaking,
        listener: any SpeechListening
    ) {
        precondition(!sentences.isEmpty, "例文が 1 つも無い")
        var progress = store.load()
        self.sentences = sentences
        self.store = store
        self.speaker = speaker
        self.listener = listener
        picked = PracticeEngine.pickNext(from: sentences, currentID: nil, progress: &progress)
            ?? PickedSentence(sentence: sentences[0], isRetry: false)
        self.progress = progress
    }

    var sentence: PracticeSentence { picked.sentence }
    /// 伏せた文の語数（採点と同じ数え方）
    var wordCount: Int { Grader.normalize(sentence.english).count }
    /// マイクを使っている間は、読み上げの音を拾わないように聞けない
    var canPlay: Bool { phase != .preparing && phase != .listening }

    // MARK: 聞く

    func play(slow: Bool = false) async {
        guard canPlay else { return }
        speakingID += 1
        let id = speakingID
        isSpeaking = true
        // 読み上げの速さは、文のレベルに合わせる（レベルが変わった直後の結果画面でも同じ速さで聞ける）
        await speaker.speak(sentence.english, rate: slow ? Self.slowRate : LevelInfo.info(for: sentence.level).speechRate)
        guard id == speakingID else { return }
        isSpeaking = false
    }

    // MARK: 話す

    func startListening() async {
        guard phase == .ready else { return }
        stopSpeaking()
        listeningID += 1
        let id = listeningID
        notice = nil
        phase = .preparing

        let availability = await listener.prepare()
        guard id == listeningID else { return }
        switch availability {
        case .ready: break
        case .denied: return backToReady(.permissionDenied)
        case .unavailable: return backToReady(.listeningUnavailable)
        }

        phase = .listening
        do {
            let heard = try await listener.listen()
            guard id == listeningID else { return }
            // 雑音などで何も聞こえなかった回を 0 点にして、レベルを下げない
            if Grader.normalize(heard).isEmpty {
                backToReady(.nothingHeard)
            } else {
                finish(heard: heard)
            }
        } catch {
            guard id == listeningID else { return }
            AppLog.practice.error("聞き取りに失敗: \(String(describing: error), privacy: .public)")
            backToReady(.listeningFailed)
        }
    }

    /// 言い終わりの自動判定を待たずに採点する
    func finishListening() {
        guard phase == .listening else { return }
        listener.stop()
    }

    /// 言えなかったときに答えを見る。0 点として記録し、あとでもう一度出す
    func revealAnswer() {
        guard phase == .ready else { return }
        finish(heard: "")
    }

    // MARK: 結果のあと

    /// 同じ文をもう一回
    func tryAgain() {
        guard case .result = phase else { return }
        stopSpeaking()
        picked = PickedSentence(sentence: sentence, isRetry: true)
        backToReady(nil)
    }

    func next() {
        guard case .result = phase else { return }
        stopSpeaking()
        // 選んだだけでは保存しない。答える前にアプリを閉じても、再出題の文が列に残る
        if let next = PracticeEngine.pickNext(from: sentences, currentID: sentence.id, progress: &progress) {
            picked = next
        }
        backToReady(nil)
    }

    /// 画面を離れたら、読み上げとマイクを止める（聞き取り中の回は採点しない）
    func suspend() {
        stopSpeaking()
        guard phase == .preparing || phase == .listening else { return }
        listeningID += 1
        listener.stop()
        backToReady(nil)
    }

    // MARK: -

    private func stopSpeaking() {
        speakingID += 1
        isSpeaking = false
        speaker.stop()
    }

    private func backToReady(_ notice: Notice?) {
        self.notice = notice
        phase = .ready
    }

    private func finish(heard: String) {
        stopSpeaking()
        let grade = Grader.grade(reference: sentence.english, said: heard)
        let outcome = PracticeEngine.record(score: grade.score, for: sentence, in: &progress)
        store.save(progress)
        AppLog.practice.debug("採点: \(self.sentence.id, privacy: .public) \(grade.score) 点")
        notice = nil
        phase = .result(AttemptResult(grade: grade, heard: heard, outcome: outcome))
    }
}
