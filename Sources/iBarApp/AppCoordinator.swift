import AppKit
import iBarKit

@MainActor
final class AppCoordinator {
    private let settingsStore = AppSettingsStore()
    private let permissionManager = PermissionManager()
    private let statusController = StatusItemController()
    private let hotKeyManager = HotKeyManager()
    private let loginItemManager = LoginItemManager()
    private let hoverMonitor = MenuBarHoverMonitor()
    private let spacingManager = MenuBarSpacingManager()

    private lazy var layoutViewModel = LayoutViewModel(statusController: statusController)
    private lazy var aggregatePanelController = AggregatePanelController(statusController: statusController)
    private lazy var settingsWindowController = SettingsWindowController(
        settingsStore: settingsStore,
        permissionManager: permissionManager,
        layoutViewModel: layoutViewModel,
        hotKeyError: { [weak self] in self?.hotKeyManager.registrationError },
        setLaunchAtLogin: { [weak self] enabled in self?.setLaunchAtLogin(enabled) },
        setMenuBarSpacing: { [weak self] spacing in self?.setMenuBarSpacing(spacing) },
        completeInitialLayout: { [weak self] in self?.completeInitialLayout() }
    )

    private var autoHideTimer: Timer?
    private var activationObserver: NSObjectProtocol?
    private var uiTestingObservers: [NSObjectProtocol] = []
    private var isUITesting: Bool {
        CommandLine.arguments.contains("--ui-testing")
    }

