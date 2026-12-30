import Foundation
import Testing
@testable import RipiKin

/// 決まった順の乱数（同点の並びをテストで固定する）
private struct SplitMix64: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

private func sentence(_ id: String, level: Int = 1) -> PracticeSentence {
    PracticeSentence(id: id, level: level, english: "sentence \(id)", japanese: "文 \(id)")
}

@Suite("再出題 (#4)")
struct RetryTests {
    private let a = sentence("a")
    private let b = sentence("b")
    private let c = sentence("c")

    @Test("80 点未満の文は 2 問あとに再出題される")
    func retryAfterTwoQuestions() {
        var progress = PracticeProgress()
        var rng = SplitMix64(state: 1)
        let bank = [a, b, c]

        #expect(PracticeEngine.record(score: 60, for: a, in: &progress) == .willRetry)
        #expect(progress.retryQueue == [PracticeProgress.RetryItem(sentenceID: "a", due: 3)])

        // 1 問あと: まだ出ない
        let first = PracticeEngine.pickNext(from: bank, currentID: "a", progress: &progress, using: &rng)
        #expect(first?.isRetry == false)
        #expect(first?.sentence.id != "a")
        PracticeEngine.record(score: 90, for: b, in: &progress)

        // 2 問あと: まだ出ない
        let second = PracticeEngine.pickNext(from: bank, currentID: "b", progress: &progress, using: &rng)
        #expect(second?.isRetry == false)
        PracticeEngine.record(score: 90, for: c, in: &progress)

        // 3 問目に再出題。出したら列から外れる
        let third = PracticeEngine.pickNext(from: bank, currentID: "c", progress: &progress, using: &rng)
        #expect(third == PickedSentence(sentence: a, isRetry: true))
        #expect(progress.retryQueue.isEmpty)
    }

    @Test("80 点以上を取ると再出題の列から外れる")
    func passingRemovesFromQueue() {
        var progress = PracticeProgress()
        PracticeEngine.record(score: 79, for: a, in: &progress)
        #expect(progress.retryQueue.count == 1)
        #expect(PracticeEngine.record(score: 80, for: a, in: &progress) == .passed)
        #expect(progress.retryQueue.isEmpty)
    }

    @Test("同じ文が続けて 80 点未満でも、列には 1 つだけ")
    func noDuplicateRetry() {
        var progress = PracticeProgress()
        PracticeEngine.record(score: 50, for: a, in: &progress)
        PracticeEngine.record(score: 40, for: a, in: &progress)
        #expect(progress.retryQueue == [PracticeProgress.RetryItem(sentenceID: "a", due: 3)])
    }

    // MARK: 結果を見た直後の「もう一回」 (#33)

    @Test("80 点未満の直後の「もう一回」で言えても列に残り、ほかの文を 2 問はさんで出る。そこで言えたら外れる")
    func tryAgainKeepsRetry() {
        var progress = PracticeProgress()
        var rng = SplitMix64(state: 1)
        let bank = [a, b, c]

        PracticeEngine.record(score: 60, for: a, in: &progress)
        #expect(PracticeEngine.record(score: 90, for: a, isTryAgain: true, in: &progress) == .passedButWillRetry)
        #expect(progress.retryQueue == [PracticeProgress.RetryItem(sentenceID: "a", due: 4)])

        let first = PracticeEngine.pickNext(from: bank, currentID: "a", progress: &progress, using: &rng)
        #expect(first?.isRetry == false)
        PracticeEngine.record(score: 90, for: b, in: &progress)

        // 数え直していなければ、ここで（1 問あとに）出てしまう
        let second = PracticeEngine.pickNext(from: bank, currentID: "b", progress: &progress, using: &rng)
        #expect(second?.isRetry == false)
        PracticeEngine.record(score: 90, for: c, in: &progress)

        let third = PracticeEngine.pickNext(from: bank, currentID: "c", progress: &progress, using: &rng)
        #expect(third == PickedSentence(sentence: a, isRetry: true))
        #expect(PracticeEngine.record(score: 80, for: a, in: &progress) == .passed)
        #expect(progress.retryQueue.isEmpty)
    }

