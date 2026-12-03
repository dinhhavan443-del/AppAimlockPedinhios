import Foundation
import Security

struct TargetApp: Identifiable, Hashable {
    let id: String
    let name: String
    let short: String
}

/// Truy cập container của app khác (Free Fire) qua entitlement
/// com.apple.mobile.MobileHouseArrest + LSApplicationWorkspace (private API, gọi động).
enum ContainerAccess {

    static let targets: [TargetApp] = [
        TargetApp(id: "com.dts.freefireth",  name: "Free Fire",     short: "FF"),
        TargetApp(id: "com.dts.freefiremax", name: "Free Fire MAX", short: "FF MAX"),
        TargetApp(id: "com.dts.freefiresg",  name: "Free Fire SG",  short: "FF SG")
    ]

    /// App này có thật sự được cấp quyền HouseArrest lúc chạy không
    /// (ký bằng chứng chỉ thường sẽ bị bỏ quyền — cần TrollStore / cert có entitlement).
    static var houseArrestGranted: Bool {
        guard let task = SecTaskCreateFromSelf(nil) else { return false }
        let key = "com.apple.mobile.MobileHouseArrest" as CFString
        let value = SecTaskCopyValueForEntitlement(task, key, nil)
        if let num = value as? NSNumber { return num.boolValue }
        if let str = value as? String { return str == "true" || str == "1" }
        return value != nil
    }

    static var processHasTaskForPid: Bool {
        guard let task = SecTaskCreateFromSelf(nil) else { return false }
        let keys = ["task_for_pid-allow", "com.apple.system-task-ports"]
        for key in keys {
            let v = SecTaskCopyValueForEntitlement(task, key as CFString, nil)
            if let num = v as? NSNumber, num.boolValue { return true }
        }
        return false
    }

    /// Đường dẫn data container của app đích.
    static func dataContainer(bundleID: String) -> String? {
        if let p = viaWorkspace(bundleID: bundleID) { return p }
        if let p = viaProxy(bundleID: bundleID) { return p }
        return nil
    }

    private static func viaWorkspace(bundleID: String) -> String? {
        guard let cls = NSClassFromString("LSApplicationWorkspace") else { return nil }
        let wsSel = NSSelectorFromString("defaultWorkspace")
        let obj = cls as AnyObject
        guard obj.responds(to: wsSel) else { return nil }
        guard let wsUnmanaged = obj.perform(wsSel) else { return nil }
        let ws = wsUnmanaged.takeUnretainedValue() as AnyObject

        let appSel = NSSelectorFromString("applicationsForBundleIdentifier:")
        guard ws.responds(to: appSel),
              let arr = ws.perform(appSel, with: bundleID)?.takeUnretainedValue() as? [AnyObject],
              let proxy = arr.first else { return nil }

        return container(fromProxy: proxy)
    }

    private static func viaProxy(bundleID: String) -> String? {
        guard let cls = NSClassFromString("LSApplicationProxy") else { return nil }
        let sel = NSSelectorFromString("applicationProxyForIdentifier:")
        guard cls.responds(to: sel) else { return nil }
        guard let proxy = (cls as AnyObject).perform(sel, with: bundleID)?.takeUnretainedValue() as AnyObject? else {
            return nil
        }
        return container(fromProxy: proxy)
    }

    private static func container(fromProxy proxy: AnyObject) -> String? {
        for selName in ["dataContainerURL", "containerURL", "bundleContainerURL"] {
            let sel = NSSelectorFromString(selName)
            guard proxy.responds(to: sel) else { continue }
            if let url = proxy.perform(sel)?.takeUnretainedValue() as? URL {
                if FileManager.default.fileExists(atPath: url.path) { return url.path }
            }
            if let s = proxy.perform(sel)?.takeUnretainedValue() as? String, !s.isEmpty {
                if FileManager.default.fileExists(atPath: s) { return s }
            }
        }
        return nil
    }

    static func isInstalled(bundleID: String) -> Bool {
        dataContainer(bundleID: bundleID) != nil
    }
}
