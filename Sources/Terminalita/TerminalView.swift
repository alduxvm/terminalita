import AppKit
import AVFoundation

final class TerminalView: NSView {

    private struct Line {
        var text: String
        var color: NSColor
    }

    private struct Banner {
        var title: String
        var subtitle: String
        var color: NSColor
    }

    // MARK: - Appearance

    private let font = NSFont.monospacedSystemFont(ofSize: 15, weight: .medium)
    private let headerFont = NSFont.monospacedSystemFont(ofSize: 13, weight: .semibold)
    private let bannerTitleFont = NSFont.monospacedSystemFont(ofSize: 54, weight: .bold)
    private let bannerSubFont = NSFont.monospacedSystemFont(ofSize: 16, weight: .medium)

    private let background = NSColor(calibratedRed: 0.015, green: 0.04, blue: 0.02, alpha: 1)
    private let codeGreen = NSColor(calibratedRed: 0.35, green: 0.95, blue: 0.45, alpha: 1)
    private let dimGreen = NSColor(calibratedRed: 0.35, green: 0.85, blue: 0.45, alpha: 0.45)
    private let amber = NSColor(calibratedRed: 1.0, green: 0.78, blue: 0.25, alpha: 1)
    private let alertRed = NSColor(calibratedRed: 1.0, green: 0.28, blue: 0.25, alpha: 1)
    private let brightGreen = NSColor(calibratedRed: 0.45, green: 1.0, blue: 0.5, alpha: 1)
    private let cyan = NSColor(calibratedRed: 0.4, green: 0.9, blue: 1.0, alpha: 1)

    private let sideMargin: CGFloat = 24
    private let topMargin: CGFloat = 44
    private let bottomMargin: CGFloat = 16
    private var lineHeight: CGFloat = 0
    private var charWidth: CGFloat = 0

    // MARK: - State

    private var lines: [Line] = []
    private var currentLine = ""
    private let corpus: [Character] = Array(FakeCode.source)
    private var corpusIndex = 0
    private var cursorOn = true
    private var blinkTimer: Timer?
    private var ambientTimer: Timer?

    /// Exit state machine: 0 = idle, 1 = saw Esc, 2 = saw Esc then ":".
    private var escStage = 0
    private var keysUntilBigEvent = Int.random(in: 45...75)
    private var grantedCount = 0
    private var banner: Banner?
    private var bannerClearWork: DispatchWorkItem?
    private var wordCard: Word?
    private var wordClearWork: DispatchWorkItem?
    private let speech = AVSpeechSynthesizer()

    override var acceptsFirstResponder: Bool { true }
    override var isFlipped: Bool { true }

    // MARK: - Setup

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true

        let probe: [NSAttributedString.Key: Any] = [.font: font]
        charWidth = ("M" as NSString).size(withAttributes: probe).width
        lineHeight = ceil(font.ascender - font.descender + font.leading) + 3

        blinkTimer = Timer.scheduledTimer(withTimeInterval: 0.45, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.cursorOn.toggle()
            self.needsDisplay = true
        }
        ambientTimer = Timer.scheduledTimer(withTimeInterval: 4.5, repeats: true) { [weak self] _ in
            self?.ambientTick()
        }

        runBootSequence()
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    deinit {
        blinkTimer?.invalidate()
        ambientTimer?.invalidate()
    }

