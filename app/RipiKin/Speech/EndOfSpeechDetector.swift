import Foundation

/// 言い終わったかどうかを、認識の途中結果の変化から判定する。
/// 時刻を引数で受け取るので、テストでは実際に待たずに確かめられる。
struct EndOfSpeechDetector: Sendable {
    enum FinishReason: Equatable, Sendable {
        /// 何か聞こえたあと、途中結果が変わらなくなった
        case silence
        /// 話し始めないまま時間がたった
        case nothingHeard
        /// 開始から最長の秒数がたった
        case maximum
    }

    private let end: ListeningEnd
    private let silence: TimeInterval
    private let initialWait: TimeInterval
    private let maximum: TimeInterval
    private let startedAt: TimeInterval
    private var lastText = ""
    private var lastChangeAt: TimeInterval?

    /// - Parameters:
    ///   - end: `.stopOnly` なら、黙っていても終わらせず、最長の秒数だけを見る
    ///   - silence: 何か聞こえたあと、途中結果がこの秒数変わらなければ言い終わり。
    ///     端末内の認識は 1.5〜2 秒の間があくと前半の文字を捨てることがある（iOS 17・18 の報告:
    ///     https://developer.apple.com/forums/thread/731761 ）ので、それより短くしておく
    ///   - initialWait: 話し始めるのを待つ秒数（思い出す時間を含む）
    ///   - maximum: 話し続けていても打ち切る秒数
    init(
        until end: ListeningEnd = .silence,
        silence: TimeInterval = 1.3,
        initialWait: TimeInterval = 8,
        maximum: TimeInterval = 30,
        startedAt: TimeInterval
    ) {
        self.end = end
        self.silence = silence
        self.initialWait = initialWait
        self.maximum = maximum
        self.startedAt = startedAt
    }

    /// 途中結果が届いたときに呼ぶ。同じ文字列なら変化なしとして扱う
    mutating func textChanged(_ text: String, at time: TimeInterval) {
        guard !text.isEmpty, text != lastText else { return }
        lastText = text
        lastChangeAt = time
    }

    /// 言い終わりなら、その理由。まだなら nil
    func finishReason(at time: TimeInterval) -> FinishReason? {
        if time - startedAt >= maximum { return .maximum }
        guard end == .silence else { return nil }
        guard let lastChangeAt else {
            return time - startedAt >= initialWait ? .nothingHeard : nil
        }
        return time - lastChangeAt >= silence ? .silence : nil
    }
}
