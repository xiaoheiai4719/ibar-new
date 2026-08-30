import Foundation
import iBarKit

struct MenuBarSpacingManager {
    private let keys = ["NSStatusItemSpacing", "NSStatusItemSelectionPadding"]

    func apply(_ spacing: MenuBarSpacing) throws {
        if let spacingValue = spacing.spacingValue,
           let paddingValue = spacing.selectionPaddingValue {
            try write(value: spacingValue, for: keys[0])
            try write(value: paddingValue, for: keys[1])
        } else {
            for key in keys {
                try deleteIfPresent(key: key)
            }
        }
    }

    private func write(value: Int, for key: String) throws {
        try runDefaults(arguments: [
            "-currentHost", "write", "-globalDomain", key, "-int", String(value),
        ], allowsMissingKey: false)
    }

    private func deleteIfPresent(key: String) throws {
        try runDefaults(arguments: [
            "-currentHost", "delete", "-globalDomain", key,
        ], allowsMissingKey: true)
    }

    private func runDefaults(arguments: [String], allowsMissingKey: Bool) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/defaults")
        process.arguments = arguments
        let errorPipe = Pipe()
        process.standardOutput = FileHandle.nullDevice
        process.standardError = errorPipe
        try process.run()
        process.waitUntilExit()

        let data = errorPipe.fileHandleForReading.readDataToEndOfFile()
        let message = String(decoding: data, as: UTF8.self)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if process.terminationStatus == 0 {
            return
        }
        if allowsMissingKey,
           message.localizedCaseInsensitiveContains("does not exist") ||
           message.localizedCaseInsensitiveContains("not found") {
            return
        }
        throw MenuBarSpacingError.commandFailed(message)
    }
}

enum MenuBarSpacingError: LocalizedError {
    case commandFailed(String)

    var errorDescription: String? {
        switch self {
        case .commandFailed(let detail):
            return detail.isEmpty ? "写入菜单栏间隙设置失败。" : "写入菜单栏间隙设置失败：\(detail)"
        }
    }
}
