import SwiftUI

/// レベル・直近 5 回の点数・レベルアップまでの残り (#4)。練習の画面の上の青い帯
struct LevelStatusView: View {
    let progress: PracticeProgress
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var info: LevelInfo { LevelInfo.info(for: progress.level) }
    private var requirement: LevelUpRequirement { PracticeEngine.requirement(for: progress) }
    /// 平均に数えた点数（今のレベルの直近 5 回。古い順）
    private var scores: [Int] { Array(progress.recentScores.suffix(PracticeEngine.judgeWindow)) }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            levelRow
            if typeSize.isAccessibilitySize {
                requirementText
            } else {
                HStack(alignment: .bottom, spacing: 20) {
                    ScoreBars(scores: scores)
                    requirementText
                }
            }
        }
        .foregroundStyle(AppPalette.onHeader.color)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenSummary)
    }

    private var levelRow: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Lv \(progress.level)")
                    .font(.largeTitle.weight(.black))
                Text(info.wordsLabel)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppPalette.onHeaderSoft.color)
            }
            .fixedSize()
            if !typeSize.isAccessibilitySize {
                DumbbellView(level: progress.level)
                    .animation(reduceMotion ? nil : .spring(duration: 0.5, bounce: 0.4), value: progress.level)
            }
        }
    }

    private var requirementText: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(PracticeEngine.judgeWindow) 回の平均")
                Text(requirement.recentCount == 0 ? "–" : "\(requirement.recentAverage)")
                    .font(.title3.weight(.black))
                if !requirement.isMaxLevel {
                    Text("/ \(LevelUpRequirement.averageTarget)")
                }
            }
            if requirement.isMaxLevel {
                Text("最高レベル")
            } else {
                HStack(spacing: 6) {
                    Text("\(PracticeEngine.passScore) 点超え")
                    ForEach(0..<LevelUpRequirement.passedSentenceTarget, id: \.self) { index in
                        dot(isOn: index < requirement.passedSentenceCount)
                    }
                }
            }
        }
        .font(.subheadline.weight(.bold))
        .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder private func dot(isOn: Bool) -> some View {
        if isOn {
            Circle().fill(AppPalette.gold.color).frame(width: 14, height: 14)
        } else {
            Circle().strokeBorder(AppPalette.onHeaderSoft.color, lineWidth: 2).frame(width: 14, height: 14)
        }
    }

    private var spokenSummary: String {
        var parts = ["レベル \(progress.level)、\(info.wordsLabel)", requirement.caption]
        if !scores.isEmpty {
            parts.append("直近の点数：" + scores.map { String($0) }.joined(separator: "・"))
        }
        return parts.joined(separator: "。")
    }
}

/// 直近 5 回の点数の棒。点線が合格ライン（80 点）
private struct ScoreBars: View {
    let scores: [Int]

    private static let fullHeight: CGFloat = 56
    private static let barWidth: CGFloat = 18
    private static func height(_ score: Int) -> CGFloat { max(6, fullHeight * CGFloat(score) / 100) }

    var body: some View {
        HStack(alignment: .bottom, spacing: 7) {
            ForEach(0..<PracticeEngine.judgeWindow, id: \.self) { index in
                if index < scores.count {
                    RoundedRectangle(cornerRadius: 5)
                        .fill((scores[index] >= PracticeEngine.passScore ? AppPalette.gold : AppPalette.barLow).color)
                        .frame(width: Self.barWidth, height: Self.height(scores[index]))
                } else {
                    // まだ答えていない回
                    Capsule()
                        .fill(AppPalette.barLow.color.opacity(0.5))
                        .frame(width: Self.barWidth, height: 6)
                }
            }
        }
        .frame(height: Self.fullHeight, alignment: .bottom)
        .overlay(alignment: .bottom) {
            PassLine()
                .stroke(AppPalette.onHeaderSoft.color, style: StrokeStyle(lineWidth: 2, dash: [3, 4]))
                .frame(height: 2)
                .padding(.horizontal, -3)
                .offset(y: -Self.height(PracticeEngine.passScore) + 1)
        }
    }
}

private struct PassLine: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        }
    }
}

#if DEBUG
#Preview {
    var progress = PracticeProgress()
    progress.level = 3
    progress.recentScores = [90, 85, 70]
    return LevelStatusView(progress: progress)
        .padding()
        .background(AppPalette.header.color)
}
#endif
