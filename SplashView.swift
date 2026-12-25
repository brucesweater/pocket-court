import SwiftUI

/// Opening animation, about 2.4 seconds:
///
///  1. Court lines draw themselves onto a dark floor.
///  2. A gold ball rolls in from the left, banks off the right wall, and settles
///     in the centre, spinning as it goes.
///  3. The title rises letter by letter.
///  4. A gold shockwave pushes out from the ball and the whole thing fades away.
///
/// Tap anywhere to skip.
struct SplashView: View {
    let onFinished: () -> Void

    @State private var courtProgress: CGFloat = 0
    @State private var centreCircle: CGFloat = 0
    @State private var ballX: CGFloat = -0.75      // fraction of width from centre
    @State private var ballSpin: Double = 0
    @State private var ballScale: CGFloat = 0.7
    @State private var letterProgress: Int = 0
    @State private var subtitleShown = false
    @State private var shockwave: CGFloat = 0
    @State private var shockwaveOpacity: Double = 0
    @State private var fadingOut = false
    @State private var finished = false

    private let title = Array("POCKET COURT")
    private let gold = Color(red: 1.0, green: 0.84, blue: 0.28)

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack {
                background

                courtLines(width: w, height: h)

                shockwaveRing(width: w)

                ball(width: w)

                VStack(spacing: 10) {
                    titleRow
                    subtitle
                }
                .offset(y: h * 0.22)
            }
            .frame(width: w, height: h)
            .opacity(fadingOut ? 0 : 1)
            .animation(.easeOut(duration: 0.45), value: fadingOut)
        }
        .ignoresSafeArea()
        .contentShape(Rectangle())
        .onTapGesture { finish() }
        .onAppear(perform: run)
    }

    // MARK: - Layers

    private var background: some View {
        ZStack {
            Color(red: 0.04, green: 0.05, blue: 0.07)
            // Faint warm glow behind the ball's resting place.
            RadialGradient(
                colors: [gold.opacity(0.16), .clear],
                center: .center,
                startRadius: 0,
                endRadius: 260
            )
        }
    }

    /// The court boundary and centre circle, drawn on with a trim animation.
    private func courtLines(width w: CGFloat, height h: CGFloat) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22)
                .trim(from: 0, to: courtProgress)
                .stroke(gold.opacity(0.55), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                .frame(width: w - 44, height: h - 120)

            Circle()
                .trim(from: 0, to: centreCircle)
                .stroke(gold.opacity(0.35), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                .frame(width: w * 0.44, height: w * 0.44)
                .rotationEffect(.degrees(-90))

            // Halfway line, growing outward from the middle.
            Rectangle()
                .fill(gold.opacity(0.22))
                .frame(width: (w - 44) * courtProgress, height: 1)
        }
    }

    private func ball(width w: CGFloat) -> some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color(white: 0.42), Color(white: 0.10), Color(white: 0.03)],
                        center: UnitPoint(x: 0.35, y: 0.30),
                        startRadius: 2,
                        endRadius: 46
                    )
                )

            // Gold rings, so it reads as the signature ball.
            Circle().stroke(gold.opacity(0.9), lineWidth: 2)
                .scaleEffect(y: 0.32)
            Circle().stroke(gold.opacity(0.55), lineWidth: 1.5)
                .scaleEffect(x: 0.36)

            Circle()
                .fill(gold)
                .frame(width: 26, height: 26)
            Text("BG")
                .font(.system(size: 11, weight: .black, design: .rounded))
                .foregroundStyle(Color(red: 0.05, green: 0.06, blue: 0.08))

            Circle()
                .strokeBorder(Color.black.opacity(0.5), lineWidth: 1.2)
        }
        .frame(width: 72, height: 72)
        .rotationEffect(.degrees(ballSpin))
        .scaleEffect(ballScale)
        .offset(x: w * ballX)
        .shadow(color: gold.opacity(0.35), radius: 18)
    }

    private func shockwaveRing(width w: CGFloat) -> some View {
        Circle()
            .stroke(gold, lineWidth: 3)
            .frame(width: 72, height: 72)
            .scaleEffect(shockwave)
            .opacity(shockwaveOpacity)
    }

    private var titleRow: some View {
        HStack(spacing: 1) {
            ForEach(Array(title.enumerated()), id: \.offset) { index, character in
                Text(character == " " ? "\u{2009}" : String(character))
                    .font(.system(size: 27, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .opacity(index < letterProgress ? 1 : 0)
                    .offset(y: index < letterProgress ? 0 : 14)
                    .animation(.spring(response: 0.34, dampingFraction: 0.7), value: letterProgress)
            }
        }
    }

    private var subtitle: some View {
        Text("TILT · ROLL · SCORE")
            .font(.system(size: 10, weight: .semibold))
            .tracking(4)
            .foregroundStyle(gold.opacity(0.75))
            .opacity(subtitleShown ? 1 : 0)
            .animation(.easeOut(duration: 0.5), value: subtitleShown)
    }

    // MARK: - Timeline

    private func run() {
        // 1. Court draws itself.
        withAnimation(.easeInOut(duration: 0.75)) { courtProgress = 1 }
        withAnimation(.easeInOut(duration: 0.7).delay(0.3)) { centreCircle = 1 }

        // 2. Ball rolls in, overshoots to the right, then settles centre.
        withAnimation(.easeIn(duration: 0.55).delay(0.25)) {
            ballX = 0.30
            ballScale = 1.0
        }
        withAnimation(.linear(duration: 1.05).delay(0.25)) { ballSpin = 430 }
        withAnimation(.spring(response: 0.62, dampingFraction: 0.55).delay(0.82)) {
            ballX = 0
        }

        // 3. Title letters, one every 45 ms.
        for index in 1...title.count {
            schedule(1.05 + Double(index) * 0.045) { letterProgress = index }
        }
        schedule(1.05 + Double(title.count) * 0.045 + 0.12) { subtitleShown = true }

        // 4. Shockwave, then fade out.
        schedule(1.70) {
            shockwaveOpacity = 0.85
            withAnimation(.easeOut(duration: 0.7)) {
                shockwave = 7.0
                shockwaveOpacity = 0
            }
        }
        schedule(2.05) { fadingOut = true }
        schedule(2.45) { finish() }
    }

    private func schedule(_ delay: Double, _ work: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    /// Guarded so tapping to skip can't fire the handoff twice.
    private func finish() {
        guard !finished else { return }
        finished = true
        fadingOut = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) { onFinished() }
    }
}

#Preview {
    SplashView(onFinished: {})
}
