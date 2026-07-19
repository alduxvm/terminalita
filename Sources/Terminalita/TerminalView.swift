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
    private let topMargin: CGFloat = 66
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
    private static let accessKeyRange = 45...65
    private var accessTarget = 1
    private var keysUntilAccess = 1
    private var keysUntilDrama = Int.random(in: 80...150)
    private var rewardInProgress = false
    private var accessPending = false
    private var grantedCount = 0
    private var banner: Banner?
    private var bannerClearWork: DispatchWorkItem?
    private var wordCard: Word?
    private var wordClearWork: DispatchWorkItem?
    private var wordPicker = WordPicker(minimumRepeatGap: 5)
    private let speech = AVSpeechSynthesizer()

    /// ⌘, preferences overlay (language selection for the word cards).
    private var prefsOpen = false
    private var prefsCursor = 0
    private var prefsNotice: String?

    override var acceptsFirstResponder: Bool { true }
    override var isFlipped: Bool { true }

    // MARK: - Setup

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true

        let probe: [NSAttributedString.Key: Any] = [.font: font]
        charWidth = ("M" as NSString).size(withAttributes: probe).width
        lineHeight = ceil(font.ascender - font.descender + font.leading) + 3
        resetAccessProgress()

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
        // ⌘, toggles the parents' language preferences.
        if event.modifierFlags.contains(.command) && event.charactersIgnoringModifiers == "," {
            prefsOpen.toggle()
            prefsNotice = nil
            prefsCursor = 0
            escStage = 0
            needsDisplay = true
            return
        }
        if prefsOpen {
            handlePrefsKey(event)
            return
        }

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

        let reachedAccess = advanceAccessProgress()
        if !reachedAccess { advanceDrama() }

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

    /// Every cycle ends in a guaranteed reward. Decorative terminal events
    /// run on their own counter and can never postpone ACCESS GRANTED.
    @discardableResult
    private func advanceAccessProgress() -> Bool {
        guard keysUntilAccess > 0 else { return false }
        keysUntilAccess -= 1
        guard keysUntilAccess == 0 else { return false }

        if rewardInProgress {
            accessPending = true
        } else {
            accessGranted()
        }
        return true
    }

    private func resetAccessProgress() {
        accessTarget = Int.random(in: Self.accessKeyRange)
        keysUntilAccess = accessTarget
    }

    private func advanceDrama() {
        keysUntilDrama -= 1
        if keysUntilDrama <= 0 {
            keysUntilDrama = Int.random(in: 80...150)
            if Bool.random() { bigStatusLine() } else { traceWarning() }
        } else if Int.random(in: 0..<28) == 0 {
            traceWarning()
        }
    }

    private func accessGranted() {
        resetAccessProgress()
        rewardInProgress = true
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
        // a picture plus its names in the selected languages, spoken aloud.
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
            self?.revealWord()
        }
    }

    private func revealWord() {
        guard let word = wordPicker.next(from: WordBank.all) else { return }
        let langs = Languages.selected()
        wordCard = word
        let names = langs.compactMap { word.names[$0.id]?.uppercased() }
        appendStatus("FILE DECRYPTED ▸ " + names.joined(separator: " / "), color: cyan)
        speak(word, in: langs)

        wordClearWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.wordCard = nil
            self.rewardInProgress = false
            if self.accessPending {
                self.accessPending = false
                self.accessGranted()
            }
            self.needsDisplay = true
        }
        wordClearWork = work
        // Leave the card up long enough for every language to be spoken.
        let duration = 3.5 + 1.3 * Double(langs.count)
        DispatchQueue.main.asyncAfter(deadline: .now() + duration, execute: work)
        needsDisplay = true
    }

    private func speak(_ word: Word, in langs: [Language]) {
        speech.stopSpeaking(at: .immediate)
        for (index, lang) in langs.enumerated() {
            guard let name = word.names[lang.id] else { continue }
            let utterance = AVSpeechUtterance(string: name)
            utterance.voice = AVSpeechSynthesisVoice(language: lang.voice)
                ?? AVSpeechSynthesisVoice(language: lang.fallbackVoice)
            utterance.rate = 0.45
            utterance.preUtteranceDelay = index == 0 ? 0.4 : 0.5
            speech.speak(utterance)
        }
    }

    // MARK: - Preferences (⌘,)

    private func handlePrefsKey(_ event: NSEvent) {
        switch event.keyCode {
        case 53: // Escape closes
            prefsOpen = false
            prefsNotice = nil
        case 126: // up arrow
            prefsCursor = (prefsCursor + Languages.all.count - 1) % Languages.all.count
        case 125: // down arrow
            prefsCursor = (prefsCursor + 1) % Languages.all.count
        case 49, 36: // space / return toggles
            toggleLanguage(at: prefsCursor)
        default:
            break
        }
        needsDisplay = true
    }

    private func toggleLanguage(at index: Int) {
        let lang = Languages.all[index]
        var selected = Languages.selectedIDs
        if let existing = selected.firstIndex(of: lang.id) {
            if selected.count <= 1 {
                prefsNotice = "AT LEAST ONE LANGUAGE IS REQUIRED"
                return
            }
            selected.remove(at: existing)
            prefsNotice = nil
        } else {
            if selected.count >= Languages.maxSelected {
                prefsNotice = "MAXIMUM \(Languages.maxSelected) LANGUAGES"
                return
            }
            selected.append(lang.id)
            prefsNotice = nil
        }
        Languages.selectedIDs = selected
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
        if prefsOpen { drawPrefs() }
    }

    /// Accent colors for the word rows and preference rows, by language
    /// position.
    private var rowColors: [NSColor] {
        [
            brightGreen,
            amber,
            cyan,
            NSColor(calibratedRed: 1.0, green: 0.55, blue: 0.75, alpha: 1),
            NSColor(calibratedRed: 0.8, green: 0.7, blue: 1.0, alpha: 1),
            NSColor(calibratedRed: 0.95, green: 0.95, blue: 0.8, alpha: 1),
        ]
    }

    private func drawCentered(_ text: NSString, _ attrs: [NSAttributedString.Key: Any], y: CGFloat) {
        let size = text.size(withAttributes: attrs)
        text.draw(at: NSPoint(x: bounds.midX - size.width / 2, y: y), withAttributes: attrs)
    }

    private func drawWordCard(_ word: Word) {
        let langs = Languages.selected()
        let wordSize: CGFloat = langs.count >= 4 ? 32 : 44
        let rowHeight = wordSize + 38

        let titleAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 17, weight: .semibold),
            .foregroundColor: cyan,
        ]
        let emojiAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 160),
        ]

        var widest: CGFloat = (word.emoji as NSString).size(withAttributes: emojiAttrs).width
        for lang in langs {
            let name = (word.names[lang.id] ?? "").uppercased() as NSString
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.monospacedSystemFont(ofSize: wordSize, weight: .bold),
            ]
            widest = max(widest, name.size(withAttributes: attrs).width)
        }

        let emojiBlock: CGFloat = 195
        let boxWidth = max(560, widest + 160)
        let boxHeight = 60 + emojiBlock + rowHeight * CGFloat(langs.count) + 16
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

        drawCentered("▸ FILE DECRYPTED ◂", titleAttrs, y: box.minY + 22)
        drawCentered(word.emoji as NSString, emojiAttrs, y: box.minY + 56)

        var y = box.minY + 60 + emojiBlock
        for (index, lang) in langs.enumerated() {
            let color = rowColors[index % rowColors.count]
            let labelAttrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.monospacedSystemFont(ofSize: 13, weight: .medium),
                .foregroundColor: color.withAlphaComponent(0.6),
            ]
            let wordAttrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.monospacedSystemFont(ofSize: wordSize, weight: .bold),
                .foregroundColor: color,
            ]
            drawCentered(lang.displayName as NSString, labelAttrs, y: y)
            drawCentered((word.names[lang.id] ?? "").uppercased() as NSString, wordAttrs, y: y + 18)
            y += rowHeight
        }
    }

    private func drawPrefs() {
        NSColor.black.withAlphaComponent(0.6).setFill()
        bounds.fill()

        let selected = Languages.selectedIDs
        let rowHeight: CGFloat = 44
        let boxWidth: CGFloat = 700
        let boxHeight = 118 + rowHeight * CGFloat(Languages.all.count) + 64
        let box = NSRect(
            x: bounds.midX - boxWidth / 2,
            y: bounds.midY - boxHeight / 2,
            width: boxWidth,
            height: boxHeight
        )

        NSColor.black.withAlphaComponent(0.94).setFill()
        box.fill()
        amber.setStroke()
        let border = NSBezierPath(rect: box.insetBy(dx: 3, dy: 3))
        border.lineWidth = 3
        border.stroke()

        let titleAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 18, weight: .bold),
            .foregroundColor: amber,
        ]
        let subAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 13, weight: .medium),
            .foregroundColor: amber.withAlphaComponent(0.55),
        ]
        drawCentered("▸ PREFERENCES — WORD CARD LANGUAGES ◂", titleAttrs, y: box.minY + 26)
        drawCentered("PICK 1 TO \(Languages.maxSelected) — SHOWN AND SPOKEN AFTER ACCESS GRANTED" as NSString, subAttrs, y: box.minY + 58)

        var y = box.minY + 100
        for (index, lang) in Languages.all.enumerated() {
            let isOn = selected.contains(lang.id)
            let color = rowColors[index % rowColors.count]

            if index == prefsCursor {
                color.withAlphaComponent(0.15).setFill()
                NSRect(x: box.minX + 24, y: y - 8, width: box.width - 48, height: rowHeight - 6).fill()
            }
            let rowAttrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.monospacedSystemFont(ofSize: 20, weight: .semibold),
                .foregroundColor: isOn ? color : color.withAlphaComponent(0.4),
            ]
            let marker = index == prefsCursor ? "▸" : " "
            let check = isOn ? "[×]" : "[ ]"
            ("\(marker) \(check)  \(lang.displayName)" as NSString).draw(
                at: NSPoint(x: box.minX + 48, y: y),
                withAttributes: rowAttrs
            )
            y += rowHeight
        }

        if let prefsNotice {
            let noticeAttrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.monospacedSystemFont(ofSize: 14, weight: .bold),
                .foregroundColor: alertRed,
            ]
            drawCentered("⚠ \(prefsNotice)" as NSString, noticeAttrs, y: y + 2)
        }
        let footerAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 13, weight: .medium),
            .foregroundColor: amber.withAlphaComponent(0.55),
        ]
        drawCentered("↑/↓ MOVE    SPACE TOGGLE    ESC CLOSE", footerAttrs, y: box.maxY - 34)
    }

    private func drawHeader() {
        let title = "TERMINALITA ▸ SECURE NODE 042 ▸ UPLINK: ACTIVE ▸ ENCRYPTION: AES-4096 ▸ CLEARANCE: \(grantedCount)"
        let attrs: [NSAttributedString.Key: Any] = [
            .font: headerFont,
            .foregroundColor: dimGreen,
        ]
        (title as NSString).draw(at: NSPoint(x: sideMargin, y: 12), withAttributes: attrs)

        let barWidth = 24
        let completed = max(0, min(accessTarget, accessTarget - keysUntilAccess))
        let ratio = Double(completed) / Double(max(1, accessTarget))
        let filled = min(barWidth, Int(ratio * Double(barWidth)))
        let bar = String(repeating: "█", count: filled)
            + String(repeating: "░", count: barWidth - filled)
        let percent = min(100, Int(ratio * 100))
        let progress = "NEXT DECRYPTION ▸ [\(bar)] \(percent)%"
        let progressAttrs: [NSAttributedString.Key: Any] = [
            .font: headerFont,
            .foregroundColor: percent == 100 ? brightGreen : codeGreen,
        ]
        (progress as NSString).draw(at: NSPoint(x: sideMargin, y: 34), withAttributes: progressAttrs)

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
        accessTarget = .max
        keysUntilAccess = .max
        keysUntilDrama = .max // no surprise banners or sounds while staging
    }

    func screenshotFinish(word: Word) {
        accessTarget = 60
        keysUntilAccess = 20
        grantedCount = 2
        commitCurrentLine()
        let names = Languages.selected().compactMap { word.names[$0.id]?.uppercased() }
        appendStatus("✔ ACCESS GRANTED — CLEARANCE LEVEL 2", color: brightGreen)
        appendStatus("FILE DECRYPTED ▸ " + names.joined(separator: " / "), color: cyan)
        wordCard = word
        cursorOn = true
    }
#endif
}
