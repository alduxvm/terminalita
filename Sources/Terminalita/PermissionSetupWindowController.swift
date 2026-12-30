import AppKit

/// Parent-facing window shown before kiosk mode: the permission steps when
/// they are needed, then a start screen. Both show how to leave kid mode.
final class PermissionSetupWindowController: NSWindowController {
    var onCheckPermission: (() -> Void)?
    var onStart: (() -> Void)?
    var onStartBasic: (() -> Void)?

    private let titleLabel = NSTextField(labelWithString: "")
    private let explanation = NSTextField(wrappingLabelWithString: "")
    private let steps = NSTextField(wrappingLabelWithString: "")
    private let statusLabel = NSTextField(wrappingLabelWithString: "")
    private let checkButton = NSButton(title: "Check Again", target: nil, action: nil)
    private let openButton = NSButton(title: "Open Privacy Settings", target: nil, action: nil)
    private let basicButton = NSButton(title: "Play in Basic Mode", target: nil, action: nil)
    private let startButton = NSButton(title: "Start  ⏎", target: nil, action: nil)

    init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 660, height: 580),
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
        let place = KeyboardGuard.needsAllApplicationsAccess
            ? "Privacy & Security → System & App Protection Override, for all apps"
            : "Privacy & Security → Accessibility"
        titleLabel.stringValue = "Enable protected keyboard mode"
        explanation.stringValue = "Terminalita needs permission to block macOS shortcuts before a child can activate Notes, VoiceOver, Mouse Keys, or other system features. It blocks keys only in kid mode and stops when the app exits. macOS may describe this permission in much broader terms; Terminalita uses it only for the keyboard.\n\nOr play in Basic Mode without it: ⌘-Tab, ⌘-Q and Force Quit stay off, but some macOS shortcuts, such as VoiceOver, Quick Note or Sticky Keys, can still open."
        steps.stringValue = "1. Click Open Privacy Settings.\n2. Enable Terminalita in \(place).\n3. Return here to start."
        steps.isHidden = false
        setStatus("Protection is not active yet.", .systemOrange)
        showButtons(ready: false)
    }

    func showReady() {
        titleLabel.stringValue = "Ready to play"
        explanation.stringValue = "Terminalita will fill the screen and lock the keyboard until you use the exit keys below. To choose the languages, press ⌘ and comma during play."
        steps.isHidden = true
        setStatus("Press Return to start.", .systemGreen)
        showButtons(ready: true)
    }

    func askForKeyPress() {
        setStatus("Press Return on the keyboard to start. This checks that keyboard protection works.", .systemOrange)
    }

    func showGuardFailure() {
        let advice = KeyboardGuard.needsAllApplicationsAccess
            ? "Allow Terminalita for all apps, not only chosen ones, then quit and reopen it."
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
        startButton.target = self
        startButton.action = #selector(start)
        for button in [openButton, checkButton, basicButton, startButton] {
            button.bezelStyle = .rounded
        }

        let quitButton = NSButton(
            title: "Quit",
            target: self,
            action: #selector(quit)
        )
        quitButton.bezelStyle = .rounded

        let buttons = NSStackView(views: [quitButton, checkButton, basicButton, openButton, startButton])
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
        onCheckPermission?()
    }

    @objc private func checkPermission() {
        onCheckPermission?()
    }

    @objc private func start() {
        onStart?()
    }

    @objc private func startBasic() {
        onStartBasic?()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