    @Test("「もう一回」を続けて 80 点以上を重ねても、ほかの文をはさむまでは外れない")
    func repeatedTryAgainKeepsRetry() {
        var progress = PracticeProgress()
        PracticeEngine.record(score: 0, for: a, in: &progress)
        for _ in 0..<3 {
            #expect(PracticeEngine.record(score: 100, for: a, isTryAgain: true, in: &progress) == .passedButWillRetry)
        }
        #expect(progress.retryQueue == [PracticeProgress.RetryItem(sentenceID: "a", due: 6)])
    }

    @Test("「もう一回」でも 80 点未満なら、そこから 2 問あとに数え直す")
    func failedTryAgainRestartsGap() {
        var progress = PracticeProgress()
        PracticeEngine.record(score: 50, for: a, in: &progress)
        #expect(PracticeEngine.record(score: 40, for: a, isTryAgain: true, in: &progress) == .willRetry)
        #expect(progress.retryQueue == [PracticeProgress.RetryItem(sentenceID: "a", due: 4)])
    }

    @Test("最初から 80 点以上だった文の「もう一回」は、今までどおり")
    func tryAgainAfterPassing() {
        var progress = PracticeProgress()
        PracticeEngine.record(score: 90, for: a, in: &progress)
        #expect(PracticeEngine.record(score: 90, for: a, isTryAgain: true, in: &progress) == .passed)
        #expect(progress.retryQueue.isEmpty)
        // 「もう一回」で落としたら、ふつうの 80 点未満と同じ
        #expect(PracticeEngine.record(score: 60, for: a, isTryAgain: true, in: &progress) == .willRetry)
        #expect(progress.retryQueue == [PracticeProgress.RetryItem(sentenceID: "a", due: 5)])
    }

    @Test("ほかの文の再出題の順番は、「もう一回」で変わらない")
    func tryAgainLeavesOtherRetries() {
        var progress = PracticeProgress()
        PracticeEngine.record(score: 60, for: b, in: &progress)
        PracticeEngine.record(score: 60, for: a, in: &progress)
        PracticeEngine.record(score: 90, for: a, isTryAgain: true, in: &progress)
        #expect(progress.retryQueue == [
            PracticeProgress.RetryItem(sentenceID: "b", due: 3),
            PracticeProgress.RetryItem(sentenceID: "a", due: 5)
        ])
    }

    @Test("直前の回でレベルが下がっていたら、列には残すが「2 問あとに」とは知らせない")
    func tryAgainAfterLevelDown() {
        var progress = PracticeProgress()
        progress.level = 2
        progress.recentScores = [0, 0, 0, 0]
        let x = sentence("x", level: 2)
        #expect(PracticeEngine.record(score: 0, for: x, in: &progress) == .levelDown(to: 1))
        #expect(PracticeEngine.record(score: 90, for: x, isTryAgain: true, in: &progress) == .passed)
        #expect(progress.retryQueue.map(\.sentenceID) == ["x"])
    }

    @Test("ほかのレベルの再出題は出さずに残す")
    func retryOfOtherLevelStays() {
        var progress = PracticeProgress()
        progress.level = 2
        progress.answeredCount = 10
        progress.retryQueue = [PracticeProgress.RetryItem(sentenceID: "a", due: 3)]
        var rng = SplitMix64(state: 1)
        let picked = PracticeEngine.pickNext(from: [a, sentence("x", level: 2)], currentID: nil, progress: &progress, using: &rng)
        #expect(picked == PickedSentence(sentence: sentence("x", level: 2), isRetry: false))
        #expect(progress.retryQueue.count == 1)
    }
}

@Suite("レベルの上げ下げ (#4)")
struct LevelTests {
    private let bank = (1...5).map { sentence("s\($0)") }

    @Test("上がる: 直近 5 回の平均が 80 点ちょうど、かつ 80 点以上の文が 4 文")
    func levelUpAtBoundary() {
        var progress = PracticeProgress()
        for index in 0..<4 {
            #expect(PracticeEngine.record(score: 80, for: bank[index], in: &progress) == .passed)
        }
        #expect(PracticeEngine.record(score: 80, for: bank[4], in: &progress) == .levelUp(to: 2))
        #expect(progress.level == 2)
        #expect(progress.recentScores.isEmpty)
    }

