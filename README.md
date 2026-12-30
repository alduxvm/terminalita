![Altax](https://altax.net/images/altax.png "Altax")

# Terminalita — a fake hacker terminal for kids that teaches words

[![CI](https://github.com/alduxvm/terminalita/actions/workflows/ci.yml/badge.svg)](https://github.com/alduxvm/terminalita/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/alduxvm/terminalita)](https://github.com/alduxvm/terminalita/releases/latest)
[![Platform](https://img.shields.io/badge/platform-macOS%2012%2B-blue)](#build--run)
[![License: MIT](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)

Inspired by HackerTyper: your kid mashes the keyboard and movie-style code pours onto a full-screen terminal. Every **ACCESS GRANTED** "decrypts a file" — a big picture appears and its name is shown and spoken in the languages you choose (Spanish, English and French by default; German, Italian and Portuguese too, up to 5 at once).

**[⬇ Download Terminalita.dmg](https://github.com/alduxvm/terminalita/releases/latest)** — drag to Applications. The app is open source but not notarized by Apple, so the first launch shows *"Apple could not verify…"*: click **Done** (not Move to Trash), then go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway**. One time only. (Terminal alternative: `xattr -dr com.apple.quarantine /Applications/Terminalita.app`.) A start screen for parents then shows the exit keys. Runs on Apple silicon and Intel Macs.

> [!IMPORTANT]
> **Terminalita plays in one of two modes.**
>
> **Basic Mode** needs no permission. ⌘-Tab, ⌘-Q, Force Quit, the Dock and the menu bar are off, but a child can still open some macOS features by accident, such as Quick Note, VoiceOver, Mouse Keys or Sticky Keys. This is the default from macOS 27.3.
>
> **Protected mode** blocks those shortcuts too, and needs a permission. Before macOS 27.3 it is **Privacy & Security → Accessibility**, and Terminalita asks for it at first launch. From macOS 27.3 it is **System & App Protection Override**: choose **Block More Shortcuts…** on the start screen, then give Terminalita **Override System Protections**, not **Choose Apps**. macOS warns that such an app could see your data and control your Mac, because it has no smaller permission for blocking keys. Terminalita only checks which keys to block, and never records or sends anything. If you are updating from v1.2 or earlier, remove the old Terminalita entry there with **−** first, then add it again.

![Terminalita showing ACCESS GRANTED and a decrypted lion word card](docs/access-granted.png)

## Safe for kids

- **No network access** — nothing is sent or received, ever.
- **No file access** — the only things stored are the language preference and the last mode used (two standard user-defaults keys).
- **No shell, no real commands** — the "code" is a hardcoded string; keystrokes are never executed, recorded or saved.
- **Protected keyboard mode** — an optional permission lets a public Core Graphics event tap block macOS shortcuts such as Quick Note, VoiceOver, Mouse Keys and Sticky Keys. The guard blocks keys only during kid mode and is removed immediately on exit; on the parent start screen it only confirms that key presses reach it.
- **No system modification, no private APIs** — only Apple's public kiosk presentation options, Core Graphics event filtering and the offline `AVSpeechSynthesizer`.
- **Hard to escape by accident** — Dock, menu bar, system keyboard shortcuts (in protected mode), ⌘-Tab, ⌘-Q, ⌘-H and Force Quit are disabled or swallowed while the app runs, and restored the instant it quits.
- **Verifiable builds** — every DMG is compiled from this source by GitHub Actions ([build logs](https://github.com/alduxvm/terminalita/actions/workflows/release.yml)).

## For parents

| What | Keys |
|---|---|
| **First launch** | Read the start screen; it explains the two modes above |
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

The workflow signs the app with a Developer ID certificate and has Apple notarize it when the repository secrets listed at the top of `.github/workflows/release.yml` are set. Without them the build is ad-hoc signed, and downloads need the one-time **Open Anyway** approval described above.

</details>

---

MIT — see [LICENSE](LICENSE)
