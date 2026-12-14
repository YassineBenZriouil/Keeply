import SwiftUI
import UIKit

/// The YBZ Design System, ported to SwiftUI.
///
/// Values come from YBZ-Design-System `tokens/` (DESIGN.md frontmatter and
/// `dist/css/tokens.css`). Black, white and greys only; `#ff3b30` is the one hue
/// and it only ever means "destructive" or "error". Depth comes from surface
/// luminance and 1px hairlines, never from shadows, gradients or blur.
///
/// Every colour is a dynamic light/dark pair, so the app follows the system
/// appearance (or the override picked in Settings) without any extra code.
enum YBZ {

    // MARK: - Colour roles

    enum Palette {
        // Surfaces: page → chrome → card. Wells go back to `recessed`.
        static let bgPage = dynamic(dark: 0x000000, light: 0xF5F5F7)
        static let bgRecessed = dynamic(dark: 0x000000, light: 0xF5F5F7)
        static let surfaceChrome = dynamic(dark: 0x0A0A0A, light: 0xFFFFFF)
        static let surfaceCard = dynamic(dark: 0x111111, light: 0xFAFAFA)

        // Hairlines.
        static let borderDefault = dynamic(dark: 0x1A1A1A, light: 0xD5D5D5)
        static let borderSubtle = dynamic(dark: 0x1E1E1E, light: 0xE5E5E5)
        static let borderInput = dynamic(dark: 0x2A2A2A, light: 0xC7C7C7)

        // States.
        static let stateHover = dynamic(dark: 0x141414, light: 0xF0F0F2)
        static let stateActive = dynamic(dark: 0x1A1A1A, light: 0xE8E8ED)

        // Text tiers.
        static let textPrimary = dynamic(dark: 0xFFFFFF, light: 0x1D1D1F)
        static let textSecondary = dynamic(dark: 0xC7C7C7, light: 0x555555)
        static let textTertiary = dynamic(dark: 0x999999, light: 0x888888)
        static let textMuted = dynamic(dark: 0x8A8A8A, light: 0x6E6E73)
        static let textGhost = dynamic(dark: 0x6E6E6E, light: 0x8E8E93)
        static let textDisabled = dynamic(dark: 0x4A4A4A, light: 0xAEAEB2)

        // Primary action: white on black in dark, near-black in light.
        static let actionBg = dynamic(dark: 0xFFFFFF, light: 0x1D1D1F)
        static let actionText = dynamic(dark: 0x000000, light: 0xFFFFFF)

        // The only hue. Light keeps the label dark and only the edge red.
        static let errorBorder = dynamic(dark: 0xFF3B30, light: 0xFF3B30)
        static let errorText = dynamic(dark: 0xFF3B30, light: 0x1D1D1F)

        // Icons.
        static let iconActive = dynamic(dark: 0xFFFFFF, light: 0x1D1D1F)
        static let iconInactive = dynamic(dark: 0x6E6E6E, light: 0x8E8E93)

        /// Switch track when on. Keeply extension token: the primary text colour
        /// would put a white knob on a white track in dark.
        static let toggleOn = dynamic(dark: 0x8A8A8A, light: 0x1D1D1F)

        /// Behind floating layers.
        static let scrim = Color(
            UIColor { trait in
                UIColor(white: 0, alpha: trait.userInterfaceStyle == .dark ? 0.6 : 0.25)
            }
        )

        /// Text and icons drawn on top of photos, where the system theme says
        /// nothing about what is underneath. Always white on a dark plate.
        static let onPhoto = Color.white
        static let photoPlate = Color.black.opacity(0.6)

        private static func dynamic(dark: UInt32, light: UInt32) -> Color {
            Color(
                UIColor { trait in
                    UIColor(hex: trait.userInterfaceStyle == .dark ? dark : light)
                }
            )
        }
    }

    // MARK: - Spacing (4pt grid, 8pt standard unit)