    @Test("上がらない: 平均は足りるが、80 点以上の文が 3 文しかない")
    func noLevelUpWithTooFewSentences() {
        var progress = PracticeProgress()
        for id in ["s1", "s2", "s3", "s1", "s2"] {
            #expect(PracticeEngine.record(score: 90, for: sentence(id), in: &progress) == .passed)
        }
        #expect(progress.level == 1)
        #expect(PracticeEngine.requirement(for: progress).passedSentenceCount == 3)
        // 4 文目で上がる（直近 5 回 = 90, 90, 90, 90, 85）
        #expect(PracticeEngine.record(score: 85, for: sentence("s4"), in: &progress) == .levelUp(to: 2))
    }

    @Test("上がらない: 80 点以上の文は 4 文あるが、平均が 80 点に届かない")
    func noLevelUpBelowAverage() {
        var progress = PracticeProgress()
        for index in 0..<4 {
            PracticeEngine.record(score: 99, for: bank[index], in: &progress)
        }
        // (99 × 4 + 0) ÷ 5 = 79.2
        #expect(PracticeEngine.record(score: 0, for: bank[4], in: &progress) == .willRetry)
        #expect(progress.level == 1)
    }

    @Test("上がらない: まだ 5 回答えていない")
    func noLevelUpBeforeFiveAttempts() {
        var progress = PracticeProgress()
        for index in 0..<4 {
            PracticeEngine.record(score: 100, for: bank[index], in: &progress)
        }
        #expect(progress.level == 1)
    }

    @Test("「もう一回」の点数は、今までどおりレベルの判定に数える (#33)")
    func tryAgainCountsForLevel() {
        var progress = PracticeProgress()
        for index in 0..<3 {
            PracticeEngine.record(score: 100, for: bank[index], in: &progress)
        }
        #expect(PracticeEngine.record(score: 0, for: bank[3], in: &progress) == .willRetry)
        // 直近 5 回 = 100, 100, 100, 0, 100 で平均 80 点、80 点以上の文が 4 文
        #expect(PracticeEngine.record(score: 100, for: bank[3], isTryAgain: true, in: &progress) == .levelUp(to: 2))
        #expect(progress.retryQueue.map(\.sentenceID) == ["s4"])
    }

    @Test("80 点以上の文はいまのレベルの文だけ数える")
    func passedSentencesCountOnlyCurrentLevel() {
        var progress = PracticeProgress()
        progress.level = 2
        progress.bestScores = [
            "a": .init(level: 1, score: 100),
            "b": .init(level: 1, score: 100),
            "c": .init(level: 2, score: 80),
            "d": .init(level: 2, score: 79)
        ]
        #expect(PracticeEngine.passedSentenceCount(in: progress) == 1)
    }

    @Test("下がる: 直近 5 回の平均が 35 点未満")
    func levelDown() {
        var progress = PracticeProgress()
        progress.level = 3
        let level3 = sentence("t", level: 3)
        for _ in 0..<4 {
            #expect(PracticeEngine.record(score: 34, for: level3, in: &progress) == .willRetry)
        }
        #expect(PracticeEngine.record(score: 34, for: level3, in: &progress) == .levelDown(to: 2))
        #expect(progress.level == 2)
        #expect(progress.recentScores.isEmpty)
    }

    @Test("下がらない: 平均がちょうど 35 点")
    func noLevelDownAtBoundary() {
        var progress = PracticeProgress()
        progress.level = 3
        for _ in 0..<5 {
            PracticeEngine.record(score: 35, for: sentence("t", level: 3), in: &progress)
        }
        #expect(progress.level == 3)
    }

