import SwiftUI

/// 練習の 1 周（聞く → 話す → 結果）の画面 (#3)
struct PracticeView: View {
    @State private var model: PracticeViewModel
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    @Environment(\.accessibilitySwitchControlEnabled) private var switchControlEnabled
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// 指が離れたときだけでなく、着信などで操作が中断されたときも false に戻る
    @GestureState private var isHoldingMic = false

    init(model: PracticeViewModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                LevelStatusView(progress: model.progress, outcome: outcome)
                    .frame(maxWidth: .infinity, alignment: .leading)
                warmUpBar
                    .padding(.horizontal)
                stage
                    .padding(20)
                    .frame(maxWidth: .infinity, minHeight: 220, alignment: .topLeading)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
                    .padding(.horizontal)
            }
            .padding(.bottom)
        }
        .background(Color(.systemGroupedBackground))
        // スクロールした文字が時計の行に重ならないようにする
        .safeAreaInset(edge: .top, spacing: 0) {
            Color.clear.frame(height: 0).background(.bar)
        }
        .safeAreaInset(edge: .bottom) {
            controls
                .controlSize(.large)
                .buttonBorderShape(.roundedRectangle(radius: 14))
                .padding()
                .background(.bar)
        }
        .task { await model.warmUpMic() }
        .task(id: model.promptID) { await model.playPrompt() }
        .onChange(of: scenePhase) { _, newPhase in
            // 許可のアラートでは .inactive になるので、.background のときだけ止める
            if newPhase == .background { model.suspend() }
            if newPhase == .active { Task { await model.warmUpMic() } }
        }
    }

    /// ウォームアップの終わりにつまずいた文が無ければ、聞く文も無い
    private var hasSentenceToPlay: Bool {
        if case .warmUpFinished(let summary) = model.phase { summary.stumbled != nil } else { true }
    }

    private var outcome: AttemptOutcome? {
        if case .result(let result) = model.phase { result.outcome } else { nil }
    }

    // MARK: レッスン前のウォームアップ

    @ViewBuilder private var warmUpBar: some View {
        if let warmUp = model.warmUp {
            HStack {
                Label("レッスン前", systemImage: "timer")
                Text(timerInterval: warmUp.startedAt...warmUp.endsAt, countsDown: true)
                    .monospacedDigit()
                Spacer()
                Button("終わる") { model.finishWarmUp() }
                    .buttonStyle(.bordered)
                    .disabled(!model.canPlay)
            }
            .font(.subheadline.bold())
        } else if model.canStartWarmUp {
            Button {
                model.startWarmUp()
            } label: {
                Label("レッスン前 5 分", systemImage: "timer").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
    }

    // MARK: 文の枠

    @ViewBuilder private var stage: some View {
        if case .warmUpFinished(let summary) = model.phase {
            WarmUpSummaryView(summary: summary)
        } else if case .result(let result) = model.phase {
            VStack(alignment: .leading, spacing: 12) {
                if let step = model.chunkStep { chunkHeader(step: step) }
                AttemptResultView(result: result, japanese: model.sentence.japanese)
                if model.offersChunkPractice {
                    Text("前半から少しずつ伸ばすと入りやすいです")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                if model.suggestsRepeatingChunk {
                    Text("もう一回で、この長さを固めよう")
                        .font(.callout.bold())
                }
            }
        } else {
            VStack(alignment: .leading, spacing: 12) {
                if let step = model.chunkStep {
                    chunkHeader(step: step)
                } else {
                    Text(model.picked.isRetry ? "さっきの文をもう一度" : "\(model.progress.answeredCount + 1) 文目")
                        .font(.subheadline.bold())
                        .foregroundStyle(.tint)
                }
                Text(Array(repeating: "▢", count: model.wordCount).joined(separator: " "))
                    .font(.title2)
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                Text("\(model.wordCount) 語の文")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                meaning
                status
            }
        }
    }

    /// 聞き取れても意味が分からないときの助け。ふだんは試験と同じく、聞くだけで始める (#21)
    @ViewBuilder private var meaning: some View {
        if model.isMeaningShown {
            Text("意味：" + model.sentence.japanese)
                .font(.body)
        } else {
            Button("意味を見る") { model.showMeaning() }
                .font(.subheadline)
                .buttonStyle(.bordered)
                .disabled(model.phase != .ready)
        }
    }

    /// 区切って練習の段（いまどこまで伸ばしたか）
    private func chunkHeader(step: Int) -> some View {
        let count = model.sentence.chunks.count
        return VStack(alignment: .leading, spacing: 6) {
            Text("区切って練習 \(step + 1)/\(count)")
                .font(.subheadline.bold())
                .foregroundStyle(.tint)
            ProgressView(value: Double(step + 1), total: Double(count))
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder private var status: some View {
        if model.phase == .listening {
            Label(
                model.recordingStyle == .hold ? "聞き取り中。言い終わったら指を離してください" : "聞き取り中。言い終わると自動で採点します",
                systemImage: "waveform"
            )
            .font(.callout)
        } else if model.phase == .scoring {
            Label("採点しています", systemImage: "waveform")
                .font(.callout)
        } else if let notice = model.notice {
            VStack(alignment: .leading, spacing: 8) {
                Text(notice.message)
                    .font(.callout)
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
            .buttonStyle(.bordered)
        } else {
            Text(prefersTapRecording ? "聞いて、そのまままねして言ってください" : "聞いたら、ボタンを押しながらまねしてください")
                .font(.callout)
        }
    }

    // MARK: ボタン

    private var controls: some View {
        VStack(spacing: 10) {
            if model.offersChunkPractice {
                Button {
                    model.startChunkPractice()
                } label: {
                    Label("区切って練習", systemImage: "square.split.2x1").frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            HStack(spacing: 10) {
                Button {
                    Task { await model.play() }
                } label: {
                    Label("聞く", systemImage: "speaker.wave.2.fill").frame(maxWidth: .infinity)
                }
                Button {
                    Task { await model.play(slow: true) }
                } label: {
                    Label("ゆっくり", systemImage: "tortoise.fill").frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.bordered)
            .labelStyle(ControlLabelStyle(hidesIcon: dynamicTypeSize.isAccessibilitySize))
            // 半分の幅に「ゆっくり」が収まり、2 つの高さがそろう大きさまでにする
            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
            .disabled(!model.canPlay || !hasSentenceToPlay)

            switch model.phase {
            case .ready, .preparing, .listening, .scoring:
                // 押している途中で作り直されると指の動きを見失うので、4 つの状態で同じ部品を使う
                if usesTapControl { tapMicButton } else { holdMicButton }
            case .result:
                HStack(spacing: 10) {
                    Button {
                        model.tryAgain()
                    } label: {
                        Text("もう一回").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    Button {
                        model.next()
                    } label: {
                        Text(model.hasNextChunk ? "次の区切りへ" : "次へ").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }
            case .warmUpFinished:
                Button {
                    model.leaveWarmUpSummary()
                } label: {
                    Text("練習に戻る").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .font(.headline)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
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

    @ViewBuilder private var tapMicButton: some View {
        if model.phase == .listening {
            Button {
                model.finishListening()
            } label: {
                Label("言い終わった", systemImage: "stop.fill").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(.red)
        } else {
            Button {
                startTapRecording()
            } label: {
                Label(model.phase == .scoring ? "採点中" : "マイクでまねする", systemImage: "mic.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(model.phase != .ready)
        }
    }

    private var holdMicButton: some View {
        Label(shortHoldMicTitle, systemImage: model.phase == .listening ? "waveform" : "mic.fill")
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .foregroundStyle(.white)
            .background(model.phase == .listening ? Color.red : Color.accentColor, in: RoundedRectangle(cornerRadius: 14))
            .opacity(model.phase == .preparing || model.phase == .scoring ? 0.6 : 1)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .updating($isHoldingMic) { _, isHolding, _ in isHolding = true }
            )
            .onChange(of: isHoldingMic) { _, isHolding in
                if isHolding { model.startHolding() } else { model.endHolding() }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(holdMicTitle)
            .accessibilityAddTraits(.isButton)
            // 音声コントロールなど、押し続けられない操作では 1 回で始める
            .accessibilityAction { startTapRecording() }
    }

    /// 特大の文字では、録音中の文が 1 行に入らない。いちばん大事な「離すと採点」だけを出す
    private var shortHoldMicTitle: String {
        dynamicTypeSize.isAccessibilitySize && model.phase == .listening ? "離すと採点" : holdMicTitle
    }

    private var holdMicTitle: String {
        switch model.phase {
        case .preparing: "準備中"
        case .listening: "話してください（離すと採点）"
        case .scoring: "採点中"
        case .ready, .result, .warmUpFinished: "押したまま話す"
        }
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
        VStack(alignment: .leading, spacing: 12) {
            Text("ウォームアップ完了")
                .font(.title2.bold())
            Text("\(summary.answeredCount) 回答えて、平均 \(summary.average) 点")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if let stumbled = summary.stumbled {
                Text("今日つまずいた文")
                    .font(.subheadline.bold())
                    .foregroundStyle(.tint)
                Text(stumbled.english)
                    .font(.title3)
                Text(stumbled.japanese)
                    .font(.body)
                Text("レッスンで一度使ってみましょう")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                Text("つまずいた文はありませんでした")
                    .font(.body)
            }
        }
    }
}

/// 点数・単語ごとの緑/赤・聞き取った文・日本語訳
struct AttemptResultView: View {
    let result: PracticeViewModel.AttemptResult
    let japanese: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("\(result.grade.score) 点")
                .font(.system(.largeTitle, design: .rounded).bold())
            Text(Self.markedWords(result.grade))
                .font(.title3)
                .lineSpacing(6)
                .accessibilityLabel(Self.spokenSummary(result.grade))
            Text("あなた：" + (result.heard.isEmpty ? "（答えを見ました）" : result.heard))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text("意味：" + japanese)
                .font(.body)
        }
    }

    /// 言えた単語は緑、落ちた単語は赤と下線（色だけに頼らない）
    static func markedWords(_ grade: GradeResult) -> AttributedString {
        var text = AttributedString()
        for (index, word) in grade.words.enumerated() {
            if index > 0 { text += AttributedString(" ") }
            var part = AttributedString(word)
            part.backgroundColor = (grade.hit[index] ? Color.green : Color.red).opacity(0.25)
            if !grade.hit[index] { part.underlineStyle = .single }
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
