import AVFoundation

/// Synthesizes every sound in the app -- rolling loops, wall impacts, and goal
/// chimes. Nothing here is a recorded sample; it's all generated in code, so no
/// audio assets need to be bundled.
enum BallAudioFactory {

    // MARK: - Public API

    static func rollBuffer(for kind: BallKind, format: AVAudioFormat) -> AVAudioPCMBuffer? {
        makeBuffer(samples: rollSamples(for: kind, sampleRate: format.sampleRate), format: format)
    }

    static func impactBuffer(for kind: BallKind, format: AVAudioFormat) -> AVAudioPCMBuffer? {
        // Normalised to just under full scale. Previously the summed tones ran
        // past 1.0 and were hard-clipped in makeBuffer, which distorted the hit
        // instead of making it louder -- normalising gives the maximum clean
        // level the format allows.
        let samples = normalize(impactSamples(for: kind, sampleRate: format.sampleRate), peak: 0.97)
        return makeBuffer(samples: samples, format: format)
    }

    /// Goal chime. `special` gives the brighter, longer arpeggio used for
    /// power-up targets.
    static func scoreBuffer(special: Bool, format: AVAudioFormat) -> AVAudioPCMBuffer? {
        makeBuffer(samples: scoreSamples(special: special, sampleRate: format.sampleRate), format: format)
    }

    // MARK: - Rolling loops
    //
    // Previous version faded both ends of the loop to silence, which produced an
    // audible dip once per second, and used a single moving-average pass that
    // left a lot of high-frequency hiss. This version:
    //   1. generates a longer bed (2s) so repetition is less obvious,
    //   2. runs several smoothing passes for a soft, rounded texture,
    //   3. wraps the loop with a circular crossfade so it's genuinely seamless,
    //   4. normalises level so all six balls sit at a consistent volume.

    private static func rollSamples(for kind: BallKind, sampleRate: Double) -> [Float] {
        let duration = 2.0
        let n = Int(duration * sampleRate)
        let raw = whiteNoise(count: n)

        // Per-ball voicing. Heavier balls are smoothed harder (duller, deeper);
        // light balls keep more air.
        let passes: Int
        let window: Int
        var toneFreq: Double = 0
        var toneLevel: Double = 0
        var level: Double

        switch kind {
        case .basketball:
            passes = 3; window = 26; toneFreq = 165; toneLevel = 0.10; level = 0.85
        case .soccer:
            passes = 4; window = 34; level = 0.70
        case .bowling:
            passes = 4; window = 70; toneFreq = 72;  toneLevel = 0.22; level = 1.0
        case .tennis:
            passes = 2; window = 14; level = 0.55
        case .curling:
            passes = 3; window = 20; level = 0.60
        case .custom:
            passes = 3; window = 30; toneFreq = 140; toneLevel = 0.09; level = 0.75
        }

        // Repeated smoothing turns flat white noise into a soft rumble without
        // the metallic edge a single pass leaves behind.
        var bed = raw
        for _ in 0..<passes { bed = lowPass(bed, window: window) }
        bed = normalize(bed)

        var out = [Float](repeating: 0, count: n)
        for i in 0..<n {
            var s = Double(bed[i]) * level
            if toneLevel > 0 {
                let t = Double(i) / sampleRate
                // Slight detune between two partials keeps the tone from sounding
                // like a synth drone.
                let a = sin(2 * .pi * toneFreq * t)
                let b = sin(2 * .pi * (toneFreq * 1.007) * t) * 0.6
                s += (a + b) * toneLevel * 0.5
            }
            out[i] = Float(s)
        }

        return seamlessLoop(out, sampleRate: sampleRate, crossfade: 0.30)
    }

    /// Crossfades the tail back over the head and trims, so playing the result
    /// on repeat has no seam and no volume dip.
    private static func seamlessLoop(_ samples: [Float], sampleRate: Double, crossfade: Double) -> [Float] {
        let n = samples.count
        let xf = min(Int(sampleRate * crossfade), n / 3)
        guard xf > 0 else { return samples }

        var out = samples
        for i in 0..<xf {
            let t = Float(i) / Float(xf)
            // Equal-power crossfade avoids the level dip a linear blend causes.
            let headGain = sin(t * .pi / 2)
            let tailGain = cos(t * .pi / 2)
            out[i] = out[i] * headGain + samples[n - xf + i] * tailGain
        }
        return Array(out[0..<(n - xf)])
    }

    // MARK: - Wall impacts

