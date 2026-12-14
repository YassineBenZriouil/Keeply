import SwiftUI

@main
struct SwipeCleanApp: App {
    @StateObject private var permissionManager = SwipeCleanApp.makePermissionManager()
    @StateObject private var sessionTracker = SessionTracker()
    @StateObject private var albumProvider = AlbumProvider()
    @StateObject private var deleteManager = DeleteManager()
    @StateObject private var streakManager = StreakManager()
    @StateObject private var milestoneTracker = MilestoneTracker()
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false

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
                .environmentObject(streakManager)
                .environmentObject(milestoneTracker)
            }
        }
    }
}
