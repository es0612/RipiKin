import Foundation

/// 正解文と発話（音声認識の文字列）から、点数と単語ごとの合否を出す (#2)。
/// 試作（proto/2026-12-19-ripikin.html の norm / grade）と同じ結果になるように移している。
/// 方式は docs/concept.md の「採点」。発音の細かさは見ない。
struct GradeResult: Equatable {
    /// 0〜100 の点数
    let score: Int
    /// 正規化した正解文の単語
    let words: [String]
    /// words と同じ長さ。言えた単語が true
    let hit: [Bool]
}

enum Grader {
    private static let numberWords = [
        "zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten",
        "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen", "twenty"
    ]

    /// 置き換えは上から順に行う（順番に意味がある。can't を n't より先に、's の除去を最後に）
    private static let replacements: [(pattern: String, template: String)] = [
        ("[’`]", "'"),
        ("(\\d+):00", "$1"),
        ("\\blet's\\b", "let us"),
        ("\\bcan't\\b", "can not"),
        ("\\bwon't\\b", "will not"),
        ("\\bcannot\\b", "can not"),
        ("n't\\b", " not"),
        ("'m\\b", " am"),
        ("'re\\b", " are"),
        ("'ll\\b", " will"),
        ("'ve\\b", " have"),
        ("'d\\b", " would"),
        ("\\b(it|that|what|he|she|there|where|how)'s\\b", "$1 is"),
        ("'s\\b", ""),
        ("[^a-z0-9' ]+", " ")
    ]

    private static let compiled: [(NSRegularExpression, String)] = replacements.map { item in
        // パターンは固定の文字列なので、作れないのはプログラムの誤り
        // swiftlint:disable:next force_try
        (try! NSRegularExpression(pattern: item.pattern), item.template)
    }

    /// 小文字化・記号の除去・短縮形の展開・0〜20 の数字を英単語に
    static func normalize(_ text: String) -> [String] {
        var text = text.lowercased()
        for (regex, template) in compiled {
            let range = NSRange(text.startIndex..., in: text)
            text = regex.stringByReplacingMatches(in: text, range: range, withTemplate: template)
        }
        return text
            .split(whereSeparator: { $0.isWhitespace })
            .map { word in
                let word = String(word)
                if word.allSatisfy(\.isASCIIDigit), let number = Int(word), number <= 20 {
                    return numberWords[number]
                }
                return word
            }
    }

    /// 単語列の最長共通部分列（LCS）で言えた単語を決め、
    /// 点数 = (一致数 − 余計な単語数 × 0.25) ÷ 正解の単語数 × 100（四捨五入、0 未満は 0）
    static func grade(reference: String, said: String) -> GradeResult {
        let ref = normalize(reference)
        let hyp = normalize(said)
        let n = ref.count
        let m = hyp.count
        var table = Array(repeating: Array(repeating: 0, count: m + 1), count: n + 1)
        for i in stride(from: n - 1, through: 0, by: -1) {
            for j in stride(from: m - 1, through: 0, by: -1) {
                table[i][j] = ref[i] == hyp[j]
                    ? table[i + 1][j + 1] + 1
                    : max(table[i + 1][j], table[i][j + 1])
            }
        }

        var hit = Array(repeating: false, count: n)
        var i = 0
        var j = 0
        while i < n, j < m {
            if ref[i] == hyp[j] {
                hit[i] = true
                i += 1
                j += 1
            } else if table[i + 1][j] >= table[i][j + 1] {
                i += 1
            } else {
                j += 1
            }
        }

        let matched = table[0][0]
        let extra = max(0, m - matched)
        let score: Int
        if n == 0 {
            score = 0
        } else {
            // JavaScript の Math.round と同じく、.5 は大きいほうへ丸める
            let raw = 100 * (Double(matched) - Double(extra) * 0.25) / Double(n)
            score = max(0, Int((raw + 0.5).rounded(.down)))
        }
        return GradeResult(score: score, words: ref, hit: hit)
    }
}

private extension Character {
    var isASCIIDigit: Bool { ("0"..."9").contains(self) }
}
