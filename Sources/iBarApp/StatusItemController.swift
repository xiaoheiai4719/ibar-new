import AppKit
import iBarKit

@MainActor
final class StatusItemController: NSObject {
    typealias Action = () -> Void

    var onOpenSettings: Action?
    var onRequestAccessibility: Action?
    var onStateChange: ((RevealState) -> Void)?
    var onUserInteraction: Action?

    private enum Identifier: String {
        case control = "ibar_new.Control"
        case hiddenDivider = "ibar_new.HiddenDivider"
        case alwaysHiddenDivider = "ibar_new.AlwaysHiddenDivider"
    }

    private let controlItem: NSStatusItem
    private let hiddenDividerItem: NSStatusItem
    private let alwaysHiddenDividerItem: NSStatusItem
    private var stateMachine: SectionStateMachine
    private var settings: AppSettings
    private var layoutInspectionDepth = 0

    override init() {
        let repository = UserDefaultsSettingsRepository()
        let initialSettings = repository.load()
        settings = initialSettings
        stateMachine = SectionStateMachine(state: .collapsed)

        Self.seedPreferredPosition(for: .control, value: 0)
        Self.seedPreferredPosition(for: .hiddenDivider, value: 1)
        Self.seedPreferredPosition(for: .alwaysHiddenDivider, value: 2)

        controlItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        hiddenDividerItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        alwaysHiddenDividerItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        super.init()

        controlItem.autosaveName = Identifier.control.rawValue
        hiddenDividerItem.autosaveName = Identifier.hiddenDivider.rawValue
        alwaysHiddenDividerItem.autosaveName = Identifier.alwaysHiddenDivider.rawValue

        configureButtons()
        render(state: .collapsed, notify: false)
    }

    deinit {
        NSStatusBar.system.removeStatusItem(controlItem)
        NSStatusBar.system.removeStatusItem(hiddenDividerItem)
        NSStatusBar.system.removeStatusItem(alwaysHiddenDividerItem)
    }

    var revealState: RevealState {
        stateMachine.state
    }

    var controlFrameInScreenCoordinates: CGRect? {
        controlItem.button?.window?.frame
    }

    var dividerFramesInScreenCoordinates: SectionGeometry? {
        guard
            let hiddenFrame = hiddenDividerItem.button?.window?.frame,
            let alwaysFrame = alwaysHiddenDividerItem.button?.window?.frame
        else {
            return nil
        }
        return SectionGeometry(
            hiddenDivider: Self.convertToQuartzCoordinates(hiddenFrame),
            alwaysHiddenDivider: Self.convertToQuartzCoordinates(alwaysFrame)
        )
    }

    func apply(settings: AppSettings) {
        self.settings = settings
        render(state: stateMachine.state, notify: false)
    }

    func toggleHiddenItems() {
        render(state: stateMachine.toggleHiddenItems())
    }

    func togglePrimaryItems() {
        if settings.mode == .aggregate {
            toggleAllItems()
        } else {
            toggleHiddenItems()
        }
    }

    func toggleAllItems() {
        render(state: stateMachine.toggleAllItems())
    }

    func reveal(_ section: MenuBarSection) {
        render(state: stateMachine.reveal(section))
    }

    func collapse() {
        render(state: stateMachine.collapse())
    }

    func restoreRevealState(_ state: RevealState) {
        switch state {
        case .collapsed:
            collapse()
        case .hiddenItems:
            reveal(.hidden)
        case .allItems:
            reveal(.alwaysHidden)
        }
    }

    func beginLayoutInspection() {
        layoutInspectionDepth += 1
        render(state: stateMachine.reveal(.alwaysHidden), notify: false)
    }

    func endLayoutInspection(restoring state: RevealState) {
        let restoredState: RevealState
        switch state {
        case .collapsed:
            restoredState = stateMachine.collapse()
        case .hiddenItems:
            restoredState = stateMachine.reveal(.hidden)
        case .allItems:
            restoredState = stateMachine.reveal(.alwaysHidden)
        }
        layoutInspectionDepth = max(0, layoutInspectionDepth - 1)
        render(state: restoredState, notify: false)
    }

    private static func seedPreferredPosition(for identifier: Identifier, value: CGFloat) {
        let key = "NSStatusItem Preferred Position \(identifier.rawValue)"
        if UserDefaults.standard.object(forKey: key) == nil {
            UserDefaults.standard.set(value, forKey: key)
        }
    }

    private func configureButtons() {
        if let button = controlItem.button {
            button.target = self
            button.action = #selector(controlItemClicked)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.toolTip = "ibar_new — 显示或隐藏菜单栏图标"
            button.setAccessibilityLabel("ibar_new 菜单栏图标管理")
        }

        if let button = hiddenDividerItem.button {
            button.target = self
            button.action = #selector(hiddenDividerClicked)
            button.toolTip = "隐藏区域分隔符；按住 Command 可拖动菜单栏图标到此处"
            button.setAccessibilityLabel("ibar_new 隐藏区域分隔符")
        }

        if let button = alwaysHiddenDividerItem.button {
            button.target = self
            button.action = #selector(alwaysHiddenDividerClicked)
            button.toolTip = "始终隐藏区域分隔符；按住 Command 可拖动菜单栏图标到此处"
            button.setAccessibilityLabel("ibar_new 始终隐藏区域分隔符")
        }
    }