    enum Space {
        static let half: CGFloat = 2
        static let s1: CGFloat = 4
        static let s2: CGFloat = 8
        static let s3: CGFloat = 12
        static let s4: CGFloat = 16
        static let s5: CGFloat = 20
        static let s6: CGFloat = 24
        static let s7: CGFloat = 28
        static let s8: CGFloat = 32
        static let s10: CGFloat = 40
        static let s12: CGFloat = 48

        /// Horizontal page inset on iPhone (`panel-x-mobile`).
        static let pageX: CGFloat = 20
        /// Padding inside a card on iPhone (`card-padding-mobile`, on the grid).
        static let card: CGFloat = 16
        /// Minimum tap target.
        static let touchTarget: CGFloat = 44
        /// Height of a full-width button.
        static let control: CGFloat = 48
    }

    // MARK: - Radius

    enum Radius {
        static let chip: CGFloat = 6
        static let tab: CGFloat = 8
        static let control: CGFloat = 10
        /// Cards on iPhone (`card-mobile`). Nothing in the app is rounder than 16.
        static let card: CGFloat = 12
        static let cardLarge: CGFloat = 16
    }

    // MARK: - Type roles (system font, mapped to Dynamic Type)

    enum Font {
        /// Screen headline (`headline`).
        static let headline = SwiftUI.Font.largeTitle.weight(.bold)
        /// Section heading (`heading`).
        static let heading = SwiftUI.Font.title2.weight(.bold)
        /// Big figures (`display`). Always pair with `.monospacedDigit()`.
        static let display = SwiftUI.Font.system(.largeTitle).weight(.bold)
        /// The single hero figure on a screen (total size, progress).
        static let figureLarge = SwiftUI.Font.system(size: 56, weight: .bold)
        /// Row and card titles (`title`).
        static let title = SwiftUI.Font.body.weight(.semibold)
        /// Values next to labels (`value`).
        static let value = SwiftUI.Font.body
        /// Running text (`body`).
        static let body = SwiftUI.Font.subheadline
        /// Helper text and metadata (`caption`).
        static let caption = SwiftUI.Font.footnote
        /// Section labels (`label`), sentence case.
        static let label = SwiftUI.Font.footnote.weight(.medium)
        /// Small badges on photos (`micro`).
        static let micro = SwiftUI.Font.caption2.weight(.semibold)
        /// Primary and destructive buttons (`button`).
        static let button = SwiftUI.Font.body.weight(.semibold)
        /// Ghost buttons (`button-ghost`).
        static let buttonGhost = SwiftUI.Font.subheadline.weight(.medium)
    }

    // MARK: - Icon sizes

    enum Icon {
        /// Icon column next to a row label.
        static let row = SwiftUI.Font.body
        static let rowWidth: CGFloat = 24
        /// Large outline glyph on empty states.
        static let hero = SwiftUI.Font.system(size: 40, weight: .regular)
        /// Glyph above a full-screen message (access gate, onboarding, done).
        static let message = SwiftUI.Font.system(size: 48, weight: .regular)
    }

    // MARK: - Motion

    enum Motion {
        static let hover: Double = 0.15
        static let focus: Double = 0.2
        static let dialog: Double = 0.25
        static let layout: Double = 0.3

        /// The one easing curve, or no animation at all under Reduce Motion.
        static func ease(_ duration: Double, reduceMotion: Bool) -> Animation? {
            reduceMotion ? nil : .easeOut(duration: duration)
        }
    }
}

// MARK: - Hex helper

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

// MARK: - Appearance preference

/// System / Light / Dark, stored in `@AppStorage` and applied at the root.
enum AppearancePreference: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    static let storageKey = "settings_appearance"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

// MARK: - Buttons

/// Full-width button. One primary per screen; secondary actions are ghost;
/// destructive actions are outlined in red, never filled.
struct YBZButtonStyle: ButtonStyle {
    enum Kind {
        case primary
        case ghost
        case destructive
    }

    var kind: Kind = .primary
    var fullWidth = true
    /// Small inline button for rows: 32pt tall, `tab` radius, ghost type size.
    var compact = false

