import SwiftUI
import Photos

// MARK: - ComparisonView

struct ComparisonView: View {
    @EnvironmentObject private var deleteManager: DeleteManager
    @EnvironmentObject private var sessionTracker: SessionTracker
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let groups: [SimilarPhotoGroup]
    /// True when "Show reviewed photos" is off and it hid at least one group.
    var hidReviewedGroups = false
    var reviewedStore: any ReviewedStoring = ReviewedStore.shared

    @State private var currentGroupIndex = 0
    @State private var selectedForDeletion: Set<String> = []
    @State private var totalDeleted = 0
    @State private var totalStorageFreed: Int64 = 0
    @State private var showCompletion = false

    private var currentGroup: SimilarPhotoGroup? {
        guard currentGroupIndex < groups.count else { return nil }
        return groups[currentGroupIndex]
    }

    var body: some View {
        VStack(spacing: 0) {
            if showCompletion {
                completionView
            } else if let group = currentGroup {
                groupReviewView(group)
            } else {
                emptyView
            }
        }
        .ybzPage()
        .navigationTitle("Similar Photos")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if !showCompletion {
                    Text("\(currentGroupIndex + 1) of \(groups.count)")
                        .font(YBZ.Font.caption)
                        .monospacedDigit()
                        .foregroundStyle(YBZ.Palette.textMuted)
                }
            }
        }
    }

    // MARK: - Group Review

    @ViewBuilder
    private func groupReviewView(_ group: SimilarPhotoGroup) -> some View {
        VStack(spacing: 0) {
            YBZProgressBar(value: Double(currentGroupIndex) / Double(max(groups.count, 1)), height: 2)
                .padding(.horizontal, YBZ.Space.pageX)
                .padding(.top, YBZ.Space.s2)

            ScrollView {
                VStack(alignment: .leading, spacing: YBZ.Space.s3) {
                    Text("Best marks the highest-scoring shot. Tap a photo to select it for deletion.")
                        .font(YBZ.Font.caption)
                        .foregroundStyle(YBZ.Palette.textMuted)
                        .fixedSize(horizontal: false, vertical: true)

                    LazyVGrid(columns: [
                        GridItem(.flexible(), spacing: YBZ.Space.s3),
                        GridItem(.flexible(), spacing: YBZ.Space.s3)
                    ], spacing: YBZ.Space.s3) {
                        ForEach(Array(group.photos.enumerated()), id: \.element.item.id) { index, score in
                            ComparisonCard(
                                score: score,
                                isBest: index == 0,
                                isSelectedForDeletion: selectedForDeletion.contains(score.item.id),
                                onTap: {
                                    toggleSelection(score)
                                }
                            )
                        }
                    }
                }
                .padding(.horizontal, YBZ.Space.pageX)
                .padding(.vertical, YBZ.Space.s4)
            }

            VStack(spacing: YBZ.Space.s3) {
                if !selectedForDeletion.isEmpty {
                    Button(action: deleteSelectedAndAdvance) {
                        Label(
                            selectedForDeletion.count == 1 ? "Delete 1, next group" : "Delete \(selectedForDeletion.count), next group",
                            systemImage: "trash"
                        )
                    }
                    .buttonStyle(YBZButtonStyle(kind: .destructive))
                }

                Button("Skip group", action: skipGroup)
                    .buttonStyle(YBZButtonStyle(kind: .ghost))
            }
            .padding(.horizontal, YBZ.Space.pageX)
            .padding(.top, YBZ.Space.s3)
            .padding(.bottom, YBZ.Space.s4)
            .overlay(alignment: .top) {
                Rectangle().fill(YBZ.Palette.borderSubtle).frame(height: 1)
            }
        }
    }

    // MARK: - Completion

    private var completionView: some View {
        VStack(alignment: .leading, spacing: YBZ.Space.s4) {
            Spacer()

            Image(systemName: "checkmark.circle")
                .font(YBZ.Icon.message)
                .foregroundStyle(YBZ.Palette.iconActive)
                .padding(.bottom, YBZ.Space.s4)

            Text("All groups reviewed")
                .font(YBZ.Font.headline)
                .foregroundStyle(YBZ.Palette.textPrimary)

            VStack(alignment: .leading, spacing: YBZ.Space.s1) {
                if totalDeleted > 0 {
                    Text("\(totalDeleted) photos set aside, \(SwipeFormatters.fileSize(bytes: totalStorageFreed)) to free")
                        .font(.title3)
                        .foregroundStyle(YBZ.Palette.textSecondary)
                }
                Text("\(groups.count) groups reviewed")
                    .font(YBZ.Font.body)
                    .foregroundStyle(YBZ.Palette.textMuted)
            }
            .monospacedDigit()

            Spacer()
            Spacer()

            Button("Done") { dismiss() }
                .buttonStyle(YBZButtonStyle())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, YBZ.Space.pageX)
        .padding(.bottom, YBZ.Space.s4)
    }

    // MARK: - Empty

    @ViewBuilder
    private var emptyView: some View {
        if hidReviewedGroups {
            YBZEmptyState.allReviewed(title: "You've been through these groups")
        } else {
            YBZEmptyState(
            symbol: "square.stack.3d.down.right",
            title: "No similar photos found",
            message: "Groups come from bursts and shots taken seconds apart."
            )
        }
    }

    // MARK: - Actions

    private func toggleSelection(_ score: PhotoScore) {
        let id = score.item.id
        if selectedForDeletion.contains(id) {
            selectedForDeletion.remove(id)
        } else {
            selectedForDeletion.insert(id)
        }
    }

    private func deleteSelectedAndAdvance() {
        guard let group = currentGroup else { return }

        for score in group.photos where selectedForDeletion.contains(score.item.id) {
            deleteManager.queueForDeletion(score.item)
            totalDeleted += 1
            totalStorageFreed += score.item.fileSize
        }

        // Deleting part of a group is a decision about the whole group: the
        // photos left unselected were looked at and kept. ("Skip group" makes no
        // decision, so it records nothing.)
        let kept = group.photos.map(\.item.id).filter { !selectedForDeletion.contains($0) }
        reviewedStore.markKept(kept)

        selectedForDeletion.removeAll()
        advanceGroup()
    }

    private func skipGroup() {
        selectedForDeletion.removeAll()
        advanceGroup()
    }

    private func advanceGroup() {
        if currentGroupIndex + 1 < groups.count {
            withAnimation(YBZ.Motion.ease(YBZ.Motion.layout, reduceMotion: reduceMotion)) {
                currentGroupIndex += 1
            }
            // Pre-select non-best photos for deletion in the next group
            preselectNonBest()
        } else {
            withAnimation(YBZ.Motion.ease(YBZ.Motion.layout, reduceMotion: reduceMotion)) {
                showCompletion = true
            }
        }
    }

    private func preselectNonBest() {
        guard let group = currentGroup else { return }
        // Pre-select all photos except the best one for deletion
        selectedForDeletion = Set(group.photos.dropFirst().map(\.item.id))
    }
}

