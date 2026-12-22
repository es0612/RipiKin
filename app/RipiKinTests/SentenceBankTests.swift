import Foundation
import Testing
@testable import RipiKin

@Suite("例文の検査 (#5)")
struct SentenceBankTests {
    /// docs/concept.md の「レベル」の語数（空白で区切った数）
    private static let wordRanges: [Int: ClosedRange<Int>] = [
        1: 3...4, 2: 5...6, 3: 7...8, 4: 9...11, 5: 12...14, 6: 15...30
    ]

    @Test("各レベルに 20 文以上あり、id と英文が重複しない")
    func countsAndUniqueness() {
        for level in LevelInfo.minLevel...LevelInfo.maxLevel {
            #expect(SentenceBank.all.filter { $0.level == level }.count >= 20, "Lv\(level)")
        }
        #expect(Set(SentenceBank.all.map(\.id)).count == SentenceBank.all.count)
        #expect(Set(SentenceBank.all.map { $0.english.lowercased() }).count == SentenceBank.all.count)
    }

    @Test("語数がレベルの範囲に入り、訳がある", arguments: SentenceBank.all)
    func wordCountAndTranslation(sentence: PracticeSentence) throws {
        let range = try #require(Self.wordRanges[sentence.level])
        #expect(range.contains(sentence.english.split(separator: " ").count), "\(sentence.english)")
        #expect(!sentence.japanese.isEmpty)
        #expect(sentence.id.hasPrefix("L\(sentence.level)-"))
    }

    @Test("区切りをつなぐと、余分な空白や記号の無い全文になる。Lv2 以上は 2 つ以上に区切る", arguments: SentenceBank.all)
    func chunksJoinIntoSentence(sentence: PracticeSentence) {
        #expect(sentence.english == sentence.chunks.joined(separator: " "))
        #expect(!sentence.english.contains("|") && !sentence.english.contains("  "))
        #expect(sentence.chunks.allSatisfy { !Grader.normalize($0).isEmpty })
        #expect(sentence.english.last.map { ".?!".contains($0) } == true)
        if sentence.level >= 2 { #expect(sentence.chunks.count >= 2) }
    }

    @Test("数字とハイフンを使わない（認識の書き方と一致せず減点されうる。#10）", arguments: SentenceBank.all)
    func noDigitsOrHyphens(sentence: PracticeSentence) {
        #expect(!sentence.english.contains { $0.isNumber || $0 == "-" })
    }
}
