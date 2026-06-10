// Renders README screenshots without launching the full-screen app:
//   make-screenshot <output.png>        — ACCESS GRANTED word card
//   make-screenshot <output.png> prefs  — ⌘, language preferences overlay
// Built by Scripts/make-screenshot.sh with -D SCREENSHOT_TOOL.
import AppKit

@main
enum ScreenshotTool {
    static func key(_ keyCode: UInt16, _ characters: String, command: Bool = false) -> NSEvent? {
        NSEvent.keyEvent(
            with: .keyDown, location: .zero,
            modifierFlags: command ? [.command] : [],
            timestamp: 0, windowNumber: 0, context: nil,
            characters: characters, charactersIgnoringModifiers: characters,
            isARepeat: false, keyCode: keyCode
        )
    }

    static func main() throws {
        let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "screenshot.png"
        let prefsMode = CommandLine.arguments.contains("prefs")
        _ = NSApplication.shared

        // Deterministic output regardless of earlier runs.
        Languages.selectedIDs = Languages.defaultSelection

        let view = TerminalView(frame: NSRect(x: 0, y: 0, width: 1600, height: 1000))
        let window = NSWindow(
            contentRect: view.frame,
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )
        window.contentView = view

        view.screenshotBegin()

        // Let the boot sequence land.
        RunLoop.current.run(until: Date().addingTimeInterval(2.6))

        // Simulate a kid mashing keys to fill the screen with code.
        for _ in 0..<240 {
            guard let event = key(7, "x") else { continue }
            view.processKey(event)
        }

        if prefsMode {
            // Open preferences via ⌘, then move to DEUTSCH and toggle it on.
            for event in [
                key(43, ",", command: true),
                key(125, "\u{F701}"), key(125, "\u{F701}"), key(125, "\u{F701}"),
                key(49, " "),
            ].compactMap({ $0 }) {
                view.processKey(event)
            }
        } else {
            view.screenshotFinish(word: Word(emoji: "🦁", names: [
                "es": "León", "en": "Lion", "fr": "Lion",
                "de": "Löwe", "it": "Leone", "pt": "Leão",
            ]))
        }
        view.needsDisplay = true

        guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else {
            fatalError("could not create bitmap rep")
        }
        view.cacheDisplay(in: view.bounds, to: rep)
        guard let png = rep.representation(using: .png, properties: [:]) else {
            fatalError("could not encode PNG")
        }
        try png.write(to: URL(fileURLWithPath: out))

        // Leave defaults the way we found them for the next run.
        Languages.selectedIDs = Languages.defaultSelection
        print("wrote \(out)")
    }
}
