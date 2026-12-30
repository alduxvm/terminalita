import AppKit

/// Parent-facing window shown before kiosk mode: a start screen, and the
/// permission steps for the keyboard guard. Both show how to leave kid mode.
final class PermissionSetupWindowController: NSWindowController {
    var onCheckPermission: (() -> Void)?
    var onStart: (() -> Void)?
    var onStartBasic: (() -> Void)?
    var onAddProtection: (() -> Void)?

    /// Whether the start screen starts protected mode or Basic Mode.
    private var startsProtected = true

    private let titleLabel = NSTextField(labelWithString: "")
    private let explanation = NSTextField(wrappingLabelWithString: "")
    private let steps = NSTextField(wrappingLabelWithString: "")
    private let statusLabel = NSTextField(wrappingLabelWithString: "")
    private let checkButton = NSButton(title: "Check Again", target: nil, action: nil)
    private let openButton = NSButton(title: "Open Privacy Settings", target: nil, action: nil)
    private let basicButton = NSButton(title: "Play in Basic Mode", target: nil, action: nil)
    private let protectButton = NSButton(title: "Block More Shortcuts…", target: nil, action: nil)
    private let startButton = NSButton(title: "Start  ⏎", target: nil, action: nil)

    init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 660, height: 640),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "Terminalita — For Parents"
        window.isReleasedWhenClosed = false
        window.center()
        super.init(window: window)
        configureContent(in: window)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    func showPermissionMissing() {
        let instructions = KeyboardGuard.needsAllApplicationsAccess
            ? "In System & App Protection Override, click +, pick Terminalita, and choose Override System Protections (not Choose Apps)."
            : "In Accessibility, turn on Terminalita."
        titleLabel.stringValue = "Enable protected keyboard mode"
        let warning = KeyboardGuard.needsAllApplicationsAccess
            ? "macOS will warn that Terminalita could see your data and control your Mac, because it has no smaller permission for this. Terminalita only checks which keys to block, and never records or sends anything."
            : "It blocks keys only in kid mode, stops when the app exits, and never records or sends anything."
        explanation.stringValue = "Terminalita needs permission to block macOS shortcuts before a child can activate Notes, VoiceOver, Mouse Keys, or other system features. \(warning)\n\nOr play in Basic Mode without it: ⌘-Tab, ⌘-Q and Force Quit stay off, but some macOS shortcuts, such as VoiceOver, Quick Note or Sticky Keys, can still open."
        steps.stringValue = "1. Click Open Privacy Settings.\n2. \(instructions)\n3. Return here to start.\n\nAlready listed? An older version may have added it: select it, click −, then add it again."
        steps.isHidden = false
        setStatus("Protection is not active yet.", .systemOrange)
        showButtons(ready: false)
    }

    func showReady(protected: Bool) {
        startsProtected = protected
        titleLabel.stringValue = "Ready to play"
        let intro = "Terminalita will fill the screen until you use the exit keys below. To choose the languages, press ⌘ and comma during play."
        let limits = "⌘-Tab, ⌘-Q and Force Quit are off during play. Some macOS shortcuts, such as VoiceOver, Quick Note or Sticky Keys, can still open."
        explanation.stringValue = protected ? intro : "\(intro)\n\n\(limits)"
        steps.isHidden = true
        askForStart()
        showButtons(ready: true)
        protectButton.isHidden = protected
    }

    func askForStart() {
        setStatus("Press Return to start.", .systemGreen)
    }

    func showCountdown(_ seconds: Int) {
        setStatus("Starting in \(seconds)… Click or press any key to stay here.", .systemGreen)
    }

    func askForKeyPress() {
        setStatus("Press Return on the keyboard to start. This checks that keyboard protection works.", .systemOrange)
    }

    func showGuardFailure() {
        let advice = KeyboardGuard.needsAllApplicationsAccess
            ? "In System & App Protection Override, give Terminalita Override System Protections, not Choose Apps, then quit and reopen it."
            : "Turn the permission off and on again, then quit and reopen Terminalita."
        setStatus("macOS is not letting the keyboard guard work. \(advice)", .systemRed)
        showButtons(ready: false)
    }

    private func setStatus(_ text: String, _ color: NSColor) {
        statusLabel.stringValue = text
        statusLabel.textColor = color
    }

    /// Return triggers whichever main button is showing.
    private func showButtons(ready: Bool) {
        startButton.isHidden = !ready
        openButton.isHidden = ready
        checkButton.isHidden = ready
        basicButton.isHidden = ready
        protectButton.isHidden = true
        startButton.keyEquivalent = ready ? "\r" : ""
        openButton.keyEquivalent = ready ? "" : "\r"
    }

    private func configureContent(in window: NSWindow) {
        guard let content = window.contentView else { return }

        let symbol = NSImageView(image: NSImage(
            systemSymbolName: "keyboard.badge.ellipsis",
            accessibilityDescription: "Protected keyboard"
        ) ?? NSImage())
        symbol.symbolConfiguration = NSImage.SymbolConfiguration(pointSize: 58, weight: .medium)
        symbol.contentTintColor = .systemGreen

        titleLabel.font = .systemFont(ofSize: 26, weight: .bold)
        titleLabel.alignment = .center

        for label in [explanation, steps, statusLabel] {
            label.font = .systemFont(ofSize: 15)
            label.alignment = .center
        }
        steps.font = .systemFont(ofSize: 15, weight: .medium)
        statusLabel.font = .systemFont(ofSize: 14, weight: .semibold)

        let exitKeys = NSTextField(labelWithString: "To exit:  Esc  then  :  then  q")
        exitKeys.font = .monospacedSystemFont(ofSize: 22, weight: .bold)
        exitKeys.alignment = .center

        openButton.target = self
        openButton.action = #selector(openPrivacySettings)
        checkButton.target = self
        checkButton.action = #selector(checkPermission)
        basicButton.target = self
        basicButton.action = #selector(startBasic)
        protectButton.target = self
        protectButton.action = #selector(addProtection)
        startButton.target = self
        startButton.action = #selector(start)
        for button in [openButton, checkButton, basicButton, protectButton, startButton] {
            button.bezelStyle = .rounded
        }

        let quitButton = NSButton(
            title: "Quit",
            target: self,
            action: #selector(quit)
        )
        quitButton.bezelStyle = .rounded

        let buttons = NSStackView(views: [quitButton, checkButton, basicButton, openButton, protectButton, startButton])
        buttons.orientation = .horizontal
        buttons.alignment = .centerY
        buttons.spacing = 12

        let stack = NSStackView(views: [
            symbol,
            titleLabel,
            explanation,
            steps,
            exitKeys,
            statusLabel,
            buttons,
        ])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 18
        content.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 48),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -48),
            stack.centerYAnchor.constraint(equalTo: content.centerYAnchor),
            explanation.widthAnchor.constraint(equalTo: stack.widthAnchor),
            steps.widthAnchor.constraint(equalTo: stack.widthAnchor),
            statusLabel.widthAnchor.constraint(equalTo: stack.widthAnchor),
        ])
    }

    @objc private func openPrivacySettings() {
        KeyboardGuard.requestPermission()
        NSWorkspace.shared.open(KeyboardGuard.settingsURL)
        onCheckPermission?()
    }

    @objc private func checkPermission() {
        onCheckPermission?()
    }

    @objc private func start() {
        if startsProtected { onStart?() } else { onStartBasic?() }
    }

    @objc private func addProtection() {
        onAddProtection?()
    }

    @objc private func startBasic() {
        onStartBasic?()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
