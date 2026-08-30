import ApplicationServices
import Foundation
import iBarKit

@MainActor
final class LayoutViewModel: ObservableObject {
    @Published private(set) var items: [MenuBarItemDescriptor] = []
    @Published private(set) var sections: [String: MenuBarSection] = [:]
    @Published private(set) var isWorking = false
    @Published var errorMessage: String?

    private let scanner = MenuBarItemScanner()
    private let mover = MenuBarItemMover()
    private unowned let statusController: StatusItemController

    init(statusController: StatusItemController) {
        self.statusController = statusController
    }

    func refresh() {
        Task {
            await revealAndRefresh()
        }
    }

    func move(_ item: MenuBarItemDescriptor, to section: MenuBarSection) {
        guard item.isMovable else {
            errorMessage = MenuBarItemMoveError.itemCannotBeMoved.localizedDescription
            return
        }
        guard AXIsProcessTrusted() else {
            errorMessage = MenuBarItemMoveError.accessibilityPermissionRequired.localizedDescription
            return
        }

        Task {
            isWorking = true
            defer { isWorking = false }
            let previousRevealState = statusController.revealState
            statusController.beginLayoutInspection()
            defer { statusController.endLayoutInspection(restoring: previousRevealState) }
            try? await Task.sleep(nanoseconds: 250_000_000)

            guard let geometry = statusController.dividerFramesInScreenCoordinates else {
                errorMessage = "无法读取分隔符位置，请确认 ibar_new 图标仍在菜单栏中。"
                return
            }

            let latest = scanner.scan()
            guard let currentItem = latest.first(where: { $0.id == item.id }) else {
                errorMessage = "图标状态已经变化，请刷新后重试。"
                return
            }

            do {
                try await mover.move(currentItem, to: section, geometry: geometry)
                try? await Task.sleep(nanoseconds: 200_000_000)
                await updateItems()
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    func section(for item: MenuBarItemDescriptor) -> MenuBarSection {
        sections[item.id] ?? .visible
    }

    private func revealAndRefresh() async {
        isWorking = true
        defer { isWorking = false }
        let previousRevealState = statusController.revealState
        statusController.beginLayoutInspection()
        defer { statusController.endLayoutInspection(restoring: previousRevealState) }
        try? await Task.sleep(nanoseconds: 250_000_000)
        await updateItems()
    }

    private func updateItems() async {
        guard let geometry = statusController.dividerFramesInScreenCoordinates else {
            errorMessage = "无法读取菜单栏分隔符位置。"
            return
        }
        let tolerance: CGFloat = 6
        let scanned = scanner.scan().filter {
            abs($0.frame.midY - geometry.hiddenDivider.midY) <= tolerance
        }
        items = scanned
        sections = Dictionary(uniqueKeysWithValues: scanned.map {
            ($0.id, geometry.section(containing: $0.frame))
        })
    }
}
