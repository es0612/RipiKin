import SwiftUI

/// 練習の 1 周（聞く → 話す → 結果）の画面 (#3)
struct PracticeView: View {
    @State private var model: PracticeViewModel
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @Environment(\.accessibilitySwitchControlEnabled) private var switchControlEnabled
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.colorScheme) private var colorScheme
    /// 指が離れたときだけでなく、着信などで操作が中断されたときも false に戻る
    @GestureState private var isHoldingMic = false
    /// 合格した回数（手ざわりを返すきっかけ）
    @State private var passedCount = 0

    init(model: PracticeViewModel) {
        _model = State(initialValue: model)
    }

    /// 小さい iPhone。マイクを小さくして、文の札が見える高さを残す
    @State private var isShort = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    LevelStatusView(progress: model.progress)
                        // 文字が最大でも、下の練習の札が最初の画面に入るようにする
                        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                        .padding(.horizontal, AppMetrics.side)
                        .padding(.top, 4)
                        .padding(.bottom, 20)
                        // 下に引っぱったときも、上の帯が青いままつながる
                        .background(AppPalette.header.color.padding(.top, -1000))
                    stage
                        .padding(24)
                        .frame(maxWidth: .infinity, alignment: .topLeading)
                        .background(AppPalette.card.color, in: RoundedRectangle(cornerRadius: AppMetrics.cardRadius))
                        .padding(.horizontal, AppMetrics.side)
                    if dynamicTypeSize.isAccessibilitySize {
                        largeWarmUpBar
                            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                            .padding(.horizontal, AppMetrics.side)
                    }
                }
                .padding(.bottom, 12)
            }
            .foregroundStyle(AppPalette.ink.color)
            .background(AppPalette.page.color)
            .onGeometryChange(for: Bool.self) { $0.size.height < 620 } action: { isShort = $0 }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                controls
                    .padding(.horizontal, AppMetrics.side)
                    .padding(.top, 12)
                    .padding(.bottom, 12)
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(AppPalette.ink.color)
                    .background(AppPalette.page.color)
                    .overlay(alignment: .top) { scrollFade }
            }
            .navigationTitle("リピ筋")
            .navigationBarTitleDisplayMode(.inline)
            // 上のバーの中は暗い表示の扱いになるので、帯と同じ色を画面の表示に合わせて渡す
            .toolbarBackground(AppPalette.header.color(in: colorScheme), for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar { warmUpItems }
        }
        .tint(AppPalette.accentText.color)
        .sensoryFeedback(.success, trigger: passedCount)
        .onChange(of: model.phase) { _, phase in
            if case .result(let result) = phase, result.grade.score >= PracticeEngine.passScore { passedCount += 1 }
        }
        .task { await model.warmUpMic() }
        .task(id: model.promptID) { await model.playPrompt() }
        .onChange(of: scenePhase) { _, newPhase in
            // 許可のアラートでは .inactive になるので、.background のときだけ止める
            if newPhase == .background { model.suspend() }
            if newPhase == .active { Task { await model.warmUpMic() } }
        }
    }

    /// 札の続きがあるとき、操作のボタンの手前でなだらかに消す（まっすぐ切れて見えないように）
    private var scrollFade: some View {
        LinearGradient(
            colors: [AppPalette.page.color.opacity(0), AppPalette.page.color],
            startPoint: .top,
            endPoint: .bottom
        )
        .frame(height: 28)
        .offset(y: -28)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// ウォームアップの終わりにつまずいた文が無ければ、聞く文も無い
    private var hasSentenceToPlay: Bool {
        if case .warmUpFinished(let summary) = model.phase { summary.stumbled != nil } else { true }
    }

    // MARK: レッスン前のウォームアップ

    /// ふだんは上の帯に置く。上の帯の文字は大きくならないので、特大の文字では画面の中に出す
    @ToolbarContentBuilder private var warmUpItems: some ToolbarContent {
        if let warmUp = model.warmUp {
            barItem(.topBarLeading) {
                Text(timerInterval: warmUp.startedAt...warmUp.endsAt, countsDown: true)
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(AppPalette.onHeader.color)
                    .frame(minWidth: 56)
                    .accessibilityLabel("レッスン前の残り時間")
            }
            if !dynamicTypeSize.isAccessibilitySize {
                barItem(.topBarTrailing) {
                    Button("終わる") { model.finishWarmUp() }
                        .buttonStyle(BarButtonStyle())
                        .disabled(!model.canPlay)
                }
            }
        } else if !dynamicTypeSize.isAccessibilitySize {
            // 録音中も消さずに薄くする。消すと、録音のたびに題名が左から真ん中へ動く
            barItem(.topBarTrailing) {
                Button {
                    model.startWarmUp()
                } label: {
                    // Label にすると、上のバーでは絵だけになり意味が伝わらない
                    HStack(spacing: 5) {
                        Image(systemName: "timer")
                        Text("レッスン前 5 分")
                    }
                }
                .buttonStyle(BarButtonStyle())
                .disabled(!model.canStartWarmUp)
            }
        }
    }

    /// iOS 26 の上のバーが付ける丸い地を消し、帯の色の上にそのまま置く
    @ToolbarContentBuilder private func barItem(
        _ placement: ToolbarItemPlacement,
        @ViewBuilder content: () -> some View
    ) -> some ToolbarContent {
        if #available(iOS 26.0, *) {
            ToolbarItem(placement: placement, content: content)
                .sharedBackgroundVisibility(.hidden)
        } else {
            ToolbarItem(placement: placement, content: content)
        }
    }

    @ViewBuilder private var largeWarmUpBar: some View {
        if model.warmUp != nil {
            Button("終わる") { model.finishWarmUp() }
                .buttonStyle(PillButtonStyle())
                .disabled(!model.canPlay)
        } else if model.canStartWarmUp {
            Button("レッスン前 5 分") { model.startWarmUp() }
                .buttonStyle(PillButtonStyle())
        }
    }

    // MARK: 文の札

    @ViewBuilder private var stage: some View {
        switch model.phase {
        case .warmUpFinished(let summary):
            WarmUpSummaryView(summary: summary)
        case .result(let result):
            VStack(alignment: .leading, spacing: 16) {
                if let step = model.chunkStep { chunkHeader(step: step) }
                AttemptResultView(
                    result: result,
                    japanese: model.sentence.japanese,
                    hasNextChunk: model.hasNextChunk,
                    suggestsRepeating: model.suggestsRepeatingChunk
                )
                if model.offersChunkPractice {
                    Text("前半から少しずつ伸ばすと入りやすいです")
                        .font(.subheadline)
                        .foregroundStyle(AppPalette.inkSoft.color)
                }
            }
            // 次の文の結果で、点数の輪をもう一度 0 から伸ばす
            .id(model.promptID)
        case .ready, .preparing, .listening, .scoring:
            prompt
        }
    }

    private var prompt: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let step = model.chunkStep {
                chunkHeader(step: step)
            } else {
                Text(model.picked.isRetry ? "さっきの文をもう一度" : "\(model.progress.answeredCount + 1) 文目")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppPalette.accentText.color)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(promptTitle)
                    .font(.title.weight(.black))
                    .accessibilityAddTraits(.isHeader)
                if let promptDetail {
                    Text(promptDetail)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppPalette.inkSoft.color)
                }
            }
            WordSlots(count: model.wordCount)
            meaning
            if let notice = model.notice { noticeView(notice) }
        }
    }

    private var promptTitle: String {
        switch model.phase {
        case .listening: "話してください"
        case .scoring: "採点しています"
        default: "聞いて、まねする"
        }
    }

    private var promptDetail: String? {
        guard model.phase == .listening else { return nil }
        return model.recordingStyle == .hold ? "言い終わったら、指を離してください" : "言い終わると、自動で採点します"
    }

    /// 語数と、意味の助け。ふだんは試験と同じく、聞くだけで始める (#21)
    @ViewBuilder private var meaning: some View {
        let words = Text("\(model.wordCount) 語の文")
            .font(.subheadline.weight(.bold))
            .foregroundStyle(AppPalette.inkSoft.color)
        if model.isMeaningShown {
            VStack(alignment: .leading, spacing: 8) {
                words
                Text(model.sentence.japanese)
                    .font(.body.weight(.medium))
                    .accessibilityLabel("意味：" + model.sentence.japanese)
            }
        } else {
            HStack {
                words
                Spacer()
                Button("意味を見る") { model.showMeaning() }
                    .buttonStyle(QuietButtonStyle())
                    .disabled(model.phase != .ready)
            }
        }
    }

    /// 区切って練習の段（いまどこまで伸ばしたか）
    private func chunkHeader(step: Int) -> some View {
        let count = model.sentence.chunks.count
        return VStack(alignment: .leading, spacing: 8) {
            Text("区切って練習 \(step + 1)/\(count)")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(AppPalette.accentText.color)
            HStack(spacing: 6) {
                ForEach(0..<count, id: \.self) { index in
                    Capsule()
                        .fill((index <= step ? AppPalette.accentText : AppPalette.slot).color)
                        .frame(height: 8)
                }
            }
            .accessibilityHidden(true)
        }
    }

    private func noticeView(_ notice: PracticeViewModel.Notice) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(notice.message)
                .font(.callout.weight(.medium))
            switch notice {
            case .nothingHeard:
                Button("答えを見る") { model.revealAnswer() }
            case .permissionDenied:
                Button("設定を開く") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
            case .heldTooShort:
                Button("長押しせずに話す") { startTapRecording() }
            case .listeningUnavailable, .listeningFailed:
                EmptyView()
            }
        }
        .buttonStyle(QuietButtonStyle())
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppPalette.slot.color, in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: ボタン

    @ViewBuilder private var controls: some View {
        switch model.phase {
        case .ready, .preparing, .listening, .scoring:
            // 押している途中で作り直されると指の動きを見失うので、4 つの状態で同じ部品を使う
            micControls
        case .result:
            VStack(spacing: 10) {
                playPills
                if model.offersChunkPractice {
                    Button {
                        model.startChunkPractice()
                    } label: {
                        Label("区切って練習", systemImage: "square.split.2x1")
                    }
                    .buttonStyle(PillButtonStyle())
                }
                HStack(spacing: 10) {
                    Button("もう一回") { model.tryAgain() }
                        .buttonStyle(PillButtonStyle())
                    Button(model.hasNextChunk ? "次の区切りへ" : "次の文へ") { model.next() }
                        .buttonStyle(PillButtonStyle(isPrimary: true))
                }
            }
            .oneLineLabels()
        case .warmUpFinished:
            VStack(spacing: 10) {
                playPills
                Button("練習に戻る") { model.leaveWarmUpSummary() }
                    .buttonStyle(PillButtonStyle(isPrimary: true))
            }
            .oneLineLabels()
        }
    }

    /// 結果の画面の「聞く」と「ゆっくり」
    private var playPills: some View {
        HStack(spacing: 10) {
            Button {
                Task { await model.play() }
            } label: {
                Label("聞く", systemImage: "speaker.wave.2.fill")
            }
            Button {
                Task { await model.play(slow: true) }
            } label: {
                Label("ゆっくり", systemImage: "tortoise.fill")
            }
        }
        .buttonStyle(PillButtonStyle(minHeight: 48))
        .labelStyle(ControlLabelStyle(hidesIcon: dynamicTypeSize.isAccessibilitySize))
        // 半分の幅に「ゆっくり」が収まり、2 つの高さがそろう大きさまでにする
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .disabled(!model.canPlay || !hasSentenceToPlay)
    }

    /// 聞く・マイク・ゆっくり。特大の文字では、聞くボタンを上の段に分ける
    private var micControls: some View {
        VStack(spacing: 12) {
            if dynamicTypeSize.isAccessibilitySize {
                playPills.oneLineLabels()
                micButton
            } else {
                HStack(alignment: .center, spacing: 0) {
                    RoundPlayButton(title: "聞く", systemImage: "speaker.wave.2.fill", isPlaying: model.isSpeaking) {
                        Task { await model.play() }
                    }
                    .frame(maxWidth: .infinity)
                    .disabled(!model.canPlay)
                    // マイクは止めない（録音中に止めると、押している指の動きが切れる）
                    micButton
                    RoundPlayButton(title: "ゆっくり", systemImage: "tortoise.fill", isPlaying: false) {
                        Task { await model.play(slow: true) }
                    }
                    .frame(maxWidth: .infinity)
                    .disabled(!model.canPlay)
                }
            }
            Text(micTitle)
                .font(.headline.weight(.heavy))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                .accessibilityHidden(true)
        }
    }

    // MARK: マイク

    /// 長押しが難しい操作のしかたでは、1 回押すほうにする
    private var prefersTapRecording: Bool { voiceOverEnabled || switchControlEnabled }

    /// 録音中は、始めたときのやり方のボタンを出し続ける
    private var usesTapControl: Bool {
        model.phase == .ready ? prefersTapRecording : model.recordingStyle == .tap
    }

    private func startTapRecording() {
        Task { await model.startListening() }
    }

    @ViewBuilder private var micButton: some View {
        if usesTapControl { tapMicButton } else { holdMicButton }
    }

    private var micFace: some View {
        MicFace(
            isRecording: model.phase == .listening,
            isWaiting: model.phase == .preparing || model.phase == .scoring,
            systemImage: micImage,
            diameter: isShort || dynamicTypeSize.isAccessibilitySize ? 96 : 132
        )
    }

    private var micImage: String {
        switch model.phase {
        case .listening: usesTapControl ? "stop.fill" : "waveform"
        default: "mic.fill"
        }
    }

    private var tapMicButton: some View {
        Button {
            if model.phase == .listening { model.finishListening() } else { startTapRecording() }
        } label: {
            micFace
        }
        .buttonStyle(.plain)
        .disabled(model.phase == .preparing || model.phase == .scoring)
        .accessibilityLabel(micTitle)
    }

    private var holdMicButton: some View {
        micFace
            .gesture(
                DragGesture(minimumDistance: 0)
                    .updating($isHoldingMic) { _, isHolding, _ in isHolding = true }
            )
            .onChange(of: isHoldingMic) { _, isHolding in
                if isHolding { model.startHolding() } else { model.endHolding() }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(micTitle)
            .accessibilityAddTraits(.isButton)
            // 音声コントロールなど、押し続けられない操作では 1 回で始める
            .accessibilityAction { startTapRecording() }
    }

    private var micTitle: String {
        switch model.phase {
        case .preparing: "準備中"
        case .listening: usesTapControl ? "言い終わった" : "離すと採点"
        case .scoring: "採点中"
        case .ready, .result, .warmUpFinished: usesTapControl ? "マイクでまねする" : "押したまま話す"
        }
    }
}

