import CoreGraphics
import XCTest
@testable import Terminalita

final class KeyboardGuardTests: XCTestCase {
    private func blocked(
        _ keyCode: Int64, _ flags: CGEventFlags = [], _ character: String = "",
        type: CGEventType = .keyDown
    ) -> Bool {
        KeyboardGuard.shouldBlock(type: type, keyCode: keyCode, flags: flags, character: character)
    }

    func testTypingAndExitKeysPass() {
        XCTAssertFalse(blocked(0, [], "a"))
        XCTAssertFalse(blocked(53))                     // Esc
        XCTAssertFalse(blocked(41, .maskShift, ":"))
        XCTAssertFalse(blocked(12, [], "q"))
        XCTAssertFalse(blocked(49, [], " "))
    }

    /// Uses the flags macOS itself puts on arrow keys, which include Fn.
    func testArrowKeysPass() throws {
        for keyCode in 123...126 {
            let event = try XCTUnwrap(
                CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(keyCode), keyDown: true)
            )
            XCTAssertTrue(event.flags.contains(.maskSecondaryFn))
            XCTAssertFalse(blocked(Int64(keyCode), event.flags))
        }
    }

    func testArrowShortcutsAreBlocked() {
        for modifier: CGEventFlags in [.maskControl, .maskCommand, .maskAlternate] {
            XCTAssertTrue(blocked(126, [modifier, .maskSecondaryFn]))
        }
    }

    func testPreferencesShortcutFollowsTheKeyboardLayout() {
        XCTAssertFalse(blocked(43, .maskCommand, ","))  // US, Spanish, German
        XCTAssertFalse(blocked(46, .maskCommand, ","))  // French AZERTY
        XCTAssertTrue(blocked(43, .maskCommand, ";"))
        XCTAssertTrue(blocked(43, [.maskCommand, .maskAlternate], ","))
    }

    func testSystemShortcutsAreBlocked() {
        XCTAssertTrue(blocked(12, .maskCommand, "q"))
        XCTAssertTrue(blocked(48, .maskCommand, "\t"))
        XCTAssertTrue(blocked(12, .maskSecondaryFn, "q"))   // Quick Note
        XCTAssertTrue(blocked(96, .maskSecondaryFn))        // F5
        XCTAssertTrue(blocked(56, .maskShift, type: .flagsChanged))
    }
}
