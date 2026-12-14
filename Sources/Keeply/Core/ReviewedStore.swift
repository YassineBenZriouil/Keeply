import Foundation
import Photos
import SwiftUI

/// Remembers the photos the user chose to keep, so that with
/// Settings > "Show reviewed photos" off they don't come back on the next pass.
///
/// The set holds `PHAsset.localIdentifier`s and can reach tens of thousands of
/// entries on a real library, so it lives in a JSON file in Application Support
/// rather than in UserDefaults. It is read once, kept in memory, and written
/// back on a background queue shortly after the last change.
///
/// Photos set aside for deletion are not stored here: they are excluded through
/// `DeleteManager.trashQueue`, and once a deletion is confirmed they are gone
/// from the library anyway.
final class ReviewedStore: ReviewedStoring {

    /// The app's store. DEBUG screenshot captures get a throwaway in-memory one
    /// so scripted keeps never leak into the next capture (or into the demo
    /// footage, which asserts an exact card count).
    static let shared: ReviewedStore = {
        #if DEBUG
        if ScreenshotMode.isActive {
            return ReviewedStore(fileURL: nil)
        }
        #endif
        return ReviewedStore(fileURL: defaultFileURL)
    }()

    static var defaultFileURL: URL? {
        FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first?
            .appendingPathComponent("reviewed-kept.json")
    }

    /// Delay between the last change and the write, so a fast run of swipes
    /// costs one write rather than one per card.
    static let saveDelay: TimeInterval = 0.5

    private let fileURL: URL?
    private let lock = NSLock()
    private let ioQueue = DispatchQueue(label: "com.ybz.Keeply.ReviewedStore", qos: .utility)
    private var ids: Set<String>
    private var pendingSave: DispatchWorkItem?

    /// - Parameter fileURL: where the set is persisted; `nil` keeps it in memory only.
    init(fileURL: URL?) {
        self.fileURL = fileURL
        self.ids = Self.load(from: fileURL)
    }

    // MARK: - ReviewedStoring

    var keptIDs: Set<String> {
        lock.lock()
        defer { lock.unlock() }
        return ids
    }

    func markKept(_ ids: [String]) {
        guard !ids.isEmpty else { return }
        lock.lock()
        let before = self.ids.count
        self.ids.formUnion(ids)
        let changed = self.ids.count != before
        lock.unlock()
        if changed { scheduleSave() }
    }

    func unmarkKept(_ ids: [String]) {
        guard !ids.isEmpty else { return }
        lock.lock()
        let before = self.ids.count
        self.ids.subtract(ids)
        let changed = self.ids.count != before
        lock.unlock()
        if changed { scheduleSave() }
    }

    // MARK: - Persistence

    /// Writes any pending change right away (on the I/O queue, without blocking
    /// the caller). Used when the app goes to the background.
    func saveSoon() {
        lock.lock()
        let hadPending = pendingSave != nil
        pendingSave?.cancel()
        pendingSave = nil
        lock.unlock()
        guard hadPending else { return }
        ioQueue.async { [weak self] in self?.write() }
    }

    /// Writes synchronously. For tests.
    func flush() {
        lock.lock()
        pendingSave?.cancel()
        pendingSave = nil
        lock.unlock()
        ioQueue.sync { write() }
    }

    private func scheduleSave() {
        guard fileURL != nil else { return }
        let work = DispatchWorkItem { [weak self] in self?.write() }
        lock.lock()
        pendingSave?.cancel()
        pendingSave = work
        lock.unlock()
        ioQueue.asyncAfter(deadline: .now() + Self.saveDelay, execute: work)
    }

    /// Runs on `ioQueue`.
    private func write() {
        guard let fileURL else { return }
        lock.lock()
        let snapshot = ids
        pendingSave = nil
        lock.unlock()

        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let data = try JSONEncoder().encode(snapshot.sorted())
            try data.write(to: fileURL, options: .atomic)
        } catch {
            // Losing the kept set only means some photos show up again; never
            // worth interrupting the user for.
        }
    }

    private static func load(from fileURL: URL?) -> Set<String> {
        guard let fileURL,
              let data = try? Data(contentsOf: fileURL),
              let list = try? JSONDecoder().decode([String].self, from: data) else {
            return []
        }
        return Set(list)
    }
}

// MARK: - Filter

/// Which photos to leave out of a deck, grid or scan.
///
/// Built on the main actor from a snapshot (the kept set plus the deletion
/// queue), then applied off the main thread after the PhotoKit fetch:
/// `PHFetchOptions` can't express "localIdentifier NOT IN <huge set>"
/// efficiently, so filtering is a Set lookup per asset instead.
struct ReviewedFilter {
    let excludedIDs: Set<String>

    /// Excludes nothing: "Show reviewed photos" is on.
    static let showAll = ReviewedFilter(excludedIDs: [])

    init(excludedIDs: Set<String>) {
        self.excludedIDs = excludedIDs
    }

    init(showReviewed: Bool, keptIDs: Set<String>, queuedIDs: Set<String>) {
        self.excludedIDs = showReviewed ? [] : keptIDs.union(queuedIDs)
    }

    /// The filter for the current setting, kept set and deletion queue.
    @MainActor
    static func current(
        deleteManager: DeleteManager,
        store: any ReviewedStoring = ReviewedStore.shared,
        defaults: UserDefaults = .standard
    ) -> ReviewedFilter {
        let showReviewed = defaults.bool(forKey: SettingsKeys.showReviewed)
        if showReviewed { return .showAll }
        return ReviewedFilter(
            showReviewed: false,
            keptIDs: store.keptIDs,
            queuedIDs: Set(deleteManager.trashQueue.map(\.id))
        )
    }

    var isActive: Bool { !excludedIDs.isEmpty }

    func includes(_ id: String) -> Bool {
        !excludedIDs.contains(id)
    }

    func apply<T>(_ items: [T], id: (T) -> String) -> [T] {
        guard isActive else { return items }
        return items.filter { includes(id($0)) }
    }

    func apply(_ assets: [PHAsset]) -> [PHAsset] {
        apply(assets, id: \.localIdentifier)
    }
}

// MARK: - Empty state

extension YBZEmptyState {
    /// Shown when "Show reviewed photos" is off and every photo in a place has
    /// already been kept or set aside.
    static func allReviewed(title: String) -> YBZEmptyState {
        YBZEmptyState(
            symbol: "checkmark.circle",
            title: title,
            message: "Turn on Show reviewed photos in Settings to see them again."
        )
    }
}
