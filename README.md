<div align="center">

<img src="docs/AppIcon-1024.png" alt="Window Organizer app icon" width="160">

# Window Organizer

### Clear the desk in one keystroke.

A small native **macOS** menu bar app that minimizes, closes, quits or force quits
all your open apps and windows at once, from global shortcuts. It is not an app switcher.

[![macOS](https://img.shields.io/badge/macOS-14%2B-000000?logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Swift](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)](https://swift.org)
[![Universal](https://img.shields.io/badge/Apple%20Silicon%20%2B%20Intel-universal-555555?logo=apple&logoColor=white)](#requirements)
[![Release](https://img.shields.io/github/v/release/roypadina/window-organizer?logo=github&label=release)](https://github.com/roypadina/window-organizer/releases/latest)
[![Homebrew](https://img.shields.io/badge/brew-roypadina%2Ftap-FBB040?logo=homebrew&logoColor=white)](https://github.com/roypadina/homebrew-tap)
[![CI](https://github.com/roypadina/window-organizer/actions/workflows/ci.yml/badge.svg)](https://github.com/roypadina/window-organizer/actions/workflows/ci.yml)
[![Website](https://img.shields.io/badge/website-apps.roypadina-2F62E6)](https://apps.roypadina.synology.me/apps/window-organizer/)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg?logo=opensourceinitiative&logoColor=white)](LICENSE)
[![Ko-fi](https://img.shields.io/badge/Ko--fi-support-F16061?logo=ko-fi&logoColor=white)](https://ko-fi.com/roypadina)
[![PRs welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](CONTRIBUTING.md)
[![Stars](https://img.shields.io/github/stars/roypadina/window-organizer?style=social)](https://github.com/roypadina/window-organizer/stargazers)

<br>

<img src="docs/demo.gif" alt="Window Organizer demo: minimize every open window in one go from the menu bar menu or with the global shortcut Control-Option-Command-M" width="720">

<br>

```bash
brew install --cask roypadina/tap/window-organizer
```

<img src="docs/screenshots/settings-shortcuts.png" alt="Window Organizer Settings, Shortcuts page beside the sidebar: global shortcuts for Minimize All Windows, Close All Windows, Quit Apps and Force Quit Apps" width="780">

</div>

---

## Features

- **Minimize all windows** — every window of every targeted app goes to the Dock.
- **Close all windows** — presses each window's close button; apps keep running.
- **Quit apps** — asks every targeted app to quit normally (save dialogs still appear).
- **Force quit apps** — terminates targeted apps immediately, after a confirmation.
- **Global shortcuts** for all four actions: record any key combination in Settings, with live
  preview, conflict checks and a warning when another app already owns a shortcut.
- **App rules** — include or exclude any running app by bundle identifier. Finder, the Dock,
  System Settings, menu bar apps and Window Organizer itself are skipped by default.
  Search the running apps and filter by kind (Dock, menu bar, background), developer (Apple or
  third-party) and status (targeted, skipped, has a rule).
- **Action scope** — the windows on the current Space and displays (default), or all Spaces and displays.
- **Open at Login**, with the real system state shown in Settings. Window Organizer lives in the menu bar and has no Dock
  icon, except while Settings or About is open.
- **Welcome window** on first launch (and **Welcome Guide…** in Settings → General): what the app does, your shortcuts, the
  Accessibility step, and how to reach Settings if the menu bar icon is hidden. Open Window Organizer again from Applications or
  Raycast to get Settings.

## Requirements

macOS 14 Sonoma or later · Apple Silicon and Intel (universal binary)

## Install

```bash
brew install --cask roypadina/tap/window-organizer
```

**Not notarized.** Window Organizer is self-signed (no paid Apple Developer ID), so macOS may block the first launch. Open
**System Settings → Privacy & Security**, scroll down and click **Open Anyway** (right-click → Open no longer works on macOS 15+),
or clear quarantine once:

```bash
xattr -dr com.apple.quarantine "/Applications/Window Organizer.app"
```

Or download `Window-Organizer.zip` from the [latest release](https://github.com/roypadina/window-organizer/releases/latest),
unzip it and move `Window Organizer.app` to `/Applications`.

## Accessibility permission

Minimize and close use the macOS Accessibility API, so they need permission (quit and force quit do not):

1. Click the Window Organizer menu bar icon → **Grant Accessibility Access…** (shown until access is granted; a blocked Minimize
   or Close opens the same pane). Or use **Settings…** → **General** → **Grant Access…**.
2. Turn on **Window Organizer** in System Settings → Privacy & Security → Accessibility.

Since 0.2.0 releases are signed with the same certificate, so the grant survives updates.
Upgrading from 0.1.0, or still asked for access although it's on? Reset it once and grant again:

```bash
tccutil reset Accessibility com.padina.window-organizer
```

## Default shortcuts

| Shortcut | Action |
|---|---|
| `⌃⌥⌘M` | Minimize all windows |
| `⌃⌥⌘W` | Close all windows |
| `⌃⌥⌘Q` | Quit apps |
| `⌃⌥⌘⇧Q` | Force quit apps (asks first) |

Change them in **Settings… → Shortcuts**: click a shortcut and press the new keys (any key with ⌘, ⌃ or ⌥; F-keys work alone). Esc cancels, Delete removes it.
The menu bar menu has the same actions and shows your shortcuts next to them. **Settings…** is ⌘, and **Quit Window Organizer** is ⌘Q while the menu is open.

## Limitations

- **Current visible context is best effort.** macOS has no public API for full Space-level window control.
- Minimize and close only reach windows that apps expose through Accessibility.
- Quit can be interrupted by save dialogs and app confirmations; Window Organizer does not bypass them.
- **Force quit discards unsaved work.** It always asks for confirmation first.
- Some system and protected processes can't be quit.
- Not notarized (see [Install](#install)).

## Privacy

**Usage data (on by default).** Once a day Window Organizer sends one anonymous report, so I can see which versions and features are used and what to fix next. The report never holds app names, bundle IDs, window titles or anything that identifies you. It holds:

- a random ID made on your Mac (not tied to you, your Mac or your Apple ID), the day, the app version and build, the macOS major version (for example 27), Apple Silicon or Intel, and your language;
- how long ago Window Organizer was installed, in ranges (0, 1, 2–7, 8–30, 31–90, 91+ days);
- which of my other apps are installed on this Mac: only their names, checked against a fixed list of my apps (for example MeetAlert or PullPing);
- which settings are on: the action scope (current Space or all Spaces), whether Force Quit asks first, whether you changed the default shortcuts, how many apps you included or excluded (in ranges: 0, 1–2, 3–5, 6–10, 11+), whether Accessibility is granted and whether it opens at login, and each action's shortcut as off, default or changed (never the keys) ([the full list](Sources/WindowOrganizerApp/AppController.swift), `usageSettings()`);
- how Window Organizer was installed (Homebrew, downloaded into Applications, or elsewhere; found from Homebrew's folder names and links, no file is read) and its update settings (automatic checks on, off or not asked yet, automatic install on/off, whether you skipped a version);
- counts since the last report: launches, launches after a run that did not quit normally (a crash, force quit or power loss), Settings opened, how many times each of the four actions ran, and which button you chose on the feedback and Ko-fi cards (a card you leave open and pass by counts as Not Now or Ask me later).

The complete list of fields is one function: `UsageData.report` in [UsageData.swift](Sources/WindowOrganizerApp/UsageData.swift). The report goes through a small relay I run on Cloudflare, which stores it and forwards it to [TelemetryDeck](https://telemetrydeck.com) (EU-hosted, built for privacy). Neither stores your IP address. The first report waits at least 24 hours after you install or update to a version that has the switch.

**Turn it off:** Welcome, Settings → General → Usage Data, or `defaults write com.padina.window-organizer usageDataEnabled -bool false`. Off deletes the random ID and any counts not yet sent, and nothing more is sent.

**Bug reports and feature requests** you send from the app go through the same relay, which stores them and opens a public GitHub issue. They hold what you type and the app and Mac details shown under the checkbox (app and macOS version, Apple Silicon or Intel, whether Accessibility is granted, the action scope; ticked by default, untick to leave them out). Source builds (without the release relay) open GitHub in your browser instead and send nothing.

The only other network access is the update check: Window Organizer asks once (on its second launch) whether to check for updates automatically; with your yes it checks once a day by downloading the release feed from GitHub, which sends nothing about you. Preferences are stored in the defaults domain `com.padina.window-organizer`.

## Updating

Window Organizer asks once whether to check for updates automatically; with your yes it checks once a day and asks
before installing a new version (**Check for Updates…** in the menu, the About window or Settings → General checks now). An in-app
update needs no `xattr` step and keeps the Accessibility grant. Homebrew users can also run
`brew upgrade --cask window-organizer`.

## Build from source

Requires Xcode or the Xcode command line tools (Swift 6).

```bash
git clone https://github.com/roypadina/window-organizer.git
cd window-organizer
swift test
Scripts/package_app.sh            # writes dist/Window Organizer.app
open "dist/Window Organizer.app"
```

`RELEASE=1 Scripts/package_app.sh` also writes `dist/Window-Organizer.zip`.
`swift run WindowOrganizerApp` works for quick checks, but use the packaged app for real menu bar,
Accessibility and Launch at Login behavior. See [CONTRIBUTING.md](CONTRIBUTING.md) and the
[wiki](https://github.com/roypadina/window-organizer/wiki).

## Uninstall

```bash
brew uninstall --zap --cask window-organizer
```

Or quit it, drag `/Applications/Window Organizer.app` to the Trash, and remove it from Login Items.

## Feature requests and contributions

The quickest way is from the app: **Report a Bug…** or **Request a Feature…** in the Window Organizer menu. No GitHub account needed; your report becomes a public GitHub issue, so leave out anything private.

Or on GitHub: have an idea for Window Organizer? [Request a feature](https://github.com/roypadina/window-organizer/issues/new?template=feature_request.yml) and say what you're trying to do; that matters more than the exact feature. Found a bug? [Report it](https://github.com/roypadina/window-organizer/issues/new?template=bug_report.yml).

Code is welcome too: small, focused pull requests, and an issue first for anything bigger. See [CONTRIBUTING.md](CONTRIBUTING.md).

Tipped on [Ko-fi](https://ko-fi.com/roypadina)? Add your Ko-fi name to the request and it goes to the front of my queue. It's a thank-you, not a purchase: no promise on what ships or when.

## More Mac apps by Roy

Free, open-source Mac menu-bar apps and terminal tools, all on one site: **[apps.roypadina.synology.me](https://apps.roypadina.synology.me/)**.

- [LanGuard](https://apps.roypadina.synology.me/apps/languard/) — Wi-Fi off when you're wired. Back on when you're not.
- [SmartHiddenBar](https://apps.roypadina.synology.me/apps/smarthiddenbar/) — Hide the menu bar clutter. Reach it in one click.
- [VaultBar](https://apps.roypadina.synology.me/apps/vaultbar/) — Your encrypted vaults, one click from the menu bar.
- [MeetAlert](https://apps.roypadina.synology.me/apps/meetalert/) — Meeting alerts you can't miss: a popup that stays, a phone push that escalates.
- [PullPing](https://apps.roypadina.synology.me/apps/pullping/) — Know when your pull requests need you, across every GitHub account.

## Support

If Window Organizer clears your desktop in one keystroke, you can support its development — it's optional and always appreciated.

Once in a while, Window Organizer asks too. A small receipt card shows up a few seconds after you minimize, close or quit apps. It only appears after you have done more than 20 clean-ups with it, and at most 3 times a year. "Ask me in 2 weeks" snoozes it, and "Nope, don't ask again" keeps it away until the next major version. If you start another bulk action while the card is still open, open one of its windows, start a call, step away for 2 minutes, or leave it unanswered for 5 minutes, it closes and counts as a snooze. It never takes keyboard focus.

[![Support me on Ko-fi](https://ko-fi.com/img/githubbutton_sm.svg)](https://ko-fi.com/roypadina)

A ⭐ on the repo helps just as much.

## License

[MIT](LICENSE) © Roy Padina
