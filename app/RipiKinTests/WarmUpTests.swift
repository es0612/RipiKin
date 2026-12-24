import Foundation
import Testing
@testable import RipiKin

@MainActor
private final class SilentSpeaker: SpeechSpeaking {
    private(set) var spoken: [String] = []
    func speak(_ text: String, rate: Double) async { spoken.append(text) }
    func stop() {}
}

/// 決めておいた英文を順に「聞き取る」
private final class ScriptedListener: SpeechListening, @unchecked Sendable {
    var heard: [String] = []
    var onListen: (@MainActor () -> Void)?
    func warmUp() async {}
    func prepare() async -> ListeningAvailability { .ready }
    func listen(
        until end: ListeningEnd,
        onStart: @escaping @MainActor @Sendable () -> Bool
    ) async throws -> String {
        guard await onStart() else { return "" }
        await onListen?()
        return heard.removeFirst()
    }
    func stop(trailing: TimeInterval) {}
}

private func sentence(_ id: String, level: Int = 1, _ english: String) -> PracticeSentence {
    PracticeSentence(id: id, level: level, english: english, japanese: "訳 \(id)")
}

@Suite("ウォームアップの記録 (#11)")
struct WarmUpSessionTests {
    private let start = Date(timeIntervalSince1970: 1_000)

    @Test("5 分ちょうどで終わりになる")
    func endsAfterFiveMinutes() {
        let session = WarmUpSession(startedAt: start)
        #expect(!session.isOver(at: start.addingTimeInterval(299)))
        #expect(session.isOver(at: start.addingTimeInterval(300)))
    }

    @Test("いちばん点数の低い文がつまずいた文になる。同じ点数なら先の文")
    func lowestScoreIsStumbled() {
        var session = WarmUpSession(startedAt: start)
        #expect(session.summary == nil)
        let (a, b, c) = (sentence("a", "a"), sentence("b", "b"), sentence("c", "c"))
        session.record(score: 79, for: a)
        session.record(score: 40, for: b)
        session.record(score: 40, for: c)
        session.record(score: 100, for: b)
        #expect(session.summary == WarmUpSummary(answeredCount: 4, average: 65, stumbled: b))
    }

    @Test("80 点以上だけなら、つまずいた文は無い")
    func noStumble() {
        var session = WarmUpSession(startedAt: start)
        session.record(score: 80, for: sentence("a", "a"))
        #expect(session.summary == WarmUpSummary(answeredCount: 1, average: 80, stumbled: nil))
    }

    @Test("各レベルの短いほうの半分を、元の順で出す")
    func shortSentences() {
        let bank = [
            sentence("a", "one two three four"), sentence("b", "one two three"), sentence("c", "one two"),
            sentence("d", level: 2, "one two three four five")
        ]
        #expect(WarmUpSession.shortSentences(from: bank).map(\.id) == ["b", "c", "d"])
        let real = WarmUpSession.shortSentences(from: SentenceBank.all)
        for level in LevelInfo.minLevel...LevelInfo.maxLevel {
            #expect(real.filter { $0.level == level }.count == SentenceBank.all.filter { $0.level == level }.count / 2)
        }
    }
}

@MainActor
@Suite("レッスン前 5 分 (#11)")
struct WarmUpFlowTests {
    /// テストで進める時計
    @MainActor private final class Clock { var date = Date(timeIntervalSince1970: 0) }

    private let clock = Clock()
    private let speaker = SilentSpeaker()
    private let listener = ScriptedListener()
    private let store: ProgressStore
    private let short = sentence("short", "I like tea.")
    private let other = sentence("other", "It is cold.")
    private let long = sentence("long", "I am very tired.")
    private let longer = sentence("longer", "Where is the station?")

    init() throws {
        store = ProgressStore(defaults: try #require(UserDefaults(suiteName: "WarmUpFlowTests.\(UUID().uuidString)")))
    }

    private func makeModel() -> PracticeViewModel {
        let clock = clock
        return PracticeViewModel(
            sentences: [short, other, long, longer],
            store: store,
            speaker: speaker,
            listener: listener,
            now: { MainActor.assumeIsolated { clock.date } }
        )
    }

    @Test("5 分たつまでは短めの文が続き、たったあとの「次へ」で終わりの画面が出て、つまずいた文を聞ける")
    func runsForFiveMinutes() async {
        let model = makeModel()
        model.revealAnswer()
        model.startWarmUp()
        #expect(model.warmUp != nil)
        #expect(model.phase == .ready)
        #expect(!model.canStartWarmUp)

        for _ in 0..<4 {
            #expect([short, other].contains(model.sentence))
            listener.heard = [model.target]
            await model.startListening()
            clock.date += 60
            model.next()
            #expect(model.phase == .ready)
        }
        let stumbled = model.sentence
        model.revealAnswer()
        clock.date += 60
        model.next()

        #expect(model.phase == .warmUpFinished(WarmUpSummary(answeredCount: 5, average: 80, stumbled: stumbled)))
        #expect(model.warmUp == nil)
        await model.play()
        #expect(speaker.spoken.last == stumbled.english)
        // ふつうの練習と同じように数える（始める前の 1 回を含む）
        #expect(store.load().answeredCount == 6)

        model.leaveWarmUpSummary()
        #expect(model.phase == .ready)
        #expect(model.canStartWarmUp)
    }

    @Test("まだ答えていない文は、そのまま 1 問目になる")
    func keepsUnansweredSentence() {
        let model = makeModel()
        let current = model.sentence
        model.startWarmUp()
        #expect(model.sentence == current)
    }

    @Test("途中で終われる。1 問も答えていなければ、ふつうの練習に戻る")
    func finishEarly() {
        let model = makeModel()
        model.startWarmUp()
        model.finishWarmUp()
        #expect(model.phase == .ready)
        #expect(model.warmUp == nil)

        model.startWarmUp()
        model.revealAnswer()
        let stumbled = model.sentence
        model.finishWarmUp()
        #expect(model.phase == .warmUpFinished(WarmUpSummary(answeredCount: 1, average: 0, stumbled: stumbled)))
    }

    @Test("聞き取り中は、始めることも終わることもできない")
    func ignoresControlsWhileListening() async {
        let model = makeModel()
        listener.heard = ["I like tea", "I like tea"]
        listener.onListen = {
            model.startWarmUp()
            #expect(model.warmUp == nil)
        }
        await model.startListening()

        model.startWarmUp()
        listener.onListen = {
            model.finishWarmUp()
            #expect(model.phase == .listening)
            #expect(model.warmUp != nil)
        }
        await model.startListening()
        #expect(model.warmUp?.scores.count == 1)
    }
}
