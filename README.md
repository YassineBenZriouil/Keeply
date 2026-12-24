<div align="center">

<img src="docs/media/icon.png" alt="Keeply icon" width="112" height="112" />

# Keeply

**Clean up your photo library one swipe at a time.**

Swipe right to keep a photo, left to set it aside, and confirm when you are done: nothing is deleted before that. Free, on-device, and nothing ever leaves your iPhone.

<p>
  <img alt="Swift 5.9 and SwiftUI" src="https://img.shields.io/badge/Swift_5.9-SwiftUI-111111?style=flat-square" />
  <img alt="iOS 16 or later" src="https://img.shields.io/badge/iOS-16%2B-111111?style=flat-square" />
  <img alt="PhotoKit, Vision and AVFoundation" src="https://img.shields.io/badge/on--device-PhotoKit_·_Vision_·_AVFoundation-111111?style=flat-square" />
  <img alt="No network, no account" src="https://img.shields.io/badge/network-none-111111?style=flat-square" />
  <img alt="Dark and light" src="https://img.shields.io/badge/dark_%26_light-themes-111111?style=flat-square" />
  <img alt="MIT license" src="https://img.shields.io/badge/license-MIT-1d1d1f?style=flat-square" />
</p>

**[Website](https://keeply.benzriouil.com)** · [Highlights](#highlights) · [Features](#features) · [See it in action](#see-it-in-action) · [Install](#install) · [Privacy](#privacy) · [Architecture](#architecture) · [Credits](#credits)

<br />

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/media/hero-dark.png" />
  <source media="(prefers-color-scheme: light)" srcset="docs/media/hero-light.png" />
  <img src="docs/media/hero-dark.png" alt="Three Keeply screens side by side: the home screen with the deletion queue, storage and smart albums; a photo card in the swipe deck with the delete, share and keep buttons; and Similar Photos showing three near-identical sunset shots with the best one marked" width="100%" />
</picture>

</div>

<br />

Keeply is an iPhone app for the thousands of photos you never get round to sorting. Pick an album and go through it one card at a time: right keeps, left sets aside. The photos you set aside wait in a queue you can review and change, and only go when you confirm. Around the deck sit a few tools that do the searching for you: blurry and badly framed shots first, bursts of near-identical photos side by side, and rules for old screenshots and large videos. Everything runs on the phone. There is no paywall, no ads, no account and no network.

<br />

## Highlights

<table>
  <tr>
    <td width="50%" valign="top">
      <h3>Swipe, then confirm</h3>
      Right keeps, left sets aside. Nothing is deleted while you swipe: the photos you set aside wait in a queue, and you review the whole lot in a grid before anything goes.
    </td>
    <td width="50%" valign="top">
      <h3>Nothing is final</h3>
      Undo any decision from the history, not just the last one. Confirmed photos go to Recently Deleted in the Photos app, where iOS keeps them for 30 days.
    </td>
  </tr>
  <tr>
    <td valign="top">
      <h3>It finds the bad ones</h3>
      Smart Cleanup scores every photo for sharpness, framing and faces with Apple's Vision framework, and shows the weakest first. Similar Photos lines up shots taken seconds apart and marks the best.
    </td>
    <td valign="top">
      <h3>Rules for the clutter</h3>
      Auto Clean finds old screenshots, videos over 100 MB, old photos without people, burst sequences and old Live Photos. You check every match before it is queued.
    </td>
  </tr>
  <tr>
    <td valign="top">
      <h3>On your phone, only</h3>
      No servers, no analytics, no account, no network calls. The analysis, the Supercut render and your stats all stay on the device.
    </td>
    <td valign="top">
      <h3>Free, really</h3>
      No subscription, no in-app purchase, no ads, no streaks nagging you back. Every feature is there from the first launch.
    </td>
  </tr>
  <tr>
    <td colspan="2" valign="top">
      <h3>Calm in dark and light</h3>
      Built on the YBZ Design System: black and white, the system font, SF Symbols and Apple-HIG spacing. Red only ever means delete. Choose System, Light or Dark, and it respects Reduce Motion.
    </td>
  </tr>
</table>

<br />

## Features

### Swiping

- **Card deck** with a physical swipe: the card follows your finger, tilts, and flies off past the threshold. Buttons for keep, set aside and share sit under it.
- **Swipe sensitivity** (low, medium, high) and **haptic feedback** you can turn off.
- **Pinch to zoom** on the card, or double-tap (or touch and hold) to open the photo full screen. Videos show their length and can auto-play.
- **History** of every decision in the session, with Keep or Delete on any row to change your mind.
- **Share before you delete**: send a photo from the card, then swipe it away.
- **Sort order**: newest first, oldest first, largest first or random.

### Finding what to delete

- **Smart Cleanup** ranks photos by a quality score (sharpness from Core Image, saliency and face detection from Vision) and puts the blurry and badly framed ones first.
- **Similar Photos** groups photos taken within 10 seconds of each other, shows each group side by side with a score, and marks the best shot.
- **Auto Clean rules**: Old Screenshots (over 6 months), Large Videos (over 100 MB), Old Photos Without Faces (over a year), Burst Photos and Old Live Photos. Turn on the ones you want and review the matches.
- **Bulk select**: open any album as a grid and tap to select many photos at once.

### Albums and storage

- **Smart albums**: All Photos, Last 30 Days, Screenshots, Videos, Selfies, Live Photos, Favorites, On This Day, Random and Duplicates, plus one album per month and your own albums.
- **Storage** breakdown: how much space your library takes, split into photos, videos and screenshots, with counts.
- **Totals**: photos cleaned and space freed so far, on the home screen.

### Review and delete

- **Waiting to be deleted**: the queue as a grid. Tap to see a photo, touch and hold to keep it after all.
- **One confirmation** at the end, through the system dialog. Photos move to Recently Deleted, where iOS keeps them for 30 days.

### Supercut

- **A montage of your best photos**: pick an album, a length (30 s to 2 min) and a cut speed. Keeply picks the strongest shots by the same quality score and cuts them together in date order.
- **Music** from your Apple Music library or an audio file from Files, or none.
- **Preview and share** the finished video through the share sheet. It is rendered on the phone with AVFoundation.

### Comfort

- **Theme**: System, Light or Dark. **Card style**: rounded or edge to edge.
- **Cleanup reminders**: an optional local notification weekly, every two weeks or monthly.
- **Reset totals** and **clear the set-aside list** from Settings.

<br />

## See it in action

<div align="center">
  <img src="docs/media/demo.gif" alt="Keeply in dark mode: the home screen opens the All Photos deck, then a run of swipes, left and right, through landscape, flower and abstract photos while the counter and the review badge go up" width="360" />
  <br />
  <sub>Opening the deck and swiping through it. <a href="docs/media/demo.mp4">Watch it as MP4</a>.</sub>
</div>

<br />

<table>
  <tr>
    <td width="33%" align="center" valign="top">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/media/home-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="docs/media/home-light.png" />
        <img src="docs/media/home-dark.png" alt="The home screen: a Right keeps, left sets aside card, Waiting to be deleted with 9 photos, Storage, and the smart albums Smart Cleanup, All Photos, Random, Similar Photos and Auto Clean" width="100%" />
      </picture>
      <br /><b>Home.</b> Every album and tool in one list.
    </td>
    <td width="33%" align="center" valign="top">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/media/swipe-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="docs/media/swipe-light.png" />
        <img src="docs/media/swipe-dark.png" alt="The swipe deck on All Photos, 1 of 43: a sunset over hills on the card, its date and size, and the delete, share and keep buttons" width="100%" />
      </picture>
      <br /><b>Swipe.</b> Right keeps, left sets aside.
    </td>
    <td width="33%" align="center" valign="top">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/media/history-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="docs/media/history-light.png" />
        <img src="docs/media/history-dark.png" alt="The history sheet: six decisions, each with a thumbnail, Kept or Set aside, the time, and a Keep or Delete button to reverse it" width="100%" />
      </picture>
      <br /><b>History.</b> Undo any decision, not just the last.
    </td>
  </tr>
  <tr>
    <td width="33%" align="center" valign="top">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/media/similar-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="docs/media/similar-light.png" />
        <img src="docs/media/similar-dark.png" alt="Similar Photos, group 1 of 3: three near-identical shots of a pink sky over the sea with their sizes and dates, the first marked Best, and a Skip group button" width="100%" />
      </picture>
      <br /><b>Similar Photos.</b> Bursts side by side, best marked.
    </td>
    <td width="33%" align="center" valign="top">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/media/auto-clean-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="docs/media/auto-clean-light.png" />
        <img src="docs/media/auto-clean-dark.png" alt="Auto Clean: five rules with switches, Old Screenshots, Large Videos, Old Photos Without Faces, Burst Photos and Old Live Photos" width="100%" />
      </picture>
      <br /><b>Auto Clean.</b> Rules for the usual clutter.
    </td>
    <td width="33%" align="center" valign="top">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/media/review-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="docs/media/review-light.png" />
        <img src="docs/media/review-dark.png" alt="Set aside: the nine queued photos in a three-column grid, with the hint Tap a photo to see it, touch and hold to keep it" width="100%" />
      </picture>
      <br /><b>Review.</b> The queue, before anything goes.
    </td>
  </tr>
  <tr>
    <td width="33%" align="center" valign="top">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/media/storage-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="docs/media/storage-light.png" />
        <img src="docs/media/storage-dark.png" alt="Storage: 13.9 MB in 43 photos and videos, with a bar for Photos" width="100%" />
      </picture>
      <br /><b>Storage.</b> What takes up space.
    </td>
    <td width="33%" align="center" valign="top">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/media/supercut-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="docs/media/supercut-light.png" />
        <img src="docs/media/supercut-dark.png" alt="Supercut settings: the All Photos album, cut speed Medium, length 30 s, 60 s, 90 s or 2 min, No music, and a Make supercut button" width="100%" />
      </picture>
      <br /><b>Supercut.</b> A montage of your best shots.
    </td>
    <td width="33%" align="center" valign="top">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/media/settings-dark.png" />
        <source media="(prefers-color-scheme: light)" srcset="docs/media/settings-light.png" />
        <img src="docs/media/settings-dark.png" alt="Settings: sort order, swipe sensitivity, haptic feedback, auto-play videos, where deleted photos go, theme and card style" width="100%" />
      </picture>
      <br /><b>Settings.</b> Sorting, behaviour, theme.
    </td>
  </tr>
</table>

<sub>Screenshots are from the iPhone simulator with a library of generated sample images; no real photos.</sub>

<br />

## Install

Keeply is not on the App Store. You build it with Xcode and install it on your own iPhone, which takes about ten minutes the first time ([or read the guide on the website](https://keeply.benzriouil.com)).

### What you need

- A Mac with **Xcode 15** or later (the project is tested with Xcode 27).
- **[XcodeGen](https://github.com/yonaskolb/XcodeGen)**: `brew install xcodegen`.
- An iPhone on **iOS 16** or later, and an Apple ID (a free one works).

### Build and run

```bash
git clone https://github.com/YassineBenZriouil/Keeply.git
cd Keeply
brew install xcodegen      # if you don't have it
xcodegen generate          # creates Keeply.xcodeproj from project.yml
open Keeply.xcodeproj
```

1. In Xcode, select the **Keeply** target, open **Signing & Capabilities**, and pick your own team (add your Apple ID under Xcode > Settings > Accounts if it isn't there). If Xcode complains about the bundle ID, change `com.ybz.Keeply` to something of your own.
2. Plug in your iPhone, choose it as the run destination, and press **Run** (<kbd>⌘</kbd><kbd>R</kbd>).
3. The first time, iOS asks you to trust the developer: **Settings > General > VPN & Device Management**, then trust your Apple ID. On iOS 16 and later, also turn on **Developer Mode** (Settings > Privacy & Security) when asked.
4. Open Keeply and allow access to your photos.

> **With a free Apple ID**, you can have at most 3 sideloaded apps on a device at a time, and the app's signature expires after **7 days**: it stops opening until you build and run it from Xcode again. A paid Apple Developer account signs it for a year.

### Check

```bash
xcodebuild test -project Keeply.xcodeproj -scheme Keeply \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  -testLanguage en -testRegion US CODE_SIGNING_ALLOWED=NO
```

The unit tests (`Tests/KeeplyTests`) use test doubles for PhotoKit, so they never touch a real library. Use any iPhone simulator you have installed.

<br />

## Privacy

- **Nothing leaves your iPhone.** Keeply makes no network requests: no servers, no analytics, no crash reporting, no account. The only link in the app is the author credit.
- **It reads your library through PhotoKit** and keeps no copies. Photo analysis (Vision, Core Image) and the Supercut render run on the device.
- **Deletion is always yours to confirm.** The queue lives in memory until you confirm it in the system dialog; the photos then sit in Recently Deleted for 30 days.
- **Permissions**: Photos (required, to read and delete), Notifications (optional, for reminders), Apple Music (optional, for Supercut music).

<br />

## Architecture

A single SwiftUI app with no third-party code and no Swift packages. Four shared objects, created at launch and passed down the view tree, hold the state: `PermissionManager` (photo access), `AlbumProvider` (albums and counts), `DeleteManager` (the deletion queue and the one PhotoKit delete request) and `SessionTracker` (session and lifetime totals). `PhotoAnalyzer` computes the quality score used by Smart Cleanup, Similar Photos and Supercut.

### Data

| Where | What |
| --- | --- |
| PhotoKit | Your photos and videos, read in place. The only data source. |
| Memory | The deletion queue and the swipe history for the session. |
| UserDefaults | Settings, lifetime totals, enabled Auto Clean rules, onboarding seen. |

### Project structure

```
Sources/Keeply/
  App/          entry point, DEBUG-only screenshot hooks
  Core/         albums, photo loading, deletion queue, permissions, stats, rules, similar photos, reminders
  Models/       album sources, cleanup rules, settings types, formatters
  Views/Home/   home, storage, review grid, Auto Clean, photo access gate
  Views/Swipe/  the deck, cards, gestures, history, detail, comparison, bulk select, confirm step
  Views/Settings/ and Views/Onboarding/
  Supercut/     settings, photo analysis, AVFoundation render, preview, music picker
  Design/       YBZ.swift, the design tokens and shared components
  Resources/    asset catalog (app icon)
Tests/
  KeeplyTests/    unit tests with PhotoKit test doubles
  KeeplyUITests/  photo permission and demo footage (KeeplyPermission scheme)
docs/media/     icon source, README screenshots and demo
project.yml     XcodeGen spec, the source of truth for Keeply.xcodeproj
```

<br />

## Tech stack

- **Swift 5.9** and **SwiftUI**, iOS 16.0+, iPhone only
- **PhotoKit** for the library, **Vision** and **Core Image** for photo quality, **AVFoundation** and **AVKit** for Supercut, **MediaPlayer** for Apple Music, **UserNotifications** for reminders
- **XcodeGen** for the project file, **XCTest** for unit and UI tests
- The **YBZ Design System**, ported to SwiftUI in `Design/YBZ.swift`

<br />

## Credits

Keeply is based on [SwipeClean](https://github.com/markksantos/SwipeClean) by Mark Santos (MIT). Changes: removed the paywall and in-app purchase, removed streaks/achievements, new name and icon, YBZ redesign, bug fixes.

<br />

## License

MIT. See [LICENSE](LICENSE). The original SwipeClean copyright stays with Mark Santos.

<br />

## Author

Made by **Yassine Ben Zriouil**: [yassine.benzriouil.com](https://yassine.benzriouil.com) · [GitHub @YassineBenZriouil](https://github.com/YassineBenZriouil)

---

<div align="center"><sub>Made with care by <a href="https://yassine.benzriouil.com">YBZ</a>.</sub></div>
