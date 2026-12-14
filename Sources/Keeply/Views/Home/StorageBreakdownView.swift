import SwiftUI
import Photos

// MARK: - View Model

@MainActor
final class StorageBreakdownViewModel: ObservableObject {

    struct Category: Identifiable {
        let id = UUID()
        let name: String
        let icon: String
        let bytes: Int64
        let count: Int
    }

    @Published var categories: [Category] = []
    @Published var totalBytes: Int64 = 0
    @Published var isLoading = true

    func load() {
        isLoading = true
        Task.detached {
            let result = Self.computeCategories()
            let sorted = result.sorted { $0.bytes > $1.bytes }
            let total = result.reduce(Int64(0)) { $0 + $1.bytes }
            await MainActor.run { [weak self] in
                self?.categories = sorted
                self?.totalBytes = total
                self?.isLoading = false
            }
        }
    }

    // MARK: - Background computation

    nonisolated private static func computeCategories() -> [Category] {
        // Fetch asset identifiers for each smart album category
        let screenshotIDs = assetIDs(forSmartAlbum: .smartAlbumScreenshots)
        let selfieIDs = assetIDs(forSmartAlbum: .smartAlbumSelfPortraits)
        let livePhotoIDs = assetIDs(forSmartAlbum: .smartAlbumLivePhotos)

        // Fetch all assets and classify
        let allAssets = PHAsset.fetchAssets(with: nil)
        var photosBytes: Int64 = 0; var photosCount = 0
        var videosBytes: Int64 = 0; var videosCount = 0
        var screenshotsBytes: Int64 = 0; var screenshotsCount = 0
        var selfiesBytes: Int64 = 0; var selfiesCount = 0
        var livePhotosBytes: Int64 = 0; var livePhotosCount = 0
        var otherBytes: Int64 = 0; var otherCount = 0

        allAssets.enumerateObjects { asset, _, _ in
            let size = Self.estimatedSize(for: asset)
            let identifier = asset.localIdentifier

            if asset.mediaType == .video {
                videosBytes += size
                videosCount += 1
            } else if screenshotIDs.contains(identifier) {
                screenshotsBytes += size
                screenshotsCount += 1
            } else if selfieIDs.contains(identifier) {
                selfiesBytes += size
                selfiesCount += 1
            } else if livePhotoIDs.contains(identifier) {
                livePhotosBytes += size
                livePhotosCount += 1
            } else if asset.mediaType == .image {
                photosBytes += size
                photosCount += 1
            } else {
                otherBytes += size
                otherCount += 1
            }
        }

        var results: [Category] = []

        if photosCount > 0 {
            results.append(Category(name: "Photos", icon: "photo", bytes: photosBytes, count: photosCount))
        }
        if videosCount > 0 {
            results.append(Category(name: "Videos", icon: "video", bytes: videosBytes, count: videosCount))
        }
        if screenshotsCount > 0 {
            results.append(Category(name: "Screenshots", icon: "camera.viewfinder", bytes: screenshotsBytes, count: screenshotsCount))
        }
        if selfiesCount > 0 {
            results.append(Category(name: "Selfies", icon: "person.crop.square", bytes: selfiesBytes, count: selfiesCount))
        }
        if livePhotosCount > 0 {
            results.append(Category(name: "Live Photos", icon: "livephoto", bytes: livePhotosBytes, count: livePhotosCount))
        }
        if otherCount > 0 {
            results.append(Category(name: "Other", icon: "ellipsis", bytes: otherBytes, count: otherCount))
        }

        return results
    }

    nonisolated private static func assetIDs(forSmartAlbum subtype: PHAssetCollectionSubtype) -> Set<String> {
        let collections = PHAssetCollection.fetchAssetCollections(with: .smartAlbum, subtype: subtype, options: nil)
        guard let collection = collections.firstObject else { return [] }
        let assets = PHAsset.fetchAssets(in: collection, options: nil)
        var ids = Set<String>()
        assets.enumerateObjects { asset, _, _ in
            ids.insert(asset.localIdentifier)
        }
        return ids
    }

    nonisolated private static func estimatedSize(for asset: PHAsset) -> Int64 {
        let resources = PHAssetResource.assetResources(for: asset)
        var total: Int64 = 0
        for resource in resources {
            if let size = resource.value(forKey: "fileSize") as? Int64 {
                total += size
            }
        }
        // Fallback estimate if no file size available
        if total == 0 {
            if asset.mediaType == .video {
                total = Int64(asset.duration * 2_000_000) // ~2 MB/s rough estimate
            } else {
                total = 3_500_000 // ~3.5 MB average photo
            }
        }
        return total
    }
}

// MARK: - View

struct StorageBreakdownView: View {

