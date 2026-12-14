#if DEBUG
import Foundation
import Photos

/// Debug-only launch-argument hooks that let the screenshot pipeline put the app
/// on an exact screen without driving the UI.
///
/// `xcrun simctl launch` turns `-key value` arguments into `UserDefaults`, so a
/// capture script can ask for one screen per launch and take a host screenshot
/// once the app settles. That is deterministic and, unlike automating taps,
/// never moves the real pointer.
///
///     xcrun simctl launch <udid> com.ybz.Keeply \
///       -hasSeenOnboarding YES -scScreen swipe
///
/// The whole file is inside `#if DEBUG`, so none of it exists in the Release
/// build that gets archived for the App Store.
enum ScreenshotMode {

    /// Which screen to open on launch, if any.
    enum Screen: String {
        case home
        case swipe
        case storage
        case settings
        case similar
        case supercut
        // Photo access gate, one per authorization state.
        case gateRequest
        case gateDenied
        case gateLimited
        // Screens reached from Home.
        case autoClean
        case bulk
        case review
        case supercutProgress
        case music
        // Screens reached from a swipe session (a few swipes are made first).
        case history
        case detail
        case deletionReview
        case sessionComplete
    }

    static var screen: Screen? {
        guard let raw = UserDefaults.standard.string(forKey: "scScreen") else { return nil }
        return Screen(rawValue: raw)
    }

    /// True whenever the app was launched by the capture script at all.
    static var isActive: Bool { screen != nil }

    /// The authorization state the capture wants the gate to see.
    static var permissionStatus: PHAuthorizationStatus {
        switch screen {
        case .gateRequest: return .notDetermined
        case .gateDenied: return .denied
        case .gateLimited: return .limited
        default: return .authorized
        }
    }

    /// Screens that need a few decisions in the swipe session before they show.
    static var needsSwipes: Bool {
        switch screen {
        case .history, .deletionReview, .sessionComplete: return true
        default: return false
        }
    }

    /// Screens that need photos already sitting in the deletion queue.
    static var needsQueue: Bool {
        screen == .review || screen == .home
    }
}

/// Reports photo access as whatever the capture asked for (granted by default).
///
/// `xcrun simctl privacy grant photos` writes the TCC record — reads of the
/// library do succeed — but `PHPhotoLibrary.authorizationStatus(for: .readWrite)`
/// still answers `.notDetermined` on the iOS 26 simulator. The access gate
/// believes the API, so every capture would otherwise photograph the permission
/// screen instead of the app. This is only reachable from a DEBUG build launched
/// with `-scScreen`.
struct GrantedPermissionProvider: PermissionProviding {
    var status: PHAuthorizationStatus = ScreenshotMode.permissionStatus

    func authorizationStatus(for accessLevel: PHAccessLevel) -> PHAuthorizationStatus {
        status
    }

    func requestAuthorization(
        for accessLevel: PHAccessLevel,
        handler: @escaping (PHAuthorizationStatus) -> Void
    ) {
        handler(status)
    }
}
#endif