/// 丸いマイク。録音中は赤くなり、まわりの輪が広がる
private struct MicFace: View {
    let isRecording: Bool
    /// 準備中・採点中
    let isWaiting: Bool
    let systemImage: String
    let diameter: CGFloat

    var body: some View {
        Circle()
            .fill((isRecording ? AppPalette.recording : AppPalette.blue).color)
            .frame(width: diameter, height: diameter)
            .overlay {
                Image(systemName: systemImage)
                    .font(.system(size: diameter * 0.42, weight: .bold))
                    .foregroundStyle(AppPalette.onBlue.color)
            }
            .opacity(isWaiting ? 0.6 : 1)
            .padding(12)
            .background {
                if isRecording {
                    PulseRing()
                } else {
                    Circle().fill(AppPalette.halo.color)
                }
            }
            .contentShape(Circle())
    }
}

/// マイクの左右の、丸い「聞く」「ゆっくり」
private struct RoundPlayButton: View {
    let title: String
    let systemImage: String
    /// 読み上げ中（絵が動く）
    let isPlaying: Bool
    let action: () -> Void
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.system(size: 24, weight: .bold))
                    .symbolEffect(.variableColor.iterative, isActive: isPlaying)
                    .foregroundStyle(AppPalette.accentText.color)
                    .frame(width: 64, height: 64)
                    .background(AppPalette.card.color, in: Circle())
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppPalette.ink.color)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .opacity(isEnabled ? 1 : 0.45)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// 伏せた単語の枠。語数だけを見せる
private struct WordSlots: View {
    let count: Int

