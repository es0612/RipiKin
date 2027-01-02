#if DEBUG
import Foundation

/// ストア用のスクショの場面 (#17)。シミュレータでは声の採点ができないので、台本どおりに答える聞き手で本物の画面を出す。
/// 起動引数 `--screenshot=<場面>` で選ぶ。Release には入らない。
enum ScreenshotScene: String, CaseIterable {
    /// 聞く前（文字は伏せたまま）
    case ready
    /// マイクで話している途中
    case listening
    /// 採点の結果（言えた単語と落ちた単語）
    case result
    /// 区切って練習の途中
    case chunk
    /// レッスン前 5 分の終わり
    case warmup

    private static let argument = "--screenshot="

    init?(arguments: [String]) {
        guard let value = arguments.first(where: { $0.hasPrefix(Self.argument) })?.dropFirst(Self.argument.count) else {
            return nil
        }
        self.init(rawValue: String(value))
    }

    /// 場面に使う文
    private var sentenceIDs: Set<String> {
        switch self {
        case .ready, .listening, .result: ["L3-02"]
        case .chunk: ["L4-04"]
        case .warmup: Set(SentenceBank.all.filter { $0.level == 3 }.map(\.id))
        }
    }

    /// 進み具合は専用の保存先に置き、ふだんの記録には触らない
    @MainActor
    func makeModel(suiteName: String = "RipiKin.screenshot") -> (model: PracticeViewModel, listener: ScriptedListener) {
        let defaults = UserDefaults(suiteName: suiteName) ?? .standard
        defaults.removePersistentDomain(forName: suiteName)
        let store = ProgressStore(defaults: defaults, key: "screenshot")
        store.save(PracticeProgress(
            level: self == .chunk ? 4 : 3,
            recentScores: [71, 86, 75],
            history: [55, 62, 70, 64, 78, 83, 71, 86, 75],
            answeredCount: 9
        ))
        let listener = ScriptedListener()
        let model = PracticeViewModel(
            sentences: SentenceBank.all.filter { sentenceIDs.contains($0.id) },
            store: store,
            speaker: SilentSpeaker(),
            listener: listener
        )
        return (model, listener)
    }

    /// 本物の操作と同じ順に進めて、場面を出す
    @MainActor
    func play(_ model: PracticeViewModel, listener: ScriptedListener) async {
        switch self {
        case .ready:
            break
        case .listening:
            listener.reply = model.target
            listener.keepsListening = true
            await model.startListening()
        case .result:
            listener.reply = "Can you send me the file Friday"
            await model.startListening()
        case .chunk:
            listener.reply = "The new project"
            await model.startListening()
            model.startChunkPractice()
            listener.reply = model.target
            await model.startListening()
        case .warmup:
            model.startWarmUp()
            for index in 0..<8 {
                // 3 問目だけ、後半を忘れたことにする
                let words = model.target.split(separator: " ")
                listener.reply = words.prefix(index == 2 ? words.count / 2 : words.count).joined(separator: " ")
                await model.startListening()
                if index < 7 { model.next() }
            }
            model.finishWarmUp()
        }
    }
}

/// 決めた英文をすぐ返す聞き手
@MainActor
final class ScriptedListener: SpeechListening {
    var reply = ""
    /// 話している途中の画面で止めておく
    var keepsListening = false

    nonisolated func warmUp() async {}
    nonisolated func prepare() async -> ListeningAvailability { .ready }
    nonisolated func listen(
        until end: ListeningEnd,
        onStart: @escaping @MainActor @Sendable () -> Bool
    ) async throws -> String {
        guard await onStart() else { return "" }
        while await keepsListening { try await Task.sleep(for: .milliseconds(200)) }
        return await reply
    }
    nonisolated func stop(trailing: TimeInterval) {}
}

/// 音を出さない読み手
@MainActor
private final class SilentSpeaker: SpeechSpeaking {
    func speak(_ text: String, rate: Double) async {}
    func stop() {}
}
#endif
