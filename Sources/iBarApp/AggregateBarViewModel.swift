import AppKit
import ApplicationServices
import iBarKit

@MainActor
final class AggregateBarViewModel: ObservableObject {
    var onContentChange: (() -> Void)?
    var onOpenSettings: (() -> Void)?

    @Published private(set) var items: [MenuBarItemDescriptor] = []
    @Published private(set) var hasAccessibilityPermission = AXIsProcessTrusted()
    @Published var errorMessage: String?

    private let scanner = MenuBarItemScanner()
    private let mover = MenuBarItemMover()
    private unowned let statusController: StatusItemController
    private var timer: Timer?
    private var revealState: RevealState = .collapsed

    var preferredWidth: CGFloat {
        if !hasAccessibilityPermission {
            return 280
        }
        if items.isEmpty {
            return 220
        }
        return min(max(CGFloat(items.count) * 46 + 86, 220), 760)
    }

    let preferredHeight: CGFloat = 58

    init(statusController: StatusItemController) {
        self.statusController = statusController
    }

    deinit {
        timer?.invalidate()
    }

    func start(for state: RevealState) {
        revealState = state
        refresh()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.75, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refresh()
            }
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        items = []
    }

    var applicationIcon: NSImage {
        NSApp.applicationIconImage
    }

    func openSettings() {
        onOpenSettings?()
    }

    func icon(for item: MenuBarItemDescriptor) -> NSImage {
        if let symbolName = MenuBarItemPolicy.systemSymbolName(
            ownerName: item.ownerName,
            title: item.title
        ), let symbol = NSImage(systemSymbolName: symbolName, accessibilityDescription: item.displayName) {
            symbol.isTemplate = true
            return symbol
        }
        if let application = NSRunningApplication(processIdentifier: item.ownerPID), let icon = application.icon {
            return icon
        }
        return NSImage(systemSymbolName: "app", accessibilityDescription: item.displayName) ?? NSImage()
    }

    func click(_ item: MenuBarItemDescriptor) {
        Task {
            do {
                try await mover.click(item)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func refresh() {
        let previousItemIDs = items.map(\.id)
        let previousPermission = hasAccessibilityPermission
        hasAccessibilityPermission = AXIsProcessTrusted()
        guard let geometry = statusController.dividerFramesInScreenCoordinates else {
            items = []
            notifyContentChangeIfNeeded(previousItemIDs: previousItemIDs, previousPermission: previousPermission)
            return
        }
        let tolerance: CGFloat = 6
        let allItems = scanner.scan().filter {
            abs($0.frame.midY - geometry.hiddenDivider.midY) <= tolerance
        }
        items = allItems.filter { item in
            let section = geometry.section(containing: item.frame)
            switch revealState {
            case .collapsed:
                return false
            case .hiddenItems:
                return section == .hidden
            case .allItems:
                return section == .hidden || section == .alwaysHidden
            }
        }
        notifyContentChangeIfNeeded(previousItemIDs: previousItemIDs, previousPermission: previousPermission)
    }

    private func notifyContentChangeIfNeeded(previousItemIDs: [String], previousPermission: Bool) {
        guard previousItemIDs != items.map(\.id) || previousPermission != hasAccessibilityPermission else {
            return
        }
        onContentChange?()
    }
}
