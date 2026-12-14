import SwiftUI
import Photos

/// Review screen shown when the user taps "Done" mid-session.
/// Shows a grid of photos queued for deletion with the option to delete or go back.
struct DeletionReviewView: View {
    @EnvironmentObject var deleteManager: DeleteManager
    @EnvironmentObject var sessionTracker: SessionTracker

    @Environment(\.dismiss) private var dismiss

    @State private var isDeleting = false
    @State private var deleteComplete = false

    private let columns = [
        GridItem(.adaptive(minimum: 100, maximum: 150), spacing: 2)
    ]

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: YBZ.Space.s3) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(countLabel)
                                .font(YBZ.Font.title)
                                .foregroundStyle(YBZ.Palette.textPrimary)
                            Spacer()
                            Text(SwipeFormatters.fileSize(bytes: deleteManager.queuedStorageBytes))
                                .font(YBZ.Font.value)
                                .monospacedDigit()
                                .foregroundStyle(YBZ.Palette.textMuted)
                        }

                        // Be explicit about where the photos actually go. iOS routes every
                        // PhotoKit deletion through Recently Deleted and there is no API to
                        // bypass it, so promising anything stronger would be a lie.
                        Text("They move to Recently Deleted in Photos, where iOS keeps them for 30 days.")
                            .font(YBZ.Font.caption)
                            .foregroundStyle(YBZ.Palette.textMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, YBZ.Space.pageX)
                    .padding(.vertical, YBZ.Space.s4)

                    LazyVGrid(columns: columns, spacing: 2) {
                        ForEach(deleteManager.trashQueue, id: \.id) { photo in
                            AssetThumbnailView(asset: photo.asset)
                                .aspectRatio(1, contentMode: .fill)
                        }
                    }
                }

                VStack(spacing: YBZ.Space.s3) {
                    Button {
                        isDeleting = true
                        sessionTracker.endSession()
                        deleteManager.executeQueuedDeletions { _ in
                            isDeleting = false
                            deleteComplete = true
                        }
                    } label: {
                        HStack(spacing: YBZ.Space.s2) {
                            if isDeleting {
                                ProgressView()
                            } else {
                                Image(systemName: "trash")
                                Text(deleteComplete ? "Deleted" : "Delete \(countLabel)")
                            }
                        }
                    }
                    .buttonStyle(YBZButtonStyle(kind: .destructive))
                    .disabled(isDeleting || deleteComplete || deleteManager.trashQueue.isEmpty)

                    if deleteComplete {
                        Button("Done") {
                            dismiss()
                        }
                        .buttonStyle(YBZButtonStyle())
                    }
                }
                .padding(.horizontal, YBZ.Space.pageX)
                .padding(.top, YBZ.Space.s3)
                .padding(.bottom, YBZ.Space.s4)
                .background(YBZ.Palette.bgPage)
                .overlay(alignment: .top) {
                    Rectangle().fill(YBZ.Palette.borderSubtle).frame(height: 1)
                }
            }
            .ybzPage()
            .navigationTitle("Review")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    if !deleteComplete {
                        Button("Back") { dismiss() }
                    }
                }
            }
        }
    }

    private var countLabel: String {
        let count = deleteManager.trashQueue.count
        return count == 1 ? "1 photo" : "\(count) photos"
    }
}
