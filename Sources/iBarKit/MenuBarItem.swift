import CoreGraphics
import Foundation

public struct MenuBarItemDescriptor: Identifiable, Sendable {
    public let id: String
    public let windowID: UInt32
    public let ownerPID: Int32
    public let ownerName: String
    public let bundleIdentifier: String?
    public let title: String
    public let frame: CGRect
    public let isMovable: Bool

    public init(
        id: String,
        windowID: UInt32,
        ownerPID: Int32,
        ownerName: String,
        bundleIdentifier: String?,
        title: String,
        frame: CGRect,
        isMovable: Bool
    ) {
        self.id = id
        self.windowID = windowID
        self.ownerPID = ownerPID
        self.ownerName = ownerName
        self.bundleIdentifier = bundleIdentifier
        self.title = title
        self.frame = frame
        self.isMovable = isMovable
    }

    public var displayName: String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty || MenuBarItemPolicy.isGenericItemTitle(trimmed) ? ownerName : trimmed
    }
}

public struct SectionGeometry: Sendable {
    public let hiddenDivider: CGRect
    public let alwaysHiddenDivider: CGRect

    public init(hiddenDivider: CGRect, alwaysHiddenDivider: CGRect) {
        self.hiddenDivider = hiddenDivider
        self.alwaysHiddenDivider = alwaysHiddenDivider
    }

    public func section(containing itemFrame: CGRect) -> MenuBarSection {
        let itemMidX = itemFrame.origin.x + itemFrame.size.width / 2
        let alwaysHiddenMidX = alwaysHiddenDivider.origin.x + alwaysHiddenDivider.size.width / 2
        let hiddenMidX = hiddenDivider.origin.x + hiddenDivider.size.width / 2
        if itemMidX < alwaysHiddenMidX {
            return .alwaysHidden
        }
        if itemMidX < hiddenMidX {
            return .hidden
        }
        return .visible
    }
}

public enum MenuBarItemPolicy {
    public static func isGenericItemTitle(_ title: String) -> Bool {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix("Item-") else {
            return false
        }
        let suffix = trimmed.dropFirst("Item-".count)
        return !suffix.isEmpty && suffix.allSatisfy(\.isNumber)
    }

    public static func isMovable(ownerName: String, title: String) -> Bool {
        let protectedOwners: Set<String> = [
            "Control Center",
            "Notification Center",
            "Siri",
            "控制中心",
            "通知中心",
        ]
        if protectedOwners.contains(ownerName) {
            return false
        }

        let protectedTitles: Set<String> = [
            "BentoBox",
            "Clock",
            "NotificationCenter",
            "Siri",
        ]
        return !protectedTitles.contains(title)
    }

    public static func systemSymbolName(ownerName: String, title: String) -> String? {
        let names = [title, ownerName]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }

        let mappings: [(Set<String>, String)] = [
            (["battery", "电池"], "battery.100"),
            (["clock", "时钟"], "clock"),
            (["bentobox", "control center", "控制中心"], "circle.grid.2x2.fill"),
            (["audiovideomodule", "sound", "声音"], "speaker.wave.2.fill"),
            (["wi-fi", "wifi", "无线局域网"], "wifi"),
            (["bluetooth", "蓝牙"], "dot.radiowaves.left.and.right"),
            (["focus", "focusmodes", "专注模式"], "moon.fill"),
            (["siri"], "waveform.circle.fill"),
            (["spotlight", "聚焦"], "magnifyingglass"),
            (["textinputmenuagent", "input menu", "输入法"], "keyboard"),
            (["notificationcenter", "notification center", "通知中心"], "bell.fill"),
        ]

        return mappings.first(where: { candidates, _ in
            names.contains(where: candidates.contains)
        })?.1
    }
}
