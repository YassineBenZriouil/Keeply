import SwiftUI

/// A single photo card with drag gesture, pinch-to-zoom, rotation, overlay indicators, and haptics.
struct SwipeCardView: View {
    let photo: PhotoItem
    let swipeThreshold: CGFloat
    let onSwiped: (SwipeDirection) -> Void
    let onDoubleTap: () -> Void
    let onLongPress: () -> Void

    @AppStorage("settings_haptic_feedback") private var hapticFeedbackEnabled: Bool = true
    @AppStorage(SettingsKeys.cardStyle) private var cardStyle: String = CardStyle.rounded.rawValue
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var offset: CGFloat = 0
    @State private var isFlyingOff = false
    @State private var flyDirection: SwipeDirection = .none
    @State private var wasPastThreshold = false
    @State private var zoomScale: CGFloat = 1.0
    @State private var lastZoomScale: CGFloat = 1.0

    private let velocityThreshold: CGFloat = 500

    var body: some View {
        GeometryReader { geometry in
            let cardWidth = geometry.size.width - (isEdgeToEdge ? 0 : YBZ.Space.s8)
            let cardHeight = min(cardWidth * (4.0 / 3.0), geometry.size.height)
            let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)

            ZStack {
                // Photo image
                photoImage
                    .frame(width: cardWidth, height: cardHeight)
                    .background(YBZ.Palette.surfaceCard)
                    .clipShape(shape)
                    .scaleEffect(zoomScale)

                // Keep overlay (right swipe)
                if offset > 0 && zoomScale <= 1.0 {
                    keepOverlay
                        .frame(width: cardWidth, height: cardHeight)
                        .clipShape(shape)
                }

                // Delete overlay (left swipe)
                if offset < 0 && zoomScale <= 1.0 {
                    deleteOverlay
                        .frame(width: cardWidth, height: cardHeight)
                        .clipShape(shape)
                }
            }
            .frame(width: cardWidth, height: cardHeight)
            // Depth from a hairline, not a shadow.
            .overlay {
                if zoomScale <= 1.0 {
                    shape.strokeBorder(YBZ.Palette.borderSubtle, lineWidth: 1)
                }
            }
            .offset(x: isFlyingOff ? SwipeGestureCalculator.flyOffOffset(direction: flyDirection) : offset)
            .rotationEffect(
                .degrees(
                    isFlyingOff
                        ? SwipeGestureCalculator.flyOffRotation(direction: flyDirection)
                        : SwipeGestureCalculator.rotation(for: offset)
                ),
                anchor: .bottom
            )
            .opacity(isFlyingOff ? 0 : 1)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(zoomScale > 1.0 ? nil : dragGesture)
            .simultaneousGesture(pinchGesture)
            .onTapGesture(count: 2) {
                if zoomScale > 1.0 {
                    withAnimation(snapBack) {
                        zoomScale = 1.0
                        lastZoomScale = 1.0
                    }
                } else {
                    onDoubleTap()
                }
            }
            .onLongPressGesture(minimumDuration: 0.5) { onLongPress() }
        }
    }

    // MARK: - Style

    private var isEdgeToEdge: Bool {
        cardStyle == CardStyle.edgeToEdge.rawValue
    }

    private var cornerRadius: CGFloat {
        isEdgeToEdge ? 0 : YBZ.Radius.cardLarge
    }

    /// The card's return to rest after a drag that did not commit. This is the
    /// physical feel of the deck, so it stays, but it is critically damped (no
    /// bounce) and is skipped under Reduce Motion.
    private var snapBack: Animation? {
        reduceMotion ? nil : .interactiveSpring(response: 0.3, dampingFraction: 1)
    }

    // MARK: - Photo Image

    @ViewBuilder
    private var photoImage: some View {
        if let image = photo.fullImage ?? photo.thumbnail {
            ZStack {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)

                if photo.mediaType == .video {
                    Image(systemName: "play.fill")
                        .font(.title2)
                        .foregroundStyle(YBZ.Palette.onPhoto)
                        .frame(width: 56, height: 56)
                        .background(YBZ.Palette.photoPlate, in: Circle())

                    if let duration = photo.duration, duration > 0 {
                        VStack {
                            Spacer()
                            HStack {
                                Spacer()
                                Text(SwipeFormatters.duration(seconds: duration))
                                    .font(YBZ.Font.micro)
                                    .monospacedDigit()
                                    .foregroundStyle(YBZ.Palette.onPhoto)
                                    .padding(.horizontal, YBZ.Space.s2)
                                    .padding(.vertical, YBZ.Space.s1)
                                    .background(YBZ.Palette.photoPlate, in: RoundedRectangle(cornerRadius: YBZ.Radius.chip, style: .continuous))
                                    .padding(YBZ.Space.s3)
                            }
                        }
                    }
                }
            }
        } else {
            Rectangle()
                .fill(YBZ.Palette.surfaceCard)
                .overlay {
                    ProgressView()
                }
        }
    }

    // MARK: - Overlays

    private var keepOverlay: some View {
        decisionOverlay(
            symbol: "checkmark",
            label: "Keep",
            fill: YBZ.Palette.actionBg,
            ink: YBZ.Palette.actionText
        )
    }

    /// The delete side is the one place a full red wash is used: it marks the
    /// destructive half of the gesture while the finger is still down.
    private var deleteOverlay: some View {
        decisionOverlay(
            symbol: "xmark",
            label: "Delete",
            fill: YBZ.Palette.errorBorder,
            ink: .white
        )
    }

    private func decisionOverlay(symbol: String, label: String, fill: Color, ink: Color) -> some View {
        let opacity = SwipeGestureCalculator.overlayOpacity(for: offset, threshold: swipeThreshold)

        return ZStack {
            fill.opacity(opacity)

            VStack(spacing: YBZ.Space.s2) {
                Image(systemName: symbol)
                    .font(.system(size: 44, weight: .semibold))
                Text(label)
                    .font(.title2.weight(.semibold))
            }
            .foregroundStyle(ink)
            .opacity(opacity / 0.7)
        }
    }

    // MARK: - Pinch to Zoom

    private var pinchGesture: some Gesture {
        MagnificationGesture()
            .onChanged { value in
                let newScale = lastZoomScale * value
                zoomScale = min(max(newScale, 1.0), 5.0)
            }
            .onEnded { _ in
                lastZoomScale = zoomScale
                if zoomScale <= 1.05 {
                    withAnimation(snapBack) {
                        zoomScale = 1.0
                        lastZoomScale = 1.0
                    }
                }
            }
    }

    // MARK: - Drag Gesture

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 10)
            .onChanged { value in
                guard !isFlyingOff else { return }
                offset = value.translation.width

                let isPast = SwipeGestureCalculator.isPastThreshold(
                    offset: offset, threshold: swipeThreshold
                )
                if isPast && !wasPastThreshold {
                    lightHaptic()
                }
                wasPastThreshold = isPast
            }
            .onEnded { value in
                guard !isFlyingOff else { return }

                let velocity = value.predictedEndTranslation.width - value.translation.width
                let direction = SwipeGestureCalculator.swipeDirection(
                    offset: offset,
                    velocity: velocity,
                    threshold: swipeThreshold,
                    velocityThreshold: velocityThreshold
                )

                if direction != .none {
                    mediumHaptic()
                    flyOff(direction: direction)
                } else {
                    withAnimation(snapBack) {
                        offset = 0
                        wasPastThreshold = false
                    }
                }
            }
    }

    // MARK: - Fly Off

    /// Duration of the fly-off, and therefore how long before the deck advances.
    static let flyOffDuration: TimeInterval = 0.2

    private func flyOff(direction: SwipeDirection) {
        flyDirection = direction
        withAnimation(.easeOut(duration: Self.flyOffDuration)) {
            isFlyingOff = true
        }

        // Advance once the card is actually gone. This used to fire immediately,
        // "so next card loads without delay" — but `CardStack` renders the front
        // card at a fixed position in the view tree, so SwiftUI handed the next
        // photo to *this same view instance*, `isFlyingOff` stayed true, and the
        // new card was drawn at opacity 0 off-screen with every gesture rejected
        // by the `guard !isFlyingOff` below. One swipe killed the deck until the
        // screen was dismissed. `CardStack` now also keys the card on the photo's
        // id so the incoming card genuinely starts fresh.
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.flyOffDuration) {
            onSwiped(direction)
        }
    }

    // MARK: - Haptics

    private func lightHaptic() {
        guard hapticFeedbackEnabled else { return }
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
    }

    private func mediumHaptic() {
        guard hapticFeedbackEnabled else { return }
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
    }
}
