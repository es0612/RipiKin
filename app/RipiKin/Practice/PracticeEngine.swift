import Foundation

/// 出題・再出題・レベルの自動上げ下げ (#4)。条件は docs/concept.md の「レベル」と試作の finish / pick。
enum PracticeEngine {
    /// 合格ライン。これ未満の文は再出題する
    static let passScore = 80
    /// 再出題までにはさむ問題の数（2 問あとに出す）
    static let retryGap = 2
    /// レベル判定に使う直近の回数
    static let judgeWindow = 5
    /// 上がる条件: 直近 5 回の平均がこれ以上
    static let levelUpAverage = 80.0
    /// 上がる条件: このレベルで 80 点以上を取った文の数
    static let levelUpPassedSentences = 4
    /// 下がる条件: 直近 5 回の平均がこれ未満
    static let levelDownAverage = 35.0
    /// 直近の点数を残す数
    static let recentLimit = 10
    /// 点数の履歴を残す数
    static let historyLimit = 200

    // MARK: 答えを記録する

    /// 1 文に答えた結果を記録し、画面で知らせることを返す。
    /// 区切って練習の回（`isChunkPractice`）は何も変えない。
    /// 結果を見た直後の「もう一回」（`isTryAgain`）は、答えを見たばかりなので、言えても再出題の列から外さない (#33)。
    @discardableResult
    static func record(
        score: Int,
        for sentence: PracticeSentence,
        isChunkPractice: Bool = false,
        isTryAgain: Bool = false,
        in progress: inout PracticeProgress
    ) -> AttemptOutcome {
        guard !isChunkPractice else { return .notCounted }

        progress.answeredCount += 1
        progress.history.append(score)
        if progress.history.count > historyLimit {
            progress.history.removeFirst(progress.history.count - historyLimit)
        }
        progress.recentScores.append(score)
        if progress.recentScores.count > recentLimit {
            progress.recentScores.removeFirst(progress.recentScores.count - recentLimit)
        }
        let previousBest = progress.bestScores[sentence.id]?.score ?? 0
        progress.bestScores[sentence.id] = PracticeProgress.Best(level: sentence.level, score: max(previousBest, score))

        // 再出題: 80 点未満なら 2 問あとに（もう列にあれば足さない）、80 点以上なら列から外す。
        // 列にある文の「もう一回」は、点数によらず列に残し、ここから 2 問あとに数え直す
        let due = progress.answeredCount + retryGap
        let queuedIndex = progress.retryQueue.firstIndex { $0.sentenceID == sentence.id }
        let staysQueued = isTryAgain && queuedIndex != nil
        if isTryAgain, let queuedIndex {
            progress.retryQueue[queuedIndex] = .init(sentenceID: sentence.id, due: due)
        } else if score < passScore {
            if queuedIndex == nil {
                progress.retryQueue.append(.init(sentenceID: sentence.id, due: due))
            }
        } else {
            progress.retryQueue.removeAll { $0.sentenceID == sentence.id }
        }

        // レベル: 直近 5 回がそろったときだけ判定する。変わったら直近の点数を空に戻す
        let window = progress.recentScores.suffix(judgeWindow)
        if window.count >= judgeWindow {
            let average = Double(window.reduce(0, +)) / Double(window.count)
            if progress.level < LevelInfo.maxLevel,
               average >= levelUpAverage,
               passedSentenceCount(in: progress) >= levelUpPassedSentences {
                progress.level += 1
                progress.recentScores = []
                return .levelUp(to: progress.level)
            }
            if progress.level > LevelInfo.minLevel, average < levelDownAverage {
                progress.level -= 1
                progress.recentScores = []
                return .levelDown(to: progress.level)
            }
        }
        guard score >= passScore else { return .willRetry }
        // 直前の回でレベルが変わっていたら、前のレベルの文は 2 問あとには出ないので、そうは知らせない
        return staysQueued && sentence.level == progress.level ? .passedButWillRetry : .passed
    }

    // MARK: 次の文を選ぶ

    /// 次の文を選ぶ。今のレベルで出す時が来た再出題の文があればそれを先に出し、列から外す。
    /// 無ければ今のレベルの文から、最高点の低い順（まだ答えていない文が先、同点はばらばら）に選ぶ。
    /// 直前の文（`currentID`）は、ほかに文があれば選ばない。今のレベルの文が無ければ nil。
    static func pickNext<Generator: RandomNumberGenerator>(
        from sentences: [PracticeSentence],
        currentID: String?,
        progress: inout PracticeProgress,
        using generator: inout Generator
    ) -> PickedSentence? {
        let atLevel = sentences.filter { $0.level == progress.level }

        let answered = progress.answeredCount
        if let index = progress.retryQueue.firstIndex(where: { item in
            item.due <= answered && atLevel.contains { $0.id == item.sentenceID }
        }) {
            let item = progress.retryQueue.remove(at: index)
            if let sentence = atLevel.first(where: { $0.id == item.sentenceID }) {
                return PickedSentence(sentence: sentence, isRetry: true)
            }
        }

        var pool = atLevel.filter { $0.id != currentID }
        if pool.isEmpty { pool = atLevel }
        let ranked = pool
            .map { (sentence: $0, best: progress.bestScores[$0.id]?.score ?? -1, tieBreak: UInt64.random(in: .min ... .max, using: &generator)) }
            .sorted { lhs, rhs in
                lhs.best != rhs.best ? lhs.best < rhs.best : lhs.tieBreak < rhs.tieBreak
            }
        guard let first = ranked.first else { return nil }
        return PickedSentence(sentence: first.sentence, isRetry: false)
    }

    static func pickNext(from sentences: [PracticeSentence], currentID: String?, progress: inout PracticeProgress) -> PickedSentence? {
        var generator = SystemRandomNumberGenerator()
        return pickNext(from: sentences, currentID: currentID, progress: &progress, using: &generator)
    }

    // MARK: 表示

    /// 今のレベルで 80 点以上を取った文の数
    static func passedSentenceCount(in progress: PracticeProgress) -> Int {
        progress.bestScores.values.filter { $0.level == progress.level && $0.score >= passScore }.count
    }

    /// レベルアップまでの残り
    static func requirement(for progress: PracticeProgress) -> LevelUpRequirement {
        let window = progress.recentScores.suffix(judgeWindow)
        let average = window.isEmpty ? 0 : Int((Double(window.reduce(0, +)) / Double(window.count)).rounded())
        return LevelUpRequirement(
            recentAverage: average,
            recentCount: window.count,
            passedSentenceCount: min(passedSentenceCount(in: progress), levelUpPassedSentences),
            isMaxLevel: progress.level >= LevelInfo.maxLevel
        )
    }

    /// 直近の点数（古いものから最大 `limit` 件。試作は 24 件）
    static func recentHistory(of progress: PracticeProgress, limit: Int = 24) -> [Int] {
        Array(progress.history.suffix(limit))
    }
}
