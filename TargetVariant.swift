import SpriteKit

/// Special goal types. Courts unlock cumulatively: each one keeps every special
/// from the courts before it and adds its own.
///
///  Basketball  plain targets only -- learn the controls
///  Soccer      + small goal, big goal
///  Bowling     + speed goal
///  Tennis      + bonus goal, multi goal
///  Curling     + time goal
///  Bruce Gao   + Gold Rush (everything at once)
///
/// ALL TUNING NUMBERS LIVE IN `Tuning` AT THE BOTTOM OF THIS FILE.
enum TargetVariant: Hashable {
    case normal
    case smallGoal      // soccer
    case bigGoal        // soccer
    case speedGoal      // bowling
    case bonusGoal      // tennis
    case multiGoal      // tennis -- three at once
    case timeGoal       // curling
    case goldRush       // custom -- triggers the scramble
    case goldToken      // custom -- the five tokens the scramble scatters

    /// Points awarded before any active score multiplier.
    var points: Int {
        switch self {
        case .smallGoal, .bonusGoal: return 3
        case .goldToken, .goldRush:  return 2
        default:                     return 1
        }
    }

    var radiusScale: CGFloat {
        switch self {
        case .smallGoal: return 0.62
        // Kept moderate so a big goal never overhangs the court edge badly
        // once it's inset far enough for the ball to actually reach it.
        case .bigGoal:   return 1.30
        case .multiGoal: return 0.85
        case .goldToken: return 0.58
        case .goldRush:  return 1.15
        default:         return 1.0
        }
    }

    var spawnCount: Int {
        switch self {
        case .multiGoal: return 3
        case .goldToken: return 5
        default:         return 1
        }
    }

    var badge: String? {
        switch self {
        case .smallGoal, .bonusGoal: return "+3"
        case .speedGoal:             return "»»"
        case .timeGoal:              return "+3s"
        case .goldRush:              return "★"
        case .goldToken:             return "+2"
        default:                     return nil
        }
    }

    func color(for kind: BallKind) -> SKColor {
        switch self {
        case .smallGoal:   return SKColor(red: 1.00, green: 0.42, blue: 0.42, alpha: 1)
        case .bigGoal:     return SKColor(red: 0.55, green: 0.90, blue: 1.00, alpha: 1)
        case .speedGoal:   return SKColor(red: 1.00, green: 0.55, blue: 0.15, alpha: 1)
        case .bonusGoal:   return SKColor(red: 1.00, green: 0.72, blue: 0.30, alpha: 1)
        case .multiGoal:   return SKColor(red: 0.75, green: 0.65, blue: 1.00, alpha: 1)
        case .timeGoal:    return SKColor(red: 0.40, green: 0.95, blue: 0.65, alpha: 1)
        case .goldRush:    return SKColor(red: 1.00, green: 0.84, blue: 0.28, alpha: 1)
        case .goldToken:   return SKColor(red: 1.00, green: 0.88, blue: 0.45, alpha: 1)
        case .normal:      return Self.baseColor(for: kind)
        }
    }

    private static func baseColor(for kind: BallKind) -> SKColor {
        switch kind {
        case .basketball: return SKColor(red: 1.0,  green: 0.85, blue: 0.30, alpha: 1)
        case .soccer:     return SKColor(white: 1.0, alpha: 1)
        case .bowling:    return SKColor(red: 1.0,  green: 0.78, blue: 0.25, alpha: 1)
        case .tennis:     return SKColor(red: 0.85, green: 1.0,  blue: 0.35, alpha: 1)
        case .curling:    return SKColor(red: 0.95, green: 0.30, blue: 0.30, alpha: 1)
        case .custom:     return SKColor(red: 0.95, green: 0.78, blue: 0.35, alpha: 1)
        }
    }

