![Altax](https://altax.net/images/altax.png "Altax")

# Terminalita — a fake hacker terminal for kids that teaches words

[![CI](https://github.com/alduxvm/terminalita/actions/workflows/ci.yml/badge.svg)](https://github.com/alduxvm/terminalita/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/alduxvm/terminalita)](https://github.com/alduxvm/terminalita/releases/latest)
[![Platform](https://img.shields.io/badge/platform-macOS%2012%2B-blue)](#build--run)
[![License: MIT](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)

Inspired by HackerTyper: your kid mashes the keyboard and movie-style code pours onto a full-screen terminal. Every **ACCESS GRANTED** "decrypts a file" — a big picture appears and its name is shown and spoken in the languages you choose (Spanish, English and French by default; German, Italian and Portuguese too, up to 5 at once).

**[⬇ Download Terminalita.dmg](https://github.com/alduxvm/terminalita/releases/latest)** — drag to Applications. The app is open source but not notarized by Apple, so the first launch shows *"Apple could not verify…"*: click **Done** (not Move to Trash), then go to **System Settings → Privacy & Security**, scroll down and click **Open Anyway**. One time only. (Terminal alternative: `xattr -dr com.apple.quarantine /Applications/Terminalita.app`.) Terminalita then guides the parent through one-time Accessibility permission before kid mode can start.

> [!IMPORTANT]
> **Keyboard protection permission is required.** Enable Terminalita in **System Settings → Privacy & Security → Accessibility** when prompted. This lets the app block system-level keyboard shortcuts so children cannot accidentally activate macOS features such as Quick Note, VoiceOver, Mouse Keys or Sticky Keys while playing. Terminalita will not enter kid mode until this protection is active.

![Terminalita showing ACCESS GRANTED and a decrypted lion word card](docs/access-granted.png)

## Safe for kids

- **No network access** — nothing is sent or received, ever.
- **No file access** — the only thing stored is the language preference (one standard user-defaults key).
- **No shell, no real commands** — the "code" is a hardcoded string; keystrokes are never executed, recorded or saved.
- **Protected keyboard mode** — one-time Accessibility permission lets a public Core Graphics event tap block macOS shortcuts such as Quick Note, VoiceOver, Mouse Keys and Sticky Keys. The guard runs only during kid mode and is removed immediately on exit.
- **No system modification, no private APIs** — only Apple's public kiosk presentation options, Core Graphics event filtering and the offline `AVSpeechSynthesizer`.
- **Hard to escape by accident** — Dock, menu bar, system keyboard shortcuts, ⌘-Tab, ⌘-Q, ⌘-H and Force Quit are disabled or swallowed while the app runs, and restored the instant it quits.
- **Verifiable builds** — every DMG is compiled from this source by GitHub Actions ([build logs](https://github.com/alduxvm/terminalita/actions/workflows/release.yml)).

## For parents

| What | Keys |
|---|---|
| **First launch** | Follow the parent setup window to enable Terminalita in Privacy & Security → Accessibility |
| **Exit the app** | `Esc` then `:` then `q`  (colon = Shift + `;`) |
| **Language preferences** | `⌘` `,` — then ↑/↓ move, space toggle, Esc close |

Any wrong key resets the exit sequence, so random mashing won't quit. In preferences, pick 1–5 languages — the word cards show and speak each one, and your choice is remembered.

Terminalita refuses to enter kid mode unless the keyboard guard is active. Permission does not give the app a shell or access to documents; it is used only to discard dangerous system-level keystrokes while the kiosk is running.

![Terminalita language preferences overlay](docs/preferences.png)

## Build & run

Requires the Xcode Command Line Tools (`xcode-select --install`).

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

Pushing a version tag (`git tag v1.2 && git push origin v1.2`) triggers a GitHub Actions workflow that builds `Terminalita.dmg` and attaches it to a GitHub Release. The app is ad-hoc signed (not notarized), so downloads need the one-time **Open Anyway** approval described above — Apple notarization (a paid developer account) would remove that step.

</details>

---

MIT — see [LICENSE](LICENSE)
