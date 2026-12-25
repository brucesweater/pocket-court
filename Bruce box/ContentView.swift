import SwiftUI
import SpriteKit

struct ContentView: View {
    @StateObject private var game = GameState()
    @StateObject private var loc = Localizer()
    @StateObject private var boards = Leaderboards()

    @State private var showRanking = false
    @State private var showHandbook = false
    @State private var showSplash = true
    /// False until the first-launch feature guide has been dismissed. Persisted,
    /// so it never appears again after that.
    @AppStorage("onboardingSeen") private var onboardingSeen = false
    @Environment(\.scenePhase) private var scenePhase

    // Placeholder size: scaleMode .resizeFill makes SpriteKit match the real
    // view bounds once presented. (Avoids UIScreen.main, deprecated in iOS 26.)
    @State private var scene: GameScene = {
        let scene = GameScene(size: CGSize(width: 390, height: 844))
        scene.scaleMode = .resizeFill
        return scene
    }()

    /// True once every first-launch screen has been dealt with: the splash, the
    /// feature guide, the ranking-consent prompt, and — only if the player opted
    /// in — the name prompt. Used to hold back the court intro until the player
    /// is actually looking at the game.
    private var launchSequenceDone: Bool {
        !showSplash
            && onboardingSeen
            && boards.hasAnsweredConsent
            && (!boards.rankingsEnabled || boards.hasChosenName)
    }

