import SwiftUI
import Photos

/// One album row on Home. Rows sit inside a shared card (see `HomeView`), so the
/// row itself draws no surface of its own.
struct AlbumCard: View {
    let source: AlbumSource
    let photoCount: Int
    let onTap: () -> Void

    /// Injected so previews and tests are not forced to touch a real library.
    var assetFetcher: AssetFetching = LiveAssetFetcher()

    @State private var previewAsset: PHAsset?

    private var isEmpty: Bool {
        photoCount == 0
    }

    /// Tools (Smart Cleanup, Similar Photos, Auto Clean) are not albums: they
    /// have no photo of their own to preview. Asking PhotoKit for one also
    /// throws for Auto Clean, whose fetch uses a predicate PhotoKit rejects.
    private var showsPreview: Bool {
        !isEmpty && photoCount != -1
    }

    /// What the row says under its name. Sources that are only known after an
    /// analysis (count -1) say what they look for instead of a number.
    private var caption: String {
        switch source {
        case .smartCleanup: return "Blurry and badly framed first"
        case .similarPhotos: return "Near-identical shots side by side"
        case .autoClean: return "Old screenshots, large videos and more"
        default:
            if isEmpty { return "Empty" }
            return photoCount == 1 ? "1 photo" : "\(photoCount.formatted()) photos"
        }
    }

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: YBZ.Space.s3) {
                Image(systemName: source.iconName)
                    .font(YBZ.Icon.row)
                    .foregroundStyle(isEmpty ? YBZ.Palette.textDisabled : YBZ.Palette.iconInactive)
                    .frame(width: YBZ.Icon.rowWidth)

                VStack(alignment: .leading, spacing: YBZ.Space.half) {
                    Text(source.displayName)
                        .font(YBZ.Font.value)
                        .foregroundStyle(isEmpty ? YBZ.Palette.textDisabled : YBZ.Palette.textPrimary)
                        .lineLimit(1)
                    Text(caption)
                        .font(YBZ.Font.caption)
                        .foregroundStyle(isEmpty ? YBZ.Palette.textDisabled : YBZ.Palette.textMuted)
                        .monospacedDigit()
                        .lineLimit(1)
                }

                Spacer(minLength: YBZ.Space.s2)

                if showsPreview {
                    AssetThumbnailView(asset: previewAsset, side: 40)
                        .frame(width: 40, height: 40)
                        .clipShape(RoundedRectangle(cornerRadius: YBZ.Radius.chip, style: .continuous))
                }

                if !isEmpty {
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(YBZ.Palette.textGhost)
                }
            }
            .padding(.horizontal, YBZ.Space.card)
            .padding(.vertical, YBZ.Space.s3)
            .frame(minHeight: 64)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressDownButtonStyle())
        .disabled(isEmpty)
        .task(id: source) {
            guard showsPreview, previewAsset == nil else { return }
            // Off the main thread: a PhotoKit fetch against a large library is
            // not instant, and this runs once per visible card.
            let source = source
            let fetcher = assetFetcher
            previewAsset = await Task.detached { fetcher.representativeAsset(for: source) }.value
        }
    }
}

#Preview {
    VStack(spacing: 0) {
        AlbumCard(source: .allPhotos, photoCount: 1234) {}
        AlbumCard(source: .screenshots, photoCount: 56) {}
        AlbumCard(source: .videos, photoCount: 0) {}
    }
    .ybzCard(padding: 0)
    .padding()
}
