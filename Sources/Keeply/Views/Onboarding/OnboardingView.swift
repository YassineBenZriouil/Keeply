import SwiftUI

struct OnboardingView: View {
    @Binding var hasSeenOnboarding: Bool
    @EnvironmentObject private var permissionManager: PermissionManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var currentPage = 0

    private let pages = OnboardingPage.allPages

    private var isLastPage: Bool {
        currentPage == pages.count - 1
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            TabView(selection: $currentPage) {
                ForEach(pages) { page in
                    pageView(for: page)
                        .tag(page.id)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            VStack(alignment: .leading, spacing: YBZ.Space.s6) {
                pageIndicator

                Button {
                    if isLastPage {
                        permissionManager.requestAccess { _ in
                            hasSeenOnboarding = true
                        }
                    } else {
                        withAnimation(YBZ.Motion.ease(YBZ.Motion.layout, reduceMotion: reduceMotion)) {
                            currentPage += 1
                        }
                    }
                } label: {
                    Text(isLastPage ? "Allow photo access" : "Continue")
                }
                .buttonStyle(YBZButtonStyle())
            }
            .padding(.horizontal, YBZ.Space.pageX)
            .padding(.bottom, YBZ.Space.s8)
        }
        .ybzPage()
    }

    private var pageIndicator: some View {
        HStack(spacing: YBZ.Space.s1 + YBZ.Space.half) {
            ForEach(pages) { page in
                Capsule()
                    .fill(page.id == currentPage ? YBZ.Palette.textPrimary : YBZ.Palette.borderInput)
                    .frame(width: page.id == currentPage ? 16 : 6, height: 6)
            }
        }
        .ybzAnimation(YBZ.Motion.focus, value: currentPage)
        .accessibilityElement()
        .accessibilityLabel("Page \(currentPage + 1) of \(pages.count)")
    }

    private func pageView(for page: OnboardingPage) -> some View {
        VStack(alignment: .leading, spacing: YBZ.Space.s4) {
            Spacer()

            Group {
                if page.id == 0 {
                    KeeplyMark(size: 72)
                } else {
                    Image(systemName: page.iconName)
                        .font(YBZ.Icon.message)
                        .foregroundStyle(YBZ.Palette.iconActive)
                        .frame(width: 72, height: 72, alignment: .leading)
                        .accessibilityHidden(true)
                }
            }
            .padding(.bottom, YBZ.Space.s4)

            Text(page.title)
                .font(YBZ.Font.headline)
                .foregroundStyle(YBZ.Palette.textPrimary)

            Text(page.subtitle)
                .font(.title3)
                .foregroundStyle(YBZ.Palette.textMuted)
                .fixedSize(horizontal: false, vertical: true)

            Spacer()
            Spacer()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, YBZ.Space.pageX)
    }
}

#Preview {
    OnboardingView(hasSeenOnboarding: .constant(false))
}