    /// 長い文は枠を小さくして、札が伸びすぎないようにする
    private var isLong: Bool { count > 8 }

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: isLong ? 5 : 4), spacing: 8) {
            ForEach(0..<count, id: \.self) { _ in
                RoundedRectangle(cornerRadius: isLong ? 8 : 12)
                    .fill(AppPalette.slot.color)
                    .strokeBorder(AppPalette.slotLine.color, lineWidth: 2)
                    .frame(height: isLong ? 26 : 36)
            }
        }
        .accessibilityHidden(true)
    }
}

private extension View {
    /// ボタンの文字を 1 行に収める
    func oneLineLabels() -> some View {
        lineLimit(1).minimumScaleFactor(0.6)
    }
}

/// 特大の文字では、絵を省いて文字の幅を空ける
private struct ControlLabelStyle: LabelStyle {
    let hidesIcon: Bool

    func makeBody(configuration: Configuration) -> some View {
        if hidesIcon { configuration.title } else { Label(configuration) }
    }
}

/// ウォームアップの終わり。レッスンで使ってみる文を 1 つ出す (#11)
struct WarmUpSummaryView: View {
    let summary: WarmUpSummary

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            ScoreHeader(
                score: summary.average,
                title: "準備完了！",
                detail: "\(summary.answeredCount) 回答えた平均点"
            )
            if let stumbled = summary.stumbled {
                VStack(alignment: .leading, spacing: 8) {
                    Text("今日つまずいた文")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(AppPalette.accentText.color)
                    Text(stumbled.english)
                        .font(.title2.weight(.bold))
                    Text(stumbled.japanese)
                        .font(.body)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppPalette.slot.color, in: RoundedRectangle(cornerRadius: 16))
                Text("レッスンで一度使ってみましょう")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppPalette.inkSoft.color)
            } else {
                Text("つまずいた文はありませんでした")
                    .font(.body.weight(.medium))
            }
        }
    }
}

