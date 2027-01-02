import SwiftUI

/// 余白と角丸。余白は 8 の倍数を基本にする
enum AppMetrics {
    static let gap: CGFloat = 8
    static let side: CGFloat = 20
    static let cardRadius: CGFloat = 28
}

/// 両端の丸いボタン。主役は青、ほかは札の色
struct PillButtonStyle: ButtonStyle {
    var isPrimary = false
    var minHeight: CGFloat = 60
    /// 地の色（指定が無ければ、主役は青・ほかは札の色）
    var fill: Tone?

    func makeBody(configuration: Configuration) -> some View {
        Face(configuration: configuration, style: self)
    }

    private struct Face: View {
        let configuration: Configuration
        let style: PillButtonStyle
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .font(.headline.weight(.heavy))
                .foregroundStyle((style.isPrimary ? AppPalette.onBlue : AppPalette.accentText).color)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, minHeight: style.minHeight)
                .background((style.fill ?? (style.isPrimary ? AppPalette.blue : AppPalette.card)).color, in: Capsule())
                .contentShape(Capsule())
                .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.45)
                .scaleEffect(configuration.isPressed ? 0.98 : 1)
        }
    }
}

/// 札の中の、文字だけのボタン。押せる高さは 44 を下回らない
struct QuietButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Face(configuration: configuration)
    }

    private struct Face: View {
        let configuration: Configuration
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .font(.subheadline.weight(.bold))
                .foregroundStyle(AppPalette.accentText.color)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
                .opacity(isEnabled ? (configuration.isPressed ? 0.6 : 1) : 0.45)
        }
    }
}

/// 上の帯の中の小さいボタン
struct BarButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Face(configuration: configuration)
    }

    private struct Face: View {
        let configuration: Configuration
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .font(.subheadline.weight(.bold))
                .foregroundStyle(AppPalette.onHeader.color)
                .lineLimit(1)
                .padding(.horizontal, 12)
                .frame(minHeight: 34)
                .background(AppPalette.headerButton.color, in: Capsule())
                .frame(minHeight: 44)
                .contentShape(Rectangle())
                .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.45)
        }
    }
}

/// レベルの数だけ板が付いたダンベル。レベルが上がると 1 組増える
struct DumbbellView: View {
    let level: Int
    var tone: Tone = AppPalette.onHeader

    private static let plateWidth: CGFloat = 7
    private static let plateGap: CGFloat = 3
    private static let grip: CGFloat = 26

    /// 内側の板ほど大きい
    private static func plateHeight(_ index: Int) -> CGFloat { 44 - CGFloat(index) * 5 }

    var body: some View {
        HStack(spacing: 0) {
            end
            plates(reversed: true)
            rod.frame(width: Self.grip)
            plates(reversed: false)
            end
        }
        .frame(height: 44)
        .foregroundStyle(tone.color)
        .accessibilityHidden(true)
    }

    private var rod: some View {
        Rectangle().frame(height: 6).opacity(0.75)
    }

    private var end: some View {
        Capsule().frame(width: 8, height: 6).opacity(0.75)
    }

    private func plates(reversed: Bool) -> some View {
        let order = reversed ? Array((0..<level).reversed()) : Array(0..<level)
        return HStack(spacing: Self.plateGap) {
            ForEach(order, id: \.self) { index in
                RoundedRectangle(cornerRadius: 3)
                    .frame(width: Self.plateWidth, height: Self.plateHeight(index))
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .background(rod)
    }
}

/// 点数の輪。出たときに 0 から伸びる
struct ScoreRing: View {
    let score: Int
    @ScaledMetric(relativeTo: .largeTitle) private var size: CGFloat = 104
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasAppeared = false

    private var shown: Double { hasAppeared || reduceMotion ? Double(score) / 100 : 0 }

    var body: some View {
        ZStack {
            Circle().stroke(AppPalette.slot.color, lineWidth: 12)
            Circle()
                .trim(from: 0, to: shown)
                .stroke(
                    (score >= PracticeEngine.passScore ? AppPalette.accentText : AppPalette.missLine).color,
                    style: StrokeStyle(lineWidth: 12, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .opacity(score == 0 ? 0 : 1)
            Text("\(score)")
                .font(.system(.largeTitle, design: .rounded).weight(.black))
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .padding(16)
        }
        .frame(width: min(size, 150), height: min(size, 150))
        .padding(6)
        .onAppear {
            withAnimation(.easeOut(duration: 0.7)) { hasAppeared = true }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(score) 点")
    }
}

/// 録音中、マイクのまわりでゆっくり広がる輪
struct PulseRing: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isWide = false

    var body: some View {
        Circle()
            .fill(AppPalette.recordingHalo.color)
            .scaleEffect(isWide && !reduceMotion ? 1.14 : 1)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) { isWide = true }
            }
    }
}
