import CoreGraphics

/// Every selectable ball + matching court combination.
/// The old plain iron ball / plain wood floor has been removed entirely --
/// this enum is now the single source of truth for what's selectable.
enum BallKind: Int, CaseIterable, Identifiable {
    case basketball
    case soccer
    case bowling
    case tennis
    case curling
    case custom // "Bruce Gao" signature ball + court

    var id: Int { rawValue }

    /// Shown on the switch button.
    var displayName: String {
        switch self {
        case .basketball: return "Basketball"
        case .soccer: return "Soccer"
        case .bowling: return "Bowling"
        case .tennis: return "Tennis"
        case .curling: return "Curling"
        case .custom: return "Bruce Gao"
        }
    }

    /// Ball radius in points -- tuned so each ball reads at a sensible relative size.
    var radius: CGFloat {
        switch self {
        case .basketball: return 34
        case .soccer: return 32
        case .bowling: return 30
        case .tennis: return 22
        case .curling: return 36
        case .custom: return 34
        }
    }

    /// Physics feel per ball -- heavier balls (bowling, curling) roll with more
    /// damping and less bounce; lighter balls (tennis) bounce more.
    var restitution: CGFloat {
        switch self {
        case .basketball: return 0.55
        case .soccer: return 0.45
        case .bowling: return 0.15
        case .tennis: return 0.6
        case .curling: return 0.1
        case .custom: return 0.5
        }
    }

    var friction: CGFloat {
        switch self {
        case .basketball: return 0.3
        case .soccer: return 0.25
        case .bowling: return 0.35
        case .tennis: return 0.25
        case .curling: return 0.02 // ice is slippery
        case .custom: return 0.2
        }
    }

    var linearDamping: CGFloat {
        switch self {
        case .basketball: return 0.4
        case .soccer: return 0.35
        case .bowling: return 0.6
        case .tennis: return 0.3
        case .curling: return 0.08 // glides much further per tilt
        case .custom: return 0.35
        }
    }

    /// Cycle to the next ball in the list (used by the switch button).
    func next() -> BallKind {
        let all = BallKind.allCases
        let i = (all.firstIndex(of: self) ?? 0)
        return all[(i + 1) % all.count]
    }
}