/// 点数の輪と、大きい一言。特大の文字では縦に並べる
private struct ScoreHeader: View {
    let score: Int
    let title: String
    let detail: String
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(spacing: 18))
        layout {
            ScoreRing(score: score)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.title2.weight(.black))
                    .accessibilityAddTraits(.isHeader)
                if !detail.isEmpty {
                    Text(detail)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppPalette.inkSoft.color)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 点数・一言・単語ごとの合否・日本語訳・聞き取った文
struct AttemptResultView: View {
    let result: PracticeViewModel.AttemptResult
    let japanese: String
    var hasNextChunk = false
    var suggestsRepeating = false

    private var headline: ResultHeadline {
        ResultHeadline(
            outcome: result.outcome,
            score: result.grade.score,
            missedCount: result.grade.hit.filter { !$0 }.count,
            hasNextChunk: hasNextChunk,
            suggestsRepeating: suggestsRepeating
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ScoreHeader(score: result.grade.score, title: headline.title, detail: headline.detail)
            Text(Self.markedWords(result.grade))
                .font(.title2.weight(.bold))
                .lineSpacing(8)
                .accessibilityLabel(Self.spokenSummary(result.grade))
            Text(japanese)
                .font(.body.weight(.medium))
                .accessibilityLabel("意味：" + japanese)
            Rectangle()
                .fill(AppPalette.slot.color)
                .frame(height: 2)
            Text("あなた：" + (result.heard.isEmpty ? "（答えを見ました）" : result.heard))
                .font(.subheadline)
                .foregroundStyle(AppPalette.inkSoft.color)
        }
    }

