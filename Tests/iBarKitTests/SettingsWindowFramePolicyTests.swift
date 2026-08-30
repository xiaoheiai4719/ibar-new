import CoreGraphics
import XCTest
@testable import iBarKit

final class SettingsWindowFramePolicyTests: XCTestCase {
    func testPreferredWindowIsClampedInsideSmallVisibleFrame() {
        let visibleFrame = CGRect(x: 0, y: 24, width: 707, height: 547)

        let frame = SettingsWindowFramePolicy.frame(
            preferredWindowSize: CGSize(width: 720, height: 548),
            visibleFrame: visibleFrame
        )

        XCTAssertGreaterThanOrEqual(frame.minX, visibleFrame.minX)
        XCTAssertGreaterThanOrEqual(frame.minY, visibleFrame.minY)
        XCTAssertLessThanOrEqual(frame.maxX, visibleFrame.maxX)
        XCTAssertLessThanOrEqual(frame.maxY, visibleFrame.maxY)
        XCTAssertEqual(frame, CGRect(x: 12, y: 36, width: 683, height: 523))
    }

    func testPreferredWindowKeepsItsSizeOnLargeVisibleFrame() {
        let visibleFrame = CGRect(x: 0, y: 24, width: 1_728, height: 1_093)

        let frame = SettingsWindowFramePolicy.frame(
            preferredWindowSize: CGSize(width: 720, height: 548),
            visibleFrame: visibleFrame
        )

        XCTAssertEqual(frame.size, CGSize(width: 720, height: 548))
        XCTAssertEqual(frame.midX, visibleFrame.midX)
        XCTAssertEqual(frame.midY, visibleFrame.midY)
    }
}
