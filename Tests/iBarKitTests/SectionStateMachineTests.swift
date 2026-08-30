import XCTest
@testable import iBarKit

final class SectionStateMachineTests: XCTestCase {
    func testCollapsedStateHidesBothManagedSections() {
        let machine = SectionStateMachine(state: .collapsed)

        XCTAssertTrue(machine.dividerIsExpanded(for: .hidden))
        XCTAssertTrue(machine.dividerIsExpanded(for: .alwaysHidden))
        XCTAssertTrue(machine.isSectionVisible(.visible))
        XCTAssertFalse(machine.isSectionVisible(.hidden))
        XCTAssertFalse(machine.isSectionVisible(.alwaysHidden))
    }

    func testRevealHiddenKeepsAlwaysHiddenSectionCollapsed() {
        var machine = SectionStateMachine()

        machine.reveal(.hidden)

        XCTAssertEqual(machine.state, .hiddenItems)
        XCTAssertFalse(machine.dividerIsExpanded(for: .hidden))
        XCTAssertTrue(machine.dividerIsExpanded(for: .alwaysHidden))
        XCTAssertTrue(machine.isSectionVisible(.hidden))
        XCTAssertFalse(machine.isSectionVisible(.alwaysHidden))
    }

    func testRevealAlwaysHiddenShowsAllSections() {
        var machine = SectionStateMachine()

        machine.reveal(.alwaysHidden)

        XCTAssertEqual(machine.state, .allItems)
        XCTAssertFalse(machine.dividerIsExpanded(for: .hidden))
        XCTAssertFalse(machine.dividerIsExpanded(for: .alwaysHidden))
        XCTAssertTrue(machine.isSectionVisible(.alwaysHidden))
    }

    func testToggleHiddenCollapsesFromAllItems() {
        var machine = SectionStateMachine(state: .allItems)

        machine.toggleHiddenItems()

        XCTAssertEqual(machine.state, .collapsed)
    }
}
