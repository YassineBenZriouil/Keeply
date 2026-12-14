import Foundation

struct OnboardingPage: Identifiable {
    let id: Int
    let iconName: String
    let title: String
    let subtitle: String

    static let allPages: [OnboardingPage] = [
        OnboardingPage(
            id: 0,
            iconName: "checkmark.rectangle.stack",
            title: "Swipe to clean",
            subtitle: "Swipe right to keep a photo, left to set it aside. Nothing is deleted until you confirm."
        ),
        OnboardingPage(
            id: 1,
            iconName: "photo.on.rectangle.angled",
            title: "Pick your mess",
            subtitle: "Start with one album, one month, your screenshots, or the blurry and badly framed shots."
        ),
        OnboardingPage(
            id: 2,
            iconName: "internaldrive",
            title: "Free up space",
            subtitle: "See what takes up space in your library and how much each session gives back."
        )
    ]
}
