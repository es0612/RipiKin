import Foundation

/// 英会話レッスンの直前に 5 分だけ回すウォームアップ (#11)。
/// 点数はふつうの練習と同じように記録し、ここでは時間の区切りと「今日つまずいた文」だけを持つ。
struct WarmUpSession: Equatable, Sendable {
    static let duration: TimeInterval = 5 * 60
    /// この点数未満をつまずいた文とみなす（再出題と同じ線）
    static let stumbleScore = PracticeEngine.passScore

    let startedAt: Date
    private(set) var scores: [Int] = []
    private var stumbled: PracticeSentence?
    private var lowestScore = Self.stumbleScore

    init(startedAt: Date) {
        self.startedAt = startedAt
    }

    var endsAt: Date { startedAt.addingTimeInterval(Self.duration) }

    func isOver(at date: Date) -> Bool { date >= endsAt }

    mutating func record(score: Int, for sentence: PracticeSentence) {
        scores.append(score)
        // 同じ点数なら、先につまずいた文を残す
        if score < lowestScore {
            lowestScore = score
            stumbled = sentence
        }
    }

    /// 1 問も答えていなければ nil
    var summary: WarmUpSummary? {
        guard !scores.isEmpty else { return nil }
        let average = Double(scores.reduce(0, +)) / Double(scores.count)
        return WarmUpSummary(answeredCount: scores.count, average: Int(average.rounded()), stumbled: stumbled)
    }

    /// ウォームアップで出す文: 各レベルの短いほうの半分（元の並び順のまま）
    static func shortSentences(from sentences: [PracticeSentence]) -> [PracticeSentence] {
        var ids = Set<String>()
        for group in Dictionary(grouping: sentences, by: \.level).values {
            let byLength = group.enumerated().sorted { lhs, rhs in
                let (left, right) = (wordCount(lhs.element), wordCount(rhs.element))
                return left != right ? left < right : lhs.offset < rhs.offset
            }
            ids.formUnion(byLength.prefix((group.count + 1) / 2).map(\.element.id))
        }
        return sentences.filter { ids.contains($0.id) }
    }

    private static func wordCount(_ sentence: PracticeSentence) -> Int {
        sentence.english.split(separator: " ").count
    }
}

/// ウォームアップの終わりに出すこと
struct WarmUpSummary: Equatable, Sendable {
    let answeredCount: Int
    let average: Int
    /// いちばん点数の低かった文。すべて 80 点以上なら nil
    let stumbled: PracticeSentence?
}
