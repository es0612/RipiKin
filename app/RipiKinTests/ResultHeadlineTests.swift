import Testing
@testable import RipiKin

/// 点数のとなりの大きい一言
struct ResultHeadlineTests {
    private func make(
        _ outcome: AttemptOutcome,
        score: Int,
        missed: Int = 0,
        hasNextChunk: Bool = false,
        suggestsRepeating: Bool = false
    ) -> ResultHeadline {
        ResultHeadline(
            outcome: outcome,
            score: score,
            missedCount: missed,
            hasNextChunk: hasNextChunk,
            suggestsRepeating: suggestsRepeating
        )
    }

    @Test("レベルが変わったことを、点数より先に伝える")
    func levelChange() {
        let up = make(.levelUp(to: 2), score: 100)
        #expect(up.title == "レベルアップ！")
        #expect(up.detail == "Lv2（5〜6 語）へ。次の文から少し長く・速くなります")
        #expect(make(.levelDown(to: 1), score: 20, missed: 4).title == "Lv1 に戻します")
    }

    @Test("合格は、全部言えたときと 1 語でも落ちたときで言い分ける")
    func passed() {
        #expect(make(.passed, score: 100).title == "全部言えた！")
        let missed = make(.passed, score: 88, missed: 1)
        #expect(missed.title == "合格ライン！")
        #expect(missed.detail == "落ちたのは 1 語だけ")
    }

    @Test("もう一度出る文は、いつ出るかを添える")
    func retry() {
        #expect(make(.passedButWillRetry, score: 90, missed: 1).detail == "2 問あとにもう一度たしかめます")
        #expect(make(.willRetry, score: 60, missed: 3).title == "あと少し！")
        #expect(make(.willRetry, score: 59, missed: 3).title == "もう少し練習")
        #expect(make(.willRetry, score: 59, missed: 3).detail == "2 問あとにもう一度出ます")
    }

    @Test("区切って練習は、すすめる・次へ伸ばす・最後の 3 通り")
    func chunks() {
        let again = make(.notCounted, score: 67, missed: 1, hasNextChunk: true, suggestsRepeating: true)
        #expect(again.detail == "もう一回で、この長さを固めよう")
        #expect(make(.notCounted, score: 75, missed: 1, hasNextChunk: true).title == "その調子！")
        #expect(make(.notCounted, score: 80, missed: 1).title == "最後まで言えた！")
        #expect(make(.notCounted, score: 79, missed: 2).title == "最後まで来ました")
    }
}
