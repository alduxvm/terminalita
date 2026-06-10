![Altax](https://altax.net/images/altax.png "Altax")

# Terminalita — A kid-safe fake hacker terminal for macOS that teaches words in Spanish & English

[![CI](https://github.com/alduxvm/terminalita/actions/workflows/ci.yml/badge.svg)](https://github.com/alduxvm/terminalita/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/alduxvm/terminalita)](https://github.com/alduxvm/terminalita/releases/latest)
[![Platform](https://img.shields.io/badge/platform-macOS%2012%2B-blue)](#build--run)
[![License: MIT](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)

Inspired by HackerTyper. Your kid mashes the keyboard and dramatic-looking
code pours onto a full-screen terminal — and every **ACCESS GRANTED**
"decrypts a file": a big picture appears with its name shown and spoken in
the languages you choose (Spanish, English and French by default; German,
Italian and Portuguese also available, up to 5 at once). A typing toy that
doubles as multilingual word practice.

**[⬇ Download the latest Terminalita.dmg](https://github.com/alduxvm/terminalita/releases/latest)** — open it, drag Terminalita to Applications, then right-click → Open the first time (the app is not notarized).

![Terminalita showing ACCESS GRANTED and a decrypted lion word card](docs/access-granted.png)

## Safe for kids

Everything is fake and the app is deliberately boring under the hood:

- **No network access** — nothing is sent or received, ever.
- **No file access** — it reads and writes nothing on disk. The single
  exception: your language selection is stored via the standard macOS
  user-defaults system (one preference key, nothing else).
- **No shell, no real commands** — the "code" is a hardcoded string
  revealed a few characters per keypress; keys are never interpreted.
- **No system modification, no private APIs** — full-screen lockdown uses
  only Apple's public `NSApplication` kiosk presentation options, and the
  spoken words use the built-in offline `AVSpeechSynthesizer`.
- **Hard to escape by accident** — Dock and menu bar are hidden; ⌘-Tab,
  ⌘-Q, ⌘-H, the Apple menu, and the Force Quit dialog are disabled while
  the app is frontmost; every ⌘-shortcut is swallowed and treated as
  ordinary typing; the mouse cursor is hidden and clicks do nothing;
  extra displays are covered with a black standby screen. All of it is
  restored the instant the app quits.
- **Verifiable builds** — every released DMG is compiled from this public
  source by GitHub Actions ([build logs](https://github.com/alduxvm/terminalita/actions/workflows/release.yml)),
  so the download always matches the code you can read here.

## Build & run

Requires the Xcode Command Line Tools (`xcode-select --install`).

```sh
./build-app.sh
open Terminalita.app
```

Or without the bundle: `swift run -c release`. To package a
drag-and-drop disk image: `./make-dmg.sh`.

## Choosing languages (parents only)

Press **⌘ ,** to open the language preferences — a keyboard-driven
overlay, so the kiosk never breaks:

![Terminalita language preferences overlay](docs/preferences.png)

Use **↑/↓** to move, **space** to toggle, **Esc** to close. Pick 1 to 5
of: Español, English, Français, Deutsch, Italiano, Português. The word
cards show and speak every selected language, in that order. The default
is Spanish + English + French, and your choice is remembered between
launches.

## How to exit (parents only)

Type, in order:

**Esc** then **`:`** then **`q`**   (the colon is Shift + `;`)

Escape alone does nothing, and any other key in between resets the
sequence — random mashing won't trigger it.

## About sleep and the power button

The hardware power button is handled by macOS below the app layer; an
app can't intercept it (and Terminalita won't bypass system security to
try). Instead it recovers gracefully: idle sleep is disabled during
play, the app keeps running through sleep or the lock screen, and the
moment the Mac wakes or the session unlocks it puts itself back in
full-screen front and center. If a little finger presses the power
button, you just type your password and the show resumes — the login
screen itself is password-protected territory, so nothing on the Mac is
reachable.

**Emergency exits** if you forget the sequence: long-press the power
button, or from another device/user session run `pkill Terminalita`.

## Customizing

- **The vocabulary** — add words in `Sources/Terminalita/WordBank.swift`
  (emoji + a name per language; the emoji is the picture, so no image
  assets are needed). Languages and their speech voices are defined in
  `Sources/Terminalita/Languages.swift` — adding a seventh language is a
  one-line entry there plus translations in the word bank.
- **The fake code** — edit the big string in
  `Sources/Terminalita/FakeCode.swift`. Paste in anything; it loops.
- **Status messages & rewards** — the pools in `bigStatusLine()`,
  `traceWarning()`, and the ACCESS GRANTED/DENIED banners live in
  `Sources/Terminalita/TerminalView.swift`; `keysUntilBigEvent` controls
  how often big events fire.
- **Look & feel** — fonts, colors, and the CRT scanlines are at the top
  of `TerminalView.swift`. The app icon is drawn by
  `Scripts/make-icon.swift` (`./Scripts/generate-icon.sh` regenerates
  `Resources/AppIcon.icns`); the README screenshot comes from
  `./Scripts/make-screenshot.sh`.
- **Sounds** — built-in system sounds Glass, Pop, and Basso; swap or
  delete the `NSSound` lines in `TerminalView.swift` for silence.

## Releases

Tagging a version (`git tag v1.0 && git push origin v1.0`) triggers a
GitHub Actions workflow that builds `Terminalita.dmg` and attaches it to
a GitHub Release. Note the app is ad-hoc signed, so on first launch
other Macs need right-click → Open.

## License

[MIT](LICENSE)
