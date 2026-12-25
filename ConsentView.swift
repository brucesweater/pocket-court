import SwiftUI

/// Asks the player, before anything is ever uploaded, whether they want to take
/// part in the public world leaderboards.
///
/// Required by App Review guideline 5.1.2: a score is personal data once it is
/// attached to a name on a public board, so the player has to opt in knowingly
/// rather than have it happen silently at the end of their first run.
///
/// Shown once, after the feature guide. The answer is stored and can be changed
/// at any time from the rankings sheet.
struct ConsentView: View {
    @ObservedObject var loc: Localizer
    let onAccept: () -> Void
    let onDecline: () -> Void

    private let gold = Color(red: 1.0, green: 0.84, blue: 0.28)

    /// ⚠️ REPLACE THIS with your own privacy policy URL — the same one entered in
    /// App Store Connect. The reviewer checks that this opens the real policy.
    private static let privacyPolicyURL = URL(
        string: "https://sites.google.com/view/pocketcourt-privacy"
    )

    var body: some View {
        ZStack {
            Color(red: 0.04, green: 0.05, blue: 0.07).ignoresSafeArea()

            ScrollView {
                VStack(spacing: 0) {
                    icon
                        .padding(.top, 46)
                        .padding(.bottom, 30)

                    Text(loc.t(.consentTitle))
                        .font(.system(size: 25, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 28)

                    Text(loc.t(.consentIntro))
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.72))
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 12)
                        .padding(.horizontal, 30)

                    VStack(alignment: .leading, spacing: 14) {
                        point("arrow.up.circle.fill", loc.t(.consentPoint1), gold)
                        point("person.crop.circle.fill", loc.t(.consentPoint2), gold)
                        point("lock.fill", loc.t(.consentPoint3), gold)
                    }
                    .padding(18)
                    .background(Color.white.opacity(0.06),
                                in: RoundedRectangle(cornerRadius: 18))
                    .padding(.top, 26)
                    .padding(.horizontal, 26)

                    Text(loc.t(.consentNote))
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.48))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 16)
                        .padding(.horizontal, 32)

                    if let url = Self.privacyPolicyURL {
                        Link(destination: url) {
                            Text(loc.t(.consentPolicyLink))
                                .font(.system(size: 12, weight: .semibold))
                                .underline()
                                .foregroundStyle(gold.opacity(0.85))
                        }
                        .padding(.top, 8)
                    }

                    buttons
                        .padding(.top, 28)
                        .padding(.horizontal, 28)
                        .padding(.bottom, 40)
                }
            }
        }
    }

    // MARK: - Pieces

    private var icon: some View {
        ZStack {
            Circle()
                .fill(gold.opacity(0.13))
                .frame(width: 108, height: 108)
            Circle()
                .stroke(gold.opacity(0.32), lineWidth: 1.5)
                .frame(width: 108, height: 108)
            Image(systemName: "globe")
                .font(.system(size: 44, weight: .medium))
                .foregroundStyle(gold)
        }
    }

    private func point(_ symbol: String, _ text: String, _ tint: Color) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 20)
            Text(text)
                .font(.system(size: 13.5))
                .foregroundStyle(.white.opacity(0.82))
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(2)
            Spacer(minLength: 0)
        }
    }

    private var buttons: some View {
        VStack(spacing: 11) {
            Button(action: onAccept) {
                Text(loc.t(.consentAccept))
                    .font(.system(size: 16, weight: .semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(gold, in: Capsule())
                    .foregroundStyle(Color(red: 0.05, green: 0.06, blue: 0.08))
            }
            .buttonStyle(.plain)

            Button(action: onDecline) {
                Text(loc.t(.consentDecline))
                    .font(.system(size: 15, weight: .medium))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.white.opacity(0.10), in: Capsule())
                    .foregroundStyle(.white.opacity(0.85))
            }
            .buttonStyle(.plain)
        }
    }
}

#Preview {
    ConsentView(loc: Localizer(), onAccept: {}, onDecline: {})
}
