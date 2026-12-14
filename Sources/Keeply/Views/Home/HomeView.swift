import SwiftUI
import Photos

/// Path value for the storage dashboard, so it is reachable the same way every
/// other destination is rather than through an inline `NavigationLink` view.
struct StorageNavItem: Hashable {}

/// Path value for the deletion queue grid.
struct ReviewNavItem: Hashable {}

struct HomeView: View {
    @EnvironmentObject private var permissionManager: PermissionManager
    @EnvironmentObject private var albumProvider: AlbumProvider
    @EnvironmentObject private var sessionTracker: SessionTracker
    @EnvironmentObject private var deleteManager: DeleteManager

    @State private var showSettings = false
    @State private var navigationPath = NavigationPath()
    @State private var supercutTarget: SupercutNavItem?
    @State private var bulkSelectTarget: BulkSelectNavItem?

    private var grouped: (smart: [AlbumSourceInfo], months: [AlbumSourceInfo], user: [AlbumSourceInfo]) {
        var smart: [AlbumSourceInfo] = []
        var months: [AlbumSourceInfo] = []
        var user: [AlbumSourceInfo] = []
        for info in albumProvider.sources {
            switch info.source {
            case .album:
                user.append(info)
            case .month:
                months.append(info)
            default:
                smart.append(info)
            }
        }
        return (smart, months, user)
    }

