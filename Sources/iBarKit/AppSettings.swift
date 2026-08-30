import Foundation

public enum MenuBarMode: String, Codable, CaseIterable, Sendable {
    case normal
    case aggregate
}

public enum MenuBarIconStyle: String, Codable, CaseIterable, Sendable {
    case capsule
    case chevrons
    case dot
    case transparent
}

public enum MenuBarSpacing: String, Codable, CaseIterable, Sendable {
    case systemDefault
    case compact
    case small
    case none

    public var spacingValue: Int? {
        switch self {
        case .systemDefault: nil
        case .compact: 8
        case .small: 4
        case .none: 0
        }
    }

    public var selectionPaddingValue: Int? {
        switch self {
        case .systemDefault: nil
        case .compact: 6
        case .small: 3
        case .none: 0
        }
    }
}

public enum RevealState: String, Codable, CaseIterable, Sendable {
    case collapsed
    case hiddenItems
    case allItems
}

public enum MenuBarSection: String, Codable, CaseIterable, Sendable {
    case visible
    case hidden
    case alwaysHidden
}

public struct HotKeyConfiguration: Codable, Equatable, Sendable {
    public var enabled: Bool
    public var keyCode: UInt32
    public var modifiers: UInt32
    public var displayName: String

    public init(
        enabled: Bool,
        keyCode: UInt32,
        modifiers: UInt32,
        displayName: String
    ) {
        self.enabled = enabled
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.displayName = displayName
    }

    public static let optionCommandB = HotKeyConfiguration(
        enabled: true,
        keyCode: 11,
        modifiers: 0x0800 | 0x0100,
        displayName: "⌥⌘B"
    )

    public static let optionCommandSpace = HotKeyConfiguration(
        enabled: true,
        keyCode: 49,
        modifiers: 0x0800 | 0x0100,
        displayName: "⌥⌘Space"
    )

    public static let controlOptionB = HotKeyConfiguration(
        enabled: true,
        keyCode: 11,
        modifiers: 0x1000 | 0x0800,
        displayName: "⌃⌥B"
    )

    public static let presets: [HotKeyConfiguration] = [
        .optionCommandB,
        .optionCommandSpace,
        .controlOptionB,
    ]
}

public struct AppSettings: Codable, Equatable, Sendable {
    public var mode: MenuBarMode
    public var iconStyle: MenuBarIconStyle
    public var spacing: MenuBarSpacing
    public var revealState: RevealState
    public var showSectionDividers: Bool
    public var autoHideEnabled: Bool
    public var autoHideDelay: TimeInterval
    public var revealOnMenuBarClick: Bool
    public var revealOnMenuBarHover: Bool
    public var hoverDelay: TimeInterval
    public var hotKey: HotKeyConfiguration
    public var launchAtLogin: Bool
    public var hasCompletedInitialLayout: Bool

    public init(
        mode: MenuBarMode = .aggregate,
        iconStyle: MenuBarIconStyle = .capsule,
        spacing: MenuBarSpacing = .systemDefault,
        revealState: RevealState = .collapsed,
        showSectionDividers: Bool = true,
        autoHideEnabled: Bool = true,
        autoHideDelay: TimeInterval = 5,
        revealOnMenuBarClick: Bool = false,
        revealOnMenuBarHover: Bool = false,
        hoverDelay: TimeInterval = 0.5,
        hotKey: HotKeyConfiguration = .optionCommandB,
        launchAtLogin: Bool = false,
        hasCompletedInitialLayout: Bool = false
    ) {
        self.mode = mode
        self.iconStyle = iconStyle
        self.spacing = spacing
        self.revealState = revealState
        self.showSectionDividers = showSectionDividers
        self.autoHideEnabled = autoHideEnabled
        self.autoHideDelay = autoHideDelay
        self.revealOnMenuBarClick = revealOnMenuBarClick
        self.revealOnMenuBarHover = revealOnMenuBarHover
        self.hoverDelay = hoverDelay
        self.hotKey = hotKey
        self.launchAtLogin = launchAtLogin
        self.hasCompletedInitialLayout = hasCompletedInitialLayout
    }

    public static let defaults = AppSettings()

    private enum CodingKeys: String, CodingKey {
        case mode
        case iconStyle
        case spacing
        case revealState
        case showSectionDividers
        case autoHideEnabled
        case autoHideDelay
        case revealOnMenuBarClick
        case revealOnMenuBarHover
        case hoverDelay
        case hotKey
        case launchAtLogin
        case hasCompletedInitialLayout
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = AppSettings.defaults
        mode = try container.decodeIfPresent(MenuBarMode.self, forKey: .mode) ?? defaults.mode
        iconStyle = try container.decodeIfPresent(MenuBarIconStyle.self, forKey: .iconStyle) ?? defaults.iconStyle
        spacing = try container.decodeIfPresent(MenuBarSpacing.self, forKey: .spacing) ?? defaults.spacing
        revealState = try container.decodeIfPresent(RevealState.self, forKey: .revealState) ?? defaults.revealState
        showSectionDividers = try container.decodeIfPresent(Bool.self, forKey: .showSectionDividers) ?? defaults.showSectionDividers
        autoHideEnabled = try container.decodeIfPresent(Bool.self, forKey: .autoHideEnabled) ?? defaults.autoHideEnabled
        autoHideDelay = try container.decodeIfPresent(TimeInterval.self, forKey: .autoHideDelay) ?? defaults.autoHideDelay
        revealOnMenuBarClick = try container.decodeIfPresent(Bool.self, forKey: .revealOnMenuBarClick) ?? defaults.revealOnMenuBarClick
        revealOnMenuBarHover = try container.decodeIfPresent(Bool.self, forKey: .revealOnMenuBarHover) ?? defaults.revealOnMenuBarHover
        hoverDelay = try container.decodeIfPresent(TimeInterval.self, forKey: .hoverDelay) ?? defaults.hoverDelay
        hotKey = try container.decodeIfPresent(HotKeyConfiguration.self, forKey: .hotKey) ?? defaults.hotKey
        launchAtLogin = try container.decodeIfPresent(Bool.self, forKey: .launchAtLogin) ?? defaults.launchAtLogin
        hasCompletedInitialLayout = try container.decodeIfPresent(Bool.self, forKey: .hasCompletedInitialLayout) ?? defaults.hasCompletedInitialLayout
    }
}