    @StateObject private var viewModel = StorageBreakdownViewModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: YBZ.Space.s6) {
                if viewModel.isLoading {
                    loadingView
                } else if viewModel.categories.isEmpty {
                    YBZEmptyState(symbol: "internaldrive", title: "Your library is empty")
                        .padding(.top, YBZ.Space.s12)
                } else {
                    totalHeader
                    categoryList
                    Text("Sizes come from the files in your library. When a size is not available, Keeply estimates it.")
                        .font(YBZ.Font.caption)
                        .foregroundStyle(YBZ.Palette.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, YBZ.Space.s1)
                }
            }
            .padding(.horizontal, YBZ.Space.pageX)
            .padding(.top, YBZ.Space.s2)
            .padding(.bottom, YBZ.Space.s8)
        }
        .ybzPage()
        .navigationTitle("Storage")
        .navigationBarTitleDisplayMode(.large)
        .onAppear {
            viewModel.load()
        }
    }

    // MARK: - Subviews

    private var itemCount: Int {
        viewModel.categories.reduce(0) { $0 + $1.count }
    }

    private var loadingView: some View {
        VStack(spacing: YBZ.Space.s3) {
            ProgressView()
            Text("Measuring your library…")
                .font(YBZ.Font.body)
                .foregroundStyle(YBZ.Palette.textMuted)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, YBZ.Space.s12 * 2)
    }

    /// The one number that matters, with the item count beside it.
    private var totalHeader: some View {
        VStack(alignment: .leading, spacing: YBZ.Space.s1) {
            Text(StorageFormatter.humanReadable(bytes: viewModel.totalBytes))
                .font(YBZ.Font.figureLarge)
                .monospacedDigit()
                .foregroundStyle(YBZ.Palette.textPrimary)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
            Text("in \(itemCount.formatted()) photos and videos")
                .font(YBZ.Font.body)
                .monospacedDigit()
                .foregroundStyle(YBZ.Palette.textMuted)
        }
        .padding(.horizontal, YBZ.Space.s1)
    }

    /// Ranked list with share bars: lengths compare better than the angles of a ring.
    private var categoryList: some View {
        VStack(spacing: 0) {
            ForEach(Array(viewModel.categories.enumerated()), id: \.element.id) { index, category in
                if index > 0 {
                    Rectangle()
                        .fill(YBZ.Palette.borderSubtle)
                        .frame(height: 1)
                        .padding(.leading, YBZ.Space.card + YBZ.Icon.rowWidth + YBZ.Space.s3)
                }
                categoryRow(category, isLargest: index == 0)
            }
        }
        .ybzCard(padding: 0)
    }

    private func categoryRow(_ category: StorageBreakdownViewModel.Category, isLargest: Bool) -> some View {
        let share = viewModel.totalBytes > 0
            ? Double(category.bytes) / Double(viewModel.totalBytes)
            : 0

        return HStack(alignment: .top, spacing: YBZ.Space.s3) {
            Image(systemName: category.icon)
                .font(YBZ.Icon.row)
                .foregroundStyle(YBZ.Palette.iconInactive)
                .frame(width: YBZ.Icon.rowWidth)

            VStack(alignment: .leading, spacing: YBZ.Space.s2) {
                HStack(alignment: .firstTextBaseline) {
                    Text(category.name)
                        .font(YBZ.Font.value)
                        .foregroundStyle(YBZ.Palette.textPrimary)
                    Spacer()
                    Text(StorageFormatter.humanReadable(bytes: category.bytes))
                        .font(YBZ.Font.value)
                        .monospacedDigit()
                        .foregroundStyle(YBZ.Palette.textPrimary)
                }

                shareBar(share, strong: isLargest)

                HStack {
                    Text(category.count == 1 ? "1 item" : "\(category.count.formatted()) items")
                    Spacer()
                    Text(share, format: .percent.precision(.fractionLength(1)))
                }
                .font(YBZ.Font.caption)
                .monospacedDigit()
                .foregroundStyle(YBZ.Palette.textMuted)
            }
        }
        .padding(.horizontal, YBZ.Space.card)
        .padding(.vertical, YBZ.Space.s4)
        .accessibilityElement(children: .combine)
    }

    /// `text-primary` fill on a `surface-chrome` track with a hairline edge.
    /// Only the largest category gets the strongest ink.
    private func shareBar(_ share: Double, strong: Bool) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(YBZ.Palette.surfaceChrome)
                    .overlay(Capsule().strokeBorder(YBZ.Palette.borderSubtle, lineWidth: 1))
                Capsule()
                    .fill(strong ? YBZ.Palette.textPrimary : YBZ.Palette.textMuted)
                    .frame(width: max(geo.size.width * CGFloat(share), 6))
            }
        }
        .frame(height: 6)
    }
}

#Preview {
    NavigationStack {
        StorageBreakdownView()
    }
}
