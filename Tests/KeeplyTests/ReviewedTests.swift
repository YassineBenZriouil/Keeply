import XCTest
@testable import Keeply

/// "Show reviewed photos": the persisted kept set, the filter it feeds, and the
/// swipe decisions that keep it up to date.

private func stub(_ id: String) -> PhotoItem {
    PhotoItem(
        id: id,
        asset: nil,
        creationDate: nil,
        mediaType: .image,
        fileSize: 1_000,
        duration: nil,
        isFavorited: false
    )
}

// MARK: - ReviewedStore

final class ReviewedStoreTests: XCTestCase {

    private var fileURL: URL!

    override func setUp() {
        super.setUp()
        fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("ReviewedStoreTests-\(UUID().uuidString)")
            .appendingPathComponent("reviewed-kept.json")
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: fileURL.deletingLastPathComponent())
        super.tearDown()
    }

    func test_add_and_remove() {
        let store = ReviewedStore(fileURL: nil)
        store.markKept(["a", "b"])
        store.markKept("c")
        store.unmarkKept("b")

        XCTAssertEqual(store.keptIDs, ["a", "c"])
        XCTAssertTrue(store.isKept("a"))
        XCTAssertFalse(store.isKept("b"))
    }

    func test_persists_across_instances() {
        let store = ReviewedStore(fileURL: fileURL)
        store.markKept(["a", "b", "c"])
        store.unmarkKept("b")
        store.flush()

        let reloaded = ReviewedStore(fileURL: fileURL)
        XCTAssertEqual(reloaded.keptIDs, ["a", "c"])
    }

    func test_debounced_save_lands_without_flush() {
        let store = ReviewedStore(fileURL: fileURL)
        store.markKept("a")

        let written = expectation(description: "file written")
        DispatchQueue.global().asyncAfter(deadline: .now() + ReviewedStore.saveDelay + 0.5) {
            written.fulfill()
        }
        wait(for: [written], timeout: ReviewedStore.saveDelay + 3)

        XCTAssertEqual(ReviewedStore(fileURL: fileURL).keptIDs, ["a"])
    }

    func test_in_memory_store_writes_nothing() {
        let store = ReviewedStore(fileURL: nil)
        store.markKept("a")
        store.flush()
        XCTAssertFalse(FileManager.default.fileExists(atPath: fileURL.path))
    }

    func test_unreadable_file_starts_empty() throws {
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try Data("not json".utf8).write(to: fileURL)

        XCTAssertTrue(ReviewedStore(fileURL: fileURL).keptIDs.isEmpty)
    }
}

// MARK: - Filtering

@MainActor
final class ReviewedFilterTests: XCTestCase {

    private let ids = ["kept", "queued", "fresh"]

    func test_off_excludes_kept_and_queued() {
        let filter = ReviewedFilter(showReviewed: false, keptIDs: ["kept"], queuedIDs: ["queued"])
        XCTAssertEqual(filter.apply(ids, id: { $0 }), ["fresh"])
    }

    func test_on_excludes_nothing() {
        let filter = ReviewedFilter(showReviewed: true, keptIDs: ["kept"], queuedIDs: ["queued"])
        XCTAssertFalse(filter.isActive)
        XCTAssertEqual(filter.apply(ids, id: { $0 }), ids)
    }

    func test_current_reads_the_setting_store_and_queue() {
        let suite = "ReviewedFilterTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }

        let deleteManager = DeleteManager(photoLibrary: MockPhotoLibrary())
        deleteManager.queueForDeletion(stub("queued"))
        let store = InMemoryReviewedStore(keptIDs: ["kept"])

        // Default (key never written) is off.
        let off = ReviewedFilter.current(deleteManager: deleteManager, store: store, defaults: defaults)
        XCTAssertEqual(off.excludedIDs, ["kept", "queued"])

        defaults.set(true, forKey: SettingsKeys.showReviewed)
        let on = ReviewedFilter.current(deleteManager: deleteManager, store: store, defaults: defaults)
        XCTAssertTrue(on.excludedIDs.isEmpty)
    }

