import AppKit
import CoreGraphics

@MainActor
final class MenuBarHoverMonitor {
    var onHover: (() -> Void)?
    var onBlankAreaClick: (() -> Void)?
    var onMenuBarInteraction: (() -> Void)?
    var isEnabled = false {
        didSet {
            if !isEnabled {
                cancelPendingReveal()
            }
        }
    }
    var clickToRevealEnabled = false
    var delay: TimeInterval = 0.5

    private var eventMonitor: Any?
    private var pendingReveal: DispatchWorkItem?

    init() {
        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved, .leftMouseDown]) { [weak self] event in
            Task { @MainActor in
                self?.handle(event)
            }
        }
    }

    deinit {
        if let eventMonitor {
            NSEvent.removeMonitor(eventMonitor)
        }
    }

    private func handle(_ event: NSEvent) {
        let point = event.locationInWindow
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(point) }) else {
            cancelPendingReveal()
            return
        }
        let menuBarHeight = max(22, screen.frame.maxY - screen.visibleFrame.maxY)
        let isInsideMenuBar = point.y >= screen.frame.maxY - menuBarHeight
        guard isInsideMenuBar else {
            cancelPendingReveal()
            return
        }

        onMenuBarInteraction?()
        let blank = isBlankMenuBarArea(point, on: screen)
        if event.type == .leftMouseDown, clickToRevealEnabled, blank {
            onBlankAreaClick?()
        }
        if event.type == .mouseMoved, isEnabled, blank {
            scheduleReveal()
        } else {
            cancelPendingReveal()
        }
    }

    private func isBlankMenuBarArea(_ point: CGPoint, on screen: NSScreen) -> Bool {
        guard point.x >= screen.frame.midX else {
            return false
        }
        let displayID = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")]
            .flatMap { $0 as? NSNumber }
            .map { CGDirectDisplayID($0.uint32Value) }
        guard let displayID else {
            return false
        }
        let displayBounds = CGDisplayBounds(displayID)
        let quartzPoint = CGPoint(
            x: displayBounds.minX + point.x - screen.frame.minX,
            y: displayBounds.minY + screen.frame.maxY - point.y
        )
        guard let windows = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]] else {
            return true
        }
        let currentPID = ProcessInfo.processInfo.processIdentifier
        let statusLayer = Int(CGWindowLevelForKey(.statusWindow))
        return !windows.contains { info in
            guard
                (info[kCGWindowLayer as String] as? Int) == statusLayer,
                (info[kCGWindowOwnerPID as String] as? Int32) != currentPID,
                let dictionary = info[kCGWindowBounds as String] as? [String: Any],
                let frame = CGRect(dictionaryRepresentation: dictionary as CFDictionary)
            else {
                return false
            }
            return frame.contains(quartzPoint)
        }
    }

    private func scheduleReveal() {
        guard pendingReveal == nil else {
            return
        }
        let work = DispatchWorkItem { [weak self] in
            self?.pendingReveal = nil
            self?.onHover?()
        }
        pendingReveal = work
        DispatchQueue.main.asyncAfter(deadline: .now() + max(0.2, delay), execute: work)
    }

    private func cancelPendingReveal() {
        pendingReveal?.cancel()
        pendingReveal = nil
    }
}
