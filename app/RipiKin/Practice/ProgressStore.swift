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

    /// 保存した進み具合。無い・読めないときは最初から（Lv1）
    func load() -> PracticeProgress {
        guard let data = defaults.data(forKey: key),
              let progress = try? JSONDecoder().decode(PracticeProgress.self, from: data) else {
            return PracticeProgress()
        }
        return progress
    }

    func save(_ progress: PracticeProgress) {
        guard let data = try? JSONEncoder().encode(progress) else { return }
        defaults.set(data, forKey: key)
    }
}