    var body: some View {
        ZStack {
            SpriteView(scene: scene)
                .ignoresSafeArea()

            VStack {
                topBar
                comboIndicator
                effectBanner
                Spacer()
                bottomBar
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 24)

            if game.phase == .finished {
                resultsOverlay
                    .transition(.opacity.combined(with: .scale(scale: 0.92)))
            }

            if let introKind = game.introKind, launchSequenceDone {
                courtIntroOverlay(for: introKind)
                    .transition(.opacity.combined(with: .scale(scale: 0.94)))
            }

            if showRanking {
                RankingView(boards: boards,
                            loc: loc,
                            bestScores: game.allBests,
                            initialKind: game.currentKind,
                            onClose: { showRanking = false })
                    .transition(.opacity)
            }

            if showHandbook {
                HandbookView(loc: loc, onClose: { showHandbook = false })
                    .transition(.opacity)
            }

            // Launch sequence, innermost first:
            //   splash -> feature guide -> ranking consent -> name -> game
            //
            // The name is only asked for when the player opted into world
            // rankings; declining skips it, since nothing is being published.
            if boards.rankingsEnabled, !boards.hasChosenName,
               boards.hasAnsweredConsent, onboardingSeen, !showSplash {
                NameEntryView(boards: boards, loc: loc)
                    .transition(.opacity)
                    .zIndex(80)
            }

            // Consent gate. Nothing is uploaded, and Game Center isn't even
            // signed into, until this has been answered (guideline 5.1.2).
            if !boards.hasAnsweredConsent, onboardingSeen, !showSplash {
                ConsentView(loc: loc,
                            onAccept: { boards.grantConsent() },
                            onDecline: { boards.declineConsent() })
                    .transition(.opacity)
                    .zIndex(85)
            }

            if !onboardingSeen, !showSplash {
                OnboardingView(loc: loc, onFinished: { onboardingSeen = true })
                    .transition(.opacity)
                    .zIndex(90)
            }

            // Opening animation covers everything until it hands off.
            if showSplash {
                SplashView(onFinished: { showSplash = false })
                    .transition(.opacity)
                    .zIndex(100)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: game.phase)
        .animation(.easeInOut(duration: 0.25), value: game.introKind)
        .animation(.easeInOut(duration: 0.2), value: showRanking)
        .animation(.easeInOut(duration: 0.2), value: showHandbook)
        .animation(.easeInOut(duration: 0.3), value: showSplash)
        .animation(.easeInOut(duration: 0.3), value: onboardingSeen)
        .animation(.easeInOut(duration: 0.25), value: boards.hasChosenName)
        .animation(.easeInOut(duration: 0.3), value: boards.consent)
        .animation(.spring(response: 0.3, dampingFraction: 0.6), value: game.combo)
        .animation(.easeInOut(duration: 0.20), value: game.effects)
        .background(Color.black)
        .onAppear {
            // The scene reports which kind of target was collected; GameState
            // decides the points and any power-up it triggers.
            scene.onScore = { variant in game.collect(variant) }
            // The speed goal steepens gravity while it's running.
            scene.speedBoostProvider = { game.speedBoostActive }
            boards.authenticate()
        }
        // Single-parameter form: works back to iOS 14 (the two-parameter
        // onChange(of:initial:_:) requires iOS 17).
        .onChange(of: game.phase) { phase in
            switch phase {
            case .playing:
                scene.startChallenge()
            case .idle:
                scene.stopChallenge()
            case .finished:
                scene.stopChallenge()
                // Queued locally first, so an offline run is never lost.
                boards.submit(score: game.score, for: game.currentKind)
            }
        }
        // Opting in later shouldn't mean starting from zero: once the player says
        // yes, the bests they already earned locally are submitted. Opting out
        // does the reverse, and Leaderboards discards the queue.
        .onChange(of: boards.consent) { consent in
            guard consent == .granted else { return }
            resubmitLocalBests()
        }
        // Also on every successful sign-in, not just when consent changes. The
        // board can legitimately be missing a score the device still knows about:
        // a reinstall, a new phone, a signed-out spell, or scores cleared server
        // side. Submitting only on a NEW personal best would leave those players
        // invisible on the leaderboard until they beat themselves.
        .onChange(of: boards.isAuthenticated) { authenticated in
            if authenticated { resubmitLocalBests() }
        }
        .onChange(of: scenePhase) { phase in
            switch phase {
            case .active:
                scene.resumeSystems()
                // Returning to the app is the most likely moment for a connection
                // to be back, so retry anything still owed to Game Center.
                Task { await boards.flushPending() }

            case .background:
                // Only on a genuine background. `.inactive` fires for things that
                // aren't the player leaving -- a call banner, Control Center, the
                // Game Center sign-in sheet -- and ending a run on those would
                // kill it mid-play for no reason.
                scene.suspendSystems()
                if game.phase == .playing { game.endRun() }

            case .inactive:
                break

            @unknown default:
                break
            }
        }
    }

    // MARK: - Top bar

    private var topBar: some View {
        HStack {
            if game.phase == .playing {
                statChip(label: loc.t(.time), value: "\(game.timeRemaining)")
                Spacer()
                statChip(label: loc.t(.score), value: "\(game.score)")
            } else {
                languageMenu
                Spacer()
                handbookButton
                rankingButton
                statChip(label: loc.t(.best), value: "\(game.bestScore)")
            }
        }
    }

    private var rankingButton: some View {
        Button(action: { showRanking = true }) {
            Image(systemName: "trophy.fill")
                .font(.system(size: 15))
                .padding(11)
                .background(.ultraThinMaterial, in: Circle())
                .foregroundStyle(Color(red: 1.0, green: 0.82, blue: 0.30))
        }
        .buttonStyle(.plain)
    }

    private var handbookButton: some View {
        Button(action: { showHandbook = true }) {
            Image(systemName: "book.fill")
                .font(.system(size: 14))
                .padding(11)
                .background(.ultraThinMaterial, in: Circle())
                .foregroundStyle(.white.opacity(0.85))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Combo indicator

    @ViewBuilder
    private var comboIndicator: some View {
        // Only worth showing once a chain is actually building.
        if game.phase == .playing, game.combo >= 2 {
            VStack(spacing: 5) {
                HStack(spacing: 5) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 13))
                    Text("\(game.combo)×")
                        .font(.system(size: 19, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                    Text(loc.t(.comboLabel))
                        .font(.system(size: 10, weight: .bold))
                        .opacity(0.75)
                }
                .foregroundStyle(comboTint)

                // Drains over GameState.comboWindow (2 seconds).
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.18))
                        Capsule()
                            .fill(comboTint)
                            .frame(width: geo.size.width * comboFraction)
                    }
                }
                .frame(height: 3)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .frame(width: 150)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 15))
            .transition(.scale(scale: 0.85).combined(with: .opacity))
        }
    }

    private var comboFraction: CGFloat {
        CGFloat(max(0, min(1, game.comboTimeLeft / GameState.comboWindow)))
    }

    /// Runs orange to red as the chain gets longer.
    private var comboTint: Color {
        let heat = min(1.0, Double(game.combo - 2) / 8.0)
        return Color(red: 1.0, green: 0.62 - heat * 0.42, blue: 0.18 - heat * 0.10)
    }

    private func statChip(label: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.white.opacity(0.65))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(value)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .monospacedDigit()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, in: Capsule())
    }

    // MARK: - Active power-up banner

    @ViewBuilder
    private var effectBanner: some View {
        if !game.effects.isEmpty {
            HStack(spacing: 8) {
                ForEach(Array(game.effects.enumerated()), id: \.offset) { _, effect in
                    switch effect {
                    case .speed(let remaining):
                        effectPill(icon: "hare.fill",
                                   text: loc.t(.effectSpeed),
                                   seconds: remaining,
                                   tint: Color(red: 1.0, green: 0.55, blue: 0.15))
                    case .goldRush(let remaining):
                        effectPill(icon: "sparkles",
                                   text: loc.t(.effectGoldRush),
                                   seconds: remaining,
                                   tint: Color(red: 1.0, green: 0.84, blue: 0.28))
                    }
                }
            }
            .padding(.top, 8)
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }

    private func effectPill(icon: String, text: String, seconds: Int, tint: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
            Text(text)
                .fontWeight(.bold)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text("\(seconds)s")
                .monospacedDigit()
                .opacity(0.8)
        }
        .font(.system(size: 12))
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(tint.opacity(0.9), in: Capsule())
        .foregroundStyle(.black.opacity(0.85))
    }

    // MARK: - Language picker

    private var languageMenu: some View {
        Menu {
            Picker(loc.t(.language), selection: $loc.language) {
                ForEach(Language.allCases) { lang in
                    Text("\(lang.flag)  \(lang.nativeName)").tag(lang)
                }
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "globe")
                Text(loc.language.nativeName)
                    .fontWeight(.medium)
                    .lineLimit(1)
            }
            .font(.system(size: 14))
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial, in: Capsule())
            .foregroundStyle(.white)
        }
    }

    // MARK: - Bottom bar

    private var bottomBar: some View {
        HStack(spacing: 12) {
            Button(action: switchBall) {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                    Text(loc.ballName(game.currentKind))
                        .fontWeight(.semibold)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(.ultraThinMaterial, in: Capsule())
                .foregroundStyle(.white)
            }
            .buttonStyle(.plain)

            if game.phase == .playing {
                Button(action: { game.returnToFreePlay() }) {
                    Text(loc.t(.stop))
                        .fontWeight(.semibold)
                        .lineLimit(1)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(.ultraThinMaterial, in: Capsule())
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
            } else {
                Button(action: { game.startRun() }) {
                    HStack(spacing: 6) {
                        Image(systemName: "timer")
                        Text(loc.t(.challenge))
                            .fontWeight(.semibold)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .background(Color.accentColor.opacity(0.9), in: Capsule())
                    .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - First-visit court introduction

    private func courtIntroOverlay(for kind: BallKind) -> some View {
        // Ordinary targets exist on every court, so list them first, then
        // whatever specials this court has unlocked (inherited plus its own).
        let goals: [TargetVariant] = [.normal] + TargetVariant.unlockedSpecials(for: kind)

        return ZStack {
            Color.black.opacity(0.6).ignoresSafeArea()

            VStack(spacing: 0) {
                VStack(spacing: 6) {
                    Text(loc.ballName(kind))
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text(loc.t(.introTitle))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.8))
                    Text(loc.t(.introSubtitle))
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.55))
                        .multilineTextAlignment(.center)
                        .padding(.top, 2)
                }
                .padding(.bottom, 18)

                ScrollView {
                    VStack(spacing: 14) {
                        ForEach(Array(goals.enumerated()), id: \.offset) { _, goal in
                            goalRow(goal, kind: kind)
                        }
                    }
                }
                .frame(maxHeight: 340)

                Button(action: { game.dismissIntro() }) {
                    Text(loc.t(.introButton))
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(Color.accentColor, in: Capsule())
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
                .padding(.top, 18)
            }
            .padding(26)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28))
            .padding(.horizontal, 26)
        }
    }

    private func goalRow(_ goal: TargetVariant, kind: BallKind) -> some View {
        HStack(alignment: .top, spacing: 13) {
            ZStack {
                Circle()
                    .fill(Color(goal.color(for: kind)).opacity(0.22))
                    .frame(width: 40, height: 40)
                Image(systemName: goal.symbolName)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color(goal.color(for: kind)))
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(loc.goalName(goal))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                Text(loc.goalDetail(goal))
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.65))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }

    // MARK: - Results

    private var resultsOverlay: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()

            VStack(spacing: 16) {
                Text(game.didSetRecord ? loc.t(.newBest) : loc.t(.timesUp))
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)

                Text("\(game.score)")
                    .font(.system(size: 64, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .monospacedDigit()

                Text(loc.t(.targetsSubtitle))
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.7))
                    .multilineTextAlignment(.center)

                Text("\(loc.t(.best)): \(game.bestScore) — \(loc.ballName(game.currentKind))")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.55))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                HStack(spacing: 12) {
                    Button(action: { game.startRun() }) {
                        Text(loc.t(.playAgain))
                            .fontWeight(.semibold)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 12)
                            .background(Color.accentColor, in: Capsule())
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)

                    Button(action: { game.returnToFreePlay() }) {
                        Text(loc.t(.freePlay))
                            .fontWeight(.semibold)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 12)
                            .background(.ultraThinMaterial, in: Capsule())
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 4)
            }
            .padding(32)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28))
            .padding(.horizontal, 32)
        }
    }

    /// Pushes every stored personal best up to Game Center. Cheap and idempotent:
    /// the boards are "Best Score", so re-sending a score already on the board is
    /// a no-op, and Leaderboards ignores the call entirely without consent.
    private func resubmitLocalBests() {
        for (kind, best) in game.allBests where best > 0 {
            boards.submit(score: best, for: kind)
        }
    }

    private func switchBall() {
        let next = game.currentKind.next()
        game.select(next)
        scene.switchTo(next)
    }
}

#Preview {
    ContentView()
}
