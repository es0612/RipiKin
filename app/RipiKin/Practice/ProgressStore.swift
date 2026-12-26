import Foundation

/// 進み具合を UserDefaults に保存する（v1）。テストでは `UserDefaults(suiteName:)` を渡す。
struct ProgressStore {
    static let defaultKey = "practiceProgress.v1"

    private let defaults: UserDefaults
    private let key: String

    init(defaults: UserDefaults = .standard, key: String = ProgressStore.defaultKey) {
        self.defaults = defaults
        self.key = key
    }

    /// 読めなかったデータの控えを置くキー。最初の 1 文を答えると元のキーは上書きされるので、後の版で戻せるように残す
    var unreadableKey: String { key + ".unreadable" }

    /// 保存した進み具合。無い・読めないときは最初から（Lv1）
    func load() -> PracticeProgress {
        guard let data = defaults.data(forKey: key) else { return PracticeProgress() }
        do {
            return try JSONDecoder().decode(PracticeProgress.self, from: data)
        } catch {
            defaults.set(data, forKey: unreadableKey)
            AppLog.practice.error("進み具合を読めない（控えを残した）: \(String(describing: error), privacy: .public)")
            return PracticeProgress()
        }
    }

    func save(_ progress: PracticeProgress) {
        guard let data = try? JSONEncoder().encode(progress) else { return }
        defaults.set(data, forKey: key)
    }
}