    /// SF Symbol used in the court introduction sheet and the handbook.
    /// Deliberately conservative choices -- all of these exist well before the
    /// app's iOS 16.6 minimum, so none can render as a blank box.
    var symbolName: String {
        switch self {
        case .normal:    return "circle.circle"
        case .smallGoal: return "scope"
        case .bigGoal:   return "circle.dashed"
        case .speedGoal: return "hare.fill"
        case .bonusGoal: return "star.circle.fill"
        case .multiGoal: return "circle.grid.2x2.fill"
        case .timeGoal:  return "clock.fill"
        case .goldRush:  return "sparkles"
        case .goldToken: return "circle.hexagongrid.fill"
        }
    }

    var isSpecial: Bool { self != .normal }

    // MARK: - Cumulative unlocks

    private static let progression: [BallKind] = [.basketball, .soccer, .bowling, .tennis, .curling, .custom]

    /// The specials a court introduces on its own.
    private static func nativeSpecials(of kind: BallKind) -> [TargetVariant] {
        switch kind {
        case .basketball: return []
        case .soccer:     return [.smallGoal, .bigGoal]
        case .bowling:    return [.speedGoal]
        case .tennis:     return [.bonusGoal, .multiGoal]
        case .curling:    return [.timeGoal]
        case .custom:     return [.goldRush]
        }
    }

    /// Every special available on a court, including inherited ones.
    static func unlockedSpecials(for kind: BallKind) -> [TargetVariant] {
        let index = progression.firstIndex(of: kind) ?? 0
        return progression[0...index].flatMap { nativeSpecials(of: $0) }
    }

    // MARK: - Random generation

    /// Rolls the next target type for a court.
    ///
    /// `isFirstOfRun` forces an ordinary target at the start of every run. Without
    /// it a run could open on Gold Rush, which both spoils the surprise and makes
    /// the opening seconds wildly inconsistent between attempts.
    static func random(for kind: BallKind, isFirstOfRun: Bool = false) -> TargetVariant {
        if isFirstOfRun { return .normal }

        let pool = unlockedSpecials(for: kind)
        guard !pool.isEmpty else { return .normal }

        // First decide special vs ordinary, then pick which special.
        guard Double.random(in: 0..<1) < Tuning.specialBudget(for: kind) else { return .normal }

        let total = pool.reduce(0.0) { $0 + Tuning.weight(of: $1) }
        guard total > 0 else { return .normal }

        var roll = Double.random(in: 0..<total)
        for variant in pool {
            roll -= Tuning.weight(of: variant)
            if roll <= 0 { return variant }
        }
        return pool.last ?? .normal
    }
}

// MARK: - Tuning

/// Every probability in the game, in one place.
///
/// How the two numbers combine:
///   1. `specialBudget` decides how often a target is special at all.
///   2. `weights` decides which special, proportionally, among those the
///      court has unlocked.
///
/// So a variant's real chance on a court is:
///   budget × (its weight ÷ sum of weights of that court's unlocked specials)
///
/// Raising one weight lowers everyone else's share on that court automatically,
/// so you never have to keep a set of numbers adding to 1.
enum Tuning {

    /// Share of targets that are special on each court (0.0 = never, 1.0 = always).
    /// Each non-basketball court was raised by 0.10, cutting ordinary targets by
    /// 10 percentage points across the board.
    static func specialBudget(for kind: BallKind) -> Double {
        switch kind {
        case .basketball: return 0.00   // plain by design
        case .soccer:     return 0.50
        case .bowling:    return 0.55
        case .tennis:     return 0.60
        case .curling:    return 0.65
        case .custom:     return 0.72
        }
    }

    /// Relative likelihood of each special within a court's pool.
    /// These are ratios, not percentages -- they don't need to sum to anything.
    static func weight(of variant: TargetVariant) -> Double {
        switch variant {
        case .smallGoal: return 0.20
        case .bigGoal:   return 0.20
        case .speedGoal: return 0.25
        case .bonusGoal: return 0.18
        case .multiGoal: return 0.18
        case .timeGoal:  return 0.10    // deliberately rare
        case .goldRush:  return 0.14
        default:         return 0.00    // normal + goldToken are never rolled
        }
    }
}
