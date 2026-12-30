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

    /// Since macOS 27.3 the guard's permission comes with warnings about
    /// passwords and bank accounts, so there it is offered but not asked for.
    private var wantsProtection = !KeyboardGuard.needsAllApplicationsAccess

    private enum Mode: String {
        case protected, basic
    }

    /// The mode a parent last started, kept so that later launches can start
    /// it by themselves.
    private var lastStartedMode: Mode? {
        get { UserDefaults.standard.string(forKey: "lastStartedMode").flatMap(Mode.init) }
        set { UserDefaults.standard.set(newValue?.rawValue, forKey: "lastStartedMode") }
    }

    private var countdownTimer: Timer?
    private var countdownMonitor: Any?
    private var hasCountedDown = false

    // Public kiosk-mode presentation options only. These hide the Dock
    // and menu bar and disable ⌘-Tab, Force Quit, ⌘-H and the Apple
    // menu while the app is frontmost. Nothing here touches the system;
    // everything is restored the instant the app quits.
    private let kioskOptions: NSApplication.PresentationOptions = {
        var options: NSApplication.PresentationOptions = [
            .hideDock,
            .hideMenuBar,
            .disableAppleMenu,
            .disableProcessSwitching,
            .disableForceQuit,
            .disableSessionTermination,
            .disableHideApplication,
            .disableCursorLocationAssistance,
        ]
        if #available(macOS 27.0, *) {
            // .disableScreenCornerInteractions, by value so that the app
            // still builds with older versions of Xcode.
            options.insert(NSApplication.PresentationOptions(rawValue: 1 << 15))
        }
        return options
    }()

    func applicationDidFinishLaunching(_ notification: Notification) {
        let controller = PermissionSetupWindowController()
        controller.onCheckPermission = { [weak self] in self?.refreshSetup() }
        controller.onStart = { [weak self] in self?.startIfProtected() }
        controller.onStartBasic = { [weak self] in self?.startBasic() }
        controller.onAddProtection = { [weak self] in
            self?.wantsProtection = true
            self?.refreshSetup()
        }
        permissionWindow = controller

        refreshSetup()
        controller.showWindow(nil)
        controller.window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    /// Shows the parent either the permission steps or the start screen.
    private func refreshSetup() {
        guard !kioskActive, countdownTimer == nil else { return }
        guard KeyboardGuard.isTrusted else {
            disarmGuard()
            guard wantsProtection else {
                permissionWindow?.showReady(protected: false)
                startCountdown(for: .basic)
                return
            }
            permissionWindow?.showPermissionMissing()
            waitForPermission()
            return
        }

        permissionTimer?.invalidate()
        permissionTimer = nil

        if NSApp.isActive && keyboardGuard == nil {
            let guardInstance = KeyboardGuard()
            guard guardInstance.start() else {
                permissionWindow?.showGuardFailure()
                return
            }
            keyboardGuard = guardInstance
        }
        permissionWindow?.showReady(protected: true)
        startCountdown(for: .protected)
    }

    /// After the first time, starts by itself unless the parent clicks or
    /// presses a key within two seconds. A mode the parent has not started
    /// before always waits, so losing the permission never goes unnoticed.
    private func startCountdown(for mode: Mode) {
        guard !hasCountedDown, NSApp.isActive, lastStartedMode == mode else { return }
        hasCountedDown = true

        var secondsLeft = 2
        permissionWindow?.showCountdown(secondsLeft)
        countdownMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown, .keyDown]
        ) { [weak self] event in
            self?.cancelCountdown()
            return event
        }
        let timer = Timer(timeInterval: 1.0, repeats: true) { [weak self] _ in
            secondsLeft -= 1
            guard secondsLeft <= 0 else {
                self?.permissionWindow?.showCountdown(secondsLeft)
                return
            }
            self?.cancelCountdown()
            switch mode {
            case .protected: self?.startIfProtected(automatically: true)
            case .basic: self?.startBasic()
            }
        }
        countdownTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func cancelCountdown() {
        guard countdownTimer != nil else { return }
        countdownTimer?.invalidate()
        countdownTimer = nil
        if let countdownMonitor { NSEvent.removeMonitor(countdownMonitor) }
        countdownMonitor = nil
        permissionWindow?.askForStart()
    }

    private func waitForPermission() {
        guard permissionTimer == nil else { return }
        let timer = Timer(timeInterval: 1.0, repeats: true) { [weak self] _ in
            guard KeyboardGuard.isTrusted else { return }
            self?.refreshSetup()
            NSApp.activate(ignoringOtherApps: true)
        }
        permissionTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func disarmGuard() {
        keyboardGuard?.stop()
        keyboardGuard = nil
    }

    /// A parent starts protected mode only once the guard has received a real
    /// key press. Permission alone is no proof: macOS can report it as granted
    /// and still deliver no keys to the guard. Automatic starts rely on that
    /// earlier proof, and on the permission still being there.
    private func startIfProtected(automatically: Bool = false) {
        guard !kioskActive else { return }
        if automatically && !KeyboardGuard.isTrusted {
            refreshSetup()
            return
        }
        guard let keyboardGuard, automatically || keyboardGuard.hasSeenKeyPress else {
            if NSApp.currentEvent?.type == .keyDown {
                permissionWindow?.showGuardFailure()
            } else {
                permissionWindow?.askForKeyPress()
            }
            return
        }

        keyboardGuard.isBlocking = true
        lastStartedMode = .protected
        beginKioskSession()
    }

    /// Kid mode without the keyboard guard, when the parent chooses not to
    /// give the permission. The kiosk options below still apply, but some
    /// system shortcuts can get through.
    private func startBasic() {
        guard !kioskActive else { return }
        disarmGuard()
        lastStartedMode = .basic
        beginKioskSession()
    }

    private func beginKioskSession() {
        kioskActive = true
        permissionTimer?.invalidate()
        permissionTimer = nil
        permissionWindow?.close()
        permissionWindow = nil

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
        if kioskActive {
            if !exitApproved { NSApp.activate(ignoringOtherApps: true) }
        } else {
            cancelCountdown()
            // The parent may be on the way to System Settings. Turning the
            // permission off while an event tap is installed can freeze input.
            disarmGuard()
        }
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        refreshSetup()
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
