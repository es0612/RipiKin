import SwiftUI

/// レベル・レベルアップまでの残り・直近の点数と、1 回答えたあとの知らせを出す (#4)。
/// 練習の画面（#3）の上に置く想定。
struct LevelStatusView: View {
    let progress: PracticeProgress
    /// 直前に答えた結果（まだ無ければ nil）
    var outcome: AttemptOutcome?

    private var info: LevelInfo { LevelInfo.info(for: progress.level) }
    private var requirement: LevelUpRequirement { PracticeEngine.requirement(for: progress) }
    private var scores: [Int] { PracticeEngine.recentHistory(of: progress) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("Lv\(progress.level)")
                    .font(.title.bold())
                Text(info.wordsLabel)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)

            Text(requirement.caption)
                .font(.footnote)

            if !scores.isEmpty {
                Text("直近の点数：" + scores.suffix(5).map { String($0) }.joined(separator: "・"))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            if let outcome, !outcome.message.isEmpty {
                Text(outcome.message)
                    .font(.callout.bold())
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding()
    }
}

#if DEBUG
#Preview {
    var progress = PracticeProgress()
    progress.recentScores = [90, 85, 70]
    progress.history = [60, 90, 85, 70]
    return LevelStatusView(progress: progress, outcome: .levelUp(to: 2))
}
#endif
