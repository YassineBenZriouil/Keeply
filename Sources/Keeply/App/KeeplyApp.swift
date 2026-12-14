import SwiftUI

@main
struct KeeplyApp: App {
    @StateObject private var permissionManager = KeeplyApp.makePermissionManager()
    @StateObject private var sessionTracker = SessionTracker()
    @StateObject private var albumProvider = AlbumProvider()
    @StateObject private var deleteManager = DeleteManager()
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false
    @AppStorage(AppearancePreference.storageKey) private var appearance = AppearancePreference.system.rawValue
    @Environment(\.scenePhase) private var scenePhase

    init() {
        // Read the kept set off the main thread now, so the first deck doesn't
        // wait on the file. `static let` initialisation is thread-safe.
        DispatchQueue.global(qos: .utility).async { _ = ReviewedStore.shared }
    }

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
        .onChange(of: scenePhase) { phase in
            // Don't leave the last keeps waiting on the save debounce.
            if phase == .background { ReviewedStore.shared.saveSoon() }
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
