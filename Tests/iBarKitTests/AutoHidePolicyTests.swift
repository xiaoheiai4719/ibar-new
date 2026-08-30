import XCTest
@testable import iBarKit

final class AutoHidePolicyTests: XCTestCase {
    func testReturnsDeadlineForRevealedState() throws {
        let now = Date(timeIntervalSince1970: 100)
        var settings = AppSettings.defaults
        settings.revealState = .hiddenItems
        settings.autoHideDelay = 8

        let deadline = try XCTUnwrap(AutoHidePolicy.deadline(after: now, settings: settings))

        XCTAssertEqual(deadline.timeIntervalSince1970, 108, accuracy: 0.001)
    }

    func testReturnsNoDeadlineWhenCollapsed() {
        var settings = AppSettings.defaults
        settings.revealState = .collapsed

        XCTAssertNil(AutoHidePolicy.deadline(after: .now, settings: settings))
    }

    func testReturnsNoDeadlineWhenDisabled() {
        var settings = AppSettings.defaults
        settings.revealState = .hiddenItems
        settings.autoHideEnabled = false

        XCTAssertNil(AutoHidePolicy.deadline(after: .now, settings: settings))
    }
}
