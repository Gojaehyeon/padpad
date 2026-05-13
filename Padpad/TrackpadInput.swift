import Foundation
import OpenMultitouchSupport

@MainActor
final class TrackpadInput: ObservableObject {
    @Published private(set) var isListening: Bool = false

    private var task: Task<Void, Never>?
    private var activeTouches: [Int32: Int] = [:]
    private let triggerThreshold: Float = 0.12

    func start(grid: PadGrid, audio: AudioEngine) {
        guard task == nil else { return }
        let manager = OMSManager.shared

        task = Task { [weak self, weak grid, weak audio] in
            for await touches in manager.touchDataStream {
                guard let self, let grid, let audio else { continue }
                self.handle(touches: touches, grid: grid, audio: audio)
            }
        }

        manager.startListening()
        isListening = true
    }

    func stop() {
        OMSManager.shared.stopListening()
        task?.cancel()
        task = nil
        activeTouches.removeAll()
        isListening = false
    }

    private func handle(touches: [OMSTouchData], grid: PadGrid, audio: AudioEngine) {
        let liveIds = Set(touches.map { $0.id })
        for staleId in activeTouches.keys where !liveIds.contains(staleId) {
            activeTouches[staleId] = nil
        }

        for touch in touches {
            switch touch.state {
            case .making, .touching:
                if activeTouches[touch.id] == nil && touch.total > triggerThreshold {
                    let padId = padId(forX: touch.position.x, y: touch.position.y)
                    activeTouches[touch.id] = padId
                    let velocity = max(touch.pressure, touch.total)
                    audio.play(padId: padId, velocity: velocity)
                    grid.trigger(padId: padId, velocity: velocity)
                }
            case .breaking, .leaving, .notTouching:
                activeTouches[touch.id] = nil
            default:
                break
            }
        }
    }

    private func padId(forX x: Float, y: Float) -> Int {
        let nx = max(0, min(1, x))
        let ny = max(0, min(1, y))
        let col = min(3, Int(nx * 4))
        let row = min(3, Int((1.0 - ny) * 4))
        return row * 4 + col
    }
}
