import Testing
@testable import RipiKin

@Suite("途中結果のつなぎ方")
struct TranscriptAssemblerTests {
    private func assembled(_ updates: [(String, Double)]) -> String {
        var transcript = TranscriptAssembler()
        for (text, time) in updates { transcript.update(text, at: time) }
        return transcript.text
    }

    @Test("ふつうの途中結果は、いちばん新しいものに置き換える")
    func replacesPartials() {
        #expect(assembled([("I", 1), ("I like", 1.5), ("I like copy", 2), ("I like coffee", 4), ("", 5)]) == "I like coffee")
    }

    @Test("間があいて前半が捨てられたら、前半を残してつなぐ")
    func keepsDroppedHalf() {
        #expect(assembled([("I usually take", 1), ("the", 3), ("the train to work", 4)]) == "I usually take the train to work")
    }

    @Test("あとから全文が届き直しても、二重につながない")
    func fullTextAfterRestart() {
        #expect(assembled([
            ("I usually take", 1), ("the train", 3), ("i usually take the train to work", 5)
        ]) == "i usually take the train to work")
    }

    @Test("間をあけずに短くなったものと、同じ書き出しに縮んだものは、認識の直しとみなす")
    func correctionsAreNotRestarts() {
        #expect(assembled([("I usually take", 1), ("Eye", 1.3)]) == "Eye")
        #expect(assembled([("I like it too", 1), ("I like", 3)]) == "I like")
    }
}
