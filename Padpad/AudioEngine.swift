import Foundation
import AVFoundation

@MainActor
final class AudioEngine: ObservableObject {
    private let engine = AVAudioEngine()
    private var nodes: [Int: AVAudioPlayerNode] = [:]
    private var buffers: [Pad.Voice: AVAudioPCMBuffer] = [:]
    private let format: AVAudioFormat
    private let sampleRate: Double = 44_100

    init() {
        format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
    }

    func start() {
        for pad in Pad.layout {
            let node = AVAudioPlayerNode()
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
            nodes[pad.id] = node
        }
        for voice in Pad.Voice.allCases {
            buffers[voice] = synthesize(voice: voice)
        }
        engine.prepare()
        do {
            try engine.start()
        } catch {
            print("AudioEngine start failed: \(error)")
        }
    }

    func play(padId: Int, velocity: Float) {
        guard let node = nodes[padId],
              let pad = Pad.layout.first(where: { $0.id == padId }),
              let buffer = buffers[pad.voice] else { return }
        let v = pow(max(0.05, min(1.0, velocity)), 0.7)
        node.volume = v
        node.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
        if !node.isPlaying { node.play() }
    }

    private func synthesize(voice: Pad.Voice) -> AVAudioPCMBuffer {
        switch voice {
        case .kick:      return kick(freqStart: 110, freqEnd: 40, duration: 0.32)
        case .snare:     return snare(duration: 0.20, tone: 220)
        case .closedHat: return hat(duration: 0.06, hp: 7000)
        case .openHat:   return hat(duration: 0.35, hp: 6000)
        case .clap:      return clap(duration: 0.22)
        case .rim:       return rim(freq: 1800, duration: 0.06)
        case .tomLow:    return tom(freqStart: 130, freqEnd: 80, duration: 0.30)
        case .tomHigh:   return tom(freqStart: 240, freqEnd: 150, duration: 0.25)
        case .crash:     return cymbal(duration: 1.10, brightness: 0.92, gain: 0.70, decay: 1.8)
        case .ride:      return cymbal(duration: 0.60, brightness: 0.85, gain: 0.65, decay: 3.0)
        case .cowbell:   return cowbell(duration: 0.18)
        case .shaker:    return shaker(duration: 0.10)
        case .perc1:     return tom(freqStart: 600, freqEnd: 400, duration: 0.12)
        case .perc2:     return tom(freqStart: 900, freqEnd: 600, duration: 0.10)
        case .fx1:       return kick(freqStart: 1200, freqEnd: 80, duration: 0.45)
        case .fx2:       return cymbal(duration: 0.45, brightness: 0.70, gain: 0.75, decay: 3.5)
        }
    }

