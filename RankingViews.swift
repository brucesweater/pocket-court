import SwiftUI

/// First-launch prompt asking the player to pick a name for the leaderboards.
struct NameEntryView: View {
    @ObservedObject var boards: Leaderboards
    @ObservedObject var loc: Localizer

    @State private var draft: String = ""
    @FocusState private var focused: Bool

    var body: some View {
        ZStack {
            Color.black.opacity(0.65).ignoresSafeArea()

            VStack(spacing: 18) {
                Image(systemName: "trophy.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(Color(red: 1.0, green: 0.82, blue: 0.30))

                VStack(spacing: 6) {
                    Text(loc.t(.welcomeTitle))
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                    Text(loc.t(.welcomeSubtitle))
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.65))
                        .multilineTextAlignment(.center)
                }

                TextField(loc.t(.namePlaceholder), text: $draft)
                    .textFieldStyle(.plain)
                    .font(.system(size: 17, weight: .medium, design: .rounded))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.vertical, 12)
                    .padding(.horizontal, 16)
                    .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
                    .focused($focused)
                    .submitLabel(.done)
                    .onSubmit(commit)
                    // 16 characters keeps names readable in the ranking rows.
                    .onChange(of: draft) { value in
                        if value.count > 16 { draft = String(value.prefix(16)) }
                    }

                Button(action: commit) {
                    Text(loc.t(.nameContinue))
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(
                            draft.trimmingCharacters(in: .whitespaces).isEmpty
                                ? Color.gray.opacity(0.4)
                                : Color.accentColor,
                            in: Capsule()
                        )
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
                .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(28)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28))
            .padding(.horizontal, 32)
        }
        .onAppear {
            // Prefill with the Game Center alias when there is one.
            if draft.isEmpty { draft = boards.suggestedName }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { focused = true }
        }
    }

    private func commit() {
        boards.setPlayerName(draft)
    }
}

/// Per-court rankings: the player's own best, their world position, and the
/// top of each board.
struct RankingView: View {
    @ObservedObject var boards: Leaderboards
    @ObservedObject var loc: Localizer
    let bestScores: [BallKind: Int]
    /// The court currently in play, so the sheet opens on the board the player
    /// actually cares about rather than always starting at Basketball.
    let initialKind: BallKind
    let onClose: () -> Void

    @State private var selected: BallKind?
    @State private var isLoading = false

    /// Falls back to `initialKind` until the player taps a different court.
    private var current: BallKind { selected ?? initialKind }

