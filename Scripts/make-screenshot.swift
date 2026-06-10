// Renders a README screenshot of the terminal with the ACCESS GRANTED
// word card showing, without launching the full-screen app.
// Built by Scripts/make-screenshot.sh with -D SCREENSHOT_TOOL.
// Usage: make-screenshot <output.png>
import AppKit

@main
enum ScreenshotTool {
    static func main() throws {
        let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "screenshot.png"
        _ = NSApplication.shared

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
            guard let event = NSEvent.keyEvent(
                with: .keyDown, location: .zero, modifierFlags: [],
                timestamp: 0, windowNumber: 0, context: nil,
                characters: "x", charactersIgnoringModifiers: "x",
                isARepeat: false, keyCode: 7
            ) else { continue }
            view.processKey(event)
        }

        view.screenshotFinish(word: Word(emoji: "🦁", english: "Lion", spanish: "León"))
        view.needsDisplay = true

        guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else {
            fatalError("could not create bitmap rep")
        }
        view.cacheDisplay(in: view.bounds, to: rep)
        guard let png = rep.representation(using: .png, properties: [:]) else {
            fatalError("could not encode PNG")
        }
        try png.write(to: URL(fileURLWithPath: out))
        print("wrote \(out)")
    }
}
