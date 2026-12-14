import SwiftUI

/// Lifetime totals on Home. With no history yet it explains the one gesture the
/// app is built on, next to the app's mark.
struct StatsCard: View {
    let photosDeleted: Int
    let storageFreed: Int64

    private var hasActivity: Bool {
        photosDeleted > 0
    }

    var body: some View {
        Group {
            if hasActivity {
                HStack(alignment: .top, spacing: YBZ.Space.s4) {
                    figure(photosDeleted.formatted(), label: photosDeleted == 1 ? "photo cleaned" : "photos cleaned")
                    Rectangle()
                        .fill(YBZ.Palette.borderSubtle)
                        .frame(width: 1)
                    figure(StorageFormatter.humanReadable(bytes: storageFreed), label: "freed so far")
                }
                .fixedSize(horizontal: false, vertical: true)
            } else {
                HStack(alignment: .center, spacing: YBZ.Space.s4) {
                    KeeplyMark(size: 48, background: YBZ.Palette.surfaceCard)
                    VStack(alignment: .leading, spacing: YBZ.Space.s1) {
                        Text("Right keeps, left sets aside")
                            .font(YBZ.Font.title)
                            .foregroundStyle(YBZ.Palette.textPrimary)
                        Text("Pick an album below. Nothing is deleted until you confirm.")
                            .font(YBZ.Font.caption)
                            .foregroundStyle(YBZ.Palette.textMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .ybzCard(padding: YBZ.Space.s5)
        .accessibilityElement(children: .combine)
    }

    private func figure(_ value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: YBZ.Space.s1) {
            Text(value)
                .font(YBZ.Font.display)
                .monospacedDigit()
                .foregroundStyle(YBZ.Palette.textPrimary)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
            Text(label)
                .font(YBZ.Font.caption)
                .foregroundStyle(YBZ.Palette.textMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview("With Stats") {
    StatsCard(photosDeleted: 247, storageFreed: 4_800_000_000)
        .padding()
}

#Preview("Zero State") {
    StatsCard(photosDeleted: 0, storageFreed: 0)
        .padding()
}
