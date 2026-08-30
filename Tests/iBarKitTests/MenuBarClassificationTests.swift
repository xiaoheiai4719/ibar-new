import XCTest
@testable import iBarKit

final class MenuBarClassificationTests: XCTestCase {
    private let geometry = SectionGeometry(
        hiddenDivider: CGRect(x: 700, y: 0, width: 20, height: 24),
        alwaysHiddenDivider: CGRect(x: 500, y: 0, width: 20, height: 24)
    )

    func testClassifiesItemRightOfHiddenDividerAsVisible() {
        XCTAssertEqual(
            geometry.section(containing: CGRect(x: 740, y: 0, width: 24, height: 24)),
            .visible
        )
    }

    func testClassifiesItemBetweenDividersAsHidden() {
        XCTAssertEqual(
            geometry.section(containing: CGRect(x: 600, y: 0, width: 24, height: 24)),
            .hidden
        )
    }

    func testClassifiesItemLeftOfBothDividersAsAlwaysHidden() {
        XCTAssertEqual(
            geometry.section(containing: CGRect(x: 420, y: 0, width: 24, height: 24)),
            .alwaysHidden
        )
    }

    func testControlCenterItemsStayLockedWhenTitlesAreRedacted() {
        XCTAssertFalse(MenuBarItemPolicy.isMovable(ownerName: "控制中心", title: ""))
        XCTAssertFalse(MenuBarItemPolicy.isMovable(ownerName: "Control Center", title: ""))
    }

    func testKnownProtectedSystemTitlesStayLocked() {
        XCTAssertFalse(MenuBarItemPolicy.isMovable(ownerName: "SystemUIServer", title: "Clock"))
        XCTAssertFalse(MenuBarItemPolicy.isMovable(ownerName: "SystemUIServer", title: "Siri"))
    }

    func testRegularApplicationItemRemainsMovable() {
        XCTAssertTrue(MenuBarItemPolicy.isMovable(ownerName: "ChatGPT", title: "Item-0"))
    }

    func testUsesSpecificSystemSymbolsForControlCenterItems() {
        XCTAssertEqual(
            MenuBarItemPolicy.systemSymbolName(ownerName: "Control Center", title: "Battery"),
            "battery.100"
        )
        XCTAssertEqual(
            MenuBarItemPolicy.systemSymbolName(ownerName: "控制中心", title: "Clock"),
            "clock"
        )
    }

    func testRegularApplicationsDoNotGetAForcedSystemSymbol() {
        XCTAssertNil(MenuBarItemPolicy.systemSymbolName(ownerName: "ChatGPT", title: "ChatGPT"))
    }

    func testGenericItemTitlesFallBackToOwnerName() {
        let descriptor = MenuBarItemDescriptor(
            id: "42:7",
            windowID: 7,
            ownerPID: 42,
            ownerName: "飞象",
            bundleIdentifier: "com.example.feixiang",
            title: "Item-1",
            frame: CGRect(x: 100, y: 0, width: 32, height: 24),
            isMovable: true
        )

        XCTAssertEqual(descriptor.displayName, "飞象")
    }
}