    var body: some View {
        NavigationStack(path: $navigationPath) {
            ScrollView {
                VStack(alignment: .leading, spacing: YBZ.Space.s6) {
                    VStack(spacing: YBZ.Space.s3) {
                        // Only visible when the user shared a subset of their library.
                        if permissionManager.isLimited {
                            LimitedAccessBanner()
                        }

                        StatsCard(
                            photosDeleted: sessionTracker.lifetimeStats.totalDeleted,
                            storageFreed: sessionTracker.lifetimeStats.totalStorageFreed
                        )

                        VStack(spacing: 0) {
                            if !deleteManager.trashQueue.isEmpty {
                                NavigationLink(value: ReviewNavItem()) {
                                    homeRow(
                                        symbol: "trash",
                                        title: "Waiting to be deleted",
                                        caption: "Review before they go",
                                        value: deleteManager.trashQueue.count.formatted()
                                    )
                                }
                                .buttonStyle(PressDownButtonStyle())

                                rowDivider
                            }

                            NavigationLink(value: StorageNavItem()) {
                                homeRow(
                                    symbol: "internaldrive",
                                    title: "Storage",
                                    caption: "What takes up space in your library"
                                )
                            }
                            .buttonStyle(PressDownButtonStyle())
                        }
                        .ybzCard(padding: 0)
                    }

                    albumSection("Smart albums", grouped.smart)
                    albumSection("By month", grouped.months)
                    albumSection("Your albums", grouped.user)
                }
                .padding(.horizontal, YBZ.Space.pageX)
                .padding(.top, YBZ.Space.s2)
                .padding(.bottom, YBZ.Space.s8)
            }
            .ybzPage()
            .refreshable {
                _ = albumProvider.fetchAvailableSources()
            }
            .navigationTitle("Keeply")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                            .font(.body)
                            .foregroundStyle(YBZ.Palette.iconActive)
                    }
                    .accessibilityLabel("Settings")
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
                    .environmentObject(sessionTracker)
                    .environmentObject(deleteManager)
            }
            .navigationDestination(for: AlbumSourceInfo.self) { info in
                if info.source == .similarPhotos {
                    SimilarPhotosLoadingView()
                        .environmentObject(deleteManager)
                        .environmentObject(sessionTracker)
                } else if info.source == .autoClean {
                    AutoCleanView()
                        .environmentObject(deleteManager)
                        .environmentObject(sessionTracker)
                } else {
                    SwipeView(albumName: info.source.displayName, albumSource: info.source)
                        .environmentObject(deleteManager)
                        .environmentObject(sessionTracker)
                }
            }
            .navigationDestination(for: StorageNavItem.self) { _ in
                StorageBreakdownView()
            }
            .navigationDestination(for: ReviewNavItem.self) { _ in
                ReviewGridView()
                    .environmentObject(deleteManager)
            }
            .navigationDestination(for: BulkSelectNavItem.self) { item in
                BulkSelectView(albumSource: item.albumSource, albumName: item.albumName)
                    .environmentObject(deleteManager)
            }
            .navigationDestination(for: SupercutNavItem.self) { item in
                SupercutSettingsView(albumSource: item.albumSource, photoCount: item.photoCount)
            }
            .onChange(of: supercutTarget) { newValue in
                if let target = newValue {
                    navigationPath.append(target)
                    supercutTarget = nil
                }
            }
            .onChange(of: bulkSelectTarget) { newValue in
                if let target = newValue {
                    navigationPath.append(target)
                    bulkSelectTarget = nil
                }
            }
        }
        .onAppear {
            // Re-read lifetime stats after returning from a swipe session
            sessionTracker.objectWillChange.send()

            // Fetch sources on a background queue (publishes on main internally)
            albumProvider.fetchAvailableSourcesAsync()

            #if DEBUG
            openRequestedScreenshotScreen()
            #endif
        }
        .onReceive(permissionManager.libraryDidChange) { _ in
            // Covers deletions made elsewhere and, importantly, the user adding
            // or removing photos from a limited-access selection.
            albumProvider.fetchAvailableSourcesAsync()
        }
    }

    #if DEBUG
    /// Pushes the screen the capture script asked for, once albums are available.
    private func openRequestedScreenshotScreen() {
        guard let screen = ScreenshotMode.screen else { return }

        if screen == .settings {
            showSettings = true
            return
        }

        // Everything else needs the album list, which arrives asynchronously.
        Task { @MainActor in
            for _ in 0..<40 where albumProvider.sources.isEmpty {
                try? await Task.sleep(nanoseconds: 100_000_000)
            }
            if ScreenshotMode.needsQueue && deleteManager.trashQueue.isEmpty {
                let assets = LiveAssetFetcher().fetchAssets(for: .allPhotos, sortOrder: .newestFirst)
                for asset in assets.prefix(9) {
                    deleteManager.queueForDeletion(PhotoItem(asset: asset))
                }
            }
            pushScreenshotDestination(screen)
        }
    }

    @MainActor
    private func pushScreenshotDestination(_ screen: ScreenshotMode.Screen) {
        func info(_ source: AlbumSource) -> AlbumSourceInfo? {
            albumProvider.sources.first(where: { $0.source == source })
        }

        switch screen {
        case .storage:
            navigationPath.append(StorageNavItem())
        case .review:
            navigationPath.append(ReviewNavItem())
        case .similar:
            if let item = info(.similarPhotos) { navigationPath.append(item) }
        case .autoClean:
            if let item = info(.autoClean) { navigationPath.append(item) }
        case .bulk:
            navigationPath.append(BulkSelectNavItem(albumSource: .allPhotos, albumName: "All Photos"))
        case .swipe, .history, .detail, .deletionReview, .sessionComplete:
            if let item = info(.allPhotos) { navigationPath.append(item) }
        case .supercut, .supercutProgress, .music:
            if let item = info(.allPhotos) {
                navigationPath.append(SupercutNavItem(albumSource: item.source, photoCount: item.count))
            }
        default:
            break
        }
    }
    #endif

    private var rowDivider: some View {
        Rectangle()
            .fill(YBZ.Palette.borderSubtle)
            .frame(height: 1)
            .padding(.leading, YBZ.Space.card + YBZ.Icon.rowWidth + YBZ.Space.s3)
    }

    /// A plain navigation row inside a card: icon column, title and caption,
    /// optional value, chevron.
    private func homeRow(symbol: String, title: String, caption: String, value: String? = nil) -> some View {
        HStack(spacing: YBZ.Space.s3) {
            Image(systemName: symbol)
                .font(YBZ.Icon.row)
                .foregroundStyle(YBZ.Palette.iconInactive)
                .frame(width: YBZ.Icon.rowWidth)

            VStack(alignment: .leading, spacing: YBZ.Space.half) {
                Text(title)
                    .font(YBZ.Font.value)
                    .foregroundStyle(YBZ.Palette.textPrimary)
                Text(caption)
                    .font(YBZ.Font.caption)
                    .foregroundStyle(YBZ.Palette.textMuted)
            }

            Spacer(minLength: YBZ.Space.s2)

            if let value {
                Text(value)
                    .font(YBZ.Font.value)
                    .monospacedDigit()
                    .foregroundStyle(YBZ.Palette.textPrimary)
            }

            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(YBZ.Palette.textGhost)
        }
        .padding(.horizontal, YBZ.Space.card)
        .padding(.vertical, YBZ.Space.s3)
        .frame(minHeight: 64)
        .contentShape(Rectangle())
    }

    /// One album section: a sentence-case label over a single card of rows.
    @ViewBuilder
    private func albumSection(_ title: String, _ sources: [AlbumSourceInfo]) -> some View {
        if !sources.isEmpty {
            VStack(alignment: .leading, spacing: YBZ.Space.s2) {
                YBZSectionLabel(title)
                    .padding(.horizontal, YBZ.Space.s1)

                LazyVStack(spacing: 0) {
                    ForEach(Array(sources.enumerated()), id: \.element.source) { index, info in
                        if index > 0 {
                            rowDivider
                        }
                        albumCard(info)
                    }
                }
                .ybzCard(padding: 0)
            }
        }
    }

    private func albumCard(_ info: AlbumSourceInfo) -> some View {
        AlbumCard(
            source: info.source,
            photoCount: info.count
        ) {
            navigationPath.append(info)
        }
        .contextMenu {
            Button {
                bulkSelectTarget = BulkSelectNavItem(
                    albumSource: info.source,
                    albumName: info.source.displayName
                )
            } label: {
                Label("Select several", systemImage: "checkmark.circle")
            }

            Button {
                supercutTarget = SupercutNavItem(
                    albumSource: info.source,
                    photoCount: info.count
                )
            } label: {
                Label("Make a supercut", systemImage: "film")
            }
        }
    }
}


#Preview {
    HomeView()
}
