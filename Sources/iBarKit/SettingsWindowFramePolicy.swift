import CoreGraphics

public enum SettingsWindowFramePolicy {
    public static func frame(
        preferredWindowSize: CGSize,
        visibleFrame: CGRect,
        margin: CGFloat = 12
    ) -> CGRect {
        let availableWidth = max(0, visibleFrame.width - margin * 2)
        let availableHeight = max(0, visibleFrame.height - margin * 2)
        let width = min(preferredWindowSize.width, availableWidth)
        let height = min(preferredWindowSize.height, availableHeight)

        return CGRect(
            x: visibleFrame.midX - width / 2,
            y: visibleFrame.midY - height / 2,
            width: width,
            height: height
        )
    }
}
