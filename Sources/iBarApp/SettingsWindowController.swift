import AppKit
import SwiftUI
import iBarKit

@MainActor
final class SettingsWindowController: NSWindowController {
    init(
        settingsStore: AppSettingsStore,
        permissionManager: PermissionManager,
        layoutViewModel: LayoutViewModel,
        hotKeyError: @escaping () -> String?,
        setLaunchAtLogin: @escaping (Bool) -> Void,
        setMenuBarSpacing: @escaping (MenuBarSpacing) -> Void,
        completeInitialLayout: @escaping () -> Void
    ) {
        let rootView = SettingsView(
            settingsStore: settingsStore,
            permissionManager: permissionManager,
            layoutViewModel: layoutViewModel,
            hotKeyError: hotKeyError,
            setLaunchAtLogin: setLaunchAtLogin,
            setMenuBarSpacing: setMenuBarSpacing,
            completeInitialLayout: completeInitialLayout
        )
        let hostingController = NSHostingController(rootView: rootView)
        let window = NSWindow(contentViewController: hostingController)
        window.title = "ibar_new 偏好设置"
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
        window.isReleasedWhenClosed = false
        window.contentMinSize = CGSize(width: 560, height: 420)
        window.setContentSize(CGSize(width: 720, height: 520))
        if let screen = NSScreen.main {
            window.setFrame(
                SettingsWindowFramePolicy.frame(
                    preferredWindowSize: window.frame.size,
                    visibleFrame: screen.visibleFrame
                ),
                display: false
            )
        }
        super.init(window: window)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func show() {
        NSApp.activate(ignoringOtherApps: true)
        fitWindowToVisibleScreen()
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
    }

    private func fitWindowToVisibleScreen() {
        guard let window, let screen = window.screen ?? NSScreen.main else {
            return
        }
        window.setFrame(
            SettingsWindowFramePolicy.frame(
                preferredWindowSize: window.frame.size,
                visibleFrame: screen.visibleFrame
            ),
            display: true
        )
    }
}
