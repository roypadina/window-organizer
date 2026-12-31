# Changelog

All notable changes to Window Organizer are documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.8.0] - 2026-12-31

### Added
- Choose when a pop-up tells you about a new version: when it is out, once a week or never. The menu and Settings always show it, with the changes of every version you missed.
- Move update pop-ups or ask to be reminded later.

## [0.7.1] - 2026-12-30

### Added
- The Welcome window lets you turn off anonymous usage data.

### Fixed
- A bug report or feature request you have typed but not sent is back when you open the window again after a quit, an update or a crash. It is kept only on this Mac.

## [0.7.0] - 2026-12-27

### Changed
- **Settings, Welcome and About have a new look**, with the Settings pages in a sidebar. Same settings, same shortcuts.

## [0.6.2] - 2026-12-25

### Fixed
- Maintenance release: small internal fixes, nothing changes in how you use the app.

## [0.6.1] - 2026-12-22

### Changed
- Usage data (when on) also says how the app was installed (Homebrew or download), Sparkle's update settings, launches and whether the last run quit normally, how often Settings is opened, and each action's shortcut as off, default or changed (never the keys). README › Privacy lists every field.
- The daily usage report also says which of my other apps are installed on the same Mac (app names from a fixed list, nothing else), so I can see which apps are used together. The Usage Data text in Settings says so too.
- The Ko-fi and feedback cards never appear while a Window Organizer window or the update window is open, or after Quit Apps while an app is still open (for example waiting on a save question).
- A Ko-fi card you leave open closes by itself, as "Ask me in 2 weeks", after 2 minutes without input, when a call starts or when a Window Organizer window opens. It still closes after 5 minutes in any case.
- The Ko-fi card's receipt says since when it counts, instead of showing today's date.

### Fixed
- The bug report's title hint no longer shows another app's example.

## [0.6.0] - 2026-12-12

### Added
- **Report a Bug…** and **Request a Feature…** in the menu: write it in the app and it becomes a GitHub issue, no GitHub account needed. You choose whether to include the app and Mac details (versions, Accessibility granted or not, action scope).
- Now and then, after a bulk action, a small card asks whether anything is broken or missing. "Don't Ask Again" stops it for good. Hold ⌥ on **Report a Bug…** for "Show Feedback Prompt Now" to preview it (macOS 15 or later).
- Anonymous usage data, sent once a day (app and macOS version, which settings are on, counts such as actions run). Turn it off in Settings → General → Usage Data. Details in the README.

### Changed
- After you send a bug report, the Ko-fi card waits until the next version or 30 days.
- Tipped on Ko-fi? Add your Ko-fi name to a feature request and it goes to the front of the queue.

## [0.5.2] - 2026-11-15

### Fixed
- No longer takes focus back from another app you clicked into right after opening a window.

## [0.5.1] - 2026-11-15

### Fixed
- On macOS 14 and later, Settings, About and the Welcome window opened from the menu bar come to the front and stay there, instead of opening behind the app you were using.
- The force-quit confirmation opened by a shortcut comes to the front.
- Check for Updates… brings the update window to the front.

## [0.5.0] - 2026-11-14

### Added
- Ko-fi support card: about 3 seconds after a bulk action (minimize, close or quit, from the menu or a shortcut) that changed something, a small receipt card may ask for a tip. It waits until 7 days after you install or update to this version, and until you have done more than 20 bulk actions that changed something. It asks at most 3 times a year, and never during the Welcome window, a dialog, shortcut recording, while the microphone is in use or while you are away. "Ask me in 2 weeks" snoozes it. "Nope, don't ask again" keeps it quiet until the next major version, and for at least 90 days. A card still open when you start the next bulk action closes and counts as a snooze; one left unanswered fades after 5 minutes and counts as a snooze too. The card never takes keyboard focus, and the same three choices are in the menu for keyboard and VoiceOver users. Hold ⌥ in the menu for "Show Support Prompt Now" to preview it (macOS 15 or later).

### Changed
- Minimize all windows skips windows that are already minimized and no longer counts them.

## [0.4.1] - 2026-11-04

### Added
- **Check for Updates…** (or **Install Update X.Y.Z…** once one is found) in the menu-bar menu.