    @Test("Lv1 は下がらない・Lv6 は上がらない")
    func levelBounds() {
        var low = PracticeProgress()
        for _ in 0..<5 {
            PracticeEngine.record(score: 0, for: sentence("s1"), in: &low)
        }
        #expect(low.level == 1)

        var high = PracticeProgress()
        high.level = 6
        for index in 1...5 {
            #expect(PracticeEngine.record(score: 100, for: sentence("h\(index)", level: 6), in: &high) == .passed)
        }
        #expect(high.level == 6)
        #expect(PracticeEngine.requirement(for: high).isMaxLevel)
    }

    @Test("区切って練習の回は、レベル判定と再出題の数に入れない")
    func chunkPracticeNotCounted() {
        var progress = PracticeProgress()
        let before = progress
        #expect(PracticeEngine.record(score: 10, for: sentence("s1"), isChunkPractice: true, in: &progress) == .notCounted)
        #expect(progress == before)
    }

    @Test("直近の点数は 10 件まで、履歴は答えた順に残る")
    func recentLimit() {
        var progress = PracticeProgress()
        progress.level = 6 // 上がらないようにする
        for score in 1...12 {
            PracticeEngine.record(score: score + 50, for: sentence("h", level: 6), in: &progress)
        }
        #expect(progress.recentScores == Array(53...62))
        #expect(progress.history.count == 12)
        #expect(PracticeEngine.recentHistory(of: progress, limit: 3) == [60, 61, 62])
        #expect(progress.answeredCount == 12)
    }
}

@Suite("次の文の選び方 (#4)")
struct PickTests {
    @Test("まだ答えていない文と、最高点の低い文を先に出す")
    func lowestBestFirst() {
        var progress = PracticeProgress()
        progress.bestScores = ["a": .init(level: 1, score: 90), "b": .init(level: 1, score: 40)]
        var rng = SplitMix64(state: 7)
        let bank = [sentence("a"), sentence("b"), sentence("c")]
        #expect(PracticeEngine.pickNext(from: bank, currentID: nil, progress: &progress, using: &rng)?.sentence.id == "c")
        #expect(PracticeEngine.pickNext(from: bank, currentID: "c", progress: &progress, using: &rng)?.sentence.id == "b")
    }

    @Test("直前の文は選ばない。今のレベルの文が 1 つだけならそれを出す")
    func avoidCurrent() {
        var progress = PracticeProgress()
        var rng = SplitMix64(state: 3)
        let only = [sentence("a"), sentence("z", level: 2)]
        #expect(PracticeEngine.pickNext(from: only, currentID: "a", progress: &progress, using: &rng)?.sentence.id == "a")
    }

    @Test("今のレベルの文が無ければ nil")
    func noSentenceAtLevel() {
        var progress = PracticeProgress()
        progress.level = 4
        var rng = SplitMix64(state: 3)
        #expect(PracticeEngine.pickNext(from: [sentence("a")], currentID: nil, progress: &progress, using: &rng) == nil)
    }
}

@Suite("表示と保存 (#4)")
struct DisplayAndStoreTests {
    @Test("レベルアップまでの残り: 平均は四捨五入、80 点以上の文は 4 で頭打ち")
    func requirement() {
        var progress = PracticeProgress()
        progress.recentScores = [10, 80, 81, 82, 83, 84] // 直近 5 回 = 80〜84、平均 82
        progress.bestScores = (1...6).reduce(into: [:]) { result, index in
            result["s\(index)"] = .init(level: 1, score: 90)
        }
        let requirement = PracticeEngine.requirement(for: progress)
        #expect(requirement == LevelUpRequirement(recentAverage: 82, recentCount: 5, passedSentenceCount: 4, isMaxLevel: false))
        #expect(requirement.caption == "レベルアップまで：直近 5 回の平均 82/80 点・80 点超えの文 4/4")
    }

    @Test("まだ答えていなければ平均は 0")
    func emptyRequirement() {
        let requirement = PracticeEngine.requirement(for: PracticeProgress())
        #expect(requirement.recentAverage == 0)
        #expect(requirement.recentCount == 0)
        #expect(requirement.caption == "レベルアップまで：直近 5 回の平均 0/80 点・80 点超えの文 0/4")
    }

