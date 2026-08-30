import CoreGraphics
import Foundation

enum ProbeError: Error, CustomStringConvertible {
    case invalidArguments
    case missingWindow(String)
    case invalidWidth(String, Double)
    case invalidAggregateFrame(CGRect)
    case invalidSettingsFrame(CGRect)
    case settingsOutsideDisplay(window: CGRect, display: CGRect)

    var description: String {
        switch self {
        case .invalidArguments:
            return "usage: RuntimeProbe post <notification> | RuntimeProbe inspect <pid> <collapsed|hidden|all|aggregate|settings>"
        case .missingWindow(let name):
            return "missing window: \(name)"
        case .invalidWidth(let name, let width):
            return "unexpected width for \(name): \(width)"
        case .invalidAggregateFrame(let frame):
            return "unexpected aggregate panel frame: \(frame)"
        case .invalidSettingsFrame(let frame):
            return "unexpected settings window frame: \(frame)"
        case .settingsOutsideDisplay(let window, let display):
            return "settings window \(window) extends beyond display \(display)"
        }
    }
}

func windows(for pid: Int32) -> [[String: Any]] {
    guard let values = CGWindowListCopyWindowInfo(.optionAll, kCGNullWindowID) as? [[String: Any]] else {
        return []
    }
    return values.filter { ($0[kCGWindowOwnerPID as String] as? Int32) == pid }
}

func frame(of window: [String: Any]) -> CGRect? {
    guard let dictionary = window[kCGWindowBounds as String] as? [String: Any] else {
        return nil
    }
    return CGRect(dictionaryRepresentation: dictionary as CFDictionary)
}

func namedFrame(_ name: String, in windows: [[String: Any]]) throws -> CGRect {
    let frames = windows
        .filter { ($0[kCGWindowName as String] as? String) == name }
        .compactMap(frame(of:))
    guard let frame = frames.max(by: { $0.width * $0.height < $1.width * $1.height }) else {
        throw ProbeError.missingWindow(name)
    }
    return frame
}

func displayFrame(containing frame: CGRect) -> CGRect? {
    var displays = [CGDirectDisplayID](repeating: 0, count: 16)
    var count: UInt32 = 0
    guard CGGetActiveDisplayList(UInt32(displays.count), &displays, &count) == .success else {
        return nil
    }
    return displays.prefix(Int(count))
        .map(CGDisplayBounds)
        .first(where: { $0.intersects(frame) })
}

func inspect(pid: Int32, mode: String) throws {
    let values = windows(for: pid)
    let hidden = try namedFrame("ibar_new.HiddenDivider", in: values)
    let always = try namedFrame("ibar_new.AlwaysHiddenDivider", in: values)

    switch mode {
    case "collapsed":
        guard hidden.width > 1_000 else {
            throw ProbeError.invalidWidth("hidden divider", hidden.width)
        }
        guard always.width > 1_000 else {
            throw ProbeError.invalidWidth("always-hidden divider", always.width)
        }
    case "hidden":
        guard hidden.width < 100 else {
            throw ProbeError.invalidWidth("hidden divider", hidden.width)
        }
        guard always.width > 1_000 else {
            throw ProbeError.invalidWidth("always-hidden divider", always.width)
        }
    case "all":
        guard hidden.width < 100 else {
            throw ProbeError.invalidWidth("hidden divider", hidden.width)
        }
        guard always.width < 100 else {
            throw ProbeError.invalidWidth("always-hidden divider", always.width)
        }
    case "aggregate":
        let aggregate = try namedFrame("ibar_new 聚合显示条", in: values)
        guard aggregate.width >= 150, aggregate.height >= 42 else {
            throw ProbeError.invalidAggregateFrame(aggregate)
        }
        guard hidden.width > 1_000 else {
            throw ProbeError.invalidWidth("hidden divider", hidden.width)
        }
        guard always.width > 1_000 else {
            throw ProbeError.invalidWidth("always-hidden divider", always.width)
        }
    case "settings":
        let settings = try namedFrame("ibar_new 偏好设置", in: values)
        guard settings.width >= 600, settings.height >= 450 else {
            throw ProbeError.invalidSettingsFrame(settings)
        }
        if let display = displayFrame(containing: settings), !display.contains(settings) {
            throw ProbeError.settingsOutsideDisplay(window: settings, display: display)
        }
        guard hidden.width > 1_000 else {
            throw ProbeError.invalidWidth("hidden divider", hidden.width)
        }
        guard always.width > 1_000 else {
            throw ProbeError.invalidWidth("always-hidden divider", always.width)
        }
    default:
        throw ProbeError.invalidArguments
    }

    print("PASS \(mode): hidden=\(Int(hidden.width)) alwaysHidden=\(Int(always.width))")
}

do {
    let arguments = CommandLine.arguments
    guard arguments.count >= 3 else {
        throw ProbeError.invalidArguments
    }

    switch arguments[1] {
    case "post":
        DistributedNotificationCenter.default().postNotificationName(
            Notification.Name(arguments[2]),
            object: nil,
            userInfo: nil,
            deliverImmediately: true
        )
    case "inspect":
        guard arguments.count == 4, let pid = Int32(arguments[2]) else {
            throw ProbeError.invalidArguments
        }
        try inspect(pid: pid, mode: arguments[3])
    default:
        throw ProbeError.invalidArguments
    }
} catch {
    FileHandle.standardError.write(Data("FAIL: \(error)\n".utf8))
    exit(1)
}
