![Altax](https://altax.net/images/altax.png "Altax")

# Terminalita — a fake hacker terminal for kids that teaches words

[![CI](https://github.com/alduxvm/terminalita/actions/workflows/ci.yml/badge.svg)](https://github.com/alduxvm/terminalita/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/alduxvm/terminalita)](https://github.com/alduxvm/terminalita/releases/latest)
[![Platform](https://img.shields.io/badge/platform-macOS%2012%2B-blue)](#build--run)
[![License: MIT](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)

Inspired by HackerTyper: your kid mashes the keyboard and movie-style code pours onto a full-screen terminal. Every **ACCESS GRANTED** "decrypts a file" — a big picture appears and its name is shown and spoken in the languages you choose (Spanish, English and French by default; German, Italian and Portuguese too, up to 5 at once).

**[⬇ Download Terminalita.dmg](https://github.com/alduxvm/terminalita/releases/latest)** — drag to Applications. From version 1.3 it is signed by Altax Technologies Inc. and notarized by Apple, so it opens like any other app. A start screen for parents then shows the exit keys. Runs on Apple silicon and Intel Macs.

> [!IMPORTANT]
> **macOS shows a serious warning if you turn on full keyboard protection.** You can play without it. [What the permission is for, and why macOS warns about it](#the-keyboard-permission).

![Terminalita showing ACCESS GRANTED and a decrypted lion word card](docs/access-granted.png)

## Safe for kids

- **No network access** — nothing is sent or received, ever.
- **No file access** — the only things stored are the language preference and the last mode used (two standard user-defaults keys).
- **No shell, no real commands** — the "code" is a hardcoded string; keystrokes are never executed, recorded or saved.
- **Protected keyboard mode** — an optional permission lets a public Core Graphics event tap block macOS shortcuts such as Quick Note, VoiceOver, Mouse Keys and Sticky Keys. The guard blocks keys only during kid mode and is removed immediately on exit; on the parent start screen it only confirms that key presses reach it.
- **No system modification, no private APIs** — only Apple's public kiosk presentation options, Core Graphics event filtering and the offline `AVSpeechSynthesizer`.
- **Hard to escape by accident** — Dock, menu bar, system keyboard shortcuts (in protected mode), ⌘-Tab, ⌘-Q, ⌘-H and Force Quit are disabled or swallowed while the app runs, and restored the instant it quits.
- **Verifiable builds** — every DMG is compiled from this source by GitHub Actions ([build logs](https://github.com/alduxvm/terminalita/actions/workflows/release.yml)).

## The keyboard permission

Kids press everything at once, and some combinations open macOS features such as VoiceOver, Quick Note, Mouse Keys or Sticky Keys. An app can block those only with a special permission, so Terminalita has two modes:

| | Basic Mode | Protected mode |
|---|---|---|
| **Permission** | None | Needed |
| **⌘-Tab, ⌘-Q, Force Quit, Dock, menu bar** | Off | Off |
| **VoiceOver, Quick Note, Mouse Keys, Sticky Keys** | Can open by accident | Blocked |
| **Default on** | macOS 27.3 and later | Earlier versions, which ask at first launch |

**Why macOS warns you.** To block a shortcut, Terminalita has to see each key before macOS does. macOS has no small permission for that. From version 27.3 it comes only as **System & App Protection Override**, which would also let an app read your data, see your passwords as you type and control your Mac. The warning describes everything the permission allows, not what Terminalita does.

**What Terminalita does with it.** It checks each key during play and discards the dangerous shortcuts. It never records keys, opens your files or other apps, or connects to the internet. The code is short and public: [`KeyboardGuard.swift`](Sources/Terminalita/KeyboardGuard.swift). If you are not comfortable with the permission, play in Basic Mode.

**To turn it on** (macOS 27.3 and later):

1. On the start screen, choose **Block More Shortcuts…**, then **Open Privacy Settings**.
2. If Terminalita is already listed from version 1.2 or earlier, select it and click **−**.
3. Click **+**, pick Terminalita and choose **Override System Protections**, not **Choose Apps**.
4. Click **OK** on each item, then **Allow System & App Protection Override**.

On earlier versions, turn on Terminalita in **System Settings → Privacy & Security → Accessibility**.

**To turn it off**, quit Terminalita first, then remove it from the same list.

## For parents

| What | Keys |
|---|---|
| **First launch** | Read the start screen, and choose a [mode](#the-keyboard-permission) |
| **Start kid mode** | `Return` on the start screen, which also shows the exit keys. After the first time it starts by itself in 2 seconds; click or press any key to stay on the start screen |
| **Exit the app** | `Esc` then `:` then `q`  (colon = Shift + `;`) |
| **Language preferences** | `⌘` `,` — then ↑/↓ move, space toggle, Esc close |

Any wrong key resets the exit sequence, so random mashing won't quit. In preferences, pick 1–5 languages — the word cards show and speak each one, and your choice is remembered.

The first time, Terminalita starts protected mode only after a real key press has confirmed that the keyboard guard works. It never falls back to Basic Mode by itself: if the permission goes missing, the start screen waits for a parent. Terminalita uses the permission only to discard dangerous system-level keystrokes while the kiosk is running, never to open documents, other apps or a shell.

![Terminalita language preferences overlay](docs/preferences.png)

## Build & run

Requires the Xcode Command Line Tools (`xcode-select --install`). Running the tests (`swift test`) and building the disk image need full Xcode.

```sh
./build-app.sh
open Terminalita.app
```

Or run directly with `swift run -c release`, or package a disk image with `./make-dmg.sh`.

<details>
<summary><b>Sleep, Touch ID & the power button</b></summary>

The hardware power/Touch ID button is handled by macOS below the app layer; Terminalita can't intercept it and won't bypass system security to try. Keep that button outside the keyboard-mashing area. Terminalita recovers from sleep or the lock screen: idle sleep is disabled during play, the app keeps running, and on wake/unlock it puts itself back in full-screen front and center. A pressed power button just means typing your password — the login screen itself keeps the Mac safe.

Emergency exits if you forget the sequence: long-press the power button, or run `pkill Terminalita` from another device or user session.

</details>

<details>
<summary><b>Customizing</b></summary>

| What | Where |
|---|---|
| Vocabulary (emoji + name per language) | `Sources/Terminalita/WordBank.swift` |
| Languages & speech voices | `Sources/Terminalita/Languages.swift` |
| The fake code that gets "typed" | `Sources/Terminalita/FakeCode.swift` |
| Status messages, banners, reward timing | `TerminalView.swift` — `bigStatusLine()`, `traceWarning()`, `accessKeyRange`, `keysUntilDrama` |
| Fonts, colors, CRT scanlines | top of `TerminalView.swift` |
| Sounds (Glass, Pop, Basso) | `NSSound` lines in `TerminalView.swift` |
| App icon / README screenshots | `Scripts/make-icon.swift` / `Scripts/make-screenshot.sh` |

Rebuild with `./build-app.sh` after any change.

</details>

<details>
<summary><b>Releases</b></summary>

Set the version in `Resources/Info.plist`, then push a matching tag (`git tag v1.3 && git push origin v1.3`). A GitHub Actions workflow runs the tests, builds a universal `Terminalita.dmg` and attaches it to a GitHub Release.

The workflow signs the app with a Developer ID certificate and has Apple notarize it when the repository secrets listed at the top of `.github/workflows/release.yml` are set. Without them the build is ad-hoc signed, and people who download it have to approve it once with **Open Anyway** in **System Settings → Privacy & Security**.

</details>

---

MIT — see [LICENSE](LICENSE)
