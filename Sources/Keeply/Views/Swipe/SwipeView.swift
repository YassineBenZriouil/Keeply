import SwiftUI

/// Main swipe screen. Layout: progress bar, top bar, card stack, photo info, action buttons.
struct SwipeView: View {
    @StateObject private var photoLoader = PhotoLoader()
    @EnvironmentObject var deleteManager: DeleteManager
    @EnvironmentObject var sessionTracker: SessionTracker

    @Environment(\.dismiss) private var dismiss

    @State private var detailPhoto: PhotoItem?
    @State private var showSessionComplete = false
    @State private var showDoneConfirmation = false
    @State private var showCancelAlert = false
    @State private var showShareSheet = false
    /// The original file (or a decoded image, when there is no original to hand).
    @State private var shareItem: Any?
    @State private var isPreparingShare = false
    @State private var swipeThreshold: CGFloat = 120
    @StateObject private var swipeHistory = SwipeHistory()
    @State private var showHistoryPanel = false

    var albumName: String = "All Photos"
    var albumSource: AlbumSource = .allPhotos

    /// Every keep/delete/undo goes through here so the deck, the queue, and the
    /// session counters can never be updated in only some of the places.
    private var coordinator: SwipeCoordinator {
        SwipeCoordinator(
            photoLoader: photoLoader,
            deleteManager: deleteManager,
            sessionTracker: sessionTracker,
            swipeHistory: swipeHistory
        )
    }

    var body: some View {
        ZStack {
            YBZ.Palette.bgPage
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Top bar
                topBar
                    .padding(.horizontal, YBZ.Space.s4)
                    .padding(.top, YBZ.Space.s2)

                // Progress through the album
                YBZProgressBar(value: Double(photoLoader.progress), height: 2)
                    .padding(.horizontal, YBZ.Space.pageX)
                    .padding(.top, YBZ.Space.s3)

                Spacer(minLength: YBZ.Space.s4)

                // Card stack
                cardStackSection

                // Photo info
                photoInfoBar
                    .padding(.top, YBZ.Space.s3)

                Spacer(minLength: YBZ.Space.s4)

                // Action buttons
                actionButtons
                    .padding(.bottom, YBZ.Space.s6)
            }
        }
        .navigationBarHidden(true)
        // `item:` rather than `isPresented:` + `if let`: the latter can build the
        // cover before the photo is set and present an empty screen.
        .fullScreenCover(item: $detailPhoto) { photo in
            PhotoDetailOverlay(photo: photo)
        }
        .fullScreenCover(isPresented: $showSessionComplete) {
            SessionCompleteView()
                .environmentObject(deleteManager)
                .environmentObject(sessionTracker)
        }
        .fullScreenCover(isPresented: $showDoneConfirmation) {
            DeletionReviewView()
                .environmentObject(deleteManager)
                .environmentObject(sessionTracker)
        }
        .sheet(isPresented: $showHistoryPanel) {
            HistoryPanelView(swipeHistory: swipeHistory, coordinator: coordinator)
        }
        .onAppear {
            if photoLoader.totalCount == 0 {
                // With "Show reviewed photos" off, leave out what the user
                // already kept or set aside for deletion.
                photoLoader.loadSource(
                    albumSource,
                    filter: ReviewedFilter.current(deleteManager: deleteManager)
                )
            }
            sessionTracker.startSession()

            // Read the threshold off SwipeSensitivity rather than re-deriving it
            // from a raw string here, so the settings screen and the gesture
            // cannot disagree about what "High" means.
            let stored = UserDefaults.standard.string(forKey: SettingsKeys.swipeSensitivity)
            swipeThreshold = SwipeSensitivity(rawValue: stored ?? "").defaulted.threshold

            #if DEBUG
            openRequestedScreenshotState()
            #endif
        }
        .onChange(of: photoLoader.currentPhoto == nil) { isNil in
            if isNil && photoLoader.currentIndex >= photoLoader.totalCount && photoLoader.totalCount > 0 {
                showSessionComplete = true
            }
        }
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack {
            HStack(spacing: 0) {
                Button {
                    if !deleteManager.trashQueue.isEmpty {
                        showCancelAlert = true
                    } else {
                        dismiss()
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.body.weight(.medium))
                        .foregroundStyle(YBZ.Palette.iconActive)
                        .frame(width: YBZ.Space.touchTarget, height: YBZ.Space.touchTarget)
                }
                .accessibilityLabel("Close")
                .alert("Stop this session?", isPresented: $showCancelAlert) {
                    Button("Keep reviewing", role: .cancel) { }
                    Button("Stop", role: .destructive) {
                        deleteManager.clearQueue()
                        dismiss()
                    }
                } message: {
                    Text("The \(deleteManager.trashQueue.count) photos you set aside stay in your library.")
                }

                Button {
                    showHistoryPanel = true
                } label: {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.body.weight(.medium))
                        .foregroundStyle(swipeHistory.canUndo ? YBZ.Palette.iconActive : YBZ.Palette.textDisabled)
                        .frame(width: YBZ.Space.touchTarget, height: YBZ.Space.touchTarget)
                }
                .accessibilityLabel("History")
            }