    @Test("最高レベルの表示")
    func maxLevelCaption() {
        var progress = PracticeProgress()
        progress.level = 6
        progress.recentScores = [70, 71]
        #expect(PracticeEngine.requirement(for: progress).caption == "最高レベル。直近 5 回の平均 71 点")
    }

    @Test("レベルが変わったときの知らせ")
    func outcomeMessages() {
        #expect(AttemptOutcome.levelUp(to: 2).message == "レベルアップ！ Lv2（5〜6 語）へ。次の文から少し長く・速くなります")
        #expect(AttemptOutcome.levelDown(to: 1).message == "Lv1 に戻して、短い文で慣らします")
        #expect(AttemptOutcome.passedButWillRetry.message == "言えました。2 問あとにもう一度たしかめます")
        #expect(AttemptOutcome.notCounted.message.isEmpty)
    }

    @Test("レベルの表は範囲の外を端にそろえる")
    func levelInfo() {
        #expect(LevelInfo.info(for: 3).speechRate == 0.9)
        #expect(LevelInfo.info(for: 0).level == 1)
        #expect(LevelInfo.info(for: 9).level == 6)
    }

    @Test("進み具合を保存して読み戻せる")
    func storeRoundTrip() throws {
        let suiteName = "PracticeEngineTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let store = ProgressStore(defaults: defaults)

        #expect(store.load() == PracticeProgress())

        var progress = PracticeProgress()
        PracticeEngine.record(score: 60, for: sentence("a"), in: &progress)
        store.save(progress)
        #expect(ProgressStore(defaults: defaults).load() == progress)
    }

    @Test("読めないデータなら最初から")
    func storeCorrupt() throws {
        let suiteName = "PracticeEngineTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let broken = Data("not json".utf8)
        defaults.set(broken, forKey: ProgressStore.defaultKey)
        let store = ProgressStore(defaults: defaults)
        #expect(store.load() == PracticeProgress())

        // 答えて上書きしても、読めなかったデータの控えは残る（#20）
        store.save(PracticeProgress())
        #expect(defaults.data(forKey: store.unreadableKey) == broken)
    }

    /// 1.0 が保存する形。これからの版でも読めることを守るので、書き換えない（#20）
    private static let savedByVersion1 = """
    {"level":3,"recentScores":[82,90],"history":[60,82,90],"retryQueue":[{"sentenceID":"a","due":5}],\
    "bestScores":{"b":{"level":3,"score":90}},"answeredCount":3}
    """

    private static let progressOfVersion1 = PracticeProgress(
        level: 3,
        recentScores: [82, 90],
        history: [60, 82, 90],
        retryQueue: [PracticeProgress.RetryItem(sentenceID: "a", due: 5)],
        bestScores: ["b": PracticeProgress.Best(level: 3, score: 90)],
        answeredCount: 3
    )

    @Test("1.0 で保存した進み具合を読める")
    func decodesVersion1() throws {
        let progress = try JSONDecoder().decode(PracticeProgress.self, from: Data(Self.savedByVersion1.utf8))
        #expect(progress == Self.progressOfVersion1)
    }

    @Test("保存したデータに無い項目があっても、ほかの項目は消えない", arguments: [
        "level", "recentScores", "history", "retryQueue", "bestScores", "answeredCount"
    ])
    func decodesWithMissingField(field: String) throws {
        var object = try #require(
            JSONSerialization.jsonObject(with: Data(Self.savedByVersion1.utf8)) as? [String: Any]
        )
        #expect(object.removeValue(forKey: field) != nil)
        let data = try JSONSerialization.data(withJSONObject: object)

        var expected = Self.progressOfVersion1
        let initial = PracticeProgress()
        switch field {
        case "level": expected.level = initial.level
        case "recentScores": expected.recentScores = initial.recentScores
        case "history": expected.history = initial.history
        case "retryQueue": expected.retryQueue = initial.retryQueue
        case "bestScores": expected.bestScores = initial.bestScores
        case "answeredCount": expected.answeredCount = initial.answeredCount
        default: Issue.record("知らない項目: \(field)")
        }
        #expect(try JSONDecoder().decode(PracticeProgress.self, from: data) == expected)
    }
}
