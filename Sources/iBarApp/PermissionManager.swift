import AppKit
import ApplicationServices
import CoreGraphics

@MainActor
final class PermissionManager: ObservableObject {
    @Published private(set) var hasAccessibilityPermission = AXIsProcessTrusted()
    @Published private(set) var hasScreenRecordingPermission = CGPreflightScreenCaptureAccess()
    @Published private(set) var competingManagerName: String?

    init() {
        detectCompetingManager()
    }

    func refresh() {
        hasAccessibilityPermission = AXIsProcessTrusted()
        hasScreenRecordingPermission = CGPreflightScreenCaptureAccess()
        detectCompetingManager()
    }

    func requestAccessibilityPermission() {
        let options = [
            kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true,
        ] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
        refreshLater()
    }

    func requestScreenRecordingPermission() {
        _ = CGRequestScreenCaptureAccess()
        refreshLater()
    }

    func openAccessibilitySettings() {
        openSystemSettings(anchor: "Privacy_Accessibility")
    }

    func openScreenRecordingSettings() {
        openSystemSettings(anchor: "Privacy_ScreenCapture")
    }

    private func refreshLater() {
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 700_000_000)
            self?.refresh()
        }
    }

    private func openSystemSettings(anchor: String) {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(anchor)") else {
            return
        }
        NSWorkspace.shared.open(url)
    }

    private func detectCompetingManager() {
        let knownManagers: [String: String] = [
            "cn.better365.iBar": "已安装的 iBar",
            "com.jordanbaird.Ice": "Ice",
            "com.dwarvesv.minimalbar": "Hidden Bar",
            "com.surteesstudios.Bartender": "Bartender",
        ]
        competingManagerName = NSWorkspace.shared.runningApplications.lazy.compactMap { app in
            guard let identifier = app.bundleIdentifier else {
                return nil
            }
            return knownManagers[identifier]
        }.first
    }
}
