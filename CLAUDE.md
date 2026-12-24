# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Keeply is a native iPhone app for cleaning up the photo library one card at a time: swipe right to keep, left to queue for deletion, and nothing is deleted until you confirm the queue. On top of the swipe deck it has on-device tools: Smart Cleanup (low-quality photos first), Similar Photos (bursts of shots taken seconds apart, best one first), Auto Clean rules, and Supercut (a music montage of your best photos). It is free: no paywall, no achievements or streaks, no network, no analytics, no account.

Keeply started as SwipeClean by Mark Santos (MIT). His copyright stays in `LICENSE`. It was renamed and redesigned in the YBZ Design System, and the paywall and achievements were removed.

## Rules

- **Git:** work directly on `main`. Never create branches or worktrees. Never mention Claude or any AI in a commit message (no `Co-Authored-By` trailer, no "Generated with" line).
- **Never put the author's email address anywhere** (code, docs, plist, commits you write). The author credit is Yassine Ben Zriouil, linking to `https://yassine.benzriouil.com` (`SettingsView.swift`).
- **No GitHub or repo link in the app UI.**
- **Keep the MIT credit to Mark Santos in `LICENSE`.** Don't edit or remove it.
- **Markdown filenames are uppercase** (`README.md`, `CLAUDE.md`).
- **`project.yml` is the source of truth** for the Xcode project. See [Gotchas](#gotchas).
- **The UI follows the YBZ Design System** through `Sources/Keeply/Design/YBZ.swift`. See [UI](#ui-ybz-design-system).
- **No network.** Nothing leaves the device: no analytics, no crash reporting, no remote config. The only URL in the app is the author credit link.

## Stack

| | |
|---|---|
| Platform | iOS 16.0+ (deployment target), iPhone only (`TARGETED_DEVICE_FAMILY: "1"`) |
| Language / UI | Swift 5.9, SwiftUI (UIKit only where SwiftUI has no equivalent: share sheet, music/document pickers) |
| Frameworks | Photos (PhotoKit), Vision (face detection, attention-based saliency), Core Image (Laplacian sharpness), AVFoundation/AVKit (Supercut render and preview), MediaPlayer (Apple Music picker), UserNotifications (local cleanup reminders) |
| Project | XcodeGen (`project.yml` generates `Keeply.xcodeproj`), no Swift packages, no third-party code |
| Identity | Bundle `com.ybz.Keeply`, team `4YYKUV3XX3`, automatic signing, version `1.0.0` (1) |
| Tests | XCTest: `KeeplyTests` (unit, in the `Keeply` scheme) and `KeeplyUITests` (only in the `KeeplyPermission` scheme) |

## Commands

Run from the repo root.

| Command | What it does |
|---|---|
| `xcodegen generate` | Regenerate `Keeply.xcodeproj` from `project.yml`. Run it after editing `project.yml` or adding, removing or renaming any source file, and commit the regenerated project |
| `xcodebuild -project Keeply.xcodeproj -scheme Keeply -destination 'generic/platform=iOS Simulator' build CODE_SIGNING_ALLOWED=NO` | Simulator build, no signing needed |
| `xcodebuild test -project Keeply.xcodeproj -scheme Keeply -destination 'platform=iOS Simulator,name=iPhone 18 Pro' -testLanguage en -testRegion US CODE_SIGNING_ALLOWED=NO` | Unit tests (`Tests/KeeplyTests`), headless |
| `xcodebuild -project Keeply.xcodeproj -scheme Keeply -destination 'generic/platform=iOS' -configuration Debug -derivedDataPath build -allowProvisioningUpdates build` | Signed build for a real iPhone (app at `build/Build/Products/Debug-iphoneos/Keeply.app`; `build/` is gitignored) |
| `scripts/build_unsigned_ipa.sh [output.ipa]` | Unsigned Release `Keeply.ipa` (default `build/Keeply.ipa`) for sideloading with AltStore or Sideloadly; the file the landing page offers. Installs nothing |
| `xcrun devicectl list devices` | Find the connected iPhone's identifier |
| `xcrun devicectl device install app --device <id> build/Build/Products/Debug-iphoneos/Keeply.app` | Install the signed build on that iPhone |

- **Always pass `-testLanguage en -testRegion US` to the unit tests.** `SwipeFormatters.fileSize` uses `ByteCountFormatter`, which follows the simulator's locale, and two `SwipeTests` assert strings with a decimal point (`testFileSizeFormattingMegabytes` expects `"2.5 MB"`, `testFileSizeFormattingGigabytes` expects `"1.61 GB"`). On a comma-decimal locale (French, German, ...) they get `"2,5 MB"` and fail even though the code is right. (`StorageFormatter` uses `String(format:)`, which always writes a point.)
- Keep the simulator headless: `xcodebuild test` and `xcrun simctl` work without the Simulator app. Never `open -a Simulator`.
- **Signing with a free Apple ID:** a personal team can only have 3 sideloaded apps on a device at once, and the provisioning profile expires after 7 days, after which the app won't launch until you build and install again. Trust the developer profile on the phone (Settings > General > VPN & Device Management) after the first install.

## Architecture

Everything is under `Sources/Keeply/`. Shared state is four `ObservableObject`s created in `KeeplyApp` and passed down as environment objects: `PermissionManager`, `SessionTracker`, `AlbumProvider`, `DeleteManager`. Root flow: `OnboardingView` until `hasSeenOnboarding`, then `PhotoAccessGate` (explains denied/limited access) wrapping `HomeView`.

| Folder | Contents |
|---|---|
| `App/` | `KeeplyApp.swift` (entry point, environment objects, app-wide tint/toggle style, appearance override), `ScreenshotMode.swift` (DEBUG-only capture hooks) |
| `Core/` | `AlbumProvider` (album list and counts; `LiveAssetFetcher` builds the `PHFetchResult` for each `AlbumSource`), `PhotoLoader` (the deck's photo queue and image loading, Smart Cleanup ranking), `DeleteManager` (the in-memory deletion queue and the single PhotoKit delete request), `PermissionManager` (authorization state, library change observer), `SessionTracker` (session and lifetime stats), `CleanupRuleEngine` (Auto Clean rule matching), `SimilarPhotoFinder` (groups photos taken within 10 s of each other, scored by `PhotoAnalyzer`), `ReminderManager` (local notifications), `ReviewedStore` (the persisted set of kept photo IDs, plus `ReviewedFilter`, which leaves kept and queued photos out of the deck, Bulk select, Similar Photos and Auto Clean when Settings > "Show reviewed photos" is off), `Protocols.swift` (`AssetFetching`, `PermissionProviding`, `UserDefaultsStoring`, `ReviewedStoring` and friends, for test doubles; `InMemoryReviewedStore`) |
| `Models/` | `AlbumSource` (all photos, recents, screenshots, videos, selfies, Live Photos, favorites, on this day, random, month, user album, duplicates, Smart Cleanup, Similar Photos, Auto Clean), `AlbumSourceGrouper`, `CleanupRule` (the five Auto Clean presets), `PhotoItem`, `OnboardingPage`, `SettingsTypes` (sort order, swipe sensitivity, card style, reminder frequency, `SettingsKeys`), `StorageFormatter` |
| `Views/Home/` | `HomeView` (album list, stats, entry to every tool), `AlbumCard`, `StatsCard`, `StorageBreakdownView`, `ReviewGridView` (the queue as a grid), `AutoCleanView`, `PhotoAccessGate` |
| `Views/Swipe/` | `SwipeView` (the deck screen), `SwipeCoordinator` (records decisions, undo), `SwipeCardView`, `CardStack`/`CardStackLayout`, `SwipeGestureCalculator` (threshold from the sensitivity setting: 160/120/80 pt), `SwipeHistory`, `HistoryPanelView`, `PhotoDetailOverlay`, `ComparisonView`, `BulkSelectView`, `DeletionReviewView` (the confirm step), `SessionCompleteView`, `SwipeFormatters` |
| `Views/Onboarding/`, `Views/Settings/` | `OnboardingView`; `SettingsView` (sort order, swipe sensitivity, haptics, auto-play videos, show reviewed photos, card style, reminders, appearance, reset stats, author credit) |
| `Views/` | `AssetThumbnailView`, `ShareSheet`, `ShareItemLoader` |
| `Supercut/` | `SupercutSettingsView` (album, length, cut speed, music), `PhotoAnalyzer` (sharpness by Laplacian variance, Vision face detection and saliency, combined into a quality score; also used by Smart Cleanup and Similar Photos), `SupercutComposer` (AVFoundation render), `SupercutProgressView`, `SupercutPreviewView`, `MusicPicker` (Apple Music library or an audio file) |
| `Design/` | `YBZ.swift`: the design tokens and shared components |

Also in `Sources/Keeply/`: `Info.plist` (usage strings for photos, photo add and Apple Music; `ITSAppUsesNonExemptEncryption` false), `PrivacyInfo.xcprivacy`, `Resources/Assets.xcassets` (the app icon; the source artwork is `docs/media/icon.svg`). Other Info.plist keys are generated from `project.yml` (`INFOPLIST_KEY_*`).

Tests: `Tests/KeeplyTests/` (`CoreTests`, `HomeTests`, `SwipeTests`, `RegressionTests`, `ReviewedTests`) use the protocol doubles, not a real library. `Tests/KeeplyUITests/` has `PhotoPermissionUITests` (taps "Allow Full Access" on the system prompt) and `DemoFootageUITests` (drives 7 swipes for screen-recorded footage and asserts the deck reaches "8 of 18"); they live in the `KeeplyPermission` scheme so `xcodebuild test` on `Keeply` stays fast and headless.

## Data

- **PhotoKit is the only data source.** There is no database and no file storage of photos; the app reads assets and thumbnails through `PHAsset`/`PHImageManager`.
- **The deletion queue lives in memory** (`DeleteManager.trashQueue`) and is lost if the app quits. Confirming runs one `PHPhotoLibrary.performChanges` with `PHAssetChangeRequest.deleteAssets`, which shows the system confirmation and moves the photos to **Recently Deleted**, where iOS keeps them for 30 days. PhotoKit has no API to skip Recently Deleted, so the app has no "delete permanently" option and must never claim one (`DeleteManager.finishDeletion`, `DeletionReviewView`, Settings all say so).
- **Kept photos** (`ReviewedStore`): the `localIdentifier` of every photo swiped right (or left unselected when deleting part of a Similar Photos group) is saved as a JSON array in `Application Support/reviewed-kept.json`, not UserDefaults, because it can hold tens of thousands of IDs. Loaded once at launch off the main thread, written on a background queue 0.5 s after the last change and when the app goes to the background. Undo of a keep removes the ID; flipping a decision in the history panel moves it in or out. With `settings_show_reviewed` off (the default), `ReviewedFilter` leaves out these IDs plus everything in `DeleteManager.trashQueue`, after the PhotoKit fetch and off the main thread (`PHFetchOptions` can't do "NOT IN" a huge set efficiently). Similar Photos still forms groups from the whole library, then drops filtered photos and any group left with fewer than two. Home album counts are the raw PhotoKit counts either way (a remaining count would mean enumerating every album). Reset totals does not clear the kept set. In DEBUG `ScreenshotMode` the store is in-memory, so captures and `DemoFootageUITests` ("8 of 18") stay reproducible.
- **UserDefaults** holds only small values:
  - Lifetime stats: `kp_lifetime_reviewed`, `kp_lifetime_deleted`, `kp_lifetime_storage_freed`, `kp_lifetime_sessions` (`SessionTracker`; Settings > Reset stats removes them).
  - Settings (`SettingsKeys`): `settings_sort_order`, `settings_swipe_sensitivity`, `settings_haptic_feedback`, `settings_auto_play_videos`, `settings_card_style`, `settings_cleanup_reminders`, `settings_reminder_frequency`, `settings_show_reviewed` (Bool, default false), plus `settings_appearance` (`AppearancePreference`).
  - `hasSeenOnboarding`, and `cleanup_enabled_rules` (the enabled Auto Clean rule IDs).
- **Nothing leaves the device.** Vision and Core Image run locally; Supercut renders locally and only goes out through the system share sheet when the user shares it. Reminders are local notifications.

## ScreenshotMode

`App/ScreenshotMode.swift` is wrapped in `#if DEBUG`, so none of it ships in Release. `xcrun simctl launch` turns `-key value` arguments into UserDefaults, so a launch with `-scScreen <screen>` opens that screen directly (no taps, never moves the real pointer). While it is active, `KeeplyApp` swaps in `GrantedPermissionProvider`, because on the iOS 26 simulator `PHPhotoLibrary.authorizationStatus` still reports `.notDetermined` after `simctl privacy grant photos`.

Screens (`ScreenshotMode.Screen`):

| Group | Values |
|---|---|
| Home and its pushes | `home` (with 9 photos pre-queued), `storage`, `settings`, `similar`, `autoClean`, `bulk`, `review` (pre-queued) |
| Photo access gate | `gateRequest`, `gateDenied`, `gateLimited` (fake authorization state) |
| Swipe deck | `swipe`, `detail`; after six scripted decisions: `history`, `deletionReview`, `sessionComplete` |
| Supercut | `supercut`, `supercutProgress` (frozen at 42%), `music` |

Routing lives in `HomeView.openRequestedScreenshotScreen`/`pushScreenshotDestination`, `SwipeView.openRequestedScreenshotState` and `SupercutSettingsView`'s DEBUG `onAppear`. A new screen needs a case in the enum plus a branch in one of those.

Headless capture (never open the Simulator app window; the user works on this Mac):

```sh
UDID=$(xcrun simctl list devices available | grep 'iPhone 18 Pro (' | grep -oE '[0-9A-F-]{36}')
xcrun simctl boot "$UDID"                      # boots without a window
xcrun simctl addmedia "$UDID" photos/*.jpg     # give the library something to show
xcrun simctl install "$UDID" <path>/Debug-iphonesimulator/Keeply.app
xcrun simctl ui "$UDID" appearance dark        # or light
xcrun simctl launch "$UDID" com.ybz.Keeply -hasSeenOnboarding YES -scScreen swipe
# wait for it to settle, then:
xcrun simctl io "$UDID" screenshot swipe-dark.png
xcrun simctl terminate "$UDID" com.ybz.Keeply
```

For real library access (the photo prompt is a Springboard alert that `simctl` can't dismiss), run `PhotoPermissionUITests` once after each install: `xcodebuild test -project Keeply.xcodeproj -scheme KeeplyPermission -destination "id=$UDID" -only-testing:KeeplyUITests/PhotoPermissionUITests`. For App Preview footage, start `xcrun simctl io "$UDID" recordVideo --codec h264 out.mp4` in the background, run `-only-testing:KeeplyUITests/DemoFootageUITests`, then stop the recording with SIGINT. Keep screenshots and footage out of the repo except the curated ones in `docs/media/`.

## UI (YBZ Design System)

`Design/YBZ.swift` is the SwiftUI port of the YBZ Design System tokens (`YBZ-Design-System` repo). Use its roles; never hard-code a colour, size or radius in a view.

- **Colour:** black, white and greys only (`YBZ.Palette`), every colour a dynamic light/dark pair. `#ff3b30` is the one hue and only ever means delete or error (`errorBorder`, `errorText`; in light the label stays dark and only the edge is red). Destructive buttons are outlined, never filled. Text on photos uses `onPhoto` on `photoPlate`. Depth comes from surface luminance and 1px hairlines: no shadows, gradients or blur. No accent colour: `KeeplyApp` sets `.tint(textPrimary)` and switches use the `toggleOn` grey.
- **Type:** system font only, through `YBZ.Font` roles mapped to Dynamic Type (`headline`, `heading`, `title`, `body`, `caption`, `label`, ...). Figures use `.monospacedDigit()`. Section labels are sentence case (`YBZSectionLabel`), never uppercase.
- **Icons:** SF Symbols, outline variants, sizes from `YBZ.Icon`. The only filled glyphs are `play.fill` (video badge on photos) and `checkmark.circle.fill` (a selected photo in `BulkSelectView`); don't add more.
- **Spacing:** 4pt grid, `YBZ.Space` (`s1` 4 through `s12` 48; `pageX` 20, `card` 16, `touchTarget` 44, `control` 48). **Radius:** `YBZ.Radius` (chip 6, tab 8, control 10, card 12, cardLarge 16); nothing rounder than 16.
- **Components:** `YBZButtonStyle` (`.primary`, one per screen; `.ghost`; `.destructive`; `compact`), `PressDownButtonStyle` (opacity 0.65, no scaling), `.ybzCard()`, `.ybzPage()`, `.ybzList()`/`.ybzRow()`, `YBZEmptyState`, `YBZProgressBar`, `YBZCountChip`, `KeeplyMark` (the icon glyph).
- **Motion:** durations from `YBZ.Motion` (0.15 / 0.2 / 0.25 / 0.3 s) with one ease-out curve; no bounce or springs for decoration. Respect Reduce Motion: use `.ybzAnimation(...)` or `YBZ.Motion.ease(_:reduceMotion:)`, which return no animation when `accessibilityReduceMotion` is on.
- **Theme:** Settings > Appearance is System / Light / Dark (`AppearancePreference`, key `settings_appearance`), applied once at the root with `.preferredColorScheme`. Check new UI in both.

## Gotchas

- **PhotoKit rejects `NSPredicate(value: false)`** (the fetch crashes). Auto Clean loads its assets through `CleanupRuleEngine`, so its `LiveAssetFetcher` branch must return an empty result, and does it with a supported key no asset matches: `creationDate < Date.distantPast` (`AlbumProvider.swift`, `case .autoClean`). Stick to keys PhotoKit documents as fetchable (`creationDate`, `mediaType`, `mediaSubtypes`, `isFavorite`, `burstIdentifier`, ...).
- **`project.yml` is the source of truth.** Don't edit `Keeply.xcodeproj` by hand or through Xcode's project settings; change `project.yml` and run `xcodegen generate`. A new Swift file isn't compiled until the project is regenerated. `TARGETED_DEVICE_FAMILY` is set at target level on purpose (XcodeGen otherwise writes `1,2` and the app would claim iPad support).
- `PhotoKit` completion handlers run on a private queue; hop to the main actor before touching `@Published` state (see `DeleteManager.executeQueuedDeletions`).
- Only clear the queue items that were actually submitted after a deletion (`finishDeletion`); photos queued while the request was in flight must stay queued.
