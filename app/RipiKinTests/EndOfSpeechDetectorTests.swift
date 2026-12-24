import Testing
@testable import RipiKin

@Suite("言い終わりの判定 (#3)")
struct EndOfSpeechDetectorTests {
    @Test("途中結果が 1.3 秒変わらなければ言い終わり")
    func finishesAfterSilence() {
        var detector = EndOfSpeechDetector(startedAt: 100)
        detector.textChanged("I like", at: 102)
        #expect(detector.finishReason(at: 103.2) == nil)
        #expect(detector.finishReason(at: 103.4) == .silence)
    }

    @Test("途中結果が増えると待ち直す。同じ文字列や空では待ち直さない")
    func restartsOnlyWhenTextChanges() {
        var detector = EndOfSpeechDetector(startedAt: 0)
        detector.textChanged("I", at: 1)
        detector.textChanged("I like", at: 2)
        #expect(detector.finishReason(at: 3) == nil)
        detector.textChanged("I like", at: 3)
        detector.textChanged("", at: 3)
        #expect(detector.finishReason(at: 3.5) == .silence)
    }

    @Test("話し始めるまでは 8 秒待つ")
    func waitsForFirstWord() {
        let detector = EndOfSpeechDetector(startedAt: 0)
        #expect(detector.finishReason(at: 7.9) == nil)
        #expect(detector.finishReason(at: 8) == .nothingHeard)
    }

    @Test("押している間だけ聞くときは、黙っていても 30 秒までは終わらない")
    func ignoresSilenceWhileHeld() {
        var detector = EndOfSpeechDetector(until: .stopOnly, startedAt: 0)
        #expect(detector.finishReason(at: 15) == nil)
        detector.textChanged("I like", at: 16)
        #expect(detector.finishReason(at: 29.9) == nil)
        #expect(detector.finishReason(at: 30) == .maximum)
    }

    @Test("話し続けていても 30 秒で打ち切る")
    func stopsAtMaximum() {
        var detector = EndOfSpeechDetector(startedAt: 0)
        detector.textChanged("still talking", at: 29.5)
        #expect(detector.finishReason(at: 29.9) == nil)
        #expect(detector.finishReason(at: 30) == .maximum)
    }
}
