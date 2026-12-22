import SwiftUI

struct ContentView: View {
    @State private var model = PracticeViewModel(speaker: SystemSpeaker(), listener: SystemSpeechListener())

    var body: some View {
        PracticeView(model: model)
    }
}

#Preview {
    ContentView()
}
