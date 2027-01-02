import Foundation
import Observation

/// 練習の 1 周（聞く → 話す → 結果）の状態 (#3)。区切って練習 (#5) もここで進める
@MainActor
@Observable
final class PracticeViewModel {
    enum Phase: Equatable {
        /// 文字は伏せたまま。聞くか、まねするのを待つ
        case ready
        /// マイクの許可を確かめている
        case preparing
        case listening
        /// 話し終えて、認識の結果を待っている
        case scoring
        case result(AttemptResult)
        /// レッスン前のウォームアップが終わった (#11)
        case warmUpFinished(WarmUpSummary)
    }

    enum RecordingStyle: Equatable {
        /// ボタンを押している間だけ録る
        case hold
        /// 1 回押すと始まり、言い終わりを自動で判定する（VoiceOver や長押しが難しい人のため）
        case tap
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
        /// 押している時間が短すぎた
        case heldTooShort

        var message: String {
            switch self {
            case .nothingHeard: "聞き取れませんでした。もう一度まねするか、答えを見てください"
            case .permissionDenied: "マイクと音声認識を許可すると、まねした声を採点できます"
            case .listeningUnavailable: "英語の音声認識が今は使えません。少し待ってからもう一度押してください"
            case .listeningFailed: "うまく聞き取れませんでした。もう一度マイクを押してください"
            case .heldTooShort: "ボタンを押したまま話して、言い終わったら離してください"
            }
        }
    }

    /// 「ゆっくり」の倍率。OS の読み上げは、値を下げてもその割合では遅くならない。
    /// 同じ文の長さは 0.8（Lv1 のふつう）で 2.0 秒、0.7 で 2.2 秒、0.48 で 2.6 秒、0.1 で 3.3 秒
    /// （2026-12-22、iOS 26.5 シミュレータの既定の声）。はっきり遅く聞こえる 0.1 にそろえる
    static let slowRate = 0.1
    /// 録音がこれより短ければ、話していないとみなして採点しない（秒）
    static let minimumHold: TimeInterval = 0.4
    /// 言い終わると同時に指を離しても語尾が切れないよう、離したあとも録る秒数
    static let releaseTail: TimeInterval = 0.4
    /// 全文がこの点数未満なら「区切って練習」を出す
    nonisolated static let chunkOfferScore = 60
    /// 区切って練習で、この点数未満なら同じ長さをもう一回すすめる（次へ進むこともできる）
    static let chunkRepeatScore = 70

    private(set) var phase: Phase = .ready
    private(set) var notice: Notice?
    private(set) var recordingStyle: RecordingStyle = .hold
    private(set) var isSpeaking = false
    /// 聞く前の画面で、いまの文の意味を出しているか。次の文では伏せた状態に戻る (#21)
    private(set) var isMeaningShown = false
    private(set) var picked: PickedSentence
    /// 新しく聞く英文が出るたびに増える。画面はこれを見て、最初の 1 回を自動で読む
    private(set) var promptID = 0
    /// 区切って練習の段（0 = 最初の区切りだけ）。ふつうの練習では nil
    private(set) var chunkStep: Int?
    private(set) var progress: PracticeProgress
    /// レッスン前のウォームアップ中なら、その記録 (#11)
    private(set) var warmUp: WarmUpSession?

    @ObservationIgnored private let sentences: [PracticeSentence]
    @ObservationIgnored private let store: ProgressStore
    @ObservationIgnored private let speaker: any SpeechSpeaking
    @ObservationIgnored private let listener: any SpeechListening
    @ObservationIgnored private let now: () -> Date
    /// 途中でやめた読み上げ・聞き取りが後から終わっても、今の画面を変えないための番号
    @ObservationIgnored private var speakingID = 0
    @ObservationIgnored private var listeningID = 0
    /// マイクが動き始める前に、指が離れた
    @ObservationIgnored private var releasedEarly = false
    @ObservationIgnored private var recordingStartedAt: Date?
    /// いまの文は、結果を見た直後の「もう一回」か。次の文を選ぶと戻す (#33)
    @ObservationIgnored private var isTryingAgain = false

    /// `sentences` は空にしない（例文はアプリに入っている）
    init(
        sentences: [PracticeSentence] = SentenceBank.all,
        store: ProgressStore = ProgressStore(),
        speaker: any SpeechSpeaking,
        listener: any SpeechListening,
        now: @escaping () -> Date = Date.init
    ) {
        precondition(!sentences.isEmpty, "例文が 1 つも無い")
        var progress = store.load()
        self.sentences = sentences
        self.store = store
        self.speaker = speaker
        self.listener = listener
        self.now = now
        picked = PracticeEngine.pickNext(from: sentences, currentID: nil, progress: &progress)
            ?? PickedSentence(sentence: sentences[0], isRetry: false)
        self.progress = progress
    }