    func start() {
        if isUITesting {
            settingsStore.setPersistenceEnabled(false)
        }
        statusController.onOpenSettings = { [weak self] in
            self?.showSettings()
        }
        statusController.onRequestAccessibility = { [weak self] in
            self?.permissionManager.requestAccessibilityPermission()
        }
        statusController.onStateChange = { [weak self] state in
            self?.handleRevealStateChange(state)
        }
        statusController.onUserInteraction = { [weak self] in
            self?.scheduleAutoHideIfNeeded()
        }
        aggregatePanelController.onDismiss = { [weak self] in
            self?.statusController.collapse()
        }
        aggregatePanelController.onOpenSettings = { [weak self] in
            guard let self else {
                return
            }
            self.statusController.collapse()
            self.showSettings()
        }
        hotKeyManager.onHotKey = { [weak self] in
            self?.statusController.togglePrimaryItems()
        }
        hoverMonitor.onHover = { [weak self] in
            guard let self, self.statusController.revealState == .collapsed else {
                return
            }
            if self.settingsStore.settings.mode == .aggregate {
                self.statusController.reveal(.alwaysHidden)
            } else {
                self.statusController.reveal(.hidden)
            }
        }
        hoverMonitor.onBlankAreaClick = { [weak self] in
            self?.statusController.togglePrimaryItems()
        }
        hoverMonitor.onMenuBarInteraction = { [weak self] in
            guard self?.statusController.revealState != .collapsed else {
                return
            }
            self?.scheduleAutoHideIfNeeded()
        }
        settingsStore.onChange = { [weak self] settings in
            self?.apply(settings)
        }

        activationObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.permissionManager.refresh()
            }
        }

        apply(settingsStore.settings)
        installUITestingCommandsIfNeeded()
        if !settingsStore.settings.hasCompletedInitialLayout, !isUITesting {
            statusController.reveal(.alwaysHidden)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
                self?.showSettings()
            }
        }
    }

    deinit {
        autoHideTimer?.invalidate()
        if let activationObserver {
            NotificationCenter.default.removeObserver(activationObserver)
        }
        for observer in uiTestingObservers {
            DistributedNotificationCenter.default().removeObserver(observer)
        }
    }

    private func apply(_ settings: AppSettings) {
        statusController.apply(settings: settings)
        if settings.mode == .aggregate, statusController.revealState != .collapsed {
            aggregatePanelController.show(for: statusController.revealState)
        } else {
            aggregatePanelController.closeBar()
        }
        _ = hotKeyManager.register(settings.hotKey)
        hoverMonitor.isEnabled = settings.revealOnMenuBarHover
        hoverMonitor.clickToRevealEnabled = settings.revealOnMenuBarClick
        hoverMonitor.delay = settings.hoverDelay
        scheduleAutoHideIfNeeded()
    }

    private func handleRevealStateChange(_ state: RevealState) {
        if !settingsStore.settings.hasCompletedInitialLayout, !isUITesting, state != .allItems {
            statusController.reveal(.alwaysHidden)
            return
        }
        settingsStore.update { $0.revealState = state }
        if settingsStore.settings.mode == .aggregate {
            aggregatePanelController.show(for: state)
        } else {
            aggregatePanelController.closeBar()
        }
        scheduleAutoHideIfNeeded()
    }

    private func scheduleAutoHideIfNeeded() {
        autoHideTimer?.invalidate()
        autoHideTimer = nil

        guard settingsStore.settings.hasCompletedInitialLayout || isUITesting else {
            return
        }

        var effectiveSettings = settingsStore.settings
        effectiveSettings.revealState = statusController.revealState
        guard let deadline = AutoHidePolicy.deadline(after: .now, settings: effectiveSettings) else {
            return
        }

        autoHideTimer = Timer.scheduledTimer(withTimeInterval: deadline.timeIntervalSinceNow, repeats: false) {
            [weak self] _ in
            Task { @MainActor in
                self?.statusController.collapse()
            }
        }
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        do {
            try loginItemManager.setEnabled(enabled)
            settingsStore.update { $0.launchAtLogin = loginItemManager.isEnabled }
        } catch {
            settingsStore.update { $0.launchAtLogin = loginItemManager.isEnabled }
            layoutViewModel.errorMessage = error.localizedDescription
        }
    }

    func showSettings() {
        permissionManager.refresh()
        settingsWindowController.show()
    }

    private func setMenuBarSpacing(_ spacing: MenuBarSpacing) {
        do {
            try spacingManager.apply(spacing)
            settingsStore.update { $0.spacing = spacing }
            layoutViewModel.errorMessage = "菜单栏图标间隙已写入。请重启电脑后查看完整效果。"
        } catch {
            layoutViewModel.errorMessage = error.localizedDescription
        }
    }

    private func completeInitialLayout() {
        settingsStore.update { $0.hasCompletedInitialLayout = true }
        statusController.collapse()
    }

    private func installUITestingCommandsIfNeeded() {
        guard CommandLine.arguments.contains("--ui-testing") else {
            return
        }
        let center = DistributedNotificationCenter.default()
        let commands: [(String, () -> Void)] = [
            ("dev.codex.ibar_new.togglePrimary", { [weak self] in self?.statusController.togglePrimaryItems() }),
            ("dev.codex.ibar_new.toggleHidden", { [weak self] in self?.statusController.toggleHiddenItems() }),
            ("dev.codex.ibar_new.showHidden", { [weak self] in self?.statusController.reveal(.hidden) }),
            ("dev.codex.ibar_new.showAll", { [weak self] in self?.statusController.reveal(.alwaysHidden) }),
            ("dev.codex.ibar_new.collapse", { [weak self] in self?.statusController.collapse() }),
            ("dev.codex.ibar_new.refreshLayout", { [weak self] in self?.layoutViewModel.refresh() }),
            ("dev.codex.ibar_new.showSettings", { [weak self] in self?.showSettings() }),
            ("dev.codex.ibar_new.openSelfFromBar", { [weak self] in self?.aggregatePanelController.openSettings() }),
            ("dev.codex.ibar_new.useAggregate", { [weak self] in self?.settingsStore.updateTransient { $0.mode = .aggregate } }),
            ("dev.codex.ibar_new.useNormal", { [weak self] in self?.settingsStore.updateTransient { $0.mode = .normal } }),
        ]
        uiTestingObservers = commands.map { name, action in
            center.addObserver(forName: Notification.Name(name), object: nil, queue: .main) { _ in
                Task { @MainActor in action() }
            }
        }
    }
}
