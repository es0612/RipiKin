import SwiftUI

/// 練習の 1 周（聞く → 話す → 結果）の画面 (#3)
struct PracticeView: View {
    @State private var model: PracticeViewModel
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL

    init(model: PracticeViewModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                LevelStatusView(progress: model.progress, outcome: outcome)
                    .frame(maxWidth: .infinity, alignment: .leading)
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
        .onChange(of: scenePhase) { _, newPhase in
            // 許可のアラートでは .inactive になるので、.background のときだけ止める
            if newPhase == .background { model.suspend() }
        }
    }

    private var outcome: AttemptOutcome? {
        if case .result(let result) = model.phase { result.outcome } else { nil }
    }

    // MARK: 文の枠

    @ViewBuilder private var stage: some View {
        if case .result(let result) = model.phase {
            VStack(alignment: .leading, spacing: 12) {
                if let step = model.chunkStep { chunkHeader(step: step) }
                AttemptResultView(result: result, japanese: model.sentence.japanese)
                if model.offersChunkPractice {
                    Button("区切って練習") { model.startChunkPractice() }
                        .buttonStyle(.bordered)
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
                status
            }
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
            Label("聞き取り中。言い終わると自動で採点します", systemImage: "waveform")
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
                case .listeningUnavailable, .listeningFailed:
                    EmptyView()
                }
            }
            .buttonStyle(.bordered)
        } else {
            Text("聞いて、そのまままねして言ってください")
                .font(.callout)
        }
    }

    // MARK: ボタン

    private var controls: some View {
        VStack(spacing: 10) {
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
            .disabled(!model.canPlay)

            switch model.phase {
            case .ready, .preparing:
                Button {
                    Task { await model.startListening() }
                } label: {
                    Label("マイクでまねする", systemImage: "mic.fill").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(model.phase == .preparing)
            case .listening:
                Button {
                    model.finishListening()
                } label: {
                    Label("言い終わった", systemImage: "stop.fill").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.red)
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
            }
        }
        .font(.headline)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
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
