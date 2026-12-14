import SwiftUI
import AVKit
import Photos

/// Previews a generated supercut video with options to save, share, or regenerate.
struct SupercutPreviewView: View {
    let videoURL: URL
    let onSave: () -> Void
    let onShare: () -> Void
    let onRegenerate: () -> Void
    let onDismiss: () -> Void

    @State private var player: AVPlayer?
    @State private var isSaving = false
    @State private var saveComplete = false
    @State private var saveError: String?
    @State private var showShareSheet = false

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                Group {
                    if let player {
                        VideoPlayer(player: player)
                    } else {
                        Rectangle().fill(YBZ.Palette.surfaceCard)
                    }
                }
                .aspectRatio(9 / 16, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: YBZ.Radius.card, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: YBZ.Radius.card, style: .continuous)
                        .strokeBorder(YBZ.Palette.borderSubtle, lineWidth: 1)
                }
                .padding(.horizontal, YBZ.Space.pageX)
                .padding(.top, YBZ.Space.s2)

                Spacer(minLength: YBZ.Space.s4)

                VStack(spacing: YBZ.Space.s3) {
                    if let saveError {
                        Text(saveError)
                            .font(YBZ.Font.caption)
                            .foregroundStyle(YBZ.Palette.errorText)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    Button {
                        saveToPhotos()
                    } label: {
                        HStack(spacing: YBZ.Space.s2) {
                            if isSaving {
                                ProgressView()
                            } else {
                                Image(systemName: saveComplete ? "checkmark" : "square.and.arrow.down")
                                Text(saveComplete ? "Saved to Photos" : "Save to Photos")
                            }
                        }
                    }
                    .buttonStyle(YBZButtonStyle())
                    .disabled(isSaving || saveComplete)

                    HStack(spacing: YBZ.Space.s3) {
                        Button {
                            showShareSheet = true
                            onShare()
                        } label: {
                            Label("Share", systemImage: "square.and.arrow.up")
                        }
                        .buttonStyle(YBZButtonStyle(kind: .ghost))

                        Button {
                            onRegenerate()
                        } label: {
                            Label("Make again", systemImage: "arrow.counterclockwise")
                        }
                        .buttonStyle(YBZButtonStyle(kind: .ghost))
                    }
                }
                .padding(.horizontal, YBZ.Space.pageX)
                .padding(.bottom, YBZ.Space.s6)
            }
            .ybzPage()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        player?.pause()
                        onDismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .sheet(isPresented: $showShareSheet) {
                ShareSheet(activityItems: [videoURL])
            }
            .onAppear {
                setupPlayer()
            }
            .onDisappear {
                player?.pause()
                NotificationCenter.default.removeObserver(self)
            }
        }
    }

    // MARK: - Player Setup

    private func setupPlayer() {
        let avPlayer = AVPlayer(url: videoURL)
        player = avPlayer
        avPlayer.play()

        // Loop playback.
        NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: avPlayer.currentItem,
            queue: .main
        ) { _ in
            avPlayer.seek(to: .zero)
            avPlayer.play()
        }
    }

    // MARK: - Save to Photos

    private func saveToPhotos() {
        isSaving = true
        saveError = nil

        PHPhotoLibrary.shared().performChanges {
            PHAssetCreationRequest.forAsset().addResource(with: .video, fileURL: videoURL, options: nil)
        } completionHandler: { success, error in
            DispatchQueue.main.async {
                isSaving = false
                if success {
                    saveComplete = true
                    onSave()
                } else {
                    saveError = error?.localizedDescription ?? "The video could not be saved to Photos."
                }
            }
        }
    }
}

