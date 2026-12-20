import Testing
@testable import RipiKin

/// 試作の norm / grade（proto/2026-12-19-ripikin.html）を node で動かして得た値と比べる (#2)
struct ParityCase: CustomTestStringConvertible, Sendable {
    let reference: String
    let said: String
    let score: Int
    let words: [String]
    let hit: [Bool]

    init(_ reference: String, _ said: String, _ score: Int, _ words: [String], _ hit: [Bool]) {
        self.reference = reference
        self.said = said
        self.score = score
        self.words = words
        self.hit = hit
    }

    var testDescription: String { "\(reference) ← \(said)" }
}

@Suite("採点 (#2)")
struct GraderTests {
    static let parityCases: [ParityCase] = [
        ParityCase("I'm going to the station.", "i am going to the station", 100, ["i", "am", "going", "to", "the", "station"], [true, true, true, true, true, true]),
        ParityCase("I am going to the station.", "I'm going to the station", 100, ["i", "am", "going", "to", "the", "station"], [true, true, true, true, true, true]),
        ParityCase("I have 6 apples.", "i have six apples", 100, ["i", "have", "six", "apples"], [true, true, true, true]),
        ParityCase("It's 7:00 now.", "it is seven now", 100, ["it", "is", "seven", "now"], [true, true, true, true]),
        ParityCase("Let's meet at the café tomorrow.", "let us meet at the cafe tomorrow", 82, ["let", "us", "meet", "at", "the", "caf", "tomorrow"], [true, true, true, true, true, false, true]),
        ParityCase("She can't come today.", "she cannot come today", 100, ["she", "can", "not", "come", "today"], [true, true, true, true, true]),
        ParityCase("He won't be late.", "he will not be late", 100, ["he", "will", "not", "be", "late"], [true, true, true, true, true]),
        ParityCase("They're my friend's books.", "they are my friend books", 100, ["they", "are", "my", "friend", "books"], [true, true, true, true, true]),
        ParityCase("Could you open the window, please?", "could you open window please", 83, ["could", "you", "open", "the", "window", "please"], [true, true, true, false, true, true]),
        ParityCase("Could you open the window, please?", "could you open the big window please now", 92, ["could", "you", "open", "the", "window", "please"], [true, true, true, true, true, true]),
        ParityCase("What's your name?", "", 0, ["what", "is", "your", "name"], [false, false, false, false]),
        ParityCase("I'd like 21 cups of tea.", "i would like 21 cups of tea", 100, ["i", "would", "like", "21", "cups", "of", "tea"], [true, true, true, true, true, true, true]),
        ParityCase("Where's the bus stop?", "where is bus the stop", 75, ["where", "is", "the", "bus", "stop"], [true, true, false, true, true]),
        ParityCase("I've finished my homework.", "um i have finished my homework yeah", 90, ["i", "have", "finished", "my", "homework"], [true, true, true, true, true]),
        ParityCase("We’ll see.", "we will see", 100, ["we", "will", "see"], [true, true, true]),
        ParityCase("Hello", "goodbye see you later friend", 0, ["hello"], [false])
    ]

    @Test("試作と同じ入力で、同じ点数・単語・合否になる", arguments: parityCases)
    func matchesPrototype(testCase: ParityCase) {
        let result = Grader.grade(reference: testCase.reference, said: testCase.said)
        #expect(result.score == testCase.score)
        #expect(result.words == testCase.words)
        #expect(result.hit == testCase.hit)
    }

    @Test("「I'm」と「I am」が一致する")
    func contractionMatchesExpandedForm() {
        #expect(Grader.normalize("I'm") == ["i", "am"])
        #expect(Grader.grade(reference: "I'm happy.", said: "I am happy").score == 100)
    }

    @Test("「6」と「six」が一致する。20 を超える数字はそのまま")
    func smallNumbersBecomeWords() {
        #expect(Grader.normalize("6") == ["six"])
        #expect(Grader.normalize("20 21") == ["twenty", "21"])
        #expect(Grader.grade(reference: "I have 6 dogs.", said: "i have six dogs").score == 100)
    }

    @Test("余計な単語は 1 語につき 0.25 語ぶん引く")
    func extraWordsArePenalized() {
        // 4 語すべて一致 + 余計な 2 語 → (4 − 0.5) ÷ 4 = 87.5 → 88
        #expect(Grader.grade(reference: "I like green tea.", said: "um i like green tea yeah").score == 88)
    }

    @Test("点数は 0 未満にならず、正解が空なら 0")
    func scoreIsNeverNegative() {
        #expect(Grader.grade(reference: "Hi.", said: "one two three four five six").score == 0)
        #expect(Grader.grade(reference: "", said: "hello").score == 0)
        #expect(Grader.grade(reference: "", said: "hello").words.isEmpty)
    }
}
