import SwiftUI

/// The in-app manual: how to play, every court, every goal type, combos,
/// rankings, and a closing quote.
struct HandbookView: View {
    @ObservedObject var loc: Localizer
    let onClose: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.72).ignoresSafeArea()

            VStack(spacing: 0) {
                header

                ScrollView {
                    VStack(alignment: .leading, spacing: 26) {
                        section(loc.t(.hbHowTitle), icon: "iphone.radiowaves.left.and.right") {
                            body(loc.t(.hbHowBody))
                        }

                        section(loc.t(.hbCourtsTitle), icon: "square.grid.2x2.fill") {
                            body(loc.t(.hbCourtsBody))
                            VStack(spacing: 10) {
                                ForEach(BallKind.allCases) { kind in
                                    courtRow(kind)
                                }
                            }
                            .padding(.top, 4)
                        }

                        section(loc.t(.hbGoalsTitle), icon: "target") {
                            body(loc.t(.hbGoalsBody))
                            VStack(spacing: 10) {
                                ForEach(Array(allGoals.enumerated()), id: \.offset) { _, goal in
                                    goalRow(goal)
                                }
                            }
                            .padding(.top, 4)
                        }

                        section(loc.t(.hbComboTitle), icon: "flame.fill") {
                            body(loc.t(.hbComboBody))
                            comboLadder
                        }

                        section(loc.t(.hbRankingsTitle), icon: "trophy.fill") {
                            body(loc.t(.hbRankingsBody))
                        }

                        closingQuote
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 8)
                    .padding(.bottom, 28)
                }

                closeButton
            }
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28))
            .padding(.horizontal, 16)
            .padding(.vertical, 44)
        }
    }

    /// Every goal type, in the order they unlock across the courts.
    private var allGoals: [TargetVariant] {
        [.normal] + TargetVariant.unlockedSpecials(for: .custom) + [.goldToken]
    }

    // MARK: - Pieces

    private var header: some View {
        VStack(spacing: 3) {
            Text("Pocket Court")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white.opacity(0.5))
            Text(loc.t(.handbookTitle))
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
        }
        .padding(.top, 22)
        .padding(.bottom, 14)
    }

    private func section<Content: View>(_ title: String,
                                         icon: String,
                                         @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color(red: 1.0, green: 0.82, blue: 0.30))
                Text(title)
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }
            content()
        }
    }

    private func body(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 14))
            .foregroundStyle(.white.opacity(0.75))
            .fixedSize(horizontal: false, vertical: true)
            .lineSpacing(3)
    }

    private func courtRow(_ kind: BallKind) -> some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color(TargetVariant.normal.color(for: kind)).opacity(0.20))
                    .frame(width: 34, height: 34)
                Text("\(index(of: kind))")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(TargetVariant.normal.color(for: kind)))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(loc.ballName(kind))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Text(loc.courtDetail(kind))
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.6))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(11)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 13))
    }

    private func index(of kind: BallKind) -> Int {
        (BallKind.allCases.firstIndex(of: kind) ?? 0) + 1
    }

    private func goalRow(_ goal: TargetVariant) -> some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color(goal.color(for: .custom)).opacity(0.20))
                    .frame(width: 34, height: 34)
                Image(systemName: goal.symbolName)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color(goal.color(for: .custom)))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(loc.goalName(goal))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Text(loc.goalDetail(goal))
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.6))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(11)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 13))
    }

    /// Visual ladder showing what an ordinary chain is worth.
    private var comboLadder: some View {
        HStack(spacing: 6) {
            ForEach(Array([1, 2, 3, 4, 5].enumerated()), id: \.offset) { i, value in
                VStack(spacing: 3) {
                    Text("×\(i + 1)")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.45))
                    Text("\(value)")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(Color(red: 1.0, green: 0.55 + Double(i) * 0.05, blue: 0.20))
                        .monospacedDigit()
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 11))
            }
        }
        .padding(.top, 6)
    }

    private var closingQuote: some View {
        VStack(spacing: 10) {
            Rectangle()
                .fill(Color(red: 1.0, green: 0.82, blue: 0.30).opacity(0.35))
                .frame(width: 44, height: 1)

            Text("\u{201C}\(loc.t(.quote))\u{201D}")
                .font(.system(size: 16, weight: .medium, design: .serif))
                .italic()
                .foregroundStyle(.white.opacity(0.9))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            Text("— \(loc.t(.quoteAuthor))")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color(red: 1.0, green: 0.82, blue: 0.30).opacity(0.8))
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 12)
        .padding(.bottom, 4)
    }

    private var closeButton: some View {
        Button(action: onClose) {
            Text(loc.t(.rankingClose))
                .fontWeight(.semibold)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(Color.white.opacity(0.14), in: Capsule())
                .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 22)
        .padding(.bottom, 20)
    }
}
