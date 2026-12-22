import SwiftUI

struct ContentView: View {
    @State private var model = PracticeViewModel(speaker: SystemSpeaker(), listener: SystemSpeechListener())

    var body: some View {
        #if DEBUG
        if let scene = ScreenshotScene(arguments: ProcessInfo.processInfo.arguments) {
            ScreenshotView(scene: scene)
        } else {
            PracticeView(model: model)
        }
        #else
        PracticeView(model: model)
        #endif
    }
}

#if DEBUG
/// ストア用のスクショの場面を出す (#17)
private struct ScreenshotView: View {
    let scene: ScreenshotScene
    @State private var model: PracticeViewModel
    @State private var listener: ScriptedListener

    init(scene: ScreenshotScene) {
        self.scene = scene
        let made = scene.makeModel()
        _model = State(initialValue: made.model)
        _listener = State(initialValue: made.listener)
    }

    var body: some View {
        PracticeView(model: model)
            .task { await scene.play(model, listener: listener) }
    }
}
#endif

#Preview {
    ContentView()
}