    var body: some View {
        ZStack {
            Color.black.opacity(0.65).ignoresSafeArea()

            VStack(spacing: 0) {
                header
                courtPicker
                Divider().overlay(Color.white.opacity(0.15)).padding(.vertical, 10)
                standings
                optOutButton
                closeButton
            }
            .padding(22)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28))
            .padding(.horizontal, 20)
        }
        .task { await reload() }
        // If the player opts in from inside this sheet, Game Center signs in a
        // moment later. Without this the board would sit on "No scores yet",
        // because the initial .task had already finished before sign-in landed.
        .onChange(of: boards.isAuthenticated) { authenticated in
            if authenticated { Task { await reload() } }
        }
    }

    private func reload() async {
        guard boards.rankingsEnabled else {
            isLoading = false
            return
        }
        isLoading = true
        await boards.refreshAll()
        isLoading = false
    }

    private var header: some View {
        VStack(spacing: 4) {
            Text(loc.t(.rankingTitle))
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            if let name = boards.playerName {
                Text(name)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.55))
            }
        }
        .padding(.bottom, 12)
    }

    private var courtPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(BallKind.allCases) { kind in
                    Button(action: { selected = kind }) {
                        Text(loc.ballName(kind))
                            .font(.system(size: 13, weight: .semibold))
                            .lineLimit(1)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 8)
                            .background(
                                current == kind ? Color.accentColor : Color.white.opacity(0.12),
                                in: Capsule()
                            )
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 2)
        }
    }

    private var standings: some View {
        VStack(spacing: 12) {
            // The player's own line, always shown.
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(loc.t(.rankingYourBest))
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.55))
                    Text("\(bestScores[current] ?? 0)")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .monospacedDigit()
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(loc.t(.rankingWorld))
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.55))
                    if let rank = boards.worldRank[current] {
                        HStack(spacing: 4) {
                            Text("#\(rank)")
                                .font(.system(size: 26, weight: .bold, design: .rounded))
                                .foregroundStyle(Color(red: 1.0, green: 0.82, blue: 0.30))
                                .monospacedDigit()
                            if let total = boards.worldTotal[current], total > 0 {
                                Text("\(loc.t(.rankingRankOf)) \(total)")
                                    .font(.caption2)
                                    .foregroundStyle(.white.opacity(0.45))
                            }
                        }
                    } else {
                        Text("—")
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.35))
                    }
                }
            }
            .padding(14)
            .background(Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 16))

            // The board itself.
            Group {
                if !boards.rankingsEnabled {
                    // The player opted out (or hasn't opted in). Explain, and
                    // offer a way in — this is the only route by which scores
                    // ever start being uploaded.
                    VStack(spacing: 12) {
                        message(loc.t(.rankingOptedOut))
                        Button(action: { boards.grantConsent() }) {
                            Text(loc.t(.rankingEnable))
                                .font(.system(size: 14, weight: .semibold))
                                .padding(.horizontal, 20)
                                .padding(.vertical, 11)
                                .background(Color.accentColor, in: Capsule())
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)
                        .padding(.bottom, 6)
                    }
                } else if !boards.isAuthenticated {
                    message(loc.t(.rankingSignedOut))
                } else if isLoading {
                    message(loc.t(.rankingLoading))
                } else if let entries = boards.topEntries[current], !entries.isEmpty {
                    ScrollView {
                        VStack(spacing: 6) {
                            ForEach(entries) { entry in
                                rankRow(entry)
                            }
                        }
                    }
                    .frame(maxHeight: 240)
                } else {
                    message(loc.t(.rankingNoScores))
                }
            }
        }
    }

    private func rankRow(_ entry: Leaderboards.RankEntry) -> some View {
        HStack(spacing: 12) {
            Text("\(entry.rank)")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(medalColor(entry.rank))
                .monospacedDigit()
                .frame(width: 30, alignment: .leading)

            Text(entry.name)
                .font(.system(size: 14, weight: entry.isLocalPlayer ? .bold : .regular))
                .foregroundStyle(.white.opacity(entry.isLocalPlayer ? 1.0 : 0.8))
                .lineLimit(1)

            Spacer(minLength: 8)

            Text("\(entry.score)")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
                .monospacedDigit()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(
            entry.isLocalPlayer ? Color.accentColor.opacity(0.25) : Color.white.opacity(0.06),
            in: RoundedRectangle(cornerRadius: 11)
        )
    }

    private func medalColor(_ rank: Int) -> Color {
        switch rank {
        case 1:  return Color(red: 1.00, green: 0.84, blue: 0.28)   // gold
        case 2:  return Color(white: 0.80)                          // silver
        case 3:  return Color(red: 0.80, green: 0.53, blue: 0.30)   // bronze
        default: return .white.opacity(0.45)
        }
    }

    private func message(_ text: String) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(.white.opacity(0.55))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 28)
    }

    /// Withdrawing consent, available whenever it's currently granted. Turning it
    /// off also discards anything still queued for upload.
    @ViewBuilder
    private var optOutButton: some View {
        if boards.rankingsEnabled {
            Button(action: { boards.declineConsent() }) {
                Text(loc.t(.rankingDisable))
                    .font(.system(size: 12))
                    .underline()
                    .foregroundStyle(.white.opacity(0.45))
            }
            .buttonStyle(.plain)
            .padding(.top, 14)
        }
    }

    private var closeButton: some View {
        Button(action: onClose) {
            Text(loc.t(.rankingClose))
                .fontWeight(.semibold)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color.white.opacity(0.14), in: Capsule())
                .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
        .padding(.top, 14)
    }
}
