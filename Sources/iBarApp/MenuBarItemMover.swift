import AppKit
import ApplicationServices
import CoreGraphics
import iBarKit

enum MenuBarItemMoveError: LocalizedError {
    case accessibilityPermissionRequired
    case itemCannotBeMoved
    case eventCreationFailed

    var errorDescription: String? {
        switch self {
        case .accessibilityPermissionRequired:
            return "需要辅助功能权限才能移动菜单栏图标。"
        case .itemCannotBeMoved:
            return "macOS 不允许移动这个系统菜单栏项目。"
        case .eventCreationFailed:
            return "无法创建菜单栏拖动事件，请稍后重试。"
        }
    }
}

struct MenuBarItemMover {
    func move(
        _ item: MenuBarItemDescriptor,
        to section: MenuBarSection,
        geometry: SectionGeometry
    ) async throws {
        guard AXIsProcessTrusted() else {
            throw MenuBarItemMoveError.accessibilityPermissionRequired
        }
        guard item.isMovable else {
            throw MenuBarItemMoveError.itemCannotBeMoved
        }

        let start = CGPoint(x: item.frame.midX, y: item.frame.midY)
        let end = destination(for: section, geometry: geometry, y: start.y)
        let originalCursor = CGEvent(source: nil)?.location ?? start

        guard
            let source = CGEventSource(stateID: .hidSystemState),
            let mouseDown = CGEvent(
                mouseEventSource: source,
                mouseType: .leftMouseDown,
                mouseCursorPosition: start,
                mouseButton: .left
            ),
            let mouseUp = CGEvent(
                mouseEventSource: source,
                mouseType: .leftMouseUp,
                mouseCursorPosition: end,
                mouseButton: .left
            )
        else {
            throw MenuBarItemMoveError.eventCreationFailed
        }

        CGAssociateMouseAndMouseCursorPosition(boolean_t(0))
        defer {
            CGWarpMouseCursorPosition(originalCursor)
            CGAssociateMouseAndMouseCursorPosition(boolean_t(1))
        }

        CGWarpMouseCursorPosition(start)
        mouseDown.flags = .maskCommand
        mouseDown.post(tap: .cghidEventTap)
        try await Task.sleep(nanoseconds: 45_000_000)

        for step in 1...8 {
            let fraction = CGFloat(step) / 8
            let point = CGPoint(
                x: start.x + (end.x - start.x) * fraction,
                y: start.y + (end.y - start.y) * fraction
            )
            guard let drag = CGEvent(
                mouseEventSource: source,
                mouseType: .leftMouseDragged,
                mouseCursorPosition: point,
                mouseButton: .left
            ) else {
                continue
            }
            drag.flags = .maskCommand
            drag.post(tap: .cghidEventTap)
            try await Task.sleep(nanoseconds: 20_000_000)
        }

        mouseUp.flags = .maskCommand
        mouseUp.post(tap: .cghidEventTap)
        try await Task.sleep(nanoseconds: 120_000_000)
    }

    func click(_ item: MenuBarItemDescriptor) async throws {
        guard AXIsProcessTrusted() else {
            throw MenuBarItemMoveError.accessibilityPermissionRequired
        }
        let point = CGPoint(x: item.frame.midX, y: item.frame.midY)
        guard
            let source = CGEventSource(stateID: .hidSystemState),
            let down = CGEvent(
                mouseEventSource: source,
                mouseType: .leftMouseDown,
                mouseCursorPosition: point,
                mouseButton: .left
            ),
            let up = CGEvent(
                mouseEventSource: source,
                mouseType: .leftMouseUp,
                mouseCursorPosition: point,
                mouseButton: .left
            )
        else {
            throw MenuBarItemMoveError.eventCreationFailed
        }
        configureTarget(of: down, item: item)
        configureTarget(of: up, item: item)
        down.postToPid(item.ownerPID)
        try await Task.sleep(nanoseconds: 35_000_000)
        up.postToPid(item.ownerPID)
    }

    private func configureTarget(of event: CGEvent, item: MenuBarItemDescriptor) {
        let windowID = Int64(item.windowID)
        event.setIntegerValueField(.eventTargetUnixProcessID, value: Int64(item.ownerPID))
        event.setIntegerValueField(.mouseEventWindowUnderMousePointer, value: windowID)
        event.setIntegerValueField(.mouseEventWindowUnderMousePointerThatCanHandleThisEvent, value: windowID)
        if let privateWindowField = CGEventField(rawValue: 0x33) {
            event.setIntegerValueField(privateWindowField, value: windowID)
        }
        event.setIntegerValueField(.mouseEventClickState, value: 1)
    }

    private func destination(
        for section: MenuBarSection,
        geometry: SectionGeometry,
        y: CGFloat
    ) -> CGPoint {
        switch section {
        case .visible:
            return CGPoint(x: geometry.hiddenDivider.maxX + 2, y: y)
        case .hidden:
            return CGPoint(x: geometry.hiddenDivider.minX - 2, y: y)
        case .alwaysHidden:
            return CGPoint(x: geometry.alwaysHiddenDivider.minX - 2, y: y)
        }
    }
}
