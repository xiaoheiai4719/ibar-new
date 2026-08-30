public enum DividerExpansionPolicy {
    public static func isExpanded(
        mode: MenuBarMode,
        revealState: RevealState,
        section: MenuBarSection,
        isLayoutInspectionActive: Bool
    ) -> Bool {
        let stateExpansion = SectionStateMachine(state: revealState)
            .dividerIsExpanded(for: section)
        if isLayoutInspectionActive {
            return stateExpansion
        }
        return mode == .aggregate || stateExpansion
    }
}
