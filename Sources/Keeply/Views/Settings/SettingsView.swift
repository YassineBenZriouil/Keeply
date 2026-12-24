import SwiftUI
import UIKit

struct SettingsView: View {
    @EnvironmentObject private var sessionTracker: SessionTracker
    @EnvironmentObject private var deleteManager: DeleteManager

    @Environment(\.dismiss) private var dismiss

    @AppStorage(SettingsKeys.sortOrder) private var sortOrder: String = PhotoSortOrder.newestFirst.rawValue
    @AppStorage(SettingsKeys.swipeSensitivity) private var swipeSensitivity: String = SwipeSensitivity.medium.rawValue
    @AppStorage(SettingsKeys.hapticFeedback) private var hapticFeedback: Bool = true
    @AppStorage(SettingsKeys.autoPlayVideos) private var autoPlayVideos: Bool = false
    @AppStorage(SettingsKeys.showReviewed) private var showReviewed: Bool = false
    @AppStorage(SettingsKeys.cardStyle) private var cardStyle: String = CardStyle.rounded.rawValue
    @AppStorage(SettingsKeys.cleanupReminders) private var cleanupReminders: Bool = false
    @AppStorage(SettingsKeys.reminderFrequency) private var reminderFrequency: String = ReminderFrequency.weekly.rawValue
    @AppStorage(AppearancePreference.storageKey) private var appearance: String = AppearancePreference.system.rawValue

