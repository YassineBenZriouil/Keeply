import SwiftUI
import Photos

/// Wraps the app's main content and substitutes an explanatory screen whenever
/// the photo library isn't actually usable.
///
/// Without this, denying the permission prompt leaves the user (and an App
/// Review tester, who will absolutely tap "Don't Allow") staring at an empty
/// home screen with no explanation — the classic guideline 2.1 rejection.
struct PhotoAccessGate<Content: View>: View {
    @EnvironmentObject private var permissionManager: PermissionManager
    @Environment(\.scenePhase) private var scenePhase

    @ViewBuilder var content: () -> Content

    var body: some View {
        Group {
            switch permissionManager.authorizationState {
            case .authorized, .limited:
                content()
            case .denied, .restricted:
                PhotoAccessDeniedView()
            case .notDetermined:
                PhotoAccessRequestView()
            @unknown default:
                PhotoAccessRequestView()
            }
        }
        .onChange(of: scenePhase) { phase in
            // The user may have flipped the switch in Settings and come back.
            if phase == .active {
                permissionManager.checkCurrentStatus()
            }
        }
    }
}

// MARK: - Not Determined

/// Shown when the system prompt hasn't been answered yet — for example the user
/// force-quit during onboarding, or reinstalled the app.
struct PhotoAccessRequestView: View {
    @EnvironmentObject private var permissionManager: PermissionManager

    var body: some View {
        PhotoAccessMessage(
            symbol: "photo.on.rectangle.angled",
            title: "Keeply needs your photos",
            message: "To show your library one photo at a time, Keeply needs access to it. Nothing leaves your iPhone, and nothing is deleted until you confirm.",
            actionTitle: "Allow photo access"
        ) {
            permissionManager.requestAccess { _ in }
        }
    }
}

// MARK: - Denied / Restricted

/// Shown when access was denied or is blocked by parental controls / MDM.
struct PhotoAccessDeniedView: View {
    @EnvironmentObject private var permissionManager: PermissionManager

    private var isRestricted: Bool {
        permissionManager.authorizationState == .restricted
    }

    var body: some View {
        PhotoAccessMessage(
            symbol: "lock",
            title: isRestricted ? "Photo access is restricted" : "Photo access is off",
            message: isRestricted
                ? "Photo library access is blocked by a restriction on this device, such as Screen Time or a device management profile. Keeply can't show your photos until that restriction is lifted."
                : "Keeply can't show your photos. Turn on access in Settings > Keeply > Photos. Nothing leaves your iPhone, and nothing is deleted until you confirm.",
            actionTitle: isRestricted ? nil : "Open Settings"
        ) {
            permissionManager.openSettings()
        }
    }
}

// MARK: - Limited Access Banner

/// Sits above the album list when the user granted access to only some photos.
/// Apple expects apps that support limited access to offer a way to change the
/// selection rather than silently showing a near-empty library.
struct LimitedAccessBanner: View {
    var body: some View {
        HStack(alignment: .top, spacing: YBZ.Space.s3) {
            Image(systemName: "photo.badge.checkmark")
                .font(YBZ.Icon.row)
                .foregroundStyle(YBZ.Palette.iconInactive)
                .frame(width: YBZ.Icon.rowWidth)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: YBZ.Space.s1) {
                Text("Keeply sees only some photos")
                    .font(YBZ.Font.title)
                    .foregroundStyle(YBZ.Palette.textPrimary)
                Text("You picked which photos to share. Add more to clean the rest of your library.")
                    .font(YBZ.Font.caption)
                    .foregroundStyle(YBZ.Palette.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)

            Button("Manage") {
                PhotoLibraryPresenter.presentLimitedPicker()
            }
            .buttonStyle(YBZButtonStyle(kind: .ghost, fullWidth: false, compact: true))
            .accessibilityHint("Choose which photos Keeply can access")
        }
        .ybzCard()
    }
}

// MARK: - Shared Layout

/// Full-screen explanatory message with an optional call to action.
private struct PhotoAccessMessage: View {
    let symbol: String
    let title: String
    let message: String
    let actionTitle: String?
    let action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: YBZ.Space.s4) {
            Spacer()

            Image(systemName: symbol)
                .font(YBZ.Icon.message)
                .foregroundStyle(YBZ.Palette.iconActive)
                .padding(.bottom, YBZ.Space.s4)
                .accessibilityHidden(true)

            Text(title)
                .font(YBZ.Font.headline)
                .foregroundStyle(YBZ.Palette.textPrimary)

            Text(message)
                .font(.title3)
                .foregroundStyle(YBZ.Palette.textMuted)
                .fixedSize(horizontal: false, vertical: true)

            Spacer()
            Spacer()

            if let actionTitle {
                Button(actionTitle, action: action)
                    .buttonStyle(YBZButtonStyle())
            }
        }
        .padding(.horizontal, YBZ.Space.pageX)
        .padding(.bottom, YBZ.Space.s8)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .ybzPage()
    }
}

// MARK: - UIKit Bridge

enum PhotoLibraryPresenter {
    /// Presents the system sheet for editing the limited-access photo selection.
    static func presentLimitedPicker() {
        guard
            let scene = UIApplication.shared.connectedScenes
                .compactMap({ $0 as? UIWindowScene })
                .first(where: { $0.activationState == .foregroundActive }),
            let root = scene.keyWindow?.rootViewController
        else { return }

        // Walk to the top-most presented controller so the sheet isn't swallowed.
        var presenter = root
        while let presented = presenter.presentedViewController {
            presenter = presented
        }

        PHPhotoLibrary.shared().presentLimitedLibraryPicker(from: presenter)
    }
}
