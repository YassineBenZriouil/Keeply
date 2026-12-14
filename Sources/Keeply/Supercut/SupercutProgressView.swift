import SwiftUI

/// Displays real-time progress while the supercut video is being generated.
struct SupercutProgressView: View {
    @ObservedObject var composer: SupercutComposer
    let onCancel: () -> Void
    let onComplete: (URL) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: YBZ.Space.s4) {
            Spacer()

            Text("Making your supercut")
                .font(YBZ.Font.headline)
                .foregroundStyle(YBZ.Palette.textPrimary)

            Text(composer.progress, format: .percent.precision(.fractionLength(0)))
                .font(YBZ.Font.figureLarge)
                .monospacedDigit()
                .foregroundStyle(YBZ.Palette.textPrimary)

            YBZProgressBar(value: Double(composer.progress))

            Text(composer.status)
                .font(YBZ.Font.body)
                .monospacedDigit()
                .foregroundStyle(YBZ.Palette.textMuted)

            if let error = composer.error {
                Text(error)
                    .font(YBZ.Font.body)
                    .foregroundStyle(YBZ.Palette.errorText)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()
            Spacer()

            Button("Cancel") {
                composer.cancel()
                onCancel()
            }
            .buttonStyle(YBZButtonStyle(kind: .ghost))
        }
        .padding(.horizontal, YBZ.Space.pageX)
        .padding(.bottom, YBZ.Space.s6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .ybzPage()
        .onChange(of: composer.isComplete) { complete in
            if complete, let url = composer.outputURL {
                onComplete(url)
            }
        }
    }
}
