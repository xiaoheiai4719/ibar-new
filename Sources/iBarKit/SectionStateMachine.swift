import Foundation

public struct SectionStateMachine: Equatable, Sendable {
    public private(set) var state: RevealState

    public init(state: RevealState = .collapsed) {
        self.state = state
    }

    @discardableResult
    public mutating func toggleHiddenItems() -> RevealState {
        switch state {
        case .collapsed:
            state = .hiddenItems
        case .hiddenItems, .allItems:
            state = .collapsed
        }
        return state
    }

    @discardableResult
    public mutating func toggleAllItems() -> RevealState {
        state = state == .allItems ? .collapsed : .allItems
        return state
    }

    @discardableResult
    public mutating func reveal(_ section: MenuBarSection) -> RevealState {
        switch section {
        case .visible:
            state = .collapsed
        case .hidden:
            state = .hiddenItems
        case .alwaysHidden:
            state = .allItems
        }
        return state
    }

    @discardableResult
    public mutating func collapse() -> RevealState {
        state = .collapsed
        return state
    }

    public func dividerIsExpanded(for section: MenuBarSection) -> Bool {
        switch section {
        case .visible:
            return false
        case .hidden:
            return state == .collapsed
        case .alwaysHidden:
            return state != .allItems
        }
    }

    public func isSectionVisible(_ section: MenuBarSection) -> Bool {
        switch section {
        case .visible:
            return true
        case .hidden:
            return state == .hiddenItems || state == .allItems
        case .alwaysHidden:
            return state == .allItems
        }
    }
}
