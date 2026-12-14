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
    @State private var animateStats = false

    var body: some View {
        NavigationView {
            ZStack {
                Color(.systemBackground)
                    .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 32) {
                        Spacer(minLength: 40)

                        // Cleaned count
                        cleanedHeader

                        // Stats row
                        statsRow

                        // Storage freed
                        storageFreedDisplay

                        Spacer(minLength: 24)

                        // Action buttons
                        actionButtons
                    }
                    .padding(.horizontal, 24)
                }
            }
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

                withAnimation(.easeOut(duration: 0.6).delay(0.2)) {
                    animateStats = true
                }
            }
        }
    }

    // MARK: - Cleaned Header

    private var cleanedHeader: some View {
        VStack(spacing: 8) {
            Image(systemName: "sparkles")
                .font(.system(size: 48))
                .foregroundColor(.accentColor)

            Text("\(sessionTracker.sessionStats.photosDeleted)")
                .font(.system(size: 64, weight: .bold, design: .rounded))
                .foregroundColor(.primary)
                .scaleEffect(animateStats ? 1.0 : 0.5)
                .opacity(animateStats ? 1.0 : 0.0)

            Text("photos cleaned")
                .font(.title3.weight(.medium))
                .foregroundColor(.secondary)
        }
    }

    // MARK: - Stats Row

    private var statsRow: some View {
        HStack(spacing: 4) {
            Text("Reviewed: \(sessionTracker.sessionStats.photosReviewed)")
            Text("·")
            Text("Kept: \(sessionTracker.sessionStats.photosKept)")
            Text("·")
            Text("Deleted: \(sessionTracker.sessionStats.photosDeleted)")
        }
        .font(.subheadline)
        .foregroundColor(.secondary)
        .opacity(animateStats ? 1.0 : 0.0)
    }

    // MARK: - Storage Freed

    private var storageFreedDisplay: some View {
        VStack(spacing: 4) {
            Text(SwipeFormatters.fileSize(bytes: sessionTracker.sessionStats.storageFreed))
                .font(.system(size: 48, weight: .bold, design: .rounded))
                .foregroundColor(.primary)
                .scaleEffect(animateStats ? 1.0 : 0.5)
                .opacity(animateStats ? 1.0 : 0.0)

            Text("freed")
                .font(.title3.weight(.medium))
                .foregroundColor(.secondary)
        }
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {
        VStack(spacing: 12) {
            // Delete Now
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
                HStack {
                    if isDeleting {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "trash.fill")
                        Text(deleteComplete ? "Deleted" : "Delete Now")
                    }
                }
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .background(deleteComplete ? Color.gray : Color(red: 255 / 255, green: 59 / 255, blue: 48 / 255))
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .disabled(isDeleting || deleteComplete)

            if let deleteError {
                Text(deleteError)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
            }

            // Review Before Deleting
            Button {
                showReviewGrid = true
            } label: {
                Text("Review Before Deleting")
                    .font(.headline)
                    .foregroundColor(.primary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .background(Color(.systemGray5))
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .disabled(isDeleting || deleteComplete)
        }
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
            .navigationTitle("Queued for Deletion")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
