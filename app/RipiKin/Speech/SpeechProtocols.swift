/// 聞き取りが使えるかどうか
enum ListeningAvailability: Equatable, Sendable {
    case ready
    /// マイクか音声認識の許可が無い
    case denied
    /// 英語の音声認識が今は使えない
    case unavailable
}

/// まねした声を聞いて文字にする。ViewModel はこのプロトコル越しに使い、テストでは偽物に差し替える。
protocol SpeechListening: Sendable {
    /// 許可を求め、聞き取りが使えるかを返す
    func prepare() async -> ListeningAvailability
    /// 聞き始め、言い終わりか `stop()` で認識した英文を返す。何も聞こえなければ空文字
    func listen() async throws -> String
    /// 聞き取りをその場で終える。`listen()` はそれまでに聞こえた分を返す
    func stop()
}

/// 英文の読み上げ
@MainActor
protocol SpeechSpeaking: AnyObject {
    /// 言い終わるか `stop()` されるまで待つ。`rate` は 1 = ふつうの倍率
    func speak(_ text: String, rate: Double) async
    func stop()
}
