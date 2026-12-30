import ApplicationServices
import CoreGraphics
import Foundation

/// Filters macOS-level keyboard shortcuts before they can escape the kiosk.
/// An active event tap requires the parent to grant Accessibility permission.
final class KeyboardGuard {
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?

    /// False on the parent start screen, where the tap only confirms that
    /// macOS really delivers key presses to it; true during kid mode.
    var isBlocking = false

    /// Whether the tap has received a real key press since it was installed.
    /// Which key it was is never looked at or kept.
    private(set) var hasSeenKeyPress = false

    // Quartz uses event type 14 for NX_SYSDEFINED media/hardware keys, but
    // CGEventType does not expose a named Swift case for it.
    private static let systemDefinedEventType = CGEventType(rawValue: 14)!

    private static let functionKeyCodes: Set<Int64> = [
        122, 120, 99, 118, 96, 97, 98, 100, 101, 109,
        103, 111, 105, 107, 113, 106, 64, 79, 80, 90,
    ]

    private static let arrowKeyCodes: Set<Int64> = [123, 124, 125, 126]

    private static let shortcutModifiers: CGEventFlags = [
        .maskCommand,
        .maskControl,
        .maskAlternate,
        .maskSecondaryFn,
    ]

    /// Since macOS 27.3 a parent can allow access to chosen apps only, and
    /// AXIsProcessTrusted() is true even then. The guard needs access to
    /// everything, so ask for that explicitly where the option exists.
    static var isTrusted: Bool {
        guard let allApplications = allApplicationsOption else {
            return AXIsProcessTrusted()
        }
        return AXIsProcessTrustedWithOptions(allApplications as CFDictionary)
    }

    /// Opens System & App Protection Override on macOS 27.3 and later, and
    /// Accessibility on earlier versions.
    static let settingsURL = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
    )!

    /// Ask macOS to list Terminalita in Privacy & Security. macOS may show a
    /// prompt of its own, but not every time, so also open `settingsURL`.
    static func requestPermission() {
        var options: [String: Any] = allApplicationsOption ?? [:]
        options[kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String] = true
        _ = AXIsProcessTrustedWithOptions(options as CFDictionary)
        if needsAllApplicationsAccess {
            // Lists the app under "Recently Requested" in the + menu.
            _ = CGRequestPostEventAccess()
        }
    }

    /// These public constants are new in the macOS 27.3 SDK. Looking them up
    /// at run time keeps the app buildable with older versions of Xcode.
    private static let allApplicationsOption: [String: Any]? = {
        func constant(_ name: String) -> String? {
            let defaultHandle = UnsafeMutableRawPointer(bitPattern: -2) // RTLD_DEFAULT
            guard let symbol = dlsym(defaultHandle, name) else { return nil }
            return symbol.load(as: CFString.self) as String
        }
        guard let key = constant("kAXTrustedCheckOptionTargetBundleIdentifier"),
              let value = constant("kAXTrustedCheckTargetAllApplications")
        else { return nil }
        return [key: value]
    }()

    static var needsAllApplicationsAccess: Bool { allApplicationsOption != nil }

    /// Installs the active session event tap. If this returns
    /// false, system shortcuts remain reachable and only Basic Mode is possible.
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

        if type == .keyDown { hasSeenKeyPress = true }
        guard isBlocking else { return Unmanaged.passUnretained(event) }

        let isKey = type == .keyDown || type == .keyUp
        if Self.shouldBlock(
            type: type,
            keyCode: event.getIntegerValueField(.keyboardEventKeycode),
            flags: event.flags,
            character: isKey ? Self.character(of: event) : ""
        ) {
            return nil
        }
        return Unmanaged.passUnretained(event)
    }

    /// What the key types in the current keyboard layout.
    private static func character(of event: CGEvent) -> String {
        var length = 0
        var buffer = [UniChar](repeating: 0, count: 4)
        event.keyboardGetUnicodeString(
            maxStringLength: buffer.count, actualStringLength: &length, unicodeString: &buffer
        )
        return String(utf16CodeUnits: buffer, count: min(length, buffer.count))
    }

    /// Pure decision logic kept separate from the event tap for verification.
    static func shouldBlock(
        type: CGEventType,
        keyCode: Int64,
        flags: CGEventFlags,
        character: String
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

        var modifiers = flags.intersection(shortcutModifiers)
        // macOS sets the Fn flag on every arrow key press, held or not.
        if arrowKeyCodes.contains(keyCode) {
            modifiers.remove(.maskSecondaryFn)
        }
        if modifiers.isEmpty {
            return false
        }

        // The only modifier shortcut needed in kid mode is the parents'
        // language preferences command. Match the comma itself: its key moves
        // between keyboard layouts (AZERTY, for example).
        return !(character == "," && modifiers == .maskCommand)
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
