import CoreGraphics

/// Deterministic pseudo-random value in [0, 1) from a seed -- used everywhere we
/// draw procedural textures or generate audio, so results are organic-looking but
/// reproducible without storing any actual random state.
func pseudoRandom(_ seed: Double) -> CGFloat {
    let v = sin(seed * 12.9898) * 43758.5453
    return CGFloat(v - floor(v))
}
