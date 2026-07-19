import ApplicationServices
import CoreGraphics

/// Filters macOS-level keyboard shortcuts before they can escape the kiosk.
/// An active event tap requires the parent to grant Accessibility permission.
final class KeyboardGuard {
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?

    // Quartz uses event type 14 for NX_SYSDEFINED media/hardware keys, but
    // CGEventType does not expose a named Swift case for it.
    private static let systemDefinedEventType = CGEventType(rawValue: 14)!

    private static let functionKeyCodes: Set<Int64> = [
        122, 120, 99, 118, 96, 97, 98, 100, 101, 109,
        103, 111, 105, 107, 113, 106, 64, 79, 80, 90,
    ]

    private static let shortcutModifiers: CGEventFlags = [
        .maskCommand,
        .maskControl,
        .maskAlternate,
        .maskSecondaryFn,
    ]

    static var isTrusted: Bool {
        AXIsProcessTrusted()
    }

    /// Ask macOS to show Terminalita in Privacy & Security > Accessibility.
    @discardableResult
    static func requestPermission() -> Bool {
        let options = [
            kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true,
        ] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }

    /// Installs the active session event tap. Kid mode must not start if this
    /// returns false, because system shortcuts would remain reachable.
    func start() -> Bool {
        guard eventTap == nil, Self.isTrusted else { return eventTap != nil }

        let eventTypes: [CGEventType] = [
            .keyDown,
            .keyUp,
            .flagsChanged,
            Self.systemDefinedEventType,
        ]
        let mask = eventTypes.reduce(CGEventMask(0)) { result, type in
            result | (CGEventMask(1) << type.rawValue)
        }

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: keyboardGuardCallback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            return false
        }
        guard let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0) else {
            CFMachPortInvalidate(tap)
            return false
        }

        eventTap = tap
        runLoopSource = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        return true
    }

    func stop() {
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
        }
        runLoopSource = nil
        eventTap = nil
    }

    deinit {
        stop()
    }

    fileprivate func filter(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let eventTap {
                CGEvent.tapEnable(tap: eventTap, enable: true)
            }
            return Unmanaged.passUnretained(event)
        }

        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
        if Self.shouldBlock(type: type, keyCode: keyCode, flags: event.flags) {
            return nil
        }
        return Unmanaged.passUnretained(event)
    }

    /// Pure decision logic kept separate from the event tap for verification.
    static func shouldBlock(
        type: CGEventType,
        keyCode: Int64,
        flags: CGEventFlags
    ) -> Bool {
        // Modifier-only repetitions trigger Sticky Keys and Mouse Keys.
        if type == .flagsChanged || type == systemDefinedEventType {
            return true
        }
        guard type == .keyDown || type == .keyUp else { return false }

        // F1–F20 can activate VoiceOver, Dictation, Mission Control, and
        // hardware actions depending on the keyboard configuration.
        if functionKeyCodes.contains(keyCode) {
            return true
        }

        let modifiers = flags.intersection(shortcutModifiers)
        if modifiers.isEmpty {
            return false
        }

        // The only modifier shortcut needed in kid mode is the parents'
        // language preferences command (Command-comma, virtual key 43).
        return !(keyCode == 43 && modifiers == .maskCommand)
    }
}

private func keyboardGuardCallback(
    proxy: CGEventTapProxy,
    type: CGEventType,
    event: CGEvent,
    userInfo: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    guard let userInfo else { return nil }
    let guardInstance = Unmanaged<KeyboardGuard>
        .fromOpaque(userInfo)
        .takeUnretainedValue()
    return guardInstance.filter(type: type, event: event)
}