## [0.4.0] - 2026-11-04

### Added
- Updates from inside the app, with your permission. Window Organizer asks once, on its second launch, whether to check for updates automatically; with your yes it checks once a day (downloading the release feed from GitHub, which sends nothing about you) and asks before installing a new version. Check by hand with **Check for Updates…** in the About window or Settings › About. Updates are signed, keep the Accessibility grant, and need no `xattr` step.

## [0.3.0] - 2026-10-30

### Added
- Welcome window on first launch, and "Welcome Guide…" in Settings > General: what the app does, your current shortcuts, the Accessibility step and how to reach Settings when the menu bar icon is hidden.
- The menu shows "Grant Accessibility Access…" while Minimize and Close cannot work yet; a blocked Minimize or Close opens the Accessibility pane.
- The menu shows your recorded shortcuts next to each action.
- Opening Window Organizer again from Applications or Raycast opens Settings.

### Changed
- Settings and About open in front with the menu bar and Dock icon while they are open, and close with ⌘W.
- Settings has its own window with a toolbar of tabs and remembers the last tab.
- Quit Window Organizer is ⌘Q; the wrong ⌘M, ⌘W and ⌘Q hints on the bulk actions are gone.
- The Force Quit confirmation appears in front of other apps.
- Settings status and hint text is easier to read; colour stays on the icons.

### Fixed
- Open at Login shows the real system state and no longer re-adds a login item you removed in System Settings.
- VoiceOver: the remove-shortcut button, recorders and per-app rule pop-ups have proper labels.

## [0.2.4] - 2026-10-23

### Added
- About: request a feature / contribute. Two buttons open the feature-request form and CONTRIBUTING.md; Ko-fi supporters' requests go to the front of the queue.

## [0.2.3] - 2026-10-23

### Changed
- Universal build: now runs on Intel Macs as well as Apple Silicon.
- README: Requirements block, Open Anyway steps for macOS 15+, Settings screenshot, release and universal badges.

## [0.2.2] - 2026-10-03

### Changed
- Custom About window (no clipped text); compact About in Settings.

## [0.2.1] - 2026-10-03

### Added
- About section and menu items with a Ko-fi support link; README Support section.

## [0.2.0] - 2026-10-03

### Added
- **Record any shortcut**: click a shortcut and press any key with ⌘, ⌃ or ⌥ (F-keys work alone). Live modifier preview, Esc cancels, Delete or ⓧ clears, conflicts between actions are refused, and a ⚠︎ warns when another app already owns a shortcut.
- **Apps tab**: search, filter by kind / developer / status, app icons, Targeted/Skipped per app, an explanation of Default / Include / Exclude; the list updates as apps launch and quit.
- **General tab**: live Accessibility status that flips to Granted by itself, one Grant Access button, About section.

### Changed
- Redesigned Settings: native tabs, grouped forms, Restore Defaults.

### Fixed
- The app kept asking for Accessibility although it was granted. Releases are now signed with a stable certificate, so the grant survives updates.

### Notes
- Upgrading from 0.1.0: run `tccutil reset Accessibility com.padina.window-organizer` once and grant again.

## [0.1.0] - 2026-10-03

First public release.

### Added
- Minimize all windows (⌃⌥⌘M), close all windows (⌃⌥⌘W), quit apps (⌃⌥⌘Q), force quit apps with confirmation (⌃⌥⌘⇧Q), all configurable.
- App include/exclude rules, action scope (current Space or all Spaces), Launch at Login.
- Menu bar only, no Dock icon.

### Notes
- Requires macOS 14+. Ad-hoc signed, not notarized: right-click → Open on first launch. Minimize/close need Accessibility permission.

[Unreleased]: https://github.com/roypadina/window-organizer/compare/v0.2.2...HEAD
[0.2.2]: https://github.com/roypadina/window-organizer/compare/v0.2.1...v0.2.2
[0.2.1]: https://github.com/roypadina/window-organizer/compare/v0.2.0...v0.2.1
[0.2.0]: https://github.com/roypadina/window-organizer/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/roypadina/window-organizer/releases/tag/v0.1.0
