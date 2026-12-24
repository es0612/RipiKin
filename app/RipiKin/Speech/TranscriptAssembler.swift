import Foundation

/// 認識の途中結果をつなぐ。端末内の認識は、途中で 1.5〜2 秒の間があくと前半を捨てて、
/// 後半だけの短い文字列から始め直すことがある（https://developer.apple.com/forums/thread/731761 ）。
/// 押している間だけ聞くときは、言いよどんでも録り続けるので、捨てられた前半をここで残しておく
struct TranscriptAssembler: Sendable {
    /// これより短い間での書き換えは、ふつうの認識の直しとみなす
    private static let restartGap: TimeInterval = 1

    /// 認識器が捨てた前半
    private var kept: [Substring] = []
    private var current: [Substring] = []
    private var lastChangeAt: TimeInterval?

    var text: String { (kept + current).joined(separator: " ") }

    mutating func update(_ text: String, at time: TimeInterval) {
        let words = text.split(whereSeparator: \.isWhitespace)
        // 終わり際に空の結果が届くことがある。聞こえていた途中結果を消さない
        guard !words.isEmpty, words != current else { return }
        if words.count >= kept.count + current.count {
            // 前半も含む全文が届き直したら、二重につながない
            if Self.starts(words, with: kept) { kept = [] }
        } else if isRestart(words, at: time) {
            kept += current
        }
        current = words
        lastChangeAt = time
    }

    private func isRestart(_ words: [Substring], at time: TimeInterval) -> Bool {
        guard let lastChangeAt, time - lastChangeAt >= Self.restartGap else { return false }
        // 書き出しが同じなら、縮んでいても同じ文の直しとみなす
        return words.count < current.count && !Self.starts(current, with: Array(words.prefix(1)))
    }

    private static func starts(_ words: [Substring], with prefix: [Substring]) -> Bool {
        words.map { $0.lowercased() }.starts(with: prefix.map { $0.lowercased() })
    }
}
