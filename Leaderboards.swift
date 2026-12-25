import Foundation
import GameKit
import SwiftUI
import Combine   // required for @Published / ObservableObject

/// Whether the player has agreed to their scores being uploaded to the public
/// world leaderboards.
///
/// This gate exists because App Review guideline 5.1.2 requires explicit,
/// informed consent *before* any score leaves the device. Nothing is uploaded,
/// and Game Center is not even signed into, until this is `.granted`.
enum RankingConsent: String {
    /// The player hasn't been asked yet — the consent screen is still due.
    case unasked
    /// The player agreed. Scores may be submitted.
    case granted
    /// The player declined. Nothing is ever uploaded, and the game plays on
    /// with local best scores only.
    case denied
}

/// Game Center leaderboards -- one per court -- plus the locally stored display
/// name the player chooses on first launch.
///
/// Everything here degrades gracefully: if the player declines world rankings,
/// declines Game Center, is offline, or signs out, the game keeps working and
/// simply shows local bests with no world rank.
@MainActor
final class Leaderboards: ObservableObject {

    /// Leaderboard IDs. These must match exactly what you create in
    /// App Store Connect (see GAMECENTER-SETUP.md).
    static func leaderboardID(for kind: BallKind) -> String {
        switch kind {
        case .basketball: return "pocketcourt.basketball"
        case .soccer:     return "pocketcourt.soccer"
        case .bowling:    return "pocketcourt.bowling"
        case .tennis:     return "pocketcourt.tennis"
        case .curling:    return "pocketcourt.curling"
        case .custom:     return "pocketcourt.brucegao"
        }
    }

    // MARK: - Published state

    /// The player's answer to the world-rankings consent prompt.
    @Published private(set) var consent: RankingConsent = .unasked

    /// True once Game Center has a signed-in player.
    @Published private(set) var isAuthenticated = false

    /// The player's chosen display name. Nil means the first-launch prompt
    /// hasn't been answered yet.
    @Published private(set) var playerName: String?

    /// World rank per court, filled in as fetches complete. Nil = unknown.
    @Published private(set) var worldRank: [BallKind: Int] = [:]

    /// Total players on each court's leaderboard, for "12th of 3,481".
    @Published private(set) var worldTotal: [BallKind: Int] = [:]

    /// Top entries per court, for the ranking sheet.
    @Published private(set) var topEntries: [BallKind: [RankEntry]] = [:]

    /// Set when a fetch fails so the UI can explain itself instead of showing
    /// an empty list forever.
    @Published private(set) var lastErrorMessage: String?

    struct RankEntry: Identifiable {
        let id = UUID()
        let rank: Int
        let name: String
        let score: Int
        let isLocalPlayer: Bool
    }

    private static let nameKey = "playerDisplayName"
    private static let pendingKey = "pendingLeaderboardScores"
    private static let consentKey = "worldRankingConsent"

    /// Scores that haven't reached Game Center yet -- because the player was
    /// offline, not signed in, or the request failed. Keyed by leaderboard ID,
    /// holding the highest score still owed. Retried on sign-in and whenever the
    /// app returns to the foreground.
    ///
    /// Only ever written to when consent has been granted.
    private var pending: [String: Int] {
        get { UserDefaults.standard.dictionary(forKey: Self.pendingKey) as? [String: Int] ?? [:] }
        set { UserDefaults.standard.set(newValue, forKey: Self.pendingKey) }
    }

    /// True when at least one score is still waiting to be posted.
    @Published private(set) var hasPendingScores = false

    init() {
        playerName = UserDefaults.standard.string(forKey: Self.nameKey)
        if let saved = UserDefaults.standard.string(forKey: Self.consentKey),
           let value = RankingConsent(rawValue: saved) {
            consent = value
        }
        hasPendingScores = consent == .granted && !pending.isEmpty
    }

    // MARK: - Consent

    /// True once the player has answered the prompt either way.
    var hasAnsweredConsent: Bool { consent != .unasked }

    /// True when scores are allowed to leave the device.
    var rankingsEnabled: Bool { consent == .granted }

    /// The player opted in. Only now does Game Center sign-in begin.
    func grantConsent() {
        consent = .granted
        UserDefaults.standard.set(RankingConsent.granted.rawValue, forKey: Self.consentKey)
        authenticate()
    }

    /// The player opted out — now, or later from the rankings sheet.
    ///
    /// Anything already queued locally is discarded rather than held, so opting
    /// out means no score can ever be uploaded, including old ones.
    func declineConsent() {
        consent = .denied
        UserDefaults.standard.set(RankingConsent.denied.rawValue, forKey: Self.consentKey)
        discardQueuedScores()
        isAuthenticated = false
        lastErrorMessage = nil
    }

    /// Wipes the local upload queue and any fetched world data.
    private func discardQueuedScores() {
        UserDefaults.standard.removeObject(forKey: Self.pendingKey)
        hasPendingScores = false
        worldRank = [:]
        worldTotal = [:]
        topEntries = [:]
    }

    // MARK: - Player name

    var hasChosenName: Bool { playerName?.isEmpty == false }

