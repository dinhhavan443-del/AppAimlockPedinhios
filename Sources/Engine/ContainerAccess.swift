import Foundation

struct TargetApp: Identifiable, Hashable {
    let id: String
    let name: String
    let short: String
}

/// Trình quản lý đích hiển thị trong giao diện.
/// iOS không cho ứng dụng thông thường đọc/ghi container riêng của ứng dụng khác.
/// Phiên bản này chỉ trả về thư mục Documents của chính ứng dụng.
enum ContainerAccess {

    static let targets: [TargetApp] = [
        TargetApp(id: "com.dts.freefireth", name: "Free Fire", short: "FF"),
        TargetApp(id: "com.dts.freefiremax", name: "Free Fire MAX", short: "FF MAX"),
        TargetApp(id: "com.dts.freefiresg", name: "Free Fire SG", short: "FF SG")
    ]

    /// Không kiểm tra entitlement private/đặc quyền.
    static var houseArrestGranted: Bool { false }
    static var processHasTaskForPid: Bool { false }

    /// Chỉ trả về container của app hiện tại; bundle ID ứng dụng khác sẽ bị từ chối.
    static func dataContainer(bundleID: String) -> String? {
        guard let ownBundleID = Bundle.main.bundleIdentifier,
              bundleID == ownBundleID else { return nil }
        return FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?.path
    }

    /// Chỉ xác nhận app hiện tại; không dò container ứng dụng khác bằng API private.
    static func isInstalled(bundleID: String) -> Bool {
        guard let ownBundleID = Bundle.main.bundleIdentifier else { return false }
        return bundleID == ownBundleID
    }
}
