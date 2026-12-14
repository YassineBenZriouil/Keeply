import SwiftUI

/// A scrollable panel showing all swipe decisions in the current session with per-item undo.
struct HistoryPanelView: View {
    @ObservedObject var swipeHistory: SwipeHistory
    let coordinator: SwipeCoordinator

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if swipeHistory.entries.isEmpty {
                    emptyState
                } else {
                    historyList
                }
            }
            .ybzPage()
            .navigationTitle("History")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        YBZEmptyState(
            symbol: "clock",
            title: "No decisions yet",
            message: "Each photo you keep or set aside shows up here, newest first."
        )
    }

    // MARK: - History List

    private var historyList: some View {
        List {
            ForEach(swipeHistory.reversedEntries) { entry in
                historyRow(entry: entry)
                    .listRowBackground(YBZ.Palette.bgPage)
                    .listRowSeparatorTint(YBZ.Palette.borderSubtle)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }

    // MARK: - History Row

    private func historyRow(entry: SwipeHistoryEntry) -> some View {
        let wasDeleted = entry.action == .deleted

        return HStack(spacing: YBZ.Space.s3) {
            AssetThumbnailView(asset: entry.photo.asset, side: 48)
                .frame(width: 48, height: 48)
                .clipShape(RoundedRectangle(cornerRadius: YBZ.Radius.tab, style: .continuous))

            VStack(alignment: .leading, spacing: YBZ.Space.half) {
                HStack(spacing: YBZ.Space.s1 + YBZ.Space.half) {
                    Image(systemName: wasDeleted ? "xmark" : "checkmark")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(YBZ.Palette.iconInactive)
                    Text(wasDeleted ? "Set aside" : "Kept")
                        .font(YBZ.Font.value)
                        .foregroundStyle(YBZ.Palette.textPrimary)
                }
                Text(formatTime(entry.timestamp))
                    .font(YBZ.Font.caption)
                    .monospacedDigit()
                    .foregroundStyle(YBZ.Palette.textMuted)
            }

            Spacer()

            Button(wasDeleted ? "Keep" : "Delete") {
                coordinator.toggle(entry: entry)
            }
            .buttonStyle(YBZButtonStyle(kind: wasDeleted ? .ghost : .destructive, fullWidth: false, compact: true))
        }
        .padding(.vertical, YBZ.Space.s1)
    }

    // MARK: - Time Formatter

    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .medium
        formatter.dateStyle = .none
        return formatter.string(from: date)
    }

}
