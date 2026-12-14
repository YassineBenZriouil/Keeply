import Foundation
import Combine

/// Counts for a single swipe session, shown on the session summary screen.
struct SessionStats {
    var photosReviewed: Int = 0
    var photosKept: Int = 0
    var photosDeleted: Int = 0
    var storageFreed: Int64 = 0
}

/// Lifetime totals persisted to UserDefaults, shown on Home and in Settings.
struct LifetimeStats {
    var totalPhotosReviewed: Int = 0
    var totalDeleted: Int = 0
    var totalStorageFreed: Int64 = 0
    var totalSessions: Int = 0
}

/// Tracks the current session and the persisted lifetime totals.
final class SessionTracker: ObservableObject {

    // MARK: - Keys

    private enum Keys {
        static let totalReviewed = "kp_lifetime_reviewed"
        static let totalDeleted = "kp_lifetime_deleted"
        static let totalStorageFreed = "kp_lifetime_storage_freed"
        static let totalSessions = "kp_lifetime_sessions"
    }

    // MARK: - Public State

    @Published private(set) var sessionStats = SessionStats()

    var lifetimeStats: LifetimeStats {
        LifetimeStats(
            totalPhotosReviewed: userDefaults.integer(forKey: Keys.totalReviewed),
            totalDeleted: userDefaults.integer(forKey: Keys.totalDeleted),
            totalStorageFreed: Int64(userDefaults.integer(forKey: Keys.totalStorageFreed)),
            totalSessions: userDefaults.integer(forKey: Keys.totalSessions)
        )
    }

    // MARK: - Private

    private let userDefaults: UserDefaultsStoring

    // MARK: - Init

    init(userDefaults: UserDefaultsStoring = UserDefaults.standard) {
        self.userDefaults = userDefaults
    }

    // MARK: - Session Lifecycle

    func startSession() {
        sessionStats = SessionStats()
    }

    func resetSession() {
        sessionStats = SessionStats()
    }

    /// Records a single photo review.
    /// - Parameters:
    ///   - kept: true if the user swiped right (keep), false for left (delete)
    ///   - fileSize: size in bytes of the reviewed photo
    func recordReview(kept: Bool, fileSize: Int64) {
        sessionStats.photosReviewed += 1

        if kept {
            sessionStats.photosKept += 1
        } else {
            sessionStats.photosDeleted += 1
            sessionStats.storageFreed += fileSize
        }
    }

    /// Rolls back a recorded review.
    ///
    /// Every undo has to reach this method. `endSession()` persists the session
    /// counters into the lifetime totals shown on Home and in Settings, so an undo
    /// that only rewinds the deck leaves both the "photos cleaned" figure and the
    /// storage-freed figure permanently overstated.
    func undoReview(kept: Bool, fileSize: Int64) {
        guard sessionStats.photosReviewed > 0 else { return }

        if kept {
            guard sessionStats.photosKept > 0 else { return }
            sessionStats.photosKept -= 1
        } else {
            guard sessionStats.photosDeleted > 0 else { return }
            sessionStats.photosDeleted -= 1
            sessionStats.storageFreed = max(0, sessionStats.storageFreed - fileSize)
        }

        sessionStats.photosReviewed -= 1
    }

    /// Ends the session and adds its counts to the lifetime totals.
    func endSession() {
        let prevReviewed = userDefaults.integer(forKey: Keys.totalReviewed)
        userDefaults.set(prevReviewed + sessionStats.photosReviewed, forKey: Keys.totalReviewed)

        let prevDeleted = userDefaults.integer(forKey: Keys.totalDeleted)
        userDefaults.set(prevDeleted + sessionStats.photosDeleted, forKey: Keys.totalDeleted)

        let prevStorage = userDefaults.integer(forKey: Keys.totalStorageFreed)
        userDefaults.set(prevStorage + Int(sessionStats.storageFreed), forKey: Keys.totalStorageFreed)

        let prevSessions = userDefaults.integer(forKey: Keys.totalSessions)
        userDefaults.set(prevSessions + 1, forKey: Keys.totalSessions)
    }
}
