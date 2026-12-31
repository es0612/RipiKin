import AVFoundation
import Foundation
import Testing
@testable import RipiKin

@MainActor
private final class FakeSpeaker: SpeechSpeaking {
    private(set) var spoken: [(text: String, rate: Double)] = []
    /// true の間は、stop() されるまで言い終わらない
    var holds = false
    private var waiting: CheckedContinuation<Void, Never>?

    func speak(_ text: String, rate: Double) async {
        stop()
        spoken.append((text, rate))
        guard holds else { return }
        await withCheckedContinuation { waiting = $0 }
    }

    func stop() {
        waiting?.resume()
        waiting = nil
    }
}

/// 決めておいた結果を順に返す聞き手。`onListen` で、聞き取り中の画面の状態を確かめる
private final class FakeListener: SpeechListening, @unchecked Sendable {
    struct Failure: Error {}

    var availability = ListeningAvailability.ready
    var results: [Result<String, Failure>] = []
    var onPrepare: (@MainActor () -> Void)?
    var onListen: (@MainActor () -> Void)?
    private(set) var listenCount = 0
    private(set) var warmUpCount = 0
    private(set) var stops: [TimeInterval] = []
    private(set) var ends: [ListeningEnd] = []
    var stopCount: Int { stops.count }

    func warmUp() async { warmUpCount += 1 }

    func prepare() async -> ListeningAvailability {
        await onPrepare?()
        return availability
    }

    func listen(
        until end: ListeningEnd,
        onStart: @escaping @MainActor @Sendable () -> Bool
    ) async throws -> String {
        listenCount += 1
        ends.append(end)
        guard await onStart() else { return "" }
        await onListen?()
        return try results.removeFirst().get()
    }

    func stop(trailing: TimeInterval) { stops.append(trailing) }
}

@MainActor
@Suite("練習の 1 周 (#3)")
struct PracticeViewModelTests {
    private let speaker = FakeSpeaker()
    private let listener = FakeListener()
    private let store: ProgressStore

