import SwiftUI

@main
struct KeeplyApp: App {
    @StateObject private var permissionManager = KeeplyApp.makePermissionManager()
    @StateObject private var sessionTracker = SessionTracker()
    @StateObject private var albumProvider = AlbumProvider()
    @StateObject private var deleteManager = DeleteManager()
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false
    @AppStorage(AppearancePreference.storageKey) private var appearance = AppearancePreference.system.rawValue

    private static func makePermissionManager() -> PermissionManager {
        #if DEBUG
        if ScreenshotMode.isActive {
            return PermissionManager(permissionProvider: GrantedPermissionProvider())
        }
        #endif
        return PermissionManager()
    }

    var body: some Scene {
        WindowGroup {
            root
                // YBZ: no accent colour. Controls, links and pickers take the
                // primary text colour; switches get a grey track that keeps the
                // white knob visible in dark.
                .tint(YBZ.Palette.textPrimary)
                .toggleStyle(SwitchToggleStyle(tint: YBZ.Palette.toggleOn))
                .preferredColorScheme(AppearancePreference(rawValue: appearance)?.colorScheme)
        }
    }

    @ViewBuilder
    private var root: some View {
        if !hasSeenOnboarding {
            OnboardingView(hasSeenOnboarding: $hasSeenOnboarding)
                .environmentObject(permissionManager)
        } else {
            // Everything past onboarding needs a usable photo library, so the
            // gate decides between the real UI and an explanatory screen.
            PhotoAccessGate {
                HomeView()
            }
            .environmentObject(permissionManager)
            .environmentObject(sessionTracker)
            .environmentObject(albumProvider)
            .environmentObject(deleteManager)
        }
    }
}