            Spacer()

            VStack(spacing: YBZ.Space.half) {
                Text(albumName)
                    .font(YBZ.Font.title)
                    .foregroundStyle(YBZ.Palette.textPrimary)
                    .lineLimit(1)
                Text(photoLoader.totalCount > 0 ? "\(photoLoader.currentIndex + 1) of \(photoLoader.totalCount)" : "Loading…")
                    .font(YBZ.Font.caption)
                    .monospacedDigit()
                    .foregroundStyle(YBZ.Palette.textMuted)
            }

            Spacer()

            // Done button with trash count badge
            if !deleteManager.trashQueue.isEmpty {
                Button {
                    showDoneConfirmation = true
                } label: {
                    HStack(spacing: YBZ.Space.s2) {
                        Text("Review")
                            .font(YBZ.Font.buttonGhost)
                            .foregroundStyle(YBZ.Palette.textPrimary)
                        YBZCountChip(count: deleteManager.trashQueue.count)
                    }
                    .frame(minWidth: YBZ.Space.touchTarget * 2, minHeight: YBZ.Space.touchTarget, alignment: .trailing)
                }
                .accessibilityLabel("Review \(deleteManager.trashQueue.count) photos set aside")
            } else {
                Color.clear
                    .frame(width: YBZ.Space.touchTarget * 2, height: YBZ.Space.touchTarget)
            }
        }
    }

    // MARK: - Card Stack Section

    private var cardStackSection: some View {
        Group {
            if photoLoader.isLoading {
                VStack(spacing: YBZ.Space.s3) {
                    ProgressView()
                    Text(albumSource == .smartCleanup ? "Looking for blurry and badly framed photos…" : "Loading photos…")
                        .font(YBZ.Font.body)
                        .foregroundStyle(YBZ.Palette.textMuted)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if photoLoader.totalCount == 0 && photoLoader.hiddenReviewedCount > 0 {
                YBZEmptyState.allReviewed(title: "You've been through this album")
            } else if photoLoader.totalCount == 0 {
                YBZEmptyState(
                    symbol: "photo.on.rectangle.angled",
                    title: "Nothing to review here",
                    message: albumSource == .smartCleanup ? "No blurry or badly framed photos found." : "This album has no photos."
                )
            } else {
                CardStack(
                    swipeThreshold: swipeThreshold,
                    onShowDetail: { photo in
                        detailPhoto = photo
                    },
                    coordinator: coordinator
                )
                .environmentObject(photoLoader)
            }
        }
        .environmentObject(sessionTracker)
    }

    // MARK: - Photo Info

    private var photoInfoBar: some View {
        Group {
            if let photo = photoLoader.currentPhoto {
                HStack(spacing: YBZ.Space.s3) {
                    if let date = photo.creationDate {
                        Text(SwipeFormatters.photoDate(date))
                    }

                    if photo.fileSize > 0 {
                        Text(SwipeFormatters.fileSize(bytes: photo.fileSize))
                    }

                    if let duration = photo.duration, duration > 0 {
                        Text(SwipeFormatters.duration(seconds: duration))
                    }
                }
                .font(YBZ.Font.caption)
                .monospacedDigit()
                .foregroundStyle(YBZ.Palette.textMuted)
            }
        }
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {
        HStack(spacing: YBZ.Space.s8) {
            // Delete: the destructive side, outlined in red, never filled.
            Button {
                if let photo = photoLoader.currentPhoto {
                    coordinator.record(.deleted, photo: photo)
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.title2.weight(.medium))
                    .foregroundStyle(YBZ.Palette.errorBorder)
                    .frame(width: 64, height: 64)
                    .overlay(Circle().strokeBorder(YBZ.Palette.errorBorder, lineWidth: 1.5))
                    .contentShape(Circle())
            }
            .buttonStyle(PressDownButtonStyle())
            .accessibilityLabel("Delete")

            // Center stack: undo on top, share below
            VStack(spacing: YBZ.Space.s2) {
                Button {
                    coordinator.undo()
                } label: {
                    secondaryCircle(symbol: "arrow.uturn.backward")
                }
                .buttonStyle(PressDownButtonStyle())
                .opacity(swipeHistory.canUndo ? 1 : 0)
                .disabled(!swipeHistory.canUndo)
                .ybzAnimation(YBZ.Motion.focus, value: swipeHistory.canUndo)
                .accessibilityLabel("Undo")

                Button {
                    guard let photo = photoLoader.currentPhoto else { return }
                    isPreparingShare = true
                    Task {
                        shareItem = await ShareItemLoader.item(for: photo)
                        isPreparingShare = false
                        showShareSheet = shareItem != nil
                    }
                } label: {
                    if isPreparingShare {
                        ProgressView()
                            .frame(width: YBZ.Space.touchTarget, height: YBZ.Space.touchTarget)
                    } else {
                        secondaryCircle(symbol: "square.and.arrow.up")
                    }
                }
                .buttonStyle(PressDownButtonStyle())
                .opacity(photoLoader.currentPhoto != nil ? 1 : 0)
                .disabled(photoLoader.currentPhoto == nil || isPreparingShare)
                .accessibilityLabel("Share")
            }

            // Keep: the primary action, plain white on black (black on light).
            Button {
                if let photo = photoLoader.currentPhoto {
                    coordinator.record(.kept, photo: photo)
                }
            } label: {
                Image(systemName: "checkmark")
                    .font(.title2.weight(.medium))
                    .foregroundStyle(YBZ.Palette.actionText)
                    .frame(width: 64, height: 64)
                    .background(YBZ.Palette.actionBg, in: Circle())
            }
            .buttonStyle(PressDownButtonStyle())
            .accessibilityLabel("Keep")
        }
        .sheet(isPresented: $showShareSheet) {
            if let shareItem {
                ShareSheet(activityItems: [shareItem])
            }
        }
    }

    private func secondaryCircle(symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.body.weight(.medium))
            .foregroundStyle(YBZ.Palette.iconActive)
            .frame(width: YBZ.Space.touchTarget, height: YBZ.Space.touchTarget)
            .overlay(Circle().strokeBorder(YBZ.Palette.borderInput, lineWidth: 1))
            .contentShape(Circle())
    }

    #if DEBUG
    /// Makes a few decisions and opens the screen the capture script asked for.
    private func openRequestedScreenshotState() {
        guard let screen = ScreenshotMode.screen,
              [.history, .detail, .deletionReview, .sessionComplete].contains(screen) else { return }
        Task { @MainActor in
            for _ in 0..<60 where photoLoader.currentPhoto?.thumbnail == nil {
                try? await Task.sleep(nanoseconds: 100_000_000)
            }
            if ScreenshotMode.needsSwipes {
                let actions: [SwipeAction] = [.deleted, .kept, .deleted, .deleted, .kept, .deleted]
                for action in actions {
                    guard let photo = photoLoader.currentPhoto else { break }
                    coordinator.record(action, photo: photo)
                }
            }
            switch screen {
            case .history: showHistoryPanel = true
            case .deletionReview: showDoneConfirmation = true
            case .sessionComplete: showSessionComplete = true
            case .detail:
                detailPhoto = photoLoader.currentPhoto
            default: break
            }
        }
    }
    #endif
}
