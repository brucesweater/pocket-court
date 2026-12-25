import SwiftUI
import Combine

/// Drives the timed challenge: a 60-second run where you steer the ball into
/// target zones. Special targets add points, time, speed, or trigger Gold Rush.
/// Collecting targets in quick succession builds a combo worth escalating bonus
/// points. Best scores persist per ball in UserDefaults.
@MainActor
final class GameState: ObservableObject {

    enum Phase {
        case idle       // free play -- the original toy, no timer
        case playing
        case finished
    }

    /// Timed power-ups currently running.
    enum ActiveEffect: Equatable {
        case speed(remaining: Int)
        case goldRush(remaining: Int)
    }

    static let runDuration: Int = 60
    static let speedDuration: Int = 5
    static let goldRushDuration: Int = 8
    static let timeBonus: Int = 3

    /// How long you have after a goal to keep the chain alive.
    ///
    /// Very tight on purpose: at 2 seconds only a decisive tilt straight at the
    /// next target keeps a chain going, so long combos are a real achievement
    /// rather than something that happens by drifting around.
    static let comboWindow: TimeInterval = 2.0

    /// Extra points added per link in the chain. The 2nd goal in a row is worth
    /// its own value +1, the 3rd +2, the 4th +3, and so on.
    static let comboStep: Int = 1

    /// Ticks per second. Finer than 1 Hz so the combo bar drains smoothly.
    private static let tickRate: TimeInterval = 0.05

    @Published private(set) var phase: Phase = .idle
    @Published private(set) var score: Int = 0
    @Published private(set) var timeRemaining: Int = GameState.runDuration
    @Published private(set) var bestScore: Int = 0
    @Published var currentKind: BallKind = .basketball

    @Published private(set) var effects: [ActiveEffect] = []

    /// Length of the current chain. 0 or 1 means no combo is showing yet.
    @Published private(set) var combo: Int = 0

    /// Seconds left to extend the chain, 0...comboWindow. Drives the HUD bar.
    @Published private(set) var comboTimeLeft: Double = 0

    /// Points awarded by the most recent goal, for the floating "+N" readout.
    @Published private(set) var lastAward: Int = 0

    /// Set to a court the first time the player opens it.
    @Published private(set) var introKind: BallKind?

    private var timer: AnyCancellable?
    private var speedRemaining = 0
    private var goldRushRemaining = 0
    private var secondAccumulator: TimeInterval = 0

    var speedBoostActive: Bool { speedRemaining > 0 }
    var goldRushActive: Bool { goldRushRemaining > 0 }

    init() {
        bestScore = Self.loadBest(for: currentKind)
        showIntroIfNeeded(for: currentKind)
    }

    // MARK: - First-visit introduction

    private static func introKey(for kind: BallKind) -> String { "introSeen.\(kind.rawValue)" }

    func showIntroIfNeeded(for kind: BallKind) {
        guard !UserDefaults.standard.bool(forKey: Self.introKey(for: kind)) else { return }
        introKind = kind
    }

    func dismissIntro() {
        if let kind = introKind {
            UserDefaults.standard.set(true, forKey: Self.introKey(for: kind))
        }
        introKind = nil
    }

    // MARK: - Run control

    func startRun() {
        score = 0
        timeRemaining = Self.runDuration
        speedRemaining = 0
        goldRushRemaining = 0
        combo = 0
        comboTimeLeft = 0
        lastAward = 0
        secondAccumulator = 0
        beatPreviousBest = false
        effects = []
        phase = .playing

        timer?.cancel()
        timer = Timer.publish(every: Self.tickRate, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in self?.tick() }
    }

    func endRun() {
        timer?.cancel()
        timer = nil
        phase = .finished
        effects = []
        combo = 0
        comboTimeLeft = 0

        // Decided here, while the old best is still known. Comparing score against
        // bestScore afterwards can't tell a genuine record from a tie, because by
        // then a record has already made the two equal.
        beatPreviousBest = score > 0 && score > bestScore
        if beatPreviousBest {
            bestScore = score
            Self.saveBest(score, for: currentKind)
        }
    }

    func returnToFreePlay() {
        timer?.cancel()
        timer = nil
        phase = .idle
        score = 0
        timeRemaining = Self.runDuration
        speedRemaining = 0
        goldRushRemaining = 0
        combo = 0
        comboTimeLeft = 0
        lastAward = 0
        effects = []
    }

    private func tick() {
        guard phase == .playing else { return }

        // Combo decay runs on every tick so the bar drains smoothly.
        if comboTimeLeft > 0 {
            comboTimeLeft = max(0, comboTimeLeft - Self.tickRate)
            if comboTimeLeft == 0 { combo = 0 }
        }

        // The rest is once per whole second.
        secondAccumulator += Self.tickRate
        guard secondAccumulator >= 1.0 else { return }
        secondAccumulator -= 1.0

        if speedRemaining > 0 { speedRemaining -= 1 }
        if goldRushRemaining > 0 { goldRushRemaining -= 1 }
        rebuildEffects()

        timeRemaining -= 1
        if timeRemaining <= 0 { endRun() }
    }

    private func rebuildEffects() {
        var list: [ActiveEffect] = []
        if speedRemaining > 0 { list.append(.speed(remaining: speedRemaining)) }
        if goldRushRemaining > 0 { list.append(.goldRush(remaining: goldRushRemaining)) }
        effects = list
    }

    // MARK: - Scoring

    /// Applies everything a collected target is worth: its own points, the combo
    /// bonus, the Gold Rush multiplier, bonus time, and any power-up it triggers.
    func collect(_ variant: TargetVariant) {
        guard phase == .playing else { return }

        // Extend the chain if we're still inside the window, otherwise start over.
        combo = comboTimeLeft > 0 ? combo + 1 : 1
        comboTimeLeft = Self.comboWindow

        let comboBonus = Self.comboStep * (combo - 1)
        let multiplier = goldRushRemaining > 0 ? 2 : 1
        let award = (variant.points + comboBonus) * multiplier

        lastAward = award
        score += award

        switch variant {
        case .speedGoal:
            speedRemaining = Self.speedDuration
        case .timeGoal:
            timeRemaining += Self.timeBonus
        case .goldRush:
            goldRushRemaining = Self.goldRushDuration
        default:
            break
        }

        rebuildEffects()
    }

    // MARK: - Ball selection

    func select(_ kind: BallKind) {
        currentKind = kind
        bestScore = Self.loadBest(for: kind)
        if phase != .idle { returnToFreePlay() }
        showIntroIfNeeded(for: kind)
    }

    // MARK: - Persistence

    private static func key(for kind: BallKind) -> String { "bestScore.\(kind.rawValue)" }

    private static func loadBest(for kind: BallKind) -> Int {
        UserDefaults.standard.integer(forKey: key(for: kind))
    }

    private static func saveBest(_ value: Int, for kind: BallKind) {
        UserDefaults.standard.set(value, forKey: key(for: kind))
    }

    /// Every court's stored best, for the rankings sheet.
    var allBests: [BallKind: Int] {
        var result: [BallKind: Int] = [:]
        for kind in BallKind.allCases {
            result[kind] = Self.loadBest(for: kind)
        }
        return result
    }

    /// True only when the run that just ended genuinely beat the stored best.
    @Published private(set) var beatPreviousBest: Bool = false

    var didSetRecord: Bool {
        phase == .finished && beatPreviousBest
    }
}
