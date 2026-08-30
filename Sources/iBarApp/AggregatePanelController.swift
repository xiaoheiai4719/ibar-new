import AppKit
import SwiftUI
import iBarKit

@MainActor
final class AggregatePanelController: NSWindowController {
    var onDismiss: (() -> Void)?
    var onOpenSettings: (() -> Void)? {
        get { viewModel.onOpenSettings }
        set { viewModel.onOpenSettings = newValue }
    }

    private let viewModel: AggregateBarViewModel
    private let hostingView: NSHostingView<AggregateBarView>
    private unowned let statusController: StatusItemController
    private var globalClickMonitor: Any?
    private var localClickMonitor: Any?

    init(statusController: StatusItemController) {
        let viewModel = AggregateBarViewModel(statusController: statusController)
        self.viewModel = viewModel
        self.hostingView = NSHostingView(rootView: AggregateBarView(viewModel: viewModel))
        self.statusController = statusController

        let panel = NSPanel(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.isFloatingPanel = true
        panel.becomesKeyOnlyIfNeeded = true
        panel.animationBehavior = .utilityWindow
        panel.contentMinSize = CGSize(width: 170, height: 58)
        panel.contentMaxSize = CGSize(width: 760, height: 58)
        panel.title = "ibar_new 聚合显示条"
        panel.contentView = hostingView
        super.init(window: panel)

        viewModel.onContentChange = { [weak self] in
            self?.updateFrame()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func show(for state: RevealState) {
        guard state != .collapsed else {
            closeBar()
            return
        }
        viewModel.start(for: state)
        updateFrame()
        installClickMonitors()
        window?.orderFrontRegardless()
    }

    func closeBar() {
        viewModel.stop()
        removeClickMonitors()
        window?.orderOut(nil)
    }

    func openSettings() {
        viewModel.openSettings()
    }

    private func updateFrame() {
        guard let window else {
            return
        }
        let anchor = statusController.controlFrameInScreenCoordinates
        let screen = anchor.flatMap { frame in
            NSScreen.screens.first(where: { $0.frame.intersects(frame) })
        } ?? NSScreen.screenContainingMouse ?? NSScreen.main ?? NSScreen.screens.first
        guard let screen else {
            return
        }

        let horizontalMargin: CGFloat = 10
        let width = min(viewModel.preferredWidth, screen.visibleFrame.width - horizontalMargin * 2)
        let height = viewModel.preferredHeight
        let preferredX = anchor.map { $0.maxX - width } ?? NSEvent.mouseLocation.x - width / 2
        let x = min(
            screen.visibleFrame.maxX - width - horizontalMargin,
            max(screen.visibleFrame.minX + horizontalMargin, preferredX)
        )
        let y = min(
            screen.visibleFrame.maxY - height - 6,
            (anchor?.minY ?? screen.frame.maxY) - height - 6
        )
        window.setFrame(CGRect(x: x, y: y, width: width, height: height), display: true, animate: window.isVisible)
    }

    private func installClickMonitors() {
        guard globalClickMonitor == nil, localClickMonitor == nil else {
            return
        }
        let events: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown]
        globalClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: events) { [weak self] _ in
            Task { @MainActor in
                self?.dismissIfClickIsOutside()
            }
        }
        localClickMonitor = NSEvent.addLocalMonitorForEvents(matching: events) { [weak self] event in
            self?.dismissIfClickIsOutside()
            return event
        }
    }

    private func dismissIfClickIsOutside() {
        let location = NSEvent.mouseLocation
        guard
            let frame = window?.frame,
            !frame.contains(location),
            statusController.controlFrameInScreenCoordinates?.contains(location) != true
        else {
            return
        }
        onDismiss?()
    }

    private func removeClickMonitors() {
        if let globalClickMonitor {
            NSEvent.removeMonitor(globalClickMonitor)
            self.globalClickMonitor = nil
        }
        if let localClickMonitor {
            NSEvent.removeMonitor(localClickMonitor)
            self.localClickMonitor = nil
        }
    }
}

private extension NSScreen {
    static var screenContainingMouse: NSScreen? {
        let location = NSEvent.mouseLocation
        return screens.first { $0.frame.contains(location) }
    }
}