    @State private var showResetConfirmation = false
    @State private var showClearQueueConfirmation = false

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    var body: some View {
        NavigationStack {
            List {
                // MARK: - Sorting
                Section {
                    Picker("Sort photos by", selection: $sortOrder) {
                        ForEach(PhotoSortOrder.allCases) { order in
                            Text(order.displayName).tag(order.rawValue)
                        }
                    }
                } header: {
                    Text("Sorting")
                }
                .ybzRow()

                // MARK: - Behavior
                Section {
                    Picker("Swipe sensitivity", selection: $swipeSensitivity) {
                        ForEach(SwipeSensitivity.allCases) { sensitivity in
                            Text(sensitivity.displayName).tag(sensitivity.rawValue)
                        }
                    }
                    Toggle("Haptic feedback", isOn: $hapticFeedback)
                    Toggle("Auto-play videos", isOn: $autoPlayVideos)
                    Toggle("Show reviewed photos", isOn: $showReviewed)
                } header: {
                    Text("Behavior")
                } footer: {
                    Text("Off: photos you already kept or marked for deletion don't come back when you swipe again. On: every photo shows, as before.")
                }
                .ybzRow()

                // MARK: - Deletion
                Section {
                    LabeledContent("Deleted photos go to", value: "Recently Deleted")
                } header: {
                    Text("Deletion")
                } footer: {
                    Text("Keeply never deletes anything until you confirm. Confirmed photos move to the Photos app's Recently Deleted album, where iOS keeps them for 30 days so you can recover them. To free the space immediately, empty Recently Deleted in the Photos app.")
                }
                .ybzRow()

                // MARK: - Appearance
                Section {
                    Picker("Theme", selection: $appearance) {
                        ForEach(AppearancePreference.allCases) { option in
                            Text(option.displayName).tag(option.rawValue)
                        }
                    }
                    Picker("Card style", selection: $cardStyle) {
                        ForEach(CardStyle.allCases) { style in
                            Text(style.displayName).tag(style.rawValue)
                        }
                    }
                } header: {
                    Text("Appearance")
                }
                .ybzRow()

                // MARK: - Reminders
                Section {
                    Toggle("Cleanup reminders", isOn: $cleanupReminders)
                        .onChange(of: cleanupReminders) { enabled in
                            if enabled {
                                let freq = ReminderFrequency(rawValue: reminderFrequency) ?? .weekly
                                ReminderManager.shared.enableReminders(frequency: freq)
                            } else {
                                ReminderManager.shared.disableReminders()
                            }
                        }
                    if cleanupReminders {
                        Picker("Frequency", selection: $reminderFrequency) {
                            ForEach(ReminderFrequency.allCases) { freq in
                                Text(freq.displayName).tag(freq.rawValue)
                            }
                        }
                        .onChange(of: reminderFrequency) { newValue in
                            if cleanupReminders, let freq = ReminderFrequency(rawValue: newValue) {
                                ReminderManager.shared.updateFrequency(freq)
                            }
                        }
                    }
                } header: {
                    Text("Reminders")
                } footer: {
                    Text("A reminder to go through the photos you took since your last session.")
                }
                .ybzRow()

                // MARK: - Session History
                Section {
                    LabeledContent("Photos reviewed") {
                        Text(formatNumber(sessionTracker.lifetimeStats.totalPhotosReviewed))
                            .monospacedDigit()
                    }
                    LabeledContent("Photos deleted") {
                        Text(formatNumber(sessionTracker.lifetimeStats.totalDeleted))
                            .monospacedDigit()
                    }
                    LabeledContent("Space freed") {
                        Text(StorageFormatter.humanReadable(bytes: sessionTracker.lifetimeStats.totalStorageFreed))
                            .monospacedDigit()
                    }
                    LabeledContent("Sessions") {
                        Text(formatNumber(sessionTracker.lifetimeStats.totalSessions))
                            .monospacedDigit()
                    }
                } header: {
                    Text("Totals")
                }
                .ybzRow()

                // MARK: - Data
                Section {
                    Button(role: .destructive) {
                        showResetConfirmation = true
                    } label: {
                        Text("Reset totals")
                    }
                    Button(role: .destructive) {
                        showClearQueueConfirmation = true
                    } label: {
                        Text("Clear the set-aside list")
                    }
                } header: {
                    Text("Data")
                }
                .ybzRow()

                // MARK: - About
                Section {
                    LabeledContent("Version", value: appVersion)
                    Link(destination: KeeplyLinks.author) {
                        LabeledContent("Made by", value: "Yassine Ben Zriouil")
                    }
                } header: {
                    Text("About")
                } footer: {
                    Text("Everything stays on your iPhone. Keeply has no servers and collects nothing.")
                }
                .ybzRow()
            }
            .ybzList()
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .alert("Reset your totals?", isPresented: $showResetConfirmation) {
                Button("Cancel", role: .cancel) {}
                Button("Reset", role: .destructive) {
                    let generator = UINotificationFeedbackGenerator()
                    generator.notificationOccurred(.warning)
                    resetLifetimeStats()
                }
            } message: {
                Text("Photos reviewed, deleted, space freed and sessions go back to zero. Your photos are not touched.")
            }
            .alert("Clear the set-aside list?", isPresented: $showClearQueueConfirmation) {
                Button("Cancel", role: .cancel) {}
                Button("Clear", role: .destructive) {
                    deleteManager.clearQueue()
                }
            } message: {
                Text("The photos stay in your library. Nothing is deleted.")
            }
        }
    }

    /// Formats a number with locale-aware grouping (e.g. 1,234).
    private func formatNumber(_ value: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    /// Resets lifetime stats by clearing the persisted UserDefaults keys.
    /// SessionTracker reads from UserDefaults so clearing these keys resets stats to zero.
    private func resetLifetimeStats() {
        let keys = [
            "kp_lifetime_reviewed",
            "kp_lifetime_deleted",
            "kp_lifetime_storage_freed",
            "kp_lifetime_sessions"
        ]
        for key in keys {
            UserDefaults.standard.removeObject(forKey: key)
        }
        // Trigger objectWillChange so the UI updates
        sessionTracker.objectWillChange.send()
    }
}

#Preview {
    SettingsView()
}

/// The author's site, linked from Settings > About.
enum KeeplyLinks {
    static let author = URL(string: "https://yassine.benzriouil.com")!
}
