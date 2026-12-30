import Foundation

/// 出題に使う文
struct PracticeSentence: Equatable, Sendable {
    let id: String
    /// 1〜6（docs/concept.md の「レベル」）
    let level: Int
    /// 前からの区切り。つなぐと全文になる（区切りの無い文は 1 つ）
    let chunks: [String]
    let japanese: String

    var english: String { chunks.joined(separator: " ") }

    init(id: String, level: Int, chunks: [String], japanese: String) {
        self.id = id
        self.level = level
        self.chunks = chunks
        self.japanese = japanese
    }

    init(id: String, level: Int, english: String, japanese: String) {
        self.init(id: id, level: level, chunks: [english], japanese: japanese)
    }
}

/// レベルごとの語数と読み上げの速さ（docs/concept.md の表）
struct LevelInfo: Equatable, Sendable {
    let level: Int
    /// 表示用の語数（例「3〜4 語」）
    let wordsLabel: String
    /// 読み上げの速さ（1 = ふつう）
    let speechRate: Double

    static let minLevel = 1
    static let maxLevel = 6

    static let all: [LevelInfo] = [
        LevelInfo(level: 1, wordsLabel: "3〜4 語", speechRate: 0.8),
        LevelInfo(level: 2, wordsLabel: "5〜6 語", speechRate: 0.85),
        LevelInfo(level: 3, wordsLabel: "7〜8 語", speechRate: 0.9),
        LevelInfo(level: 4, wordsLabel: "9〜11 語", speechRate: 0.95),
        LevelInfo(level: 5, wordsLabel: "12〜14 語", speechRate: 1.0),
        LevelInfo(level: 6, wordsLabel: "15 語以上", speechRate: 1.05)
    ]

    /// 範囲の外のレベルは近いほうの端にそろえる
    static func info(for level: Int) -> LevelInfo {
        let clamped = min(max(level, minLevel), maxLevel)
        return all[clamped - minLevel]
    }
}

/// 進み具合。UserDefaults に JSON で保存する（v1）。試作（proto/2026-12-19-ripikin.html）の `st` と同じ中身。
struct PracticeProgress: Codable, Equatable, Sendable {
    /// 再出題を待っている文
    struct RetryItem: Codable, Equatable, Sendable {
        let sentenceID: String
        /// `answeredCount` がこの値以上になったら出す
        let due: Int
    }

    /// 文ごとの最高点
    struct Best: Codable, Equatable, Sendable {
        let level: Int
        let score: Int
    }

    var level: Int = LevelInfo.minLevel
    /// 今のレベルの直近の点数（レベルが変わると空に戻す。古いものから最大 10 件）
    var recentScores: [Int] = []
    /// 今までのすべての点数（表示用。古いものから最大 `historyLimit` 件）
    var history: [Int] = []
    var retryQueue: [RetryItem] = []
    var bestScores: [String: Best] = [:]
    /// 答えた文の数（区切って練習の回は数えない）
    var answeredCount: Int = 0
}

extension PracticeProgress {
    /// 前の版で保存したデータに無い項目は、初期値で埋める（#20）。
    /// 自動の読み込みは、初期値があっても項目が 1 つ無いだけで全体が失敗し、レベルと記録が Lv1 に戻る。
    /// 項目を足したら、ここにも 1 行足す。`RetryItem` と `Best` に足すときは、省略可能（`?`）にするか同じ形の読み込みを書く。
    init(from decoder: Decoder) throws {
        let saved = try decoder.container(keyedBy: CodingKeys.self)
        self.init()
        level = try saved.decodeIfPresent(Int.self, forKey: .level) ?? level
        recentScores = try saved.decodeIfPresent([Int].self, forKey: .recentScores) ?? recentScores
        history = try saved.decodeIfPresent([Int].self, forKey: .history) ?? history
        retryQueue = try saved.decodeIfPresent([RetryItem].self, forKey: .retryQueue) ?? retryQueue
        bestScores = try saved.decodeIfPresent([String: Best].self, forKey: .bestScores) ?? bestScores
        answeredCount = try saved.decodeIfPresent(Int.self, forKey: .answeredCount) ?? answeredCount
    }
}

/// 1 回答えたあとに、画面で知らせること
enum AttemptOutcome: Equatable, Sendable {
    case levelUp(to: Int)
    case levelDown(to: Int)
    /// 80 点以上（再出題の列には無い）
    case passed
    /// 80 点未満を取った直後の「もう一回」で 80 点以上（再出題の列に残し、2 問あとにもう一度出す）
    case passedButWillRetry
    /// 80 点未満（2 問あとにもう一度出る）
    case willRetry
    /// 区切って練習の回（レベル判定と再出題の数に入れない）
    case notCounted

    /// 画面に出す一言（試作の文言）
    var message: String {
        switch self {
        case .levelUp(let level):
            return "レベルアップ！ Lv\(level)（\(LevelInfo.info(for: level).wordsLabel)）へ。次の文から少し長く・速くなります"
        case .levelDown(let level):
            return "Lv\(level) に戻して、短い文で慣らします"
        case .passed:
            return "合格ライン！"
        case .passedButWillRetry:
            return "言えました。2 問あとにもう一度たしかめます"
        case .willRetry:
            return "2 問あとにもう一度出ます"
        case .notCounted:
            return ""
        }
    }
}

/// 選んだ次の文
struct PickedSentence: Equatable, Sendable {
    let sentence: PracticeSentence
    /// 再出題の文か（画面で「さっきの文をもう一度」と出す）
    let isRetry: Bool
}

/// レベルアップまでの残り（表示用）
struct LevelUpRequirement: Equatable, Sendable {
    /// 直近 5 回の平均（四捨五入。まだ答えていなければ 0）
    let recentAverage: Int
    /// 平均に数えた回数（0〜5）
    let recentCount: Int
    /// このレベルで 80 点以上を取った文の数（4 で頭打ち）
    let passedSentenceCount: Int
    let isMaxLevel: Bool

    static let averageTarget = 80
    static let passedSentenceTarget = 4

    /// 画面に出す一文（試作の文言）
    var caption: String {
        if isMaxLevel {
            return "最高レベル。直近 5 回の平均 \(recentAverage) 点"
        }
        return "レベルアップまで：直近 5 回の平均 \(recentAverage)/\(Self.averageTarget) 点・"
            + "80 点超えの文 \(passedSentenceCount)/\(Self.passedSentenceTarget)"
    }
}
