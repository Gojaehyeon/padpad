import SwiftUI

@main
struct PadpadApp: App {
    @StateObject private var grid = PadGrid()
    @StateObject private var audio = AudioEngine()
    @StateObject private var input = TrackpadInput()

    var body: some Scene {
        WindowGroup("Padpad") {
            ContentView()
                .environmentObject(grid)
                .environmentObject(audio)
                .environmentObject(input)
                .frame(width: 760, height: 560)
                .onAppear {
                    audio.start()
                    input.start(grid: grid, audio: audio)
                }
                .onDisappear {
                    input.stop()
                }
        }
        .windowResizability(.contentSize)
    }
}