    private func render(state: RevealState, notify: Bool = true) {
        let expandedLength = Self.expandedLength
        let isLayoutInspectionActive = layoutInspectionDepth > 0
        let hiddenExpanded = DividerExpansionPolicy.isExpanded(
            mode: settings.mode,
            revealState: state,
            section: .hidden,
            isLayoutInspectionActive: isLayoutInspectionActive
        )
        let alwaysExpanded = DividerExpansionPolicy.isExpanded(
            mode: settings.mode,
            revealState: state,
            section: .alwaysHidden,
            isLayoutInspectionActive: isLayoutInspectionActive
        )

        hiddenDividerItem.length = hiddenExpanded ? expandedLength : NSStatusItem.variableLength
        alwaysHiddenDividerItem.length = alwaysExpanded ? expandedLength : NSStatusItem.variableLength

        updateDivider(
            hiddenDividerItem,
            expanded: hiddenExpanded,
            symbol: "chevron.left",
            fallback: "‹"
        )
        updateDivider(
            alwaysHiddenDividerItem,
            expanded: alwaysExpanded,
            symbol: "chevron.backward.2",
            fallback: "«"
        )
        updateControlIcon(for: state)

        if notify {
            onStateChange?(state)
            onUserInteraction?()
        }
    }

    private func updateDivider(
        _ statusItem: NSStatusItem,
        expanded: Bool,
        symbol: String,
        fallback: String
    ) {
        guard let button = statusItem.button else {
            return
        }
        button.isEnabled = !expanded
        button.isHighlighted = false

        if expanded || !settings.showSectionDividers {
            button.image = nil
            button.title = ""
        } else if let image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil) {
            image.isTemplate = true
            button.image = image
            button.title = ""
        } else {
            button.image = nil
            button.title = fallback
        }
    }

    private func updateControlIcon(for state: RevealState) {
        guard let button = controlItem.button else {
            return
        }

        if settings.iconStyle == .transparent {
            button.image = nil
            button.title = "  "
            return
        }

        let symbol: String
        switch settings.iconStyle {
        case .capsule:
            symbol = state == .collapsed ? "capsule" : "capsule.fill"
        case .chevrons:
            symbol = state == .collapsed ? "chevron.left.2" : "chevron.right.2"
        case .dot:
            symbol = state == .collapsed ? "circle" : "circle.fill"
        case .transparent:
            return
        }

        if let image = NSImage(systemSymbolName: symbol, accessibilityDescription: "ibar_new") {
            image.isTemplate = true
            button.image = image
            button.title = ""
        } else {
            button.image = nil
            button.title = state == .collapsed ? "◁" : "▷"
        }
    }

    @objc private func controlItemClicked() {
        if NSApp.currentEvent?.type == .rightMouseUp {
            showContextMenu()
        } else {
            togglePrimaryItems()
        }
    }

    @objc private func hiddenDividerClicked() {
        toggleHiddenItems()
    }

    @objc private func alwaysHiddenDividerClicked() {
        toggleAllItems()
    }

    private func showContextMenu() {
        let menu = NSMenu(title: "ibar_new")
        menu.addItem(menuItem("显示隐藏图标", action: #selector(showHiddenFromMenu)))
        menu.addItem(menuItem("显示全部图标", action: #selector(showAllFromMenu)))
        menu.addItem(menuItem("全部隐藏", action: #selector(collapseFromMenu)))
        menu.addItem(.separator())
        menu.addItem(menuItem("偏好设置…", action: #selector(openSettingsFromMenu), key: ","))
        menu.addItem(menuItem("检查辅助功能权限", action: #selector(requestAccessibilityFromMenu)))
        menu.addItem(.separator())
        menu.addItem(menuItem("退出 ibar_new", action: #selector(quitFromMenu), key: "q"))

        guard let button = controlItem.button else {
            return
        }
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.minY - 4), in: button)
    }

    private func menuItem(_ title: String, action: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    @objc private func showHiddenFromMenu() {
        reveal(.hidden)
    }

    @objc private func showAllFromMenu() {
        reveal(.alwaysHidden)
    }

    @objc private func collapseFromMenu() {
        collapse()
    }

    @objc private func openSettingsFromMenu() {
        onOpenSettings?()
    }

    @objc private func requestAccessibilityFromMenu() {
        onRequestAccessibility?()
    }

    @objc private func quitFromMenu() {
        NSApp.terminate(nil)
    }

    private static var expandedLength: CGFloat {
        let widest = NSScreen.screens.map(\.frame.width).max() ?? 2_000
        return max(5_000, widest * 2)
    }

    private static func convertToQuartzCoordinates(_ frame: CGRect) -> CGRect {
        guard let screen = NSScreen.screens.first(where: { $0.frame.intersects(frame) }) else {
            return frame
        }
        let displayID = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")]
            .flatMap { $0 as? NSNumber }
            .map { CGDirectDisplayID($0.uint32Value) }
        guard let displayID else {
            return frame
        }
        let quartzBounds = CGDisplayBounds(displayID)
        return CGRect(
            x: quartzBounds.minX + frame.minX - screen.frame.minX,
            y: quartzBounds.minY + screen.frame.maxY - frame.maxY,
            width: frame.width,
            height: frame.height
        )
    }
}
