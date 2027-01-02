import Foundation

/// 点数のとなりに出す、大きい一言と補足
struct ResultHeadline: Equatable, Sendable {
    let title: String
    /// 補足（無ければ空）
    let detail: String

    /// - Parameters:
    ///   - missedCount: 落ちた単語の数
    ///   - hasNextChunk: 区切って練習で、まだ先の区切りがあるか
    ///   - suggestsRepeating: 区切って練習で、同じ長さをもう一回すすめるか
    init(outcome: AttemptOutcome, score: Int, missedCount: Int, hasNextChunk: Bool, suggestsRepeating: Bool) {
        switch outcome {
        case .levelUp(let level):
            title = "レベルアップ！"
            detail = "Lv\(level)（\(LevelInfo.info(for: level).wordsLabel)）へ。次の文から少し長く・速くなります"
        case .levelDown(let level):
            title = "Lv\(level) に戻します"
            detail = "短い文で慣らします"
        case .passed:
            title = missedCount == 0 ? "全部言えた！" : "合格ライン！"
            detail = missedCount == 0 ? "" : "落ちたのは \(missedCount) 語だけ"
        case .passedButWillRetry:
            title = "言えました！"
            detail = "2 問あとにもう一度たしかめます"
        case .willRetry:
            title = score >= PracticeViewModel.chunkOfferScore ? "あと少し！" : "もう少し練習"
            detail = "2 問あとにもう一度出ます"
        case .notCounted:
            if suggestsRepeating {
                title = "あと少し！"
                detail = "もう一回で、この長さを固めよう"
            } else if hasNextChunk {
                title = "その調子！"
                detail = "次の区切りまで伸ばします"
            } else {
                title = score >= PracticeEngine.passScore ? "最後まで言えた！" : "最後まで来ました"
                detail = ""
            }
        }
    }
}