    private func runBootSequence() {
        let boot: [(String, NSColor)] = [
            ("TERMINALITA SECURE SHELL v2.7.1 — (c) OPERATOR HQ", dimGreen),
            ("[ ok ] entropy pool seeded", dimGreen),
            ("[ ok ] cipher engine online — AES-4096/QUANTUM", dimGreen),
            ("[ ok ] proxy chain armed: 7 relays, 4 continents", dimGreen),
            ("[ ok ] uplink established — MAINFRAME NODE 042", dimGreen),
            ("scanning for open ports .......... 7 FOUND", dimGreen),
            ("", codeGreen),
            ("AUTHORIZATION REQUIRED — TYPE TO BREACH MAINFRAME", amber),
            ("", codeGreen),
        ]
        for (index, entry) in boot.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25 * Double(index)) { [weak self] in
                guard let self else { return }
                self.lines.append(Line(text: entry.0, color: entry.1))
                self.needsDisplay = true
            }
        }
    }

    // MARK: - Input

    override func keyDown(with event: NSEvent) {
        processKey(event)
    }

    override func mouseDown(with event: NSEvent) {}
    override func rightMouseDown(with event: NSEvent) {}

    func processKey(_ event: NSEvent) {
        // Exit sequence: Esc, then ":", then "q". Anything else resets it.
        if event.keyCode == 53 { // Escape
            escStage = 1
            return
        }
        let typed = event.charactersIgnoringModifiers ?? ""
        if escStage == 1 && typed == ":" {
            escStage = 2
            return
        }
        if escStage == 2 && (typed == "q" || typed == "Q") {
            (NSApp.delegate as? AppDelegate)?.requestExit()
            return
        }
        escStage = 0

        emitCode()

        keysUntilBigEvent -= 1
        if keysUntilBigEvent <= 0 {
            keysUntilBigEvent = Int.random(in: 80...150)
            bigEvent()
        } else if Int.random(in: 0..<28) == 0 {
            traceWarning()
        }

        cursorOn = true
        needsDisplay = true
    }

    /// Reveal the next small chunk of the fake source, regardless of which
    /// key was pressed.
    private func emitCode() {
        let maxCols = max(20, Int((bounds.width - sideMargin * 2) / charWidth))
        let chunk = Int.random(in: 3...6)
        for _ in 0..<chunk {
            let ch = corpus[corpusIndex]
            corpusIndex = (corpusIndex + 1) % corpus.count
            if ch == "\n" || currentLine.count >= maxCols {
                commitCurrentLine()
                if ch != "\n" { currentLine.append(ch) }
            } else {
                currentLine.append(ch)
            }
        }
    }

    private func commitCurrentLine(color: NSColor? = nil) {
        lines.append(Line(text: currentLine, color: color ?? codeGreen))
        currentLine = ""
        if lines.count > 600 {
            lines.removeFirst(lines.count - 600)
        }
    }

    // MARK: - Drama

    private func bigEvent() {
        switch Int.random(in: 0..<100) {
        case 0..<45: accessGranted()
        case 45..<70: bigStatusLine()
        case 70..<85: traceWarning()
        default: accessDenied()
        }
    }

    private func accessGranted() {
        grantedCount += 1
        commitCurrentLine()
        appendStatus("✔ ACCESS GRANTED — CLEARANCE LEVEL \(grantedCount)", color: brightGreen)
        showBanner(Banner(
            title: "ACCESS GRANTED",
            subtitle: "CLEARANCE LEVEL \(grantedCount) — WELCOME, OPERATOR",
            color: brightGreen
        ))
        NSSound(named: NSSound.Name("Glass"))?.play()

        // The real prize: once the banner clears, a "decrypted file" reveals
        // a picture plus its name in Spanish and English, spoken aloud.
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
            self?.revealWord()
        }
    }

    private func revealWord() {
        let word = WordBank.all.randomElement()!
        wordCard = word
        appendStatus("FILE DECRYPTED ▸ \(word.spanish.uppercased()) / \(word.english.uppercased())", color: cyan)
        speak(word)

        wordClearWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.wordCard = nil
            self?.needsDisplay = true
        }
        wordClearWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 6.0, execute: work)
        needsDisplay = true
    }

    private func speak(_ word: Word) {
        speech.stopSpeaking(at: .immediate)

        let spanish = AVSpeechUtterance(string: word.spanish)
        spanish.voice = AVSpeechSynthesisVoice(language: "es-MX")
            ?? AVSpeechSynthesisVoice(language: "es-ES")
        spanish.rate = 0.45
        spanish.preUtteranceDelay = 0.4

        let english = AVSpeechUtterance(string: word.english)
        english.voice = AVSpeechSynthesisVoice(language: "en-US")
        english.rate = 0.45
        english.preUtteranceDelay = 0.6

        speech.speak(spanish)
        speech.speak(english)
    }

    private func accessDenied() {
        commitCurrentLine()
        appendStatus("✘ ACCESS DENIED — RETRYING AUTH HANDSHAKE", color: alertRed)
        showBanner(Banner(
            title: "ACCESS DENIED",
            subtitle: "KEEP TYPING — RETRYING AUTHENTICATION",
            color: alertRed
        ))
        NSSound(named: NSSound.Name("Basso"))?.play()
    }

    private func bigStatusLine() {
        let pool: [(String, NSColor)] = [
            ("ROOT SHELL OPENED", brightGreen),
            ("AUTH TOKEN ACCEPTED", brightGreen),
            ("ENCRYPTION KEY FOUND: 0x7F3A-9C42-DEAD-BEEF", brightGreen),
            ("FIREWALL BYPASSED — LAYER 7 CLEAR", cyan),
            ("SYSTEM SCAN COMPLETE: 0 THREATS", cyan),
            ("SATELLITE LINK ESTABLISHED", cyan),
            ("DATABASE UNLOCKED — 84,217 RECORDS", cyan),
        ]
        let pick = pool.randomElement()!
        commitCurrentLine()
        appendStatus("✔ \(pick.0)", color: pick.1)
        NSSound(named: NSSound.Name("Pop"))?.play()
    }

    private func traceWarning() {
        let pool = [
            "TRACE DETECTED — REROUTING THROUGH PROXY 4",
            "INTRUSION COUNTERMEASURES ACTIVE",
            "SIGNAL JAMMED — SWITCHING FREQUENCY",
            "DECRYPTING DATA STREAM ▓▓▓▓▓▓░░░ 67%",
            "COUNTER-SCAN INBOUND — CLOAKING ENGAGED",
        ]
        commitCurrentLine()
        appendStatus("⚠ \(pool.randomElement()!)", color: amber)
    }

    private func appendStatus(_ message: String, color: NSColor) {
        let maxCols = max(20, Int((bounds.width - sideMargin * 2) / charWidth))
        let inner = " \(message) "
        let pad = max(0, maxCols - inner.count)
        let left = String(repeating: "═", count: pad / 2)
        let right = String(repeating: "═", count: pad - pad / 2)
        lines.append(Line(text: "", color: color))
        lines.append(Line(text: left + inner + right, color: color))
        lines.append(Line(text: "", color: color))
    }

    private func showBanner(_ newBanner: Banner) {
        banner = newBanner
        bannerClearWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.banner = nil
            self?.needsDisplay = true
        }
        bannerClearWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8, execute: work)
    }

    /// Quiet background chatter so the screen feels alive between bursts
    /// of typing.
    private func ambientTick() {
        guard Int.random(in: 0..<10) < 4 else { return }
        let hex = String(format: "0x%04X", Int.random(in: 0...0xFFFF))
        let pool = [
            "[ net ] packet \(hex) relayed via node \(Int.random(in: 2...9))",
            "[ sys ] memory sector \(hex) remapped",
            "[ io  ] burst write \(Int.random(in: 120...980)) KB/s",
            "[ sat ] telemetry ping \(Int.random(in: 18...420)) ms",
            "[ gpu ] shader cache rebuilt (\(Int.random(in: 3...64)) kernels)",
        ]
        commitCurrentLine()
        lines.append(Line(text: pool.randomElement()!, color: dimGreen))
        needsDisplay = true
    }

    // MARK: - Drawing

    override func draw(_ dirtyRect: NSRect) {
        background.setFill()
        bounds.fill()

        drawHeader()
        drawTerminalText()
        drawScanlines()
        if let banner { drawBanner(banner) }
        if let wordCard { drawWordCard(wordCard) }
    }

    private func drawWordCard(_ word: Word) {
        let titleAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 17, weight: .semibold),
            .foregroundColor: cyan,
        ]
        let emojiAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 170),
        ]
        let spanishAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 46, weight: .bold),
            .foregroundColor: brightGreen,
        ]
        let englishAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 46, weight: .bold),
            .foregroundColor: amber,
        ]
        let labelEs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 14, weight: .medium),
            .foregroundColor: brightGreen.withAlphaComponent(0.6),
        ]
        let labelEn: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 14, weight: .medium),
            .foregroundColor: amber.withAlphaComponent(0.6),
        ]

        let title = "▸ FILE DECRYPTED ◂" as NSString
        let emoji = word.emoji as NSString
        let spanish = word.spanish.uppercased() as NSString
        let english = word.english.uppercased() as NSString

        let widest = max(
            spanish.size(withAttributes: spanishAttrs).width,
            english.size(withAttributes: englishAttrs).width,
            emoji.size(withAttributes: emojiAttrs).width
        )
        let boxWidth = max(560, widest + 160)
        let boxHeight: CGFloat = 520
        let box = NSRect(
            x: bounds.midX - boxWidth / 2,
            y: bounds.midY - boxHeight / 2,
            width: boxWidth,
            height: boxHeight
        )

        NSColor.black.withAlphaComponent(0.92).setFill()
        box.fill()
        cyan.setStroke()
        let border = NSBezierPath(rect: box.insetBy(dx: 3, dy: 3))
        border.lineWidth = 3
        border.stroke()

        func drawCentered(_ text: NSString, _ attrs: [NSAttributedString.Key: Any], y: CGFloat) {
            let size = text.size(withAttributes: attrs)
            text.draw(at: NSPoint(x: bounds.midX - size.width / 2, y: y), withAttributes: attrs)
        }

        drawCentered(title, titleAttrs, y: box.minY + 24)
        drawCentered(emoji, emojiAttrs, y: box.minY + 60)
        drawCentered("ESPAÑOL", labelEs, y: box.minY + 280)
        drawCentered(spanish, spanishAttrs, y: box.minY + 302)
        drawCentered("ENGLISH", labelEn, y: box.minY + 380)
        drawCentered(english, englishAttrs, y: box.minY + 402)
    }

    private func drawHeader() {
        let title = "TERMINALITA ▸ SECURE NODE 042 ▸ UPLINK: ACTIVE ▸ ENCRYPTION: AES-4096 ▸ CLEARANCE: \(grantedCount)"
        let attrs: [NSAttributedString.Key: Any] = [
            .font: headerFont,
            .foregroundColor: dimGreen,
        ]
        (title as NSString).draw(at: NSPoint(x: sideMargin, y: 12), withAttributes: attrs)

        dimGreen.withAlphaComponent(0.3).setFill()
        NSRect(x: sideMargin, y: topMargin - 8, width: bounds.width - sideMargin * 2, height: 1).fill()
    }

    private func drawTerminalText() {
        let textTop = topMargin
        let rows = max(1, Int((bounds.height - textTop - bottomMargin - lineHeight) / lineHeight))

        var visible: [Line] = lines
        visible.append(Line(text: currentLine, color: codeGreen))
        if visible.count > rows {
            visible.removeFirst(visible.count - rows)
        }

        var y = textTop
        for (index, line) in visible.enumerated() {
            let attrs: [NSAttributedString.Key: Any] = [
                .font: font,
                .foregroundColor: line.color,
            ]
            (line.text as NSString).draw(at: NSPoint(x: sideMargin, y: y), withAttributes: attrs)

            // Blinking block cursor at the end of the in-progress line.
            if index == visible.count - 1 && cursorOn {
                let x = sideMargin + CGFloat(line.text.count) * charWidth + 1
                codeGreen.setFill()
                NSRect(x: x, y: y + 1, width: charWidth, height: lineHeight - 4).fill()
            }
            y += lineHeight
        }
    }

    /// Faint CRT-style scanlines for atmosphere.
    private func drawScanlines() {
        NSColor.black.withAlphaComponent(0.10).setFill()
        var y: CGFloat = 0
        while y < bounds.height {
            NSRect(x: 0, y: y, width: bounds.width, height: 1).fill()
            y += 4
        }
    }

    private func drawBanner(_ banner: Banner) {
        let titleAttrs: [NSAttributedString.Key: Any] = [
            .font: bannerTitleFont,
            .foregroundColor: banner.color,
        ]
        let subAttrs: [NSAttributedString.Key: Any] = [
            .font: bannerSubFont,
            .foregroundColor: banner.color.withAlphaComponent(0.85),
        ]
        let titleSize = (banner.title as NSString).size(withAttributes: titleAttrs)
        let subSize = (banner.subtitle as NSString).size(withAttributes: subAttrs)

        let boxWidth = max(titleSize.width, subSize.width) + 120
        let boxHeight: CGFloat = 170
        let box = NSRect(
            x: bounds.midX - boxWidth / 2,
            y: bounds.midY - boxHeight / 2,
            width: boxWidth,
            height: boxHeight
        )

        NSColor.black.withAlphaComponent(0.88).setFill()
        box.fill()
        banner.color.setStroke()
        let border = NSBezierPath(rect: box.insetBy(dx: 3, dy: 3))
        border.lineWidth = 3
        border.stroke()

        (banner.title as NSString).draw(
            at: NSPoint(x: bounds.midX - titleSize.width / 2, y: box.minY + 34),
            withAttributes: titleAttrs
        )
        (banner.subtitle as NSString).draw(
            at: NSPoint(x: bounds.midX - subSize.width / 2, y: box.minY + 34 + titleSize.height + 14),
            withAttributes: subAttrs
        )
    }

#if SCREENSHOT_TOOL
    // Hooks used only by Scripts/make-screenshot.swift (compiled with
    // -D SCREENSHOT_TOOL). They are not part of the app build.
    func screenshotBegin() {
        keysUntilBigEvent = .max // no surprise banners or sounds while staging
    }

    func screenshotFinish(word: Word) {
        grantedCount = 2
        commitCurrentLine()
        appendStatus("✔ ACCESS GRANTED — CLEARANCE LEVEL 2", color: brightGreen)
        appendStatus("FILE DECRYPTED ▸ \(word.spanish.uppercased()) / \(word.english.uppercased())", color: cyan)
        wordCard = word
        cursorOn = true
    }
#endif
}
