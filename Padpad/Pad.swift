import Foundation
import SwiftUI

struct Pad: Identifiable, Hashable {
    let id: Int
    let row: Int
    let col: Int
    let label: String
    let voice: Voice

    enum Voice: String, CaseIterable {
        case kick, snare, closedHat, openHat
        case clap, rim, tomLow, tomHigh
        case crash, ride, cowbell, shaker
        case perc1, perc2, fx1, fx2

        var hue: Double {
            switch self {
            case .kick:      return 0.02
            case .snare:     return 0.07
            case .closedHat: return 0.55
            case .openHat:   return 0.58
            case .clap:      return 0.93
            case .rim:       return 0.96
            case .tomLow:    return 0.06
            case .tomHigh:   return 0.10
            case .crash:     return 0.50
            case .ride:      return 0.46
            case .cowbell:   return 0.13
            case .shaker:    return 0.16
            case .perc1:     return 0.83
            case .perc2:     return 0.33
            case .fx1:       return 0.72
            case .fx2:       return 0.78
            }
        }
    }

    var color: Color {
        Color(hue: voice.hue, saturation: 0.85, brightness: 1.0)
    }

    static let layout: [Pad] = [
        Pad(id: 0,  row: 0, col: 0, label: "KICK",   voice: .kick),
        Pad(id: 1,  row: 0, col: 1, label: "SNARE",  voice: .snare),
        Pad(id: 2,  row: 0, col: 2, label: "CL HAT", voice: .closedHat),
        Pad(id: 3,  row: 0, col: 3, label: "OP HAT", voice: .openHat),
        Pad(id: 4,  row: 1, col: 0, label: "CLAP",   voice: .clap),
        Pad(id: 5,  row: 1, col: 1, label: "RIM",    voice: .rim),
        Pad(id: 6,  row: 1, col: 2, label: "TOM LO", voice: .tomLow),
        Pad(id: 7,  row: 1, col: 3, label: "TOM HI", voice: .tomHigh),
        Pad(id: 8,  row: 2, col: 0, label: "CRASH",  voice: .crash),
        Pad(id: 9,  row: 2, col: 1, label: "RIDE",   voice: .ride),
        Pad(id: 10, row: 2, col: 2, label: "COWBEL", voice: .cowbell),
        Pad(id: 11, row: 2, col: 3, label: "SHKR",   voice: .shaker),
        Pad(id: 12, row: 3, col: 0, label: "PERC 1", voice: .perc1),
        Pad(id: 13, row: 3, col: 1, label: "PERC 2", voice: .perc2),
        Pad(id: 14, row: 3, col: 2, label: "FX 1",   voice: .fx1),
        Pad(id: 15, row: 3, col: 3, label: "FX 2",   voice: .fx2),
    ]
}
