import CoreGraphics
import Foundation

public enum MenuBarItemDeduplicator {
    public static func uniqueItems(
        _ items: [MenuBarItemDescriptor],
        activeDisplayFrames: [CGRect]
    ) -> [MenuBarItemDescriptor] {
        let groups = Dictionary(grouping: items, by: MirrorKey.init)
        var retainedIDs = Set(items.map(\.id))

        for group in groups.values where group.count > 1 {
            let hasEmptyTitle = group.contains { normalizedTitle($0.title).isEmpty }
            let hasGenericTitle = group.contains { MenuBarItemPolicy.isGenericItemTitle($0.title) }
            guard hasEmptyTitle, hasGenericTitle else {
                continue
            }

            guard let retainedItem = group.min(by: { lhs, rhs in
                let lhsDistance = distanceToDisplays(lhs.frame, displays: activeDisplayFrames)
                let rhsDistance = distanceToDisplays(rhs.frame, displays: activeDisplayFrames)
                if lhsDistance != rhsDistance {
                    return lhsDistance < rhsDistance
                }

                let lhsHasEmptyTitle = normalizedTitle(lhs.title).isEmpty
                let rhsHasEmptyTitle = normalizedTitle(rhs.title).isEmpty
                if lhsHasEmptyTitle != rhsHasEmptyTitle {
                    return lhsHasEmptyTitle
                }
                return lhs.windowID > rhs.windowID
            }) else {
                continue
            }

            for item in group where item.id != retainedItem.id {
                retainedIDs.remove(item.id)
            }
        }

        return items.filter { retainedIDs.contains($0.id) }
    }

    private static func normalizedTitle(_ title: String) -> String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func distanceToDisplays(_ frame: CGRect, displays: [CGRect]) -> CGFloat {
        guard !displays.isEmpty else {
            return 0
        }
        return displays.map { display in
            let dx = max(display.minX - frame.midX, 0, frame.midX - display.maxX)
            let dy = max(display.minY - frame.midY, 0, frame.midY - display.maxY)
            return dx * dx + dy * dy
        }.min() ?? 0
    }

    private struct MirrorKey: Hashable {
        let ownerPID: Int32
        let displayName: String
        let width: Int
        let height: Int

        init(_ item: MenuBarItemDescriptor) {
            ownerPID = item.ownerPID
            displayName = item.displayName
            width = Int(item.frame.width.rounded())
            height = Int(item.frame.height.rounded())
        }
    }
}
