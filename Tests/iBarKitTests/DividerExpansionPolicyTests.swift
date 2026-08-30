import XCTest
@testable import iBarKit

final class DividerExpansionPolicyTests: XCTestCase {
    func testAggregateModeKeepsOriginalItemsHiddenDuringNormalOperation() {
        XCTAssertTrue(DividerExpansionPolicy.isExpanded(
            mode: .aggregate,
            revealState: .allItems,
            section: .hidden,
            isLayoutInspectionActive: false
        ))
        XCTAssertTrue(DividerExpansionPolicy.isExpanded(
            mode: .aggregate,
            revealState: .allItems,
            section: .alwaysHidden,
            isLayoutInspectionActive: false
        ))
    }

    func testLayoutInspectionUsesRevealStateEvenInAggregateMode() {
        XCTAssertFalse(DividerExpansionPolicy.isExpanded(
            mode: .aggregate,
            revealState: .allItems,
            section: .hidden,
            isLayoutInspectionActive: true
        ))
        XCTAssertFalse(DividerExpansionPolicy.isExpanded(
            mode: .aggregate,
            revealState: .allItems,
            section: .alwaysHidden,
            isLayoutInspectionActive: true
        ))
    }

    func testNormalModeStillUsesRevealState() {
        XCTAssertTrue(DividerExpansionPolicy.isExpanded(
            mode: .normal,
            revealState: .collapsed,
            section: .hidden,
            isLayoutInspectionActive: false
        ))
        XCTAssertFalse(DividerExpansionPolicy.isExpanded(
            mode: .normal,
            revealState: .allItems,
            section: .hidden,
            isLayoutInspectionActive: false
        ))
    }
}