    /// Amplitudes roughly doubled from the first version -- wall hits were far too
    /// quiet next to the rolling bed, especially through a phone speaker.
    private static func impactSamples(for kind: BallKind, sampleRate: Double) -> [Float] {
        switch kind {
        case .basketball:
            return decayingTones(duration: 0.20, sampleRate: sampleRate, decayRate: 16,
                                  tones: [(150, 1.0), (95, 0.6), (300, 0.25)], amplitude: 0.95)

        case .soccer:
            let n = Int(0.16 * sampleRate)
            let bed = lowPass(lowPass(whiteNoise(count: n), window: 40), window: 40)
            var samples = [Float](repeating: 0, count: n)
            for i in 0..<n {
                let t = Double(i) / sampleRate
                // A little low tone under the thud gives it body at low volume.
                let body = sin(2 * .pi * 120 * t) * 0.35
                samples[i] = Float((Double(bed[i]) * 4.4 + body) * exp(-t * 24))
            }
            return samples

        case .bowling:
            return decayingTones(duration: 0.45, sampleRate: sampleRate, decayRate: 6.5,
                                  tones: [(60, 1.0), (95, 0.45), (150, 0.2)], amplitude: 1.0)

        case .tennis:
            return decayingTones(duration: 0.09, sampleRate: sampleRate, decayRate: 62,
                                  tones: [(700, 1.0), (1400, 0.35)], amplitude: 0.9)

        case .curling:
            return decayingTones(duration: 0.16, sampleRate: sampleRate, decayRate: 32,
                                  tones: [(1000, 1.0), (1500, 0.5), (2200, 0.2)], amplitude: 0.85)

        case .custom:
            return decayingTones(duration: 0.6, sampleRate: sampleRate, decayRate: 4.5,
                                  tones: [(880, 1.0), (1320, 0.5), (1760, 0.3)], amplitude: 0.70)
        }
    }

    // MARK: - Goal chimes

    private static func scoreSamples(special: Bool, sampleRate: Double) -> [Float] {
        // Pentatonic steps -- pleasant in any order, never sour on repeat.
        let notes: [Double] = special
            ? [659.25, 783.99, 987.77, 1318.51]     // E5 G5 B5 E6
            : [783.99, 1174.66]                      // G5 D6
        let noteLength = special ? 0.075 : 0.065
        let tail = special ? 0.42 : 0.24
        let duration = Double(notes.count - 1) * noteLength + tail
        let n = Int(duration * sampleRate)
        var out = [Float](repeating: 0, count: n)

        for (index, freq) in notes.enumerated() {
            let start = Int(Double(index) * noteLength * sampleRate)
            let decay = special ? 6.5 : 11.0
            for i in start..<n {
                let t = Double(i - start) / sampleRate
                let env = exp(-t * decay)
                // Fundamental plus a soft octave gives a bell-like ring without
                // sounding harsh through a phone speaker.
                let s = sin(2 * .pi * freq * t) + sin(2 * .pi * freq * 2 * t) * 0.28
                out[i] += Float(s * env * 0.16)
            }
        }

        // Specials get a quiet rising sparkle underneath the arpeggio.
        if special {
            for i in 0..<n {
                let t = Double(i) / sampleRate
                let sweep = 1400 + 2200 * (t / duration)
                let env = exp(-t * 4.0) * 0.05
                out[i] += Float(sin(2 * .pi * sweep * t) * env)
            }
        }

        // Short attack ramp so the chime doesn't click.
        let ramp = Int(sampleRate * 0.004)
        for i in 0..<min(ramp, n) {
            out[i] *= Float(i) / Float(ramp)
        }
        return out
    }

    // MARK: - Building blocks

    private static func decayingTones(duration: Double, sampleRate: Double, decayRate: Double,
                                       tones: [(freq: Double, weight: Double)], amplitude: Double) -> [Float] {
        let n = Int(duration * sampleRate)
        var samples = [Float](repeating: 0, count: n)
        for i in 0..<n {
            let t = Double(i) / sampleRate
            let decay = exp(-t * decayRate)
            var value = 0.0
            for tone in tones { value += sin(2 * .pi * tone.freq * t) * tone.weight }
            samples[i] = Float(value * decay * amplitude)
        }
        return samples
    }

    private static func whiteNoise(count: Int) -> [Float] {
        var raw = [Float](repeating: 0, count: count)
        var seed: UInt64 = 0x9E3779B97F4A7C15
        for i in 0..<count {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            let r = Float(seed >> 33) / Float(UInt32.max)
            raw[i] = r * 2 - 1
        }
        return raw
    }

    /// Moving-average low-pass. Run several times for a progressively softer bed.
    private static func lowPass(_ raw: [Float], window: Int) -> [Float] {
        guard window > 1, raw.count > window else { return raw }
        var out = [Float](repeating: 0, count: raw.count)
        var sum: Float = 0
        for i in 0..<raw.count {
            sum += raw[i]
            if i >= window { sum -= raw[i - window] }
            out[i] = sum / Float(min(i + 1, window))
        }
        return out
    }

    /// Scales to a consistent peak so no ball is dramatically louder than another.
    private static func normalize(_ samples: [Float], peak targetPeak: Float = 0.9) -> [Float] {
        var peak: Float = 0
        for s in samples { peak = max(peak, abs(s)) }
        guard peak > 0.0001 else { return samples }
        let gain = targetPeak / peak
        return samples.map { $0 * gain }
    }

    private static func makeBuffer(samples: [Float], format: AVAudioFormat) -> AVAudioPCMBuffer? {
        guard !samples.isEmpty,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count)),
              let channelData = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        for i in 0..<samples.count {
            channelData[i] = max(-1, min(1, samples[i]))
        }
        return buffer
    }
}
