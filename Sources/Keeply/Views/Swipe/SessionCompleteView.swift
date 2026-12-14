import SwiftUI
import Photos

/// Session summary: what was kept and deleted, space freed, and the delete action.
struct SessionCompleteView: View {
    @EnvironmentObject var deleteManager: DeleteManager
    @EnvironmentObject var sessionTracker: SessionTracker

    @Environment(\.dismiss) private var dismiss

    @State private var showReviewGrid = false
    @State private var isDeleting = false
    @State private var deleteComplete = false
    @State private var deleteError: String?

    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: YBZ.Space.s8) {
                        cleanedHeader
                        statsRow
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, YBZ.Space.pageX)
                    .padding(.top, YBZ.Space.s12)
                }

                actionButtons
                    .padding(.horizontal, YBZ.Space.pageX)
                    .padding(.bottom, YBZ.Space.s6)
            }
            .ybzPage()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .sheet(isPresented: $showReviewGrid) {
                DeletionPreviewGrid(photos: deleteManager.trashQueue)
            }
            .onAppear {
                sessionTracker.endSession()
            }
        }
    }

    // MARK: - Cleaned Header

    private var cleanedHeader: some View {
        let deleted = sessionTracker.sessionStats.photosDeleted

        return VStack(alignment: .leading, spacing: YBZ.Space.s4) {
            KeeplyMark(size: 48)
                .padding(.bottom, YBZ.Space.s4)

            Text("Session done")
                .font(YBZ.Font.headline)
                .foregroundStyle(YBZ.Palette.textPrimary)

            HStack(alignment: .top, spacing: YBZ.Space.s4) {
                figure(
                    deleted.formatted(),
                    label: deleteComplete ? "deleted" : (deleted == 1 ? "photo set aside" : "photos set aside")
                )
                Rectangle()
                    .fill(YBZ.Palette.borderSubtle)
                    .frame(width: 1)
                figure(
                    SwipeFormatters.fileSize(bytes: sessionTracker.sessionStats.storageFreed),
                    label: deleteComplete ? "freed" : "to free"
                )
            }
            .fixedSize(horizontal: false, vertical: true)
            .ybzCard(padding: YBZ.Space.s5)
        }
    }

    private func figure(_ value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: YBZ.Space.s1) {
            Text(value)
                .font(YBZ.Font.display)
                .monospacedDigit()
                .foregroundStyle(YBZ.Palette.textPrimary)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
            Text(label)
                .font(YBZ.Font.caption)
                .foregroundStyle(YBZ.Palette.textMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Stats Row

    private var statsRow: some View {
        let stats = sessionTracker.sessionStats
        return Text("\(stats.photosReviewed) reviewed · \(stats.photosKept) kept · \(stats.photosDeleted) set aside")
            .font(YBZ.Font.body)
            .monospacedDigit()
            .foregroundStyle(YBZ.Palette.textMuted)
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {
        VStack(spacing: YBZ.Space.s3) {
            if let deleteError {
                Text(deleteError)
                    .font(YBZ.Font.caption)
                    .foregroundStyle(YBZ.Palette.errorText)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Button {
                isDeleting = true
                deleteError = nil
                deleteManager.executeQueuedDeletions { result in
                    isDeleting = false
                    // The result has to be honoured. iOS shows its own
                    // confirmation for a batch delete, and declining it comes back
                    // as a failure — this button used to latch to "Deleted" and
                    // disable itself anyway, telling the user their photos were
                    // gone when nothing had been touched.
                    switch result {
                    case .success:
                        deleteComplete = true
                    case .failure(let error):
                        deleteError = error.localizedDescription
                    }
                }
            } label: {
                HStack(spacing: YBZ.Space.s2) {
                    if isDeleting {
                        ProgressView()
                    } else {
                        Image(systemName: "trash")
                        Text(deleteComplete ? "Deleted" : deleteLabel)
                    }
                }
            }
            .buttonStyle(YBZButtonStyle(kind: .destructive))
            .disabled(isDeleting || deleteComplete || deleteManager.trashQueue.isEmpty)

            Button("Review first") {
                showReviewGrid = true
            }
            .buttonStyle(YBZButtonStyle(kind: .ghost))
            .disabled(isDeleting || deleteComplete || deleteManager.trashQueue.isEmpty)
        }
    }

    private var deleteLabel: String {
        let count = deleteManager.trashQueue.count
        return count == 1 ? "Delete 1 photo" : "Delete \(count) photos"
    }
}

// MARK: - Deletion Preview Grid

/// Simple grid of photos queued for deletion, for quick review before final delete.
struct DeletionPreviewGrid: View {
    let photos: [PhotoItem]

    @Environment(\.dismiss) private var dismiss

    private let columns = [
        GridItem(.adaptive(minimum: 100, maximum: 150), spacing: 2)
    ]

    var body: some View {
        NavigationView {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 2) {
                    ForEach(photos, id: \.id) { photo in
                        AssetThumbnailView(asset: photo.asset)
                            .aspectRatio(1, contentMode: .fill)
                    }
                }
            }
            .ybzPage()
            .navigationTitle("Set aside")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