    /// 言えた単語は緑の文字、落ちた単語は珊瑚色の地と下線（色だけに頼らない）
    static func markedWords(_ grade: GradeResult) -> AttributedString {
        var text = AttributedString()
        for (index, word) in grade.words.enumerated() {
            if index > 0 { text += AttributedString(" ") }
            let isHit = grade.hit[index]
            // 地の色が文字にくっつかないよう、落ちた単語の左右に細い空白を入れる
            var part = AttributedString(isHit ? word : "\u{2009}\(word)\u{2009}")
            if isHit {
                part.foregroundColor = AppPalette.hit.color
            } else {
                part.foregroundColor = AppPalette.ink.color
                part.backgroundColor = AppPalette.missWash.color
                part.underlineStyle = Text.LineStyle(pattern: .solid, color: AppPalette.missLine.color)
            }
            text += part
        }
        return text
    }

    /// VoiceOver 用。文と、落ちた単語
    static func spokenSummary(_ grade: GradeResult) -> String {
        let missed = zip(grade.words, grade.hit).filter { !$0.1 }.map(\.0)
        let sentence = grade.words.joined(separator: " ")
        return missed.isEmpty ? "\(sentence)。全部言えました" : "\(sentence)。落ちた単語：\(missed.joined(separator: "、"))"
    }
}
