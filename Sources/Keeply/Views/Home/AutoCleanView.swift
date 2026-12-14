import SwiftUI
import Photos

/// View showing toggleable cleanup rules with a "Find Matches" action.
struct AutoCleanView: View {
    @EnvironmentObject private var deleteManager: DeleteManager
    @EnvironmentObject private var sessionTracker: SessionTracker

    @State private var rules: [CleanupRule] = CleanupRule.loadPresets()
    @State private var isScanning = false
    @State private var scanProgress: Double = 0
    @State private var matchedAssets: [PHAsset] = []
    @State private var estimatedBytes: Int64 = 0
    @State private var hiddenCount = 0
    @State private var hasScanned = false
    @State private var navigateToSwipe = false

    private let engine = CleanupRuleEngine()

    private var enabledCount: Int {
        rules.filter(\.isEnabled).count
    }

    private var hasResults: Bool {
        hasScanned && !matchedAssets.isEmpty
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: YBZ.Space.s6) {
                Text("Turn on the rules you want, then find the photos and videos that match. You review every match before anything is deleted.")
                    .font(YBZ.Font.body)
                    .foregroundStyle(YBZ.Palette.textMuted)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(alignment: .leading, spacing: YBZ.Space.s2) {
                    YBZSectionLabel("Rules")
                        .padding(.horizontal, YBZ.Space.s1)

                    VStack(spacing: 0) {
                        ForEach(Array(rules.enumerated()), id: \.element.id) { index, rule in
                            if index > 0 {
                                Rectangle()
                                    .fill(YBZ.Palette.borderSubtle)
                                    .frame(height: 1)
                                    .padding(.leading, YBZ.Space.card + YBZ.Icon.rowWidth + YBZ.Space.s3)
                            }
                            ruleRow(rule: rule, index: index)
                        }
                    }
                    .ybzCard(padding: 0)
                }

                if hasScanned {
                    resultsSection
                }

                if enabledCount > 0 {
                    Button {
                        Task { await runScan() }
                    } label: {
                        HStack(spacing: YBZ.Space.s2) {
                            if isScanning {
                                ProgressView()
                                Text("Searching… \(Int(scanProgress * 100))%")
                                    .monospacedDigit()
                            } else {
                                Image(systemName: "magnifyingglass")
                                Text(hasScanned ? "Search again" : "Find matches")
                            }
                        }
                    }
                    .buttonStyle(YBZButtonStyle(kind: hasResults ? .ghost : .primary))
                    .disabled(isScanning)
                } else {
                    Text("Turn on at least one rule to search.")
                        .font(YBZ.Font.caption)
                        .foregroundStyle(YBZ.Palette.textMuted)
                }
            }
            .padding(.horizontal, YBZ.Space.pageX)
            .padding(.top, YBZ.Space.s2)
            .padding(.bottom, YBZ.Space.s8)
        }
        .ybzPage()
        .navigationTitle("Auto Clean")
        .navigationBarTitleDisplayMode(.large)
        .navigationDestination(isPresented: $navigateToSwipe) {
            SwipeView(albumName: "Auto Clean", albumSource: .autoClean)
                .environmentObject(deleteManager)
                .environmentObject(sessionTracker)
        }
    }

    // MARK: - Rule Row

    private func ruleRow(rule: CleanupRule, index: Int) -> some View {
        Toggle(isOn: Binding(
            get: { rules[index].isEnabled },
            set: { newValue in
                rules[index].isEnabled = newValue
                CleanupRule.saveEnabledRules(rules)
                // Clear previous results when rules change
                if hasScanned {
                    hasScanned = false
                    matchedAssets = []
                    estimatedBytes = 0
                }
            }
        )) {
            HStack(spacing: YBZ.Space.s3) {
                Image(systemName: rule.iconName)
                    .font(YBZ.Icon.row)
                    .foregroundStyle(rule.isEnabled ? YBZ.Palette.iconActive : YBZ.Palette.iconInactive)
                    .frame(width: YBZ.Icon.rowWidth)

                VStack(alignment: .leading, spacing: YBZ.Space.half) {
                    Text(rule.name)
                        .font(YBZ.Font.value)
                        .foregroundStyle(YBZ.Palette.textPrimary)
                        .lineLimit(1)
                    Text(rule.description)
                        .font(YBZ.Font.caption)
                        .foregroundStyle(YBZ.Palette.textMuted)
                        .lineLimit(2)
                }
            }
        }
        .padding(.horizontal, YBZ.Space.card)
        .padding(.vertical, YBZ.Space.s3)
        .frame(minHeight: 64)
    }

    // MARK: - Results Section

    private var resultsSection: some View {
        VStack(alignment: .leading, spacing: YBZ.Space.s4) {
            if matchedAssets.isEmpty {
                VStack(alignment: .leading, spacing: YBZ.Space.s1) {
                    Text(hiddenCount > 0 ? "You've been through every match" : "Nothing matches these rules")
                        .font(YBZ.Font.title)
                        .foregroundStyle(YBZ.Palette.textPrimary)
                    Text(hiddenCount > 0
                         ? "Turn on Show reviewed photos in Settings to see them again."
                         : "Try turning on another rule.")
                        .font(YBZ.Font.caption)
                        .foregroundStyle(YBZ.Palette.textMuted)
                }
            } else {
                VStack(alignment: .leading, spacing: YBZ.Space.s1) {
                    Text(matchedAssets.count.formatted())
                        .font(YBZ.Font.display)
                        .monospacedDigit()
                        .foregroundStyle(YBZ.Palette.textPrimary)
                    Text(matchedAssets.count == 1 ? "match, about \(formattedStorage)" : "matches, about \(formattedStorage)")
                        .font(YBZ.Font.caption)
                        .monospacedDigit()
                        .foregroundStyle(YBZ.Palette.textMuted)
                }

                Button {
                    // Store matched assets for PhotoLoader to pick up
                    AutoCleanAssetStore.shared.assets = matchedAssets
                    navigateToSwipe = true
                } label: {
                    Text("Review matches")
                }
                .buttonStyle(YBZButtonStyle())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .ybzCard(padding: YBZ.Space.s5)
    }

    // MARK: - Actions

    private func runScan() async {
        isScanning = true
        scanProgress = 0
        hasScanned = false

        let filter = ReviewedFilter.current(deleteManager: deleteManager)
        let result = await engine.findMatches(for: rules, filter: filter) { progress in
            scanProgress = progress
        }

        matchedAssets = result.assets
        estimatedBytes = result.estimatedBytes
        hiddenCount = result.hiddenCount
        isScanning = false
        hasScanned = true
    }

    private var formattedStorage: String {
        ByteCountFormatter.string(fromByteCount: estimatedBytes, countStyle: .file)
    }
}

// MARK: - Shared Asset Store

/// Holds pre-filtered assets from AutoCleanView so PhotoLoader can pick them up.
final class AutoCleanAssetStore {
    static let shared = AutoCleanAssetStore()
    var assets: [PHAsset] = []
    private init() {}
}
