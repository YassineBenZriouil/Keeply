import SwiftUI
import Photos

struct ReviewGridView: View {
    @EnvironmentObject private var deleteManager: DeleteManager
    @State private var selectedPhoto: PhotoItem?
    @State private var rescueTarget: PhotoItem?
    @State private var showRescueConfirmation = false

    private let columns = [
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2),
        GridItem(.flexible(), spacing: 2)
    ]

    var body: some View {
        Group {
            if deleteManager.trashQueue.isEmpty {
                emptyState
            } else {
                gridContent
            }
        }
        .ybzPage()
        .navigationTitle("Set aside")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog(
            "Keep this photo?",
            isPresented: $showRescueConfirmation,
            presenting: rescueTarget
        ) { photo in
            Button("Keep it") {
                // Must target the photo the user long-pressed. Calling
                // `undoLastDeletion()` here rescued whatever was queued most
                // recently instead, so the tapped photo stayed queued and an
                // unrelated one was silently spared.
                deleteManager.removeFromTrash(photoId: photo.id)
            }
            Button("Cancel", role: .cancel) {}
        } message: { _ in
            Text("It comes off the list and stays in your library.")
        }
        .fullScreenCover(item: $selectedPhoto) { photo in
            fullScreenPhotoView(photo)
        }
    }

    private var emptyState: some View {
        YBZEmptyState(
            symbol: "trash",
            title: "Nothing set aside",
            message: "Photos you swipe left on wait here until you delete them."
        )
    }

    private var gridContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: YBZ.Space.s4) {
                Text("Tap a photo to see it. Touch and hold to keep it.")
                    .font(YBZ.Font.caption)
                    .foregroundStyle(YBZ.Palette.textMuted)
                    .padding(.horizontal, YBZ.Space.pageX)

                LazyVGrid(columns: columns, spacing: 2) {
                    ForEach(deleteManager.trashQueue, id: \.id) { photo in
                        gridCell(for: photo)
                    }
                }
            }
            .padding(.top, YBZ.Space.s2)
        }
    }

    private func gridCell(for photo: PhotoItem) -> some View {
        Button {
            selectedPhoto = photo
        } label: {
            AssetThumbnailView(asset: photo.asset)
                .aspectRatio(1, contentMode: .fill)
        }
        .buttonStyle(.plain)
        .onLongPressGesture {
            rescueTarget = photo
            showRescueConfirmation = true
        }
    }

    private func fullScreenPhotoView(_ photo: PhotoItem) -> some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                AssetThumbnailView(asset: photo.asset, side: 1_000, fills: false)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") {
                        selectedPhoto = nil
                    }
                    .foregroundStyle(YBZ.Palette.onPhoto)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        deleteManager.removeFromTrash(photoId: photo.id)
                        selectedPhoto = nil
                    } label: {
                        Label("Keep", systemImage: "arrow.uturn.backward")
                            .foregroundStyle(YBZ.Palette.onPhoto)
                    }
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        ReviewGridView()
    }
}