    func makeBody(configuration: Configuration) -> some View {
        YBZButtonBody(kind: kind, fullWidth: fullWidth, compact: compact, configuration: configuration)
    }
}

private struct YBZButtonBody: View {
    let kind: YBZButtonStyle.Kind
    let fullWidth: Bool
    let compact: Bool
    let configuration: ButtonStyle.Configuration

    @Environment(\.isEnabled) private var isEnabled

    private var radius: CGFloat {
        compact ? YBZ.Radius.tab : YBZ.Radius.control
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)

        configuration.label
            .font(compact || kind == .ghost ? YBZ.Font.buttonGhost : YBZ.Font.button)
            .foregroundStyle(foreground)
            .lineLimit(1)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .frame(minHeight: compact ? 32 : YBZ.Space.control)
            .padding(.horizontal, fullWidth ? 0 : (compact ? YBZ.Space.s3 : YBZ.Space.s4))
            .background(background, in: shape)
            .overlay {
                shape.strokeBorder(border, lineWidth: 1)
            }
            .contentShape(shape)
            .opacity(configuration.isPressed ? 0.65 : 1)
    }

    private var foreground: Color {
        guard isEnabled else { return YBZ.Palette.textDisabled }
        switch kind {
        case .primary: return YBZ.Palette.actionText
        case .ghost: return YBZ.Palette.textPrimary
        case .destructive: return YBZ.Palette.errorText
        }
    }

    private var background: Color {
        switch kind {
        case .primary: return isEnabled ? YBZ.Palette.actionBg : YBZ.Palette.stateActive
        case .ghost, .destructive: return .clear
        }
    }

    private var border: Color {
        switch kind {
        case .primary: return .clear
        case .ghost: return YBZ.Palette.borderInput
        case .destructive: return isEnabled ? YBZ.Palette.errorBorder : YBZ.Palette.borderInput
        }
    }
}

/// Rows and cards that act as buttons: pressed = opacity 0.65, no scaling.
struct PressDownButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.65 : 1)
    }
}

// MARK: - Surfaces

extension View {
    /// Card surface: `surface-card`, 1px `border-subtle`, 12pt radius, no shadow.
    func ybzCard(padding: CGFloat = YBZ.Space.card) -> some View {
        self
            .padding(padding)
            .background(YBZ.Palette.surfaceCard, in: RoundedRectangle(cornerRadius: YBZ.Radius.card, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: YBZ.Radius.card, style: .continuous)
                    .strokeBorder(YBZ.Palette.borderSubtle, lineWidth: 1)
            }
    }

    /// Page background for screens that are not system lists.
    func ybzPage() -> some View {
        background(YBZ.Palette.bgPage.ignoresSafeArea())
    }

    /// Grouped `List`/`Form` styled with YBZ surfaces instead of system greys.
    func ybzList() -> some View {
        self
            .scrollContentBackground(.hidden)
            .background(YBZ.Palette.bgPage.ignoresSafeArea())
    }

    /// Animation that honours Reduce Motion.
    func ybzAnimation<V: Equatable>(_ duration: Double = YBZ.Motion.focus, value: V) -> some View {
        modifier(YBZAnimationModifier(duration: duration, value: value))
    }
}

private struct YBZAnimationModifier<V: Equatable>: ViewModifier {
    let duration: Double
    let value: V
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.animation(YBZ.Motion.ease(duration, reduceMotion: reduceMotion), value: value)
    }
}

/// List row background for `List`/`Form` sections.
extension View {
    func ybzRow() -> some View {
        listRowBackground(YBZ.Palette.surfaceCard)
    }
}

// MARK: - Small shared pieces

/// Sentence-case label above a group of rows.
struct YBZSectionLabel: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text)
            .font(YBZ.Font.label)
            .foregroundStyle(YBZ.Palette.textMuted)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Icon, title and one line of help, centred in the available space.
