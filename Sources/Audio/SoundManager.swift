import Foundation
import AVFoundation
import UIKit

final class SoundManager {
    static let shared = SoundManager()

    var isEnabled: Bool = true

    private var engine: AVAudioEngine?
    private var playerNode: AVAudioPlayerNode?
    private let sampleRate: Double = 44100.0
    private var format: AVAudioFormat?

    private init() {
        setupAudio()
    }

    private func setupAudio() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, options: [.mixWithOthers])
        try? session.setActive(true)

        let eng = AVAudioEngine()
        let node = AVAudioPlayerNode()
        guard let fmt = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else { return }
        eng.attach(node)
        eng.connect(node, to: eng.mainMixerNode, format: fmt)
        do {
            try eng.start()
            self.engine = eng
            self.playerNode = node
            self.format = fmt
        } catch {
            self.engine = nil
        }
    }

    enum SFX {
        case sword
        case hit
        case dash
        case magic
        case pickup
        case heal
        case hurt
        case quest
        case levelUp
    }

    func play(_ sfx: SFX) {
        guard isEnabled, let node = playerNode, let fmt = format, let eng = engine else { return }
        if !eng.isRunning {
            try? eng.start()
        }

        let duration: Double
        let startFreq: Double
        let endFreq: Double
        let volume: Float
        let noiseMix: Float

        switch sfx {
        case .sword:
            duration = 0.11; startFreq = 420; endFreq = 160; volume = 0.18; noiseMix = 0.45
        case .hit:
            duration = 0.09; startFreq = 180; endFreq = 65; volume = 0.25; noiseMix = 0.35
        case .dash:
            duration = 0.15; startFreq = 260; endFreq = 540; volume = 0.16; noiseMix = 0.5
        case .magic:
            duration = 0.32; startFreq = 520; endFreq = 880; volume = 0.22; noiseMix = 0.15
        case .pickup:
            duration = 0.16; startFreq = 660; endFreq = 990; volume = 0.18; noiseMix = 0.0
        case .heal:
            duration = 0.28; startFreq = 440; endFreq = 660; volume = 0.18; noiseMix = 0.0
        case .hurt:
            duration = 0.16; startFreq = 150; endFreq = 70; volume = 0.25; noiseMix = 0.25
        case .quest:
            duration = 0.38; startFreq = 523.25; endFreq = 783.99; volume = 0.22; noiseMix = 0.0
        case .levelUp:
            duration = 0.50; startFreq = 440; endFreq = 1046.5; volume = 0.24; noiseMix = 0.0
        }

        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: frameCount) else { return }
        buffer.frameLength = frameCount

        guard let samples = buffer.floatChannelData?[0] else { return }
        var phase: Double = 0.0
        let count = Int(frameCount)
        for i in 0..<count {
            let t = Double(i) / Double(count)
            let freq = startFreq + (endFreq - startFreq) * t
            phase += 2.0 * Double.pi * freq / sampleRate
            let envelope = Float(sin(Double.pi * t)) * Float(1.0 - t * 0.35)
            let tone = Float(sin(phase))
            let noise = Float.random(in: -1...1)
            samples[i] = (tone * (1.0 - noiseMix) + noise * noiseMix) * envelope * volume
        }

        node.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        if !node.isPlaying {
            node.play()
        }
    }

    func haptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        DispatchQueue.main.async {
            let gen = UIImpactFeedbackGenerator(style: style)
            gen.prepare()
            gen.impactOccurred()
        }
    }

    func notify(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        DispatchQueue.main.async {
            let gen = UINotificationFeedbackGenerator()
            gen.prepare()
            gen.notificationOccurred(type)
        }
    }
}
