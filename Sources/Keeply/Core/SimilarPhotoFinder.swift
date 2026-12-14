import Photos

/// A group of similar photos taken within a short time window.
struct SimilarPhotoGroup: Identifiable {
    let id = UUID()
    var photos: [PhotoScore]  // Sorted by quality, best first

    var bestPhoto: PhotoScore? { photos.first }
    var count: Int { photos.count }
}

/// Finds groups of similar photos by time proximity and scores them with PhotoAnalyzer.
final class SimilarPhotoFinder {

    private let analyzer = PhotoAnalyzer()
    private let assetFetcher: AssetFetching

    /// Maximum seconds between consecutive photos to consider them similar.
    private let timeWindow: TimeInterval = 10

    init(assetFetcher: AssetFetching = LiveAssetFetcher()) {
        self.assetFetcher = assetFetcher
    }

    // MARK: - Public API

    /// Groups that disappeared in the last `findSimilarGroups` call because the
    /// filter left them with fewer than two photos.
    private(set) var hiddenGroupCount = 0

    /// Finds groups of similar photos from the entire library.
    /// Returns groups of 2+ photos sorted by quality (best first in each group).
    /// Progress callback reports 0-1 across two phases: grouping (~10%) and scoring (~90%).
    ///
    /// - Parameter filter: photos to leave out (already kept or set aside). Groups
    ///   are still formed from the whole library, so leaving a photo out never
    ///   splits or merges bursts; it only shrinks them, and a group left with
    ///   fewer than two photos disappears before any analysis is spent on it.
    func findSimilarGroups(
        filter: ReviewedFilter = .showAll,
        progress: @escaping (Float, String) -> Void
    ) async -> [SimilarPhotoGroup] {
        hiddenGroupCount = 0
        progress(0, "Scanning photo library...")

        // Fetch all photos sorted by creation date
        let assets = assetFetcher.fetchAssets(for: .allPhotos, sortOrder: .oldestFirst)

        guard assets.count >= 2 else { return [] }

        progress(0.05, "Grouping \(assets.count) photos by time...")

        // Group consecutive photos within the time window
        let timeGroups = groupByTime(assets)
        let rawGroups = Self.removingReviewed(from: timeGroups, filter: filter, id: \.localIdentifier)
        hiddenGroupCount = timeGroups.count - rawGroups.count

        guard !rawGroups.isEmpty else { return [] }

        progress(0.10, "Analyzing \(rawGroups.count) groups...")

        // Analyze each group with PhotoAnalyzer
        let totalPhotos = rawGroups.reduce(0) { $0 + $1.count }
        var analyzed = 0
        var result: [SimilarPhotoGroup] = []

        for group in rawGroups {
            let items = group.map { PhotoItem(asset: $0) }
            let scores = await analyzer.analyzeAndRank(items) { _ in }

            analyzed += group.count
            let pct = 0.10 + 0.90 * Float(analyzed) / Float(totalPhotos)
            progress(pct, "Analyzing photos... \(analyzed)/\(totalPhotos)")

            result.append(SimilarPhotoGroup(photos: scores))
        }

        progress(1.0, "Done! Found \(result.count) groups.")
        return result
    }

    /// Drops filtered-out photos from each group, then any group left with
    /// fewer than two photos.
    static func removingReviewed<T>(
        from groups: [[T]],
        filter: ReviewedFilter,
        id: (T) -> String
    ) -> [[T]] {
        guard filter.isActive else { return groups }
        return groups
            .map { filter.apply($0, id: id) }
            .filter { $0.count >= 2 }
    }

    // MARK: - Private

    /// Groups consecutive assets whose creation dates are within `timeWindow` seconds.
    /// Only returns groups with 2+ photos.
    private func groupByTime(_ assets: [PHAsset]) -> [[PHAsset]] {
        var groups: [[PHAsset]] = []
        var currentGroup: [PHAsset] = []

        for asset in assets {
            guard let date = asset.creationDate else {
                // Flush current group and skip dateless assets
                if currentGroup.count >= 2 {
                    groups.append(currentGroup)
                }
                currentGroup = []
                continue
            }

            if let lastAsset = currentGroup.last,
               let lastDate = lastAsset.creationDate {
                let interval = date.timeIntervalSince(lastDate)
                if interval <= timeWindow {
                    currentGroup.append(asset)
                } else {
                    if currentGroup.count >= 2 {
                        groups.append(currentGroup)
                    }
                    currentGroup = [asset]
                }
            } else {
                currentGroup = [asset]
            }
        }

        // Don't forget the last group
        if currentGroup.count >= 2 {
            groups.append(currentGroup)
        }

        return groups
    }
}