    func test_similar_groups_shrink_and_disappear_below_two() {
        let groups = [["a", "b", "c"], ["d", "e"], ["f", "g"]]
        let filter = ReviewedFilter(showReviewed: false, keptIDs: ["a", "d"], queuedIDs: [])

        let result = SimilarPhotoFinder.removingReviewed(from: groups, filter: filter, id: { $0 })

        XCTAssertEqual(result, [["b", "c"], ["f", "g"]])
    }

    func test_similar_groups_untouched_when_showing_reviewed() {
        let groups = [["a", "b"], ["c", "d"]]
        let result = SimilarPhotoFinder.removingReviewed(from: groups, filter: .showAll, id: { $0 })
        XCTAssertEqual(result, groups)
    }
}

// MARK: - Swipe decisions keep the store in step

@MainActor
final class ReviewedCoordinatorTests: XCTestCase {

    private func makeCoordinator() -> (SwipeCoordinator, PhotoLoader, DeleteManager, InMemoryReviewedStore) {
        let loader = PhotoLoader(imageLoader: MockImageLoader(), assetFetcher: MockAssetFetcher())
        loader.loadItems((0..<5).map { stub("photo-\($0)") })
        let deleteManager = DeleteManager(photoLibrary: MockPhotoLibrary())
        let tracker = SessionTracker(userDefaults: MockUserDefaults())
        tracker.startSession()
        let store = InMemoryReviewedStore()
        let coordinator = SwipeCoordinator(
            photoLoader: loader,
            deleteManager: deleteManager,
            sessionTracker: tracker,
            swipeHistory: SwipeHistory(),
            reviewedStore: store
        )
        return (coordinator, loader, deleteManager, store)
    }

    func test_keep_records_and_delete_does_not() {
        let (coordinator, loader, _, store) = makeCoordinator()
        let first = loader.currentPhoto!
        coordinator.record(.kept, photo: first)
        let second = loader.currentPhoto!
        coordinator.record(.deleted, photo: second)

        XCTAssertEqual(store.keptIDs, [first.id])
    }

    func test_undoing_a_keep_forgets_it() {
        let (coordinator, loader, _, store) = makeCoordinator()
        coordinator.record(.kept, photo: loader.currentPhoto!)

        coordinator.undo()

        XCTAssertTrue(store.keptIDs.isEmpty)
    }

    func test_flipping_keep_to_delete_moves_it_to_the_queue() {
        let (coordinator, loader, deleteManager, store) = makeCoordinator()
        let photo = loader.currentPhoto!
        coordinator.record(.kept, photo: photo)
        let entry = coordinator.swipeHistory.entries.last!

        coordinator.toggle(entry: entry)

        XCTAssertTrue(store.keptIDs.isEmpty)
        XCTAssertEqual(deleteManager.trashQueue.map(\.id), [photo.id])
    }

    func test_flipping_delete_to_keep_records_it() {
        let (coordinator, loader, deleteManager, store) = makeCoordinator()
        let photo = loader.currentPhoto!
        coordinator.record(.deleted, photo: photo)
        let entry = coordinator.swipeHistory.entries.last!

        coordinator.toggle(entry: entry)

        XCTAssertEqual(store.keptIDs, [photo.id])
        XCTAssertTrue(deleteManager.trashQueue.isEmpty)
    }

    func test_kept_and_queued_photos_stay_out_of_the_next_pass() {
        let (coordinator, loader, deleteManager, store) = makeCoordinator()
        let kept = loader.currentPhoto!
        coordinator.record(.kept, photo: kept)
        let queued = loader.currentPhoto!
        coordinator.record(.deleted, photo: queued)

        let filter = ReviewedFilter(
            showReviewed: false,
            keptIDs: store.keptIDs,
            queuedIDs: Set(deleteManager.trashQueue.map(\.id))
        )
        let nextPass = filter.apply((0..<5).map { "photo-\($0)" }, id: { $0 })

        XCTAssertEqual(nextPass, ["photo-2", "photo-3", "photo-4"])
    }
}
