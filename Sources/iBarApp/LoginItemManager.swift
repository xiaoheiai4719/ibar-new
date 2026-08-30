import Foundation
import ServiceManagement

@MainActor
final class LoginItemManager {
    func setEnabled(_ enabled: Bool) throws {
        guard Bundle.main.bundleURL.pathExtension == "app" else {
            throw LoginItemError.requiresApplicationBundle
        }
        if enabled {
            if SMAppService.mainApp.status != .enabled {
                try SMAppService.mainApp.register()
            }
        } else if SMAppService.mainApp.status == .enabled {
            try SMAppService.mainApp.unregister()
        }
    }

    var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }
}

enum LoginItemError: LocalizedError {
    case requiresApplicationBundle

    var errorDescription: String? {
        "登录启动只能在打包后的 ibar_new.app 中设置，请先运行 Scripts/build_app.sh。"
    }
}