    var sentence: PracticeSentence { picked.sentence }
    /// いま聞いて、まねする英文。区切って練習では、前から今の段までをつないだもの
    var target: String {
        guard let chunkStep else { return sentence.english }
        return sentence.chunks.prefix(chunkStep + 1).joined(separator: " ")
    }
    /// 伏せた文の語数（採点と同じ数え方）
    var wordCount: Int { Grader.normalize(target).count }
    var hasNextChunk: Bool {
        guard let chunkStep else { return false }
        return chunkStep < sentence.chunks.count - 1
    }
    /// 区切って練習の途中で、同じ長さをもう一回すすめるか
    var suggestsRepeatingChunk: Bool {
        guard case .result(let result) = phase else { return false }
        return hasNextChunk && result.grade.score < Self.chunkRepeatScore
    }
    /// 結果の画面に「区切って練習」を出すか
    var offersChunkPractice: Bool {
        guard case .result(let result) = phase, chunkStep == nil else { return false }
        return sentence.chunks.count > 1 && result.grade.score < Self.chunkOfferScore
    }
    /// マイクを使っている間は、読み上げの音を拾わないように聞けない
    var canPlay: Bool { !isUsingMic }
    private var isUsingMic: Bool { phase == .preparing || phase == .listening || phase == .scoring }

    // MARK: 聞く

    /// 新しい英文の最初の 1 回。もうまねし始めていたら読まない
    func playPrompt() async {
        guard phase == .ready else { return }
        await play()
    }

    func play(slow: Bool = false) async {
        guard canPlay else { return }
        speakingID += 1
        let id = speakingID
        isSpeaking = true
        // 読み上げの速さは、文のレベルに合わせる（レベルが変わった直後の結果画面でも同じ速さで聞ける）
        let rate = LevelInfo.info(for: sentence.level).speechRate
        await speaker.speak(target, rate: slow ? Self.slowRate : rate)
        guard id == speakingID else { return }
        isSpeaking = false
    }

    /// 日本語の意味を、まねする前に見る。英文は伏せたままなので、点数の数え方は変えない (#21)
    func showMeaning() {
        guard phase == .ready else { return }
        isMeaningShown = true
    }

    // MARK: 話す

    /// 画面を開いたとき・戻ってきたときに、最初の録音が遅れないようにしておく
    func warmUpMic() async {
        await listener.warmUp()
    }

    /// 1 回押して始める。言い終わると自動で採点する
    func startListening() async {
        guard let id = beginRecording(.tap) else { return }
        await record(id: id)
    }

    /// ボタンを押したとき。すぐ指が離れても取りこぼさないよう、状態はここで同期的に変える
    @discardableResult
    func startHolding() -> Task<Void, Never>? {
        guard let id = beginRecording(.hold) else { return nil }
        return Task { await record(id: id) }
    }

    /// 指を離したとき。少しだけ録り続けてから採点する
    func endHolding() {
        guard recordingStyle == .hold else { return }
        switch phase {
        case .preparing:
            releasedEarly = true
        case .listening:
            if let recordingStartedAt, now().timeIntervalSince(recordingStartedAt) < Self.minimumHold {
                cancelRecording(.heldTooShort)
            } else {
                phase = .scoring
                listener.stop(trailing: Self.releaseTail)
            }
        case .ready, .scoring, .result, .warmUpFinished:
            break
        }
    }

    private func beginRecording(_ style: RecordingStyle) -> Int? {
        guard phase == .ready else { return nil }
        stopSpeaking()
        listeningID += 1
        recordingStyle = style
        releasedEarly = false
        recordingStartedAt = nil
        notice = nil
        phase = .preparing
        return listeningID
    }

    /// マイクが動き始めた。もう要らない録音なら false を返してやめさせる
    private func recordingStarted(id: Int) -> Bool {
        guard id == listeningID else { return false }
        if releasedEarly {
            cancelRecording(.heldTooShort)
            return false
        }
        recordingStartedAt = now()
        phase = .listening
        return true
    }

    private func cancelRecording(_ notice: Notice?) {
        listeningID += 1
        listener.stop(trailing: 0)
        backToReady(notice)
    }