    init() throws {
        store = ProgressStore(defaults: try #require(UserDefaults(suiteName: "PracticeViewModelTests.\(UUID().uuidString)")))
    }

    private let coffee = PracticeSentence(id: "a", level: 1, english: "I like coffee.", japanese: "コーヒーが好きです。")
    private let cold = PracticeSentence(id: "b", level: 1, english: "It is cold today.", japanese: "今日は寒いです。")

    private func makeModel(_ sentences: [PracticeSentence]? = nil) -> PracticeViewModel {
        PracticeViewModel(sentences: sentences ?? [coffee], store: store, speaker: speaker, listener: listener)
    }

    private func result(of model: PracticeViewModel) -> PracticeViewModel.AttemptResult? {
        if case .result(let result) = model.phase { result } else { nil }
    }

    @Test("聞く → 話す → 結果と進み、点数・聞き取った文が出て、進み具合が保存される")
    func fullLoop() async throws {
        let model = makeModel()
        #expect(model.phase == .ready)
        #expect(model.wordCount == 3)

        await model.play()
        #expect(speaker.spoken.map(\.text) == ["I like coffee."])
        #expect(speaker.spoken.map(\.rate) == [0.8])
        #expect(!model.isSpeaking)
        #expect(model.phase == .ready)

        var phases: [PracticeViewModel.Phase] = []
        listener.onPrepare = { phases.append(model.phase) }
        listener.onListen = { phases.append(model.phase) }
        listener.results = [.success("I like tea")]
        await model.startListening()

        #expect(phases == [.preparing, .listening])
        let attempt = try #require(result(of: model))
        #expect(attempt.grade.hit == [true, true, false])
        // (一致 2 − 余計 1 × 0.25) ÷ 3
        #expect(attempt.grade.score == 58)
        #expect(attempt.heard == "I like tea")
        #expect(attempt.outcome == .willRetry)
        #expect(store.load() == model.progress)
        #expect(store.load().history == [58])
    }

    @Test("「ゆっくり」は、どのレベルでも、ふつうの速さよりはっきり遅い", arguments: LevelInfo.all.map(\.level))
    func slowPlayback(level: Int) async throws {
        store.save(PracticeProgress(level: level))
        let model = makeModel([PracticeSentence(id: "s", level: level, english: "I like coffee.", japanese: "")])
        await model.play()
        await model.play(slow: true)
        let rates = speaker.spoken.map(\.rate)
        try #require(rates.count == 2)
        // OS の読み上げは値の割合ほど遅くならないので、差を大きく取る（slowRate の計測を参照）
        #expect(rates[1] <= rates[0] * 0.2)
    }

    @Test("読み上げの途中でまねを始めると、読み上げを止めてから聞く")
    func listeningStopsPlayback() async {
        let model = makeModel()
        speaker.holds = true
        let playing = Task { await model.play() }
        while speaker.spoken.isEmpty { await Task.yield() }
        #expect(model.isSpeaking)

        var wasSpeaking: Bool?
        listener.onPrepare = { wasSpeaking = model.isSpeaking }
        listener.results = [.success("I like coffee")]
        await model.startListening()
        await playing.value

        #expect(wasSpeaking == false)
        #expect(result(of: model)?.grade.score == 100)
    }

    @Test("聞き取り中は「聞く」と二重の開始を受け付けず、「言い終わった」で聞き手を止める")
    func controlsWhileListening() async {
        let model = makeModel()
        listener.results = [.success("I like coffee")]
        var canPlay: Bool?
        listener.onListen = {
            canPlay = model.canPlay
            model.finishListening()
            model.revealAnswer()
            #expect(model.phase == .scoring)
        }
        await model.startListening()
        #expect(canPlay == false)
        #expect(listener.stopCount == 1)

        // 結果の画面では、もう一回か次へを押すまで聞き取らない
        await model.startListening()
        #expect(listener.listenCount == 1)
    }

    @Test("何も聞こえなければ採点せず、点数を記録しない", arguments: ["", " . "])
    func nothingHeard(heard: String) async {
        let model = makeModel()
        listener.results = [.success(heard)]
        await model.startListening()
        #expect(model.phase == .ready)
        #expect(model.notice == .nothingHeard)
        #expect(model.progress.answeredCount == 0)
    }

    @Test("「答えを見る」は 0 点で記録し、あとでもう一度出す")
    func revealAnswer() {
        let model = makeModel()
        model.revealAnswer()
        #expect(result(of: model)?.grade.score == 0)
        #expect(result(of: model)?.outcome == .willRetry)
        #expect(store.load().retryQueue.map(\.sentenceID) == ["a"])
    }

    @Test("聞く前に意味を見られる。同じ文では出したままで、次の文では伏せる (#21)")
    func showMeaning() async {
        let model = makeModel([coffee, cold])
        #expect(!model.isMeaningShown)
        model.showMeaning()
        #expect(model.isMeaningShown)

        listener.results = [.success(model.target)]
        await model.startListening()
        // 意味を見た回も、ふだんと同じように数える
        #expect(model.progress.history == [100])
        model.tryAgain()
        #expect(model.isMeaningShown)

        model.revealAnswer()
        model.next()
        #expect(model.phase == .ready)
        #expect(!model.isMeaningShown)
    }

    @Test("聞き取り中は、意味を出す操作を受け付けない (#21)")
    func meaningIsIgnoredWhileListening() async {
        let model = makeModel()
        listener.results = [.success("I like coffee")]
        listener.onListen = { model.showMeaning() }
        await model.startListening()
        #expect(!model.isMeaningShown)
    }

    @Test("許可が無い・認識が使えないときは、聞き取りを始めずに知らせる", arguments: [
        (ListeningAvailability.denied, PracticeViewModel.Notice.permissionDenied),
        (.unavailable, .listeningUnavailable)
    ])
    func unavailable(availability: ListeningAvailability, notice: PracticeViewModel.Notice) async {
        let model = makeModel()
        listener.availability = availability
        await model.startListening()
        #expect(model.phase == .ready)
        #expect(model.notice == notice)
        #expect(listener.listenCount == 0)
    }

    @Test("聞き取りが失敗したら知らせ、もう一度押せば知らせが消えて採点される")
    func failureThenSuccess() async {
        let model = makeModel()
        listener.results = [.failure(.init()), .success("I like coffee")]
        await model.startListening()
        #expect(model.phase == .ready)
        #expect(model.notice == .listeningFailed)
        await model.startListening()
        #expect(model.notice == nil)
        #expect(result(of: model)?.outcome == .passed)
    }

    @Test("「もう一回」は同じ文、「次へ」は別の文で、聞く前に戻る")
    func tryAgainAndNext() async {
        let model = makeModel([coffee, cold])
        let first = model.sentence
        listener.results = [.success("nothing")]
        await model.startListening()

        model.tryAgain()
        #expect(model.phase == .ready)
        #expect(model.sentence == first)
        #expect(model.picked.isRetry)

        model.revealAnswer()
        model.next()
        #expect(model.phase == .ready)
        #expect(model.sentence != first)
        #expect(!model.picked.isRetry)
    }

    @Test("答えを見た直後の「もう一回」で言えても、ほかの文を 2 問はさんでもう一度出る (#33)")
    func tryAgainKeepsRetry() async {
        let tea = PracticeSentence(id: "t", level: 1, english: "She drinks green tea.", japanese: "彼女は緑茶を飲みます。")
        let model = makeModel([coffee, cold, tea])
        let missed = model.sentence
        func answerCorrectly() async {
            listener.results = [.success(model.target)]
            await model.startListening()
        }

        model.revealAnswer()
        model.tryAgain()
        await answerCorrectly()
        #expect(result(of: model)?.outcome == .passedButWillRetry)

        for _ in 0..<2 {
            model.next()
            #expect(model.sentence != missed)
            #expect(!model.picked.isRetry)
            await answerCorrectly()
            #expect(result(of: model)?.outcome == .passed)
        }

        model.next()
        #expect(model.sentence == missed)
        #expect(model.picked.isRetry)
        // 間をあけて言えたので、列から外れる（直前の「もう一回」の扱いを引きずらない）
        await answerCorrectly()
        #expect(result(of: model)?.outcome == .passed)
        #expect(store.load().retryQueue.isEmpty)
    }

    @Test("聞き取り中に画面を離れたら、マイクを止めて採点しない")
    func suspendWhileListening() async {
        let model = makeModel()
        listener.results = [.success("I like")]
        listener.onListen = { model.suspend() }
        await model.startListening()
        #expect(listener.stopCount == 1)
        #expect(model.phase == .ready)
        #expect(model.progress.answeredCount == 0)
    }

    @Test("マイクを先に温めても、許可を求めず、画面も変えない")
    func warmUpMic() async {
        let model = makeModel()
        var asked = false
        listener.onPrepare = { asked = true }
        await model.warmUpMic()
        #expect(listener.warmUpCount == 1)
        #expect(!asked)
        #expect(listener.listenCount == 0)
        #expect(model.phase == .ready)
    }

    // MARK: 押している間だけ録る

    @MainActor
    private final class Clock {
        var now = Date(timeIntervalSinceReferenceDate: 0)
    }

    private func makeModel(clock: Clock) -> PracticeViewModel {
        PracticeViewModel(sentences: [coffee], store: store, speaker: speaker, listener: listener, now: { clock.now })
    }

    @Test("押している間だけ録り、離すと少し余韻を録ってから採点する")
    func holdToRecord() async throws {
        let clock = Clock()
        let model = makeModel(clock: clock)
        listener.results = [.success("I like coffee")]
        listener.onListen = {
            #expect(model.phase == .listening)
            clock.now += 2
            model.endHolding()
            #expect(model.phase == .scoring)
            #expect(!model.canPlay)
            // 二重に離しても、止めるのは 1 回だけ
            model.endHolding()
        }
        let recording = try #require(model.startHolding())
        #expect(model.phase == .preparing)
        #expect(model.startHolding() == nil)
        await recording.value

        #expect(listener.ends == [.stopOnly])
        #expect(listener.stops == [PracticeViewModel.releaseTail])
        #expect(result(of: model)?.grade.score == 100)
    }

    @Test("短すぎる押しは採点せずに押し方を案内し、そのまま 1 回押すほうでも話せる")
    func heldTooShort() async throws {
        let clock = Clock()
        let model = makeModel(clock: clock)
        listener.results = [.success("I"), .success("I like coffee")]
        listener.onListen = {
            clock.now += 0.1
            model.endHolding()
        }
        await model.startHolding()?.value
        #expect(model.phase == .ready)
        #expect(model.notice == .heldTooShort)
        #expect(model.progress.answeredCount == 0)
        #expect(listener.stops == [0])

        listener.onListen = { model.endHolding() }
        await model.startListening()
        // 1 回押すほうは、指を離しても止まらない
        #expect(listener.stops == [0])
        #expect(listener.ends == [.stopOnly, .silence])
        #expect(result(of: model)?.grade.score == 100)
    }

    @Test("押してすぐ、準備が始まる前に離しても、マイクを動かさない")
    func releasedBeforePreparing() async throws {
        let model = makeModel()
        let recording = try #require(model.startHolding())
        model.endHolding()
        await recording.value
        #expect(model.phase == .ready)
        #expect(model.notice == .heldTooShort)
        #expect(listener.listenCount == 0)
    }

    @Test("許可を断ったときは、押し方ではなく許可の知らせを出す")
    func deniedWhileHolding() async {
        let model = makeModel()
        listener.availability = .denied
        listener.onPrepare = { model.endHolding() }
        await model.startHolding()?.value
        #expect(model.notice == .permissionDenied)
        #expect(listener.listenCount == 0)
    }

    // MARK: 区切って練習 (#5)

    private let raining = PracticeSentence(
        id: "c", level: 1, chunks: ["If it rains", "tomorrow", "we will stay"], japanese: "明日雨なら家にいます。"
    )

    @Test("区切って練習は、前から 1 区切りずつ伸びて全文まで進み、次の文へ移る。点数は数えない")
    func chunkPracticeSteps() async {
        let model = makeModel([raining, cold])
        while model.sentence != raining {
            model.revealAnswer()
            model.next()
        }
        model.revealAnswer()
        #expect(model.offersChunkPractice)
        let before = model.progress

        model.startChunkPractice()
        #expect(model.phase == .ready)
        var targets: [String] = []
        for _ in raining.chunks {
            targets.append(model.target)
            await model.play()
            listener.results = [.success(model.target)]
            await model.startListening()
            #expect(result(of: model)?.grade.score == 100)
            #expect(result(of: model)?.outcome == .notCounted)
            #expect(!model.offersChunkPractice)
            #expect(model.progress == before)
            model.next()
        }
        #expect(targets == ["If it rains", "If it rains tomorrow", "If it rains tomorrow we will stay"])
        #expect(Array(speaker.spoken.map(\.text).suffix(3)) == targets)
        #expect(model.chunkStep == nil)
        #expect(model.sentence == cold)
    }

    @Test("区切って練習の「もう一回」は同じ長さのまま。70 点未満ならすすめる")
    func repeatChunk() async {
        let model = makeModel([raining])
        model.revealAnswer()
        model.startChunkPractice()
        // 3 語中 2 語 = 67 点
        listener.results = [.success("if it"), .success("if it rains")]
        await model.startListening()
        #expect(model.suggestsRepeatingChunk)
        model.tryAgain()
        #expect(model.chunkStep == 0)
        await model.startListening()
        #expect(!model.suggestsRepeatingChunk)
        #expect(model.hasNextChunk)
    }

    @Test("60 点以上か、区切りの無い文では「区切って練習」を出さない")
    func chunkOfferBoundary() async {
        let five = PracticeSentence(id: "d", level: 1, chunks: ["one two three", "four five"], japanese: "数")
        let model = makeModel([five])
        // 5 語中 3 語 = 60 点ちょうど
        listener.results = [.success("one two three"), .success("one two")]
        await model.startListening()
        #expect(result(of: model)?.grade.score == 60)
        #expect(!model.offersChunkPractice)
        model.startChunkPractice()
        #expect(model.chunkStep == nil)

        model.tryAgain()
        await model.startListening()
        #expect(result(of: model)?.grade.score == 40)
        #expect(model.offersChunkPractice)

        let short = makeModel([coffee])
        short.revealAnswer()
        #expect(!short.offersChunkPractice)
    }

    // MARK: 新しい文は最初の 1 回を自動で読む

    @Test("新しい文と新しい区切りでは自動で読み、同じ文の「もう一回」では読まない")
    func promptsOnlyForNewText() async {
        let model = makeModel([
            PracticeSentence(id: "c", level: 1, chunks: ["If it rains", "we will stay"], japanese: "雨なら家にいます。")
        ])
        var last = model.promptID
        func isNewPrompt() -> Bool {
            defer { last = model.promptID }
            return model.promptID != last
        }

        model.revealAnswer()
        #expect(!isNewPrompt())
        model.tryAgain()
        #expect(!isNewPrompt())
        model.revealAnswer()
        model.startChunkPractice()
        #expect(isNewPrompt())
        model.revealAnswer()
        model.next()
        #expect(isNewPrompt())
        model.revealAnswer()
        model.next()
        #expect(isNewPrompt())
        #expect(model.chunkStep == nil)
        model.startWarmUp()
        #expect(isNewPrompt())
        model.revealAnswer()
        model.finishWarmUp()
        #expect(!isNewPrompt())
        model.leaveWarmUpSummary()
        #expect(isNewPrompt())
    }

    @Test("自動の読み上げは、まねする前だけ流れる")
    func promptPlaysOnlyWhenReady() async {
        let model = makeModel()
        await model.playPrompt()
        #expect(speaker.spoken.map(\.text) == ["I like coffee."])
        model.revealAnswer()
        await model.playPrompt()
        #expect(speaker.spoken.count == 1)
    }

    @Test("レベルが上がった直後の結果画面でも、その文の速さで聞ける")
    func playbackRateAfterLevelUp() async {
        var progress = PracticeProgress()
        progress.recentScores = [100, 100, 100, 100]
        for id in ["x", "y", "z"] { progress.bestScores[id] = .init(level: 1, score: 100) }
        store.save(progress)
        let model = makeModel()
        listener.results = [.success("I like coffee")]
        await model.startListening()
        #expect(result(of: model)?.outcome == .levelUp(to: 2))
        await model.play()
        #expect(speaker.spoken.map(\.rate) == [0.8])
    }
}

@Suite("読み上げの速さ (#3)")
struct SystemSpeakerTests {
    @Test("読み上げの速さは、OS のふつうの速さに対する倍率")
    func utteranceRate() {
        #expect(SystemSpeaker.utteranceRate(multiplier: 1) == AVSpeechUtteranceDefaultSpeechRate)
        #expect(SystemSpeaker.utteranceRate(multiplier: 0.7) < AVSpeechUtteranceDefaultSpeechRate)
        #expect(SystemSpeaker.utteranceRate(multiplier: 10) == AVSpeechUtteranceMaximumSpeechRate)
    }
}
