import SwiftUI

struct ContentView: View {
    @EnvironmentObject var grid: PadGrid
    @EnvironmentObject var input: TrackpadInput

    private var activityLevel: Double {
        let total = grid.flash.values.reduce(0, +)
        return min(1.0, total / 3.0)
    }

    private var dominantPadColor: Color {
        let hottest = grid.flash.max(by: { $0.value < $1.value })
        if let id = hottest?.key, hottest?.value ?? 0 > 0,
           let pad = grid.pads.first(where: { $0.id == id }) {
            return pad.color
        }
        return Color(hue: 0.6, saturation: 0.7, brightness: 1.0)
    }

    var body: some View {
        ZStack {
            backgroundLayer
            VStack(spacing: 22) {
                header
                trackpadStage
            }
            .padding(36)
        }
        .frame(minWidth: 720, minHeight: 540)
    }

    private var backgroundLayer: some View {
        ZStack {
            Color(red: 0.05, green: 0.05, blue: 0.07)
                .ignoresSafeArea()
            RadialGradient(
                colors: [
                    dominantPadColor.opacity(0.22 * activityLevel + 0.05),
                    Color.clear
                ],
                center: .center,
                startRadius: 80,
                endRadius: 520
            )
            .ignoresSafeArea()
            .animation(.easeOut(duration: 0.4), value: activityLevel)
            .animation(.easeOut(duration: 0.4), value: dominantPadColor)
        }
    }

    private var header: some View {
        HStack {
            Text("PADPAD")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .tracking(4)
                .foregroundColor(.white.opacity(0.6))
            Spacer()
            HStack(spacing: 7) {
                Circle()
                    .fill(input.isListening ? Color.green : Color.orange)
                    .frame(width: 8, height: 8)
                    .shadow(color: input.isListening ? .green : .orange, radius: 6)
                Text(input.isListening ? "ACTIVE" : "WAITING")
                    .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                    .tracking(1.8)
                    .foregroundColor(.white.opacity(0.5))
            }
        }
    }

    private var trackpadStage: some View {
        GeometryReader { geo in
            let size = geo.size
            let trackpadInset: CGFloat = 18
            let trackpadRect = CGRect(
                x: trackpadInset,
                y: trackpadInset,
                width: size.width - trackpadInset * 2,
                height: size.height - trackpadInset * 2
            )

            ZStack {
                gradientHalo
                trackpadBody(rect: trackpadRect)
            }
        }
        .aspectRatio(1.55, contentMode: .fit)
    }

    private var gradientHalo: some View {
        RoundedRectangle(cornerRadius: 28, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [
                        Color(hue: 0.72, saturation: 0.6, brightness: 0.35),
                        Color(hue: 0.55, saturation: 0.5, brightness: 0.28),
                        Color(hue: 0.92, saturation: 0.55, brightness: 0.32)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .blur(radius: 22)
            .opacity(0.55 + 0.35 * activityLevel)
            .animation(.easeOut(duration: 0.35), value: activityLevel)
    }

    private func trackpadBody(rect: CGRect) -> some View {
        let cellW = rect.width / 4
        let cellH = rect.height / 4

        return ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(white: 0.11))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [Color.white.opacity(0.18), Color.white.opacity(0.03)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
                .frame(width: rect.width, height: rect.height)
                .position(x: rect.midX, y: rect.midY)
                .shadow(color: .black.opacity(0.5), radius: 24, x: 0, y: 12)

            ForEach(grid.pads) { pad in
                cellView(pad: pad, cellW: cellW, cellH: cellH, origin: rect.origin)
            }
        }
    }

    private func cellView(pad: Pad, cellW: CGFloat, cellH: CGFloat, origin: CGPoint) -> some View {
        let intensity: Double = grid.flash[pad.id] ?? 0
        let cellPadding: CGFloat = 6
        let posX: CGFloat = origin.x + CGFloat(pad.col) * cellW + cellW / 2
        let posY: CGFloat = origin.y + CGFloat(pad.row) * cellH + cellH / 2

        let scale: CGFloat = 1.0 + CGFloat(intensity) * 0.08
        let fillOpacity = intensity * 0.85
        let labelOpacity = 0.28 + intensity * 0.65
        let shadowRadius: CGFloat = CGFloat(intensity) * 18
        let strokeOpacity = 0.06 + intensity * 0.4

        return ZStack {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(pad.color.opacity(fillOpacity))
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(pad.color.opacity(strokeOpacity), lineWidth: 1.2)
                )
                .overlay(burstRing(pad: pad, intensity: intensity))

            Text(pad.label)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .tracking(0.6)
                .foregroundColor(.white.opacity(labelOpacity))
                .shadow(color: pad.color.opacity(intensity), radius: 6)
        }
        .frame(width: cellW - cellPadding, height: cellH - cellPadding)
        .scaleEffect(scale)
        .shadow(color: pad.color.opacity(intensity * 0.7), radius: shadowRadius)
        .position(x: posX, y: posY)
        .animation(.spring(response: 0.22, dampingFraction: 0.55), value: intensity)
    }

    private func burstRing(pad: Pad, intensity: Double) -> some View {
        let ringScale: CGFloat = 1.0 + CGFloat(intensity) * 0.6
        let ringOpacity = intensity * 0.5
        return RoundedRectangle(cornerRadius: 9, style: .continuous)
            .strokeBorder(pad.color.opacity(ringOpacity), lineWidth: 2)
            .scaleEffect(ringScale)
            .animation(.easeOut(duration: 0.35), value: intensity)
    }
}