    private func record(id: Int) async {
        let availability = await listener.prepare()
        guard id == listeningID else { return }
        switch availability {
        case .ready: break
        case .denied: return backToReady(.permissionDenied)
        case .unavailable: return backToReady(.listeningUnavailable)
        }

        // 許可を聞かれている間に指が離れたときは、マイクを動かさずに押し方を案内する
        if releasedEarly { return cancelRecording(.heldTooShort) }
        do {
            let heard = try await listener.listen(until: recordingStyle == .hold ? .stopOnly : .silence) { [weak self] in
                self?.recordingStarted(id: id) ?? false
            }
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
        phase = .scoring
        listener.stop(trailing: 0)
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
        isTryingAgain = true
        backToReady(nil)
    }

    /// 前から 1 区切りずつ伸ばす練習を始める。この間の点数は、レベル判定と再出題に数えない
    func startChunkPractice() {
        guard offersChunkPractice else { return }
        stopSpeaking()
        chunkStep = 0
        showPrompt()
    }

    /// 次の文へ。区切って練習の途中なら、次の区切りまで伸ばす
    func next() {
        guard case .result = phase else { return }
        stopSpeaking()
        if hasNextChunk, let step = chunkStep {
            chunkStep = step + 1
            showPrompt()
            return
        }
        chunkStep = nil
        if let warmUp, warmUp.isOver(at: now()) {
            finishWarmUp()
            return
        }
        pickNextSentence()
        showPrompt()
    }

    // MARK: レッスン前のウォームアップ (#11)

    var canStartWarmUp: Bool {
        guard warmUp == nil else { return false }
        switch phase {
        case .ready, .result: return true
        case .preparing, .listening, .scoring, .warmUpFinished: return false
        }
    }

    /// いまのレベルの短めの文を 5 分だけ回す
    func startWarmUp() {
        guard canStartWarmUp else { return }
        stopSpeaking()
        // まだ答えていない文は、そのまま 1 問目にする（再出題の文を列から落とさない）
        let keepsSentence = phase == .ready && chunkStep == nil
        chunkStep = nil
        warmUp = WarmUpSession(startedAt: now())
        if !keepsSentence { pickNextSentence() }
        showPrompt()
    }

    /// 終わりの画面を出す。1 問も答えていなければ、ふつうの練習に戻る。聞き取り中は受け付けない
    func finishWarmUp() {
        guard let warmUp, canPlay else { return }
        stopSpeaking()
        self.warmUp = nil
        chunkStep = nil
        guard let summary = warmUp.summary else {
            backToReady(nil)
            return
        }
        // 終わりの画面の「聞く」で、つまずいた文を聞けるようにする
        if let stumbled = summary.stumbled { picked = PickedSentence(sentence: stumbled, isRetry: false) }
        notice = nil
        phase = .warmUpFinished(summary)
    }

    /// 終わりの画面から、ふつうの練習に戻る
    func leaveWarmUpSummary() {
        guard case .warmUpFinished = phase else { return }
        stopSpeaking()
        pickNextSentence()
        showPrompt()
    }

    private func pickNextSentence() {
        let pool = warmUp == nil ? sentences : WarmUpSession.shortSentences(from: sentences)
        // 選んだだけでは保存しない。答える前にアプリを閉じても、再出題の文が列に残る
        if let next = PracticeEngine.pickNext(from: pool, currentID: sentence.id, progress: &progress) {
            picked = next
        }
        isTryingAgain = false
        isMeaningShown = false
    }

    /// 画面を離れたら、読み上げとマイクを止める（聞き取り中の回は採点しない）
    func suspend() {
        stopSpeaking()
        guard isUsingMic else { return }
        cancelRecording(nil)
    }

    // MARK: -

    private func stopSpeaking() {
        speakingID += 1
        isSpeaking = false
        speaker.stop()
    }

    /// 新しく聞く英文を出す
    private func showPrompt() {
        backToReady(nil)
        promptID += 1
    }

    private func backToReady(_ notice: Notice?) {
        self.notice = notice
        phase = .ready
    }

    private func finish(heard: String) {
        stopSpeaking()
        let grade = Grader.grade(reference: target, said: heard)
        let outcome = PracticeEngine.record(
            score: grade.score,
            for: sentence,
            isChunkPractice: chunkStep != nil,
            isTryAgain: isTryingAgain,
            in: &progress
        )
        store.save(progress)
        if chunkStep == nil { warmUp?.record(score: grade.score, for: sentence) }
        AppLog.practice.debug("採点: \(self.sentence.id, privacy: .public) \(grade.score) 点")
        notice = nil
        phase = .result(AttemptResult(grade: grade, heard: heard, outcome: outcome))
    }
}