struct YBZEmptyState: View {
    let symbol: String
    let title: String
    var message: String?

    var body: some View {
        VStack(spacing: YBZ.Space.s3) {
            Image(systemName: symbol)
                .font(YBZ.Icon.hero)
                .foregroundStyle(YBZ.Palette.iconInactive)
                .accessibilityHidden(true)
            Text(title)
                .font(YBZ.Font.title)
                .foregroundStyle(YBZ.Palette.textPrimary)
            if let message {
                Text(message)
                    .font(YBZ.Font.body)
                    .foregroundStyle(YBZ.Palette.textMuted)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.horizontal, YBZ.Space.s10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Thin determinate bar: `surface-chrome` track with a hairline, primary fill.
struct YBZProgressBar: View {
    let value: Double
    var height: CGFloat = 4

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(YBZ.Palette.borderSubtle)
                Capsule()
                    .fill(YBZ.Palette.textPrimary)
                    .frame(width: geo.size.width * CGFloat(min(max(value, 0), 1)))
            }
        }
        .frame(height: height)
        .ybzAnimation(YBZ.Motion.layout, value: value)
        .accessibilityElement()
        .accessibilityValue(Text("\(Int(value * 100)) percent"))
    }
}

/// A small numeric badge in a hairline chip, used next to labels.
struct YBZCountChip: View {
    let count: Int
    var destructive = false

    var body: some View {
        Text("\(count)")
            .font(YBZ.Font.micro)
            .monospacedDigit()
            .foregroundStyle(destructive ? YBZ.Palette.errorText : YBZ.Palette.textPrimary)
            .padding(.horizontal, YBZ.Space.s1 + YBZ.Space.half)
            .padding(.vertical, YBZ.Space.half)
            .overlay {
                RoundedRectangle(cornerRadius: YBZ.Radius.chip, style: .continuous)
                    .strokeBorder(destructive ? YBZ.Palette.errorBorder : YBZ.Palette.borderInput, lineWidth: 1)
            }
    }
}

// MARK: - Keeply mark

/// The app icon's glyph: a card held in front of a tilted one, with a check.
/// Drawn in `textPrimary` so it reads white on black and black on light,
/// exactly like the icon.
struct KeeplyMark: View {
    var size: CGFloat = 64
    /// The surface the mark sits on, used for the cut-out gap and the check.
    var background: Color = YBZ.Palette.bgPage

    var body: some View {
        Canvas { context, canvasSize in
            // Geometry is taken from the 1024pt icon, cropped to its 540pt glyph box.
            let scale = canvasSize.width / 540
            func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
                CGPoint(x: (x - 222) * scale, y: (y - 226) * scale)
            }
            let ink = GraphicsContext.Shading.color(YBZ.Palette.textPrimary)
            let gap = GraphicsContext.Shading.color(background)

            // Back card: outlined, tilted.
            let back = Path(
                roundedRect: CGRect(x: -150 * scale, y: -215 * scale, width: 300 * scale, height: 430 * scale),
                cornerRadius: 56 * scale,
                style: .continuous
            )
            var backContext = context
            backContext.translateBy(x: p(432, 470).x, y: p(432, 470).y)
            backContext.rotate(by: .degrees(-12))
            backContext.stroke(back, with: ink, lineWidth: 38 * scale)

            // Front card, with a cut-out gap around it.
            let frontRect = CGRect(origin: p(400, 350), size: CGSize(width: 330 * scale, height: 410 * scale))
            let front = Path(roundedRect: frontRect, cornerRadius: 58 * scale, style: .continuous)
            context.stroke(front, with: gap, lineWidth: 72 * scale)
            context.fill(front, with: ink)

            // Check.
            var check = Path()
            check.move(to: p(468, 545))
            check.addLine(to: p(537, 612))
            check.addLine(to: p(660, 480))
            context.stroke(
                check,
                with: gap,
                style: StrokeStyle(lineWidth: 46 * scale, lineCap: .round, lineJoin: .round)
            )
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