// MARK: - ComparisonCard

private struct ComparisonCard: View {
    let score: PhotoScore
    let isBest: Bool
    let isSelectedForDeletion: Bool
    let onTap: () -> Void

    @State private var thumbnail: UIImage?

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 0) {
                ZStack(alignment: .topLeading) {
                    // A fixed-size ground with the photo laid over it, so a
                    // fill-cropped image can never widen the grid column.
                    Rectangle()
                        .fill(YBZ.Palette.stateActive)
                        .frame(height: 180)
                        .frame(maxWidth: .infinity)
                        .overlay {
                            if let thumbnail {
                                Image(uiImage: thumbnail)
                                    .resizable()
                                    .scaledToFill()
                            }
                        }
                        .clipped()

                    HStack(spacing: YBZ.Space.s1) {
                        if isBest {
                            Text("Best")
                                .font(YBZ.Font.micro)
                                .foregroundStyle(.black)
                                .padding(.horizontal, YBZ.Space.s1 + YBZ.Space.half)
                                .padding(.vertical, YBZ.Space.half)
                                .background(.white, in: RoundedRectangle(cornerRadius: YBZ.Radius.chip, style: .continuous))
                        }

                        Text("\(Int(score.qualityScore * 100))%")
                            .font(YBZ.Font.micro)
                            .monospacedDigit()
                            .foregroundStyle(YBZ.Palette.onPhoto)
                            .padding(.horizontal, YBZ.Space.s1 + YBZ.Space.half)
                            .padding(.vertical, YBZ.Space.half)
                            .background(YBZ.Palette.photoPlate, in: RoundedRectangle(cornerRadius: YBZ.Radius.chip, style: .continuous))
                    }
                    .padding(YBZ.Space.s2)

                    if isSelectedForDeletion {
                        Image(systemName: "xmark")
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 24, height: 24)
                            .background(YBZ.Palette.errorBorder, in: Circle())
                            .padding(YBZ.Space.s2)
                            .frame(maxWidth: .infinity, alignment: .topTrailing)
                    }
                }

                VStack(alignment: .leading, spacing: YBZ.Space.half) {
                    Text(SwipeFormatters.fileSize(bytes: score.item.fileSize))
                        .font(YBZ.Font.caption.weight(.medium))
                        .foregroundStyle(YBZ.Palette.textPrimary)
                    Text(SwipeFormatters.photoDate(score.item.creationDate))
                        .font(.caption2)
                        .foregroundStyle(YBZ.Palette.textMuted)
                }
                .monospacedDigit()
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, YBZ.Space.s3)
                .padding(.vertical, YBZ.Space.s2)
                .background(YBZ.Palette.surfaceCard)
            }
            .clipShape(RoundedRectangle(cornerRadius: YBZ.Radius.card, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: YBZ.Radius.card, style: .continuous)
                    .strokeBorder(
                        isSelectedForDeletion ? YBZ.Palette.errorBorder :
                            (isBest ? YBZ.Palette.textPrimary : YBZ.Palette.borderSubtle),
                        lineWidth: isSelectedForDeletion || isBest ? 2 : 1
                    )
            )
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(isSelectedForDeletion ? .isSelected : [])
            .accessibilityHint(isSelectedForDeletion ? "Selected to delete" : "")
        }
        .buttonStyle(.plain)
        .onAppear { loadThumbnail() }
    }

    private func loadThumbnail() {
        guard let asset = score.item.asset else {
            thumbnail = score.item.thumbnail
            return
        }

        let options = PHImageRequestOptions()
        options.deliveryMode = .opportunistic
        options.isNetworkAccessAllowed = true

        PHImageManager.default().requestImage(
            for: asset,
            targetSize: CGSize(width: 400, height: 400),
            contentMode: .aspectFill,
            options: options
        ) { image, _ in
            if let image {
                self.thumbnail = image
            }
        }
    }
}