    func setPlayerName(_ raw: String) {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let clipped = String(trimmed.prefix(16))
        guard !clipped.isEmpty else { return }
        playerName = clipped
        UserDefaults.standard.set(clipped, forKey: Self.nameKey)
    }

    // MARK: - Authentication

    /// Kicks off Game Center sign-in. Safe to call on every launch: Game Center
    /// handles its own UI and remembers the player's choice.
    ///
    /// No-ops unless the player has consented to world rankings, so a player who
    /// declined is never shown a Game Center prompt at all.
    ///
    /// GameKit does not promise which thread `authenticateHandler` runs on, and
    /// everything it touches here (published state, UIKit presentation) is main
    /// actor work, so the body hops to the main actor rather than assuming.
    func authenticate() {
        guard consent == .granted else { return }

        GKLocalPlayer.local.authenticateHandler = { viewController, error in
            Task { @MainActor [weak self] in
                guard let self else { return }

                // The player may have opted out between the call and the callback.
                guard self.consent == .granted else { return }

                if let viewController {
                    // Game Center wants to present its sign-in screen.
                    Self.present(viewController)
                    return
                }

                if let error {
                    self.isAuthenticated = false
                    self.lastErrorMessage = error.localizedDescription
                    return
                }

                self.isAuthenticated = GKLocalPlayer.local.isAuthenticated
                if self.isAuthenticated {
                    self.lastErrorMessage = nil
                    // Anything played offline or before signing in goes up now.
                    await self.flushPending()
                }
            }
        }
    }

    /// Finds the top-most view controller to present Game Center's sign-in UI.
    private static func present(_ viewController: UIViewController) {
        guard let scene = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .first(where: { $0.activationState == .foregroundActive }),
              var top = scene.keyWindow?.rootViewController else { return }
        while let presented = top.presentedViewController { top = presented }
        top.present(viewController, animated: true)
    }

    /// Game Center's own alias, useful as a default in the name prompt.
    var suggestedName: String {
        guard consent == .granted else { return "" }
        let alias = GKLocalPlayer.local.alias
        return alias.isEmpty ? "" : alias
    }

    // MARK: - Submitting

    /// Records a finished run and tries to post it.
    ///
    /// Does nothing at all without consent -- the score isn't sent, and isn't
    /// even queued for later.
    ///
    /// With consent, the score is written to the pending store FIRST, so a run
    /// played offline is never lost: it's posted the next time the app has both
    /// a connection and an authenticated player.
    func submit(score: Int, for kind: BallKind) {
        guard consent == .granted else { return }
        guard score > 0 else { return }
        let id = Self.leaderboardID(for: kind)

        // Keep only the highest score owed per board; the leaderboards are
        // configured as "Best Score", so posting a later, lower run is pointless.
        var queue = pending
        if score > (queue[id] ?? 0) {
            queue[id] = score
            pending = queue
            hasPendingScores = true
        }

        Task { await flushPending(refreshing: kind) }
    }

    /// Attempts to post everything owed. Safe to call often -- it's a no-op when
    /// there's no consent, nothing queued, or nobody signed in.
    func flushPending(refreshing kind: BallKind? = nil) async {
        guard consent == .granted, isAuthenticated else { return }
        let queue = pending
        guard !queue.isEmpty else {
            hasPendingScores = false
            return
        }

        var stillOwed = queue
        for (id, score) in queue {
            do {
                try await GKLeaderboard.submitScore(
                    score,
                    context: 0,
                    player: GKLocalPlayer.local,
                    leaderboardIDs: [id]
                )
                stillOwed.removeValue(forKey: id)
            } catch {
                // Leave it queued and try again later.
                lastErrorMessage = error.localizedDescription
            }
        }

        pending = stillOwed
        hasPendingScores = !stillOwed.isEmpty

        if stillOwed.isEmpty { lastErrorMessage = nil }
        if let kind { await refresh(kind) }
    }

    // MARK: - Fetching

    /// Loads the player's rank and the top entries for one court.
    func refresh(_ kind: BallKind) async {
        guard consent == .granted, isAuthenticated else { return }
        let id = Self.leaderboardID(for: kind)

        do {
            let boards = try await GKLeaderboard.loadLeaderboards(IDs: [id])
            guard let board = boards.first else { return }

            // The local player's own standing.
            let (localEntry, _) = try await board.loadEntries(
                for: [GKLocalPlayer.local],
                timeScope: .allTime
            )
            if let localEntry {
                worldRank[kind] = localEntry.rank
            }

            // Top of the board.
            let (_, entries, total) = try await board.loadEntries(
                for: .global,
                timeScope: .allTime,
                range: NSRange(location: 1, length: 25)
            )
            worldTotal[kind] = total
            topEntries[kind] = entries.map { entry in
                RankEntry(
                    rank: entry.rank,
                    name: entry.player.displayName,
                    score: entry.score,
                    isLocalPlayer: entry.player.gamePlayerID == GKLocalPlayer.local.gamePlayerID
                )
            }
            lastErrorMessage = nil
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    /// Loads standings for every court -- used when opening the ranking sheet.
    func refreshAll() async {
        guard consent == .granted else { return }
        for kind in BallKind.allCases {
            await refresh(kind)
        }
    }
}
