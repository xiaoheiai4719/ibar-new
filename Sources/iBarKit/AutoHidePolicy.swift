import Foundation

public enum AutoHidePolicy {
    public static func deadline(after interactionDate: Date, settings: AppSettings) -> Date? {
        guard settings.autoHideEnabled, settings.revealState != .collapsed else {
            return nil
        }
        return interactionDate.addingTimeInterval(max(0.5, settings.autoHideDelay))
    }
}
