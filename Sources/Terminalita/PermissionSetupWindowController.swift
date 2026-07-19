import AppKit

/// Parent-facing setup shown before kiosk mode. Terminalita never begins a
/// play session until the low-level keyboard guard is installed successfully.
final class PermissionSetupWindowController: NSWindowController {
    var onCheckPermission: (() -> Void)?

    private let statusLabel = NSTextField(labelWithString: "Waiting for permission…")

    init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 660, height: 460),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "Terminalita Parent Setup"
        window.isReleasedWhenClosed = false
        window.center()
        super.init(window: window)
        configureContent(in: window)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    func showPermissionMissing() {
        statusLabel.stringValue = "Protection is not active yet. Enable Terminalita, then return here."
        statusLabel.textColor = .systemOrange
    }

    func showGuardFailure() {
        statusLabel.stringValue = "Permission is enabled, but the keyboard guard could not start. Quit and reopen Terminalita."
        statusLabel.textColor = .systemRed
    }

    private func configureContent(in window: NSWindow) {
        guard let content = window.contentView else { return }

        let symbol = NSImageView(image: NSImage(
            systemSymbolName: "keyboard.badge.ellipsis",
            accessibilityDescription: "Protected keyboard"
        ) ?? NSImage())
        symbol.symbolConfiguration = NSImage.SymbolConfiguration(pointSize: 58, weight: .medium)
        symbol.contentTintColor = .systemGreen

        let title = NSTextField(labelWithString: "Enable protected keyboard mode")
        title.font = .systemFont(ofSize: 26, weight: .bold)
        title.alignment = .center

        let explanation = wrappingLabel(
            "Terminalita needs Accessibility permission to block macOS shortcuts before a child can activate Notes, VoiceOver, Mouse Keys, or other system features. The keyboard guard runs only while Terminalita is in kid mode and is removed immediately when the app exits."
        )

        let steps = wrappingLabel(
            "1. Click Open Accessibility Settings.\n2. Enable Terminalita in Privacy & Security → Accessibility.\n3. Return here. Kid mode will start automatically when protection is ready."
        )
        steps.font = .systemFont(ofSize: 15, weight: .medium)

        statusLabel.font = .systemFont(ofSize: 14, weight: .semibold)
        statusLabel.alignment = .center
        statusLabel.textColor = .systemOrange

        let openButton = NSButton(
            title: "Open Accessibility Settings",
            target: self,
            action: #selector(openAccessibilitySettings)
        )
        openButton.bezelStyle = .rounded
        openButton.keyEquivalent = "\r"

        let checkButton = NSButton(
            title: "Check Again",
            target: self,
            action: #selector(checkPermission)
        )
        checkButton.bezelStyle = .rounded

        let quitButton = NSButton(
            title: "Quit",
            target: self,
            action: #selector(quit)
        )
        quitButton.bezelStyle = .rounded

        let buttons = NSStackView(views: [quitButton, checkButton, openButton])
        buttons.orientation = .horizontal
        buttons.alignment = .centerY
        buttons.spacing = 12

        let stack = NSStackView(views: [
            symbol,
            title,
            explanation,
            steps,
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

    private func wrappingLabel(_ text: String) -> NSTextField {
        let label = NSTextField(wrappingLabelWithString: text)
        label.font = .systemFont(ofSize: 15)
        label.alignment = .center
        label.maximumNumberOfLines = 0
        return label
    }

    @objc private func openAccessibilitySettings() {
        KeyboardGuard.requestPermission()
        showPermissionMissing()
        onCheckPermission?()
    }

    @objc private func checkPermission() {
        onCheckPermission?()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
