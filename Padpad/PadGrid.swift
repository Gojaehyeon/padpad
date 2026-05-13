import Foundation
import SwiftUI

@MainActor
final class PadGrid: ObservableObject {
    let pads: [Pad] = Pad.layout

    @Published private(set) var flash: [Int: Double] = [:]

    func trigger(padId: Int, velocity: Float) {
        let intensity = Double(max(0.15, min(1.0, velocity)))
        flash[padId] = intensity

        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 180_000_000)
            await MainActor.run {
                guard let self else { return }
                withAnimation(.easeOut(duration: 0.18)) {
                    self.flash[padId] = 0
                }
            }
        }
    }
}
