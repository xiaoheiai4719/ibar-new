import AppKit
import CoreGraphics
import iBarKit

struct MenuBarItemScanner {
    func scan(excludingOwnProcess: Bool = true) -> [MenuBarItemDescriptor] {
        guard let rawWindows = CGWindowListCopyWindowInfo(.optionAll, kCGNullWindowID) as? [[String: Any]] else {
            return []
        }

        let currentPID = ProcessInfo.processInfo.processIdentifier
        let statusLayer = Int(CGWindowLevelForKey(.statusWindow))

        let scanned: [MenuBarItemDescriptor] = rawWindows.compactMap { info in
            guard
                let layer = info[kCGWindowLayer as String] as? Int,
                layer == statusLayer,
                let boundsDictionary = info[kCGWindowBounds as String] as? [String: Any],
                let frame = CGRect(dictionaryRepresentation: boundsDictionary as CFDictionary),
                frame.width >= 2,
                frame.width <= 800,
                frame.height >= 14,
                frame.height <= 60,
                let windowNumber = info[kCGWindowNumber as String] as? UInt32,
                let ownerPIDNumber = info[kCGWindowOwnerPID as String] as? Int32
            else {
                return nil
            }

            if excludingOwnProcess, ownerPIDNumber == currentPID {
                return nil
            }

            let ownerName = (info[kCGWindowOwnerName as String] as? String) ?? "未知应用"
            guard ownerName != "Window Server" else {
                return nil
            }

            let rawTitle = (info[kCGWindowName as String] as? String) ?? ""
            let application = NSRunningApplication(processIdentifier: ownerPIDNumber)
            let bundleIdentifier = application?.bundleIdentifier
            let movable = MenuBarItemPolicy.isMovable(ownerName: ownerName, title: rawTitle)

            return MenuBarItemDescriptor(
                id: "\(ownerPIDNumber):\(windowNumber)",
                windowID: windowNumber,
                ownerPID: ownerPIDNumber,
                ownerName: ownerName,
                bundleIdentifier: bundleIdentifier,
                title: rawTitle,
                frame: frame,
                isMovable: movable
            )
        }

        return MenuBarItemDeduplicator.uniqueItems(
            scanned,
            activeDisplayFrames: Self.activeDisplayFrames
        )
        .sorted { lhs, rhs in
            if lhs.frame.minY != rhs.frame.minY {
                return lhs.frame.minY < rhs.frame.minY
            }
            return lhs.frame.minX < rhs.frame.minX
        }
    }

    private static var activeDisplayFrames: [CGRect] {
        var displays = [CGDirectDisplayID](repeating: 0, count: 16)
        var count: UInt32 = 0
        guard CGGetActiveDisplayList(UInt32(displays.count), &displays, &count) == .success else {
            return []
        }
        return displays.prefix(Int(count)).map(CGDisplayBounds)
    }

}
