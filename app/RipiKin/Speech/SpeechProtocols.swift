import Foundation

/// 聞き取りが使えるかどうか
enum ListeningAvailability: Equatable, Sendable {
    case ready
    /// マイクか音声認識の許可が無い
    case denied
    /// 英語の音声認識が今は使えない
    case unavailable
}

/// 聞き取りをいつ終えるか
enum ListeningEnd: Equatable, Sendable {
    /// 言い終わりを自動で判定する
    case silence
    /// `stop()` されるまで続ける（ボタンを押している間だけ聞く）
    case stopOnly
}

/// まねした声を聞いて文字にする。ViewModel はこのプロトコル越しに使い、テストでは偽物に差し替える。
protocol SpeechListening: Sendable {
    /// 押したときにすぐ聞き始められるよう、先に温めておく。許可がまだなら何もしない（許可は求めない）
    func warmUp() async
    /// 許可を求め、聞き取りが使えるかを返す
    func prepare() async -> ListeningAvailability
    /// 聞き始め、言い終わりか `stop()` で認識した英文を返す。何も聞こえなければ空文字。
    /// `onStart` はマイクが動き始めたら 1 回呼ぶ。false が返ったら、もう要らないのですぐやめる
    func listen(until end: ListeningEnd, onStart: @escaping @MainActor @Sendable () -> Bool) async throws -> String
    /// 聞き取りを `trailing` 秒後に終える。`listen()` はそれまでに聞こえた分を返す
    func stop(trailing: TimeInterval)
}

/// 英文の読み上げ
@MainActor
protocol SpeechSpeaking: AnyObject {
    /// 言い終わるか `stop()` されるまで待つ。`rate` は 1 = ふつうの倍率
    func speak(_ text: String, rate: Double) async
    func stop()
}