    private func makeBuffer(seconds: Double) -> AVAudioPCMBuffer {
        let frames = AVAudioFrameCount(seconds * sampleRate)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames)!
        buffer.frameLength = frames
        return buffer
    }

    private func kick(freqStart: Double, freqEnd: Double, duration: Double) -> AVAudioPCMBuffer {
        let buf = makeBuffer(seconds: duration)
        let ptr = buf.floatChannelData![0]
        let n = Int(buf.frameLength)
        var phase = 0.0
        for i in 0..<n {
            let t = Double(i) / sampleRate
            let p = t / duration
            let freq = freqStart + (freqEnd - freqStart) * p
            phase += 2.0 * .pi * freq / sampleRate
            let env = exp(-3.5 * p)
            ptr[i] = Float(sin(phase) * env) * 0.95
        }
        return buf
    }

    private func snare(duration: Double, tone: Double) -> AVAudioPCMBuffer {
        let buf = makeBuffer(seconds: duration)
        let ptr = buf.floatChannelData![0]
        let n = Int(buf.frameLength)
        var phase = 0.0
        var prev: Float = 0
        for i in 0..<n {
            let t = Double(i) / sampleRate
            let p = t / duration
            phase += 2.0 * .pi * tone / sampleRate
            let body = sin(phase) * 0.4
            let noise = Float.random(in: -1...1)
            let filtered = 0.6 * noise + 0.4 * prev
            prev = filtered
            let env = exp(-7.0 * p)
            ptr[i] = (Float(body) + filtered * 0.9) * Float(env) * 0.75
        }
        return buf
    }

    private func hat(duration: Double, hp: Double) -> AVAudioPCMBuffer {
        let buf = makeBuffer(seconds: duration)
        let ptr = buf.floatChannelData![0]
        let n = Int(buf.frameLength)
        var prev: Float = 0
        let alpha = Float(hp / (hp + sampleRate))
        for i in 0..<n {
            let p = Double(i) / Double(n)
            let noise = Float.random(in: -1...1)
            let hpOut = alpha * (prev + noise - prev)
            prev = noise
            let env = exp(-10.0 * p)
            ptr[i] = hpOut * Float(env) * 0.55
        }
        return buf
    }

    private func clap(duration: Double) -> AVAudioPCMBuffer {
        let buf = makeBuffer(seconds: duration)
        let ptr = buf.floatChannelData![0]
        let n = Int(buf.frameLength)
        let bursts: [Double] = [0.0, 0.012, 0.024, 0.036]
        for i in 0..<n {
            let t = Double(i) / sampleRate
            var sample: Float = 0
            for b in bursts {
                let local = t - b
                if local >= 0 && local < 0.05 {
                    let env = exp(-50.0 * local)
                    sample += Float.random(in: -1...1) * Float(env)
                }
            }
            let tail = t > bursts.last! ? exp(-12.0 * (t - bursts.last!)) : 0
            sample += Float.random(in: -1...1) * Float(tail) * 0.3
            ptr[i] = sample * 0.7
        }
        return buf
    }

    private func rim(freq: Double, duration: Double) -> AVAudioPCMBuffer {
        let buf = makeBuffer(seconds: duration)
        let ptr = buf.floatChannelData![0]
        let n = Int(buf.frameLength)
        var phase = 0.0
        for i in 0..<n {
            let p = Double(i) / Double(n)
            phase += 2.0 * .pi * freq / sampleRate
            let env = exp(-35.0 * p)
            ptr[i] = Float(sin(phase) * env) * 0.6 + Float.random(in: -0.2...0.2) * Float(env)
        }
        return buf
    }

    private func tom(freqStart: Double, freqEnd: Double, duration: Double) -> AVAudioPCMBuffer {
        let buf = makeBuffer(seconds: duration)
        let ptr = buf.floatChannelData![0]
        let n = Int(buf.frameLength)
        var phase = 0.0
        for i in 0..<n {
            let t = Double(i) / sampleRate
            let p = t / duration
            let freq = freqStart + (freqEnd - freqStart) * p
            phase += 2.0 * .pi * freq / sampleRate
            let env = exp(-5.5 * p)
            ptr[i] = Float(sin(phase) * env) * 0.85
        }
        return buf
    }

    private func cymbal(duration: Double, brightness: Float, gain: Float, decay: Double) -> AVAudioPCMBuffer {
        let buf = makeBuffer(seconds: duration)
        let ptr = buf.floatChannelData![0]
        let n = Int(buf.frameLength)
        var prev: Float = 0
        let attackFrames = max(1, Int(sampleRate * 0.005))
        for i in 0..<n {
            let p = Double(i) / Double(n)
            let noise = Float.random(in: -1...1)
            let hp = brightness * (noise - prev * 0.5)
            prev = noise
            let attack = Float(min(1.0, Double(i) / Double(attackFrames)))
            let env = attack * Float(exp(-decay * p))
            ptr[i] = hp * env * gain
        }
        return buf
    }

    private func cowbell(duration: Double) -> AVAudioPCMBuffer {
        let buf = makeBuffer(seconds: duration)
        let ptr = buf.floatChannelData![0]
        let n = Int(buf.frameLength)
        var p1 = 0.0
        var p2 = 0.0
        for i in 0..<n {
            let p = Double(i) / Double(n)
            p1 += 2.0 * .pi * 540 / sampleRate
            p2 += 2.0 * .pi * 800 / sampleRate
            let env = exp(-8.0 * p)
            ptr[i] = Float((sin(p1) + sin(p2)) * 0.45 * env)
        }
        return buf
    }

    private func shaker(duration: Double) -> AVAudioPCMBuffer {
        let buf = makeBuffer(seconds: duration)
        let ptr = buf.floatChannelData![0]
        let n = Int(buf.frameLength)
        var prev: Float = 0
        for i in 0..<n {
            let p = Double(i) / Double(n)
            let noise = Float.random(in: -1...1)
            let hp = 0.8 * (noise - prev)
            prev = noise
            let env = sin(.pi * p) * exp(-2.0 * p)
            ptr[i] = hp * Float(env) * 0.6
        }
        return buf
    }
}

