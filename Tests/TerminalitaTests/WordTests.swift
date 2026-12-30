import XCTest
@testable import Terminalita

final class WordTests: XCTestCase {
    func testEveryWordHasEveryLanguage() {
        for word in WordBank.all {
            for language in Languages.all {
                XCTAssertFalse((word.names[language.id] ?? "").isEmpty, "\(word.emoji) \(language.id)")
            }
        }
    }

    func testPicturesAreUnique() {
        XCTAssertEqual(Set(WordBank.all.map(\.emoji)).count, WordBank.all.count)
    }

    func testWordsDoNotRepeatWithinFiveCards() throws {
        var picker = WordPicker(minimumRepeatGap: 5)
        var shown: [String] = []
        for _ in 0..<500 {
            let word = try XCTUnwrap(picker.next(from: WordBank.all))
            XCTAssertFalse(shown.suffix(5).contains(word.emoji))
            shown.append(word.emoji)
        }
    }
}
