import SwiftUI

struct ContentView: View {
    @State private var progress = ProgressStore().load()

    var body: some View {
        VStack {
            Text("リピ筋")
                .font(.largeTitle)
                .padding()
            LevelStatusView(progress: progress)
        }
    }
}

#Preview {
    ContentView()
}
