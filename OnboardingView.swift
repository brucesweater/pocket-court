import SwiftUI

/// Shown once, the first time the app is opened after installing: a four-page
/// walkthrough of what the app can do. Swipe or tap Next; Skip jumps to the end.
///
/// Distinct from the two other explainers:
///  - this covers the app's *features*, once ever
///  - the court intro covers one court's *goal types*, once per court
///  - the handbook is the full reference, available any time
struct OnboardingView: View {
    @ObservedObject var loc: Localizer
    let onFinished: () -> Void

    @State private var page = 0

    private let gold = Color(red: 1.0, green: 0.84, blue: 0.28)

    private struct Page {
        let icon: String
        let title: LocKey
        let body: LocKey
        let tint: Color
    }

    private var pages: [Page] {
        [
            Page(icon: "iphone.radiowaves.left.and.right",
                 title: .onb1Title, body: .onb1Body,
                 tint: Color(red: 0.42, green: 0.78, blue: 1.0)),
            Page(icon: "arrow.triangle.2.circlepath",
                 title: .onb2Title, body: .onb2Body,
                 tint: Color(red: 0.75, green: 0.65, blue: 1.0)),
            Page(icon: "timer",
                 title: .onb3Title, body: .onb3Body,
                 tint: Color(red: 1.0, green: 0.55, blue: 0.20)),
            Page(icon: "trophy.fill",
                 title: .onb4Title, body: .onb4Body,
                 tint: gold)
        ]
    }

    private var isLastPage: Bool { page == pages.count - 1 }

    var body: some View {
        ZStack {
            Color(red: 0.04, green: 0.05, blue: 0.07).ignoresSafeArea()

            VStack(spacing: 0) {
                skipRow

                TabView(selection: $page) {
                    ForEach(Array(pages.enumerated()), id: \.offset) { index, item in
                        pageBody(item)
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                dots
                    .padding(.bottom, 22)

                advanceButton
                    .padding(.horizontal, 32)
                    .padding(.bottom, 34)
            }
        }
    }

    // MARK: - Pieces

    private var skipRow: some View {
        HStack {
            Spacer()
            Button(action: onFinished) {
                Text(loc.t(.onbSkip))
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.white.opacity(0.5))
            }
            .buttonStyle(.plain)
            .opacity(isLastPage ? 0 : 1)
            .animation(.easeInOut(duration: 0.2), value: isLastPage)
        }
        .padding(.horizontal, 24)
        .padding(.top, 18)
        .frame(height: 44)
    }

    private func pageBody(_ item: Page) -> some View {
        VStack(spacing: 0) {
            Spacer()

            ZStack {
                Circle()
                    .fill(item.tint.opacity(0.14))
                    .frame(width: 132, height: 132)
                Circle()
                    .stroke(item.tint.opacity(0.35), lineWidth: 1.5)
                    .frame(width: 132, height: 132)
                Image(systemName: item.icon)
                    .font(.system(size: 52, weight: .medium))
                    .foregroundStyle(item.tint)
            }
            .padding(.bottom, 38)

            Text(loc.t(item.title))
                .font(.system(size: 25, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
                .padding(.horizontal, 28)

            Text(loc.t(item.body))
                .font(.system(size: 15))
                .foregroundStyle(.white.opacity(0.7))
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 12)
                .padding(.horizontal, 34)

            Spacer()
            Spacer()
        }
    }

    private var dots: some View {
        HStack(spacing: 7) {
            ForEach(0..<pages.count, id: \.self) { index in
                Capsule()
                    .fill(index == page ? gold : Color.white.opacity(0.22))
                    .frame(width: index == page ? 20 : 7, height: 7)
                    .animation(.spring(response: 0.32, dampingFraction: 0.75), value: page)
            }
        }
    }

    private var advanceButton: some View {
        Button(action: advance) {
            Text(loc.t(isLastPage ? .onbStart : .onbNext))
                .font(.system(size: 16, weight: .semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(isLastPage ? gold : Color.white.opacity(0.14), in: Capsule())
                .foregroundStyle(isLastPage ? Color(red: 0.05, green: 0.06, blue: 0.08) : .white)
        }
        .buttonStyle(.plain)
    }

    private func advance() {
        if isLastPage {
            onFinished()
        } else {
            withAnimation(.easeInOut(duration: 0.28)) { page += 1 }
        }
    }
}

#Preview {
    OnboardingView(loc: Localizer(), onFinished: {})
}
