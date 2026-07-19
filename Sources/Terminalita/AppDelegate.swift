import AppKit

/// A borderless window that can still receive keyboard focus, and that
/// swallows every key equivalent (⌘-anything) so shortcuts can't escape
/// the app. Swallowed keys are fed to the terminal as normal typing.
final class KioskWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if event.type == .keyDown {
            (contentView as? TerminalView)?.processKey(event)
        }
        return true
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var windows: [NSWindow] = []
    private var exitApproved = false
    private var kioskActive = false
    private var sleepActivity: NSObjectProtocol?
    private var keyboardGuard: KeyboardGuard?
    private var permissionWindow: PermissionSetupWindowController?
    private var permissionTimer: Timer?

    // Public kiosk-mode presentation options only. These hide the Dock
    // and menu bar and disable ⌘-Tab, Force Quit, ⌘-H and the Apple
    // menu while the app is frontmost. Nothing here touches the system;
    // everything is restored the instant the app quits.
    private let kioskOptions: NSApplication.PresentationOptions = [
        .hideDock,
        .hideMenuBar,
        .disableAppleMenu,
        .disableProcessSwitching,
        .disableForceQuit,
        .disableSessionTermination,
        .disableHideApplication,
    ]

    func applicationDidFinishLaunching(_ notification: Notification) {
        if KeyboardGuard.isTrusted {
            if !startProtectedKiosk() {
                showPermissionSetup(guardFailed: true)
            }
        } else {
            showPermissionSetup()
        }
    }

    private func showPermissionSetup(guardFailed: Bool = false) {
        if permissionWindow == nil {
            let controller = PermissionSetupWindowController()
            controller.onCheckPermission = { [weak self] in
                self?.checkPermissionAndStart()
            }
            permissionWindow = controller
        }

        if guardFailed {
            permissionWindow?.showGuardFailure()
        } else {
            permissionWindow?.showPermissionMissing()
        }
        permissionWindow?.showWindow(nil)
        permissionWindow?.window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        permissionTimer?.invalidate()
        let timer = Timer(timeInterval: 1.0, repeats: true) { [weak self] _ in
            guard KeyboardGuard.isTrusted else { return }
            self?.checkPermissionAndStart()
        }
        permissionTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func checkPermissionAndStart() {
        guard !kioskActive else { return }
        guard KeyboardGuard.isTrusted else {
            permissionWindow?.showPermissionMissing()
            return
        }
        if !startProtectedKiosk() {
            permissionWindow?.showGuardFailure()
        }
    }

    /// Installs the low-level filter before creating any kiosk windows. If
    /// installation fails, the app remains in parent setup mode.
    @discardableResult
    private func startProtectedKiosk() -> Bool {
        let guardInstance = KeyboardGuard()
        guard guardInstance.start() else { return false }
        keyboardGuard = guardInstance
        kioskActive = true

        permissionTimer?.invalidate()
        permissionTimer = nil
        permissionWindow?.close()
        permissionWindow = nil
        beginKioskSession()
        return true
    }

    private func beginKioskSession() {
        NSApp.presentationOptions = kioskOptions

        // Keep the display awake during play. The hardware power button is
        // handled by macOS below the app layer and cannot (and should not)
        // be intercepted; instead we recover gracefully — see the wake and
        // session observers below.
        sleepActivity = ProcessInfo.processInfo.beginActivity(
            options: [.idleDisplaySleepDisabled, .idleSystemSleepDisabled, .userInitiated],
            reason: "Terminalita play session"
        )

        // If the power button (or lid) puts the Mac to sleep or shows the
        // login screen, re-assert the full-screen kiosk as soon as the
        // session comes back, so the terminal is exactly where it was.
        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(
            self, selector: #selector(reassertKiosk),
            name: NSWorkspace.didWakeNotification, object: nil
        )
        workspace.addObserver(
            self, selector: #selector(reassertKiosk),
            name: NSWorkspace.sessionDidBecomeActiveNotification, object: nil
        )
        workspace.addObserver(
            self, selector: #selector(reassertKiosk),
            name: NSWorkspace.screensDidWakeNotification, object: nil
        )

        for (index, screen) in NSScreen.screens.enumerated() {
            let window = KioskWindow(
                contentRect: screen.frame,
                styleMask: .borderless,
                backing: .buffered,
                defer: false
            )
            window.setFrame(screen.frame, display: true)
            window.level = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 1)
            window.backgroundColor = .black
            window.isOpaque = true
            window.isRestorable = false
            window.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]

            if index == 0 {
                let terminal = TerminalView(frame: NSRect(origin: .zero, size: screen.frame.size))
                window.contentView = terminal
                window.makeKeyAndOrderFront(nil)
                window.makeFirstResponder(terminal)
            } else {
                window.contentView = StandbyView(frame: NSRect(origin: .zero, size: screen.frame.size))
                window.orderFront(nil)
            }
            windows.append(window)
        }

        NSApp.activate(ignoringOtherApps: true)
        NSCursor.hide()
    }

    /// ⌘-Q (or anything else that asks the app to quit) lands here and is
    /// refused unless the Esc : q sequence was completed.
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard kioskActive else { return .terminateNow }
        return exitApproved ? .terminateNow : .terminateCancel
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        !kioskActive
    }

    // If something manages to steal focus, grab it back so stray keypresses
    // keep landing in the fake terminal.
    func applicationDidResignActive(_ notification: Notification) {
        if kioskActive && !exitApproved {
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    @objc private func reassertKiosk() {
        guard kioskActive && !exitApproved else { return }
        NSApp.presentationOptions = kioskOptions
        for window in windows.dropFirst() {
            window.orderFrontRegardless()
        }
        if let main = windows.first {
            main.makeKeyAndOrderFront(nil)
            if let terminal = main.contentView as? TerminalView {
                main.makeFirstResponder(terminal)
            }
        }
        NSApp.activate(ignoringOtherApps: true)
        NSCursor.hide()
    }

    func requestExit() {
        exitApproved = true
        keyboardGuard?.stop()
        keyboardGuard = nil
        if let sleepActivity {
            ProcessInfo.processInfo.endActivity(sleepActivity)
            self.sleepActivity = nil
        }
        NSCursor.unhide()
        NSApp.terminate(nil)
    }

    func applicationWillTerminate(_ notification: Notification) {
        permissionTimer?.invalidate()
        keyboardGuard?.stop()
        if let sleepActivity {
            ProcessInfo.processInfo.endActivity(sleepActivity)
        }
        NSCursor.unhide()
    }
}

/// Plain black filler for secondary displays so clicks and eyes have
/// nowhere else to go.
final class StandbyView: NSView {
    override func draw(_ dirtyRect: NSRect) {
        NSColor.black.setFill()
        bounds.fill()

        let text = "▍ NODE OFFLINE — STANDBY"
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 14, weight: .regular),
            .foregroundColor: NSColor(calibratedRed: 0.3, green: 0.7, blue: 0.4, alpha: 0.35),
        ]
        let size = text.size(withAttributes: attrs)
        text.draw(
            at: NSPoint(x: bounds.midX - size.width / 2, y: bounds.midY - size.height / 2),
            withAttributes: attrs
        )
    }

    override func mouseDown(with event: NSEvent) {}
}