// MARK: - SimilarPhotosLoadingView

/// Shown while scanning the photo library for similar groups.
struct SimilarPhotosLoadingView: View {
    @EnvironmentObject private var deleteManager: DeleteManager
    @EnvironmentObject private var sessionTracker: SessionTracker
    @Environment(\.dismiss) private var dismiss

    @State private var groups: [SimilarPhotoGroup]?
    @State private var hidReviewedGroups = false
    @State private var progress: Float = 0
    @State private var statusMessage = "Preparing…"
    @State private var isAnalyzing = true

    var body: some View {
        Group {
            if let groups, !isAnalyzing {
                ComparisonView(groups: groups, hidReviewedGroups: hidReviewedGroups)
                    .environmentObject(deleteManager)
                    .environmentObject(sessionTracker)
                    .onAppear {
                        // Pre-select non-best in first group
                        // (handled inside ComparisonView)
                    }
            } else {
                loadingView
            }
        }
        .ybzPage()
        .navigationTitle("Similar Photos")
        .navigationBarTitleDisplayMode(.inline)
        .task { await startAnalysis() }
    }

    private var loadingView: some View {
        VStack(alignment: .leading, spacing: YBZ.Space.s3) {
            Spacer()

            YBZProgressBar(value: Double(progress))

            Text(statusMessage)
                .font(YBZ.Font.body)
                .monospacedDigit()
                .foregroundStyle(YBZ.Palette.textMuted)

            Spacer()
        }
        .padding(.horizontal, YBZ.Space.s10)
    }

    private func startAnalysis() async {
        let finder = SimilarPhotoFinder()
        let filter = await MainActor.run { ReviewedFilter.current(deleteManager: deleteManager) }
        let result = await finder.findSimilarGroups(filter: filter) { pct, message in
            Task { @MainActor in
                progress = pct
                statusMessage = message
            }
        }
        await MainActor.run {
            groups = result
            hidReviewedGroups = finder.hiddenGroupCount > 0
            isAnalyzing = false
        }
    }
}
