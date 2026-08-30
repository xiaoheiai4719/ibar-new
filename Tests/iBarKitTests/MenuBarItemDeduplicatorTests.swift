import CoreGraphics
import XCTest
@testable import iBarKit

final class MenuBarItemDeduplicatorTests: XCTestCase {
    private let activeDisplay = CGRect(x: 0, y: 0, width: 1_728, height: 1_117)

    func testKeepsCurrentDisplayCopyOfMirroredStatusItem() {
        let items = [
            item(id: "17381:1636", title: "Item-0", x: -3_810),
            item(id: "17381:1637", title: "", x: 1_378),
        ]

        let result = MenuBarItemDeduplicator.uniqueItems(
            items,
            activeDisplayFrames: [activeDisplay]
        )

        XCTAssertEqual(result.map(\.id), ["17381:1637"])
    }

    func testKeepsClosestCopyWhenAllMirrorsAreOffscreen() {
        let items = [
            item(id: "64315:1390", title: "Item-0", x: -9_140),
            item(id: "64315:1392", title: "", x: -3_831),
        ]

        let result = MenuBarItemDeduplicator.uniqueItems(
            items,
            activeDisplayFrames: [activeDisplay]
        )

        XCTAssertEqual(result.map(\.id), ["64315:1392"])
    }

    func testDoesNotMergeDistinctNamedItemsFromSameApplication() {
        let items = [
            item(id: "100:1", title: "Network", x: 1_200),
            item(id: "100:2", title: "Notifications", x: 1_240),
        ]

        let result = MenuBarItemDeduplicator.uniqueItems(
            items,
            activeDisplayFrames: [activeDisplay]
        )

        XCTAssertEqual(Set(result.map(\.id)), Set(["100:1", "100:2"]))
    }

    private func item(id: String, title: String, x: CGFloat) -> MenuBarItemDescriptor {
        let components = id.split(separator: ":")
        return MenuBarItemDescriptor(
            id: id,
            windowID: UInt32(components[1])!,
            ownerPID: Int32(components[0])!,
            ownerName: id.hasPrefix("64315") ? "moatray" : "微信",
            bundleIdentifier: "com.example.status-item",
            title: title,
            frame: CGRect(x: x, y: 0, width: id.hasPrefix("64315") ? 34 : 38, height: 37),
            isMovable: true
        )
    }
}
