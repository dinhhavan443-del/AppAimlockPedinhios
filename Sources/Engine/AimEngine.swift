import Foundation
import Combine

@MainActor
final class AimEngine: ObservableObject {

    // MARK: Trạng thái môi trường
    @Published private(set) var houseArrestOK = false
    @Published private(set) var taskForPidOK = false
    @Published private(set) var containerPath: String?
    @Published private(set) var containerChecked = false
    @Published private(set) var heartbeatAge: TimeInterval?
    @Published private(set) var heartbeat: BridgeHeartbeat?
    @Published var lastMessage: String = ""
    @Published var lastPush: Date?

    // MARK: Lựa chọn app đích
    @Published var targetID: String = ContainerAccess.targets[0].id {
        didSet { reloadContainer() }
    }

    // MARK: Công tắc
    @Published var armed = false { didSet { schedulePush() } }
    @Published var aimOn = false { didSet { schedulePush() } }
    @Published var triggerOn = false { didSet { schedulePush() } }
    @Published var espOn = false { didSet { schedulePush() } }
    @Published var noRecoil = false { didSet { schedulePush() } }

    // MARK: Tinh chỉnh
    @Published var fov: Double = 140       { didSet { schedulePush() } }
    @Published var smooth: Double = 0.35   { didSet { schedulePush() } }
    @Published var prediction: Double = 0.20 { didSet { schedulePush() } }
    @Published var maxDistance: Double = 120 { didSet { schedulePush() } }
    @Published var targetMode: Int = 0     { didSet { schedulePush() } }
    @Published var priority: Int = 0       { didSet { schedulePush() } }

    // MARK: Visual
    @Published var espBox = true           { didSet { schedulePush() } }
    @Published var espLine = false         { didSet { schedulePush() } }
    @Published var espHealth = true        { didSet { schedulePush() } }
    @Published var espDistance = true      { didSet { schedulePush() } }
    @Published var radar = false           { didSet { schedulePush() } }

    // MARK: Patch 3105
    @Published private(set) var patches: [PatchPackage] = []
    @Published private(set) var appliedPatchID: String?
    @Published var patchMessage: String = ""

    private var pushWork: DispatchWorkItem?
    private var timer: Timer?

    init() {
        refreshEnvironment()
        loadPatches()
        startTicking()
    }

    // MARK: Patch 3105 — nạp / áp dụng / khôi phục

    func loadPatches() {
        patches = Patch3105Codec.bundled()
        refreshPatchStatus()
        if patches.isEmpty && patchMessage.isEmpty {
            patchMessage = "Chưa có gói .3105 nào trong app"
        }
    }

    func refreshPatchStatus() {
        guard let container = containerPath else {
            appliedPatchID = nil
            return
        }
        appliedPatchID = patches.first(where: { $0.bundleIDs.contains(targetID) && PatchApplier.isApplied($0, container: container) })?.id
    }

    private func patchesForTarget() -> [PatchPackage] {
        patches.filter { $0.bundleIDs.contains(targetID) }
    }

    var targetPatches: [PatchPackage] { patchesForTarget() }

    func applyPatch(_ pkg: PatchPackage) {
        guard let container = containerPath else {
            patchMessage = "Chưa mở được container \(targetName)"
            return
        }
        do {
            let n = try PatchApplier.apply(pkg, bundleID: targetID, container: container)
            patchMessage = "Đã áp \(pkg.name) · \(n) file (có backup)"
            refreshPatchStatus()
        } catch {
            patchMessage = (error as? Patch3105Error)?.errorDescription ?? "Áp patch thất bại"
        }
    }

    func restorePatches() {
        guard let container = containerPath else {
            patchMessage = "Chưa mở được container \(targetName)"
            return
        }
        let n = PatchApplier.restoreAll(container: container)
        patchMessage = n > 0 ? "Đã khôi phục \(n) file gốc" : "Không có bản backup để khôi phục"
        refreshPatchStatus()
    }

    var targetName: String {
        ContainerAccess.targets.first(where: { $0.id == targetID })?.name ?? "—"
    }

    var bridgeAlive: Bool {
        guard let age = heartbeatAge else { return false }
        return age < 12
    }

    var payloadStateText: String {
        if bridgeAlive, let hb = heartbeat, hb.matchActive { return "TRONG TRẬN" }
        if bridgeAlive { return "PAYLOAD SỐNG" }
        return "CHƯA KẾT NỐI"
    }

    // MARK: Môi trường

    func refreshEnvironment() {
        houseArrestOK = ContainerAccess.houseArrestGranted
        taskForPidOK = ContainerAccess.processHasTaskForPid
        reloadContainer()
    }

    private func reloadContainer() {
        let path = ContainerAccess.dataContainer(bundleID: targetID)
        containerPath = path
        containerChecked = true
        heartbeat = nil
        heartbeatAge = nil
        if path != nil {
            lastMessage = "Đã mở container \(targetName)"
            pollHeartbeat()
            refreshPatchStatus()
            if armed { pushNow() }
        } else {
            lastMessage = "Không thấy \(targetName) trên máy"
        }
    }

    // MARK: Đẩy cấu hình

    private func schedulePush() {
        pushWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            Task { @MainActor in self?.pushNow() }
        }
        pushWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: work)
    }

    func pushNow() {
        guard let container = containerPath else { return }
        var cfg = AimConfig()
        cfg.armed = armed
        cfg.aimOn = armed && aimOn
        cfg.triggerOn = armed && triggerOn
        cfg.fovRadius = fov
        cfg.smooth = min(max(smooth, 0.05), 1.0)
        cfg.prediction = prediction
        cfg.maxDistance = maxDistance
        cfg.targetMode = targetMode
        cfg.priority = priority

        cfg.espOn = armed && espOn
        cfg.espBox = espBox
        cfg.espLine = espLine
        cfg.espHealth = espHealth
        cfg.espDistance = espDistance
        cfg.radar = armed && radar

        cfg.noRecoil = armed && noRecoil
        cfg.noSpread = armed && noRecoil
        cfg.rapidFire = armed && triggerOn
        cfg.fastReload = armed && triggerOn

        do {
            try BridgeIO.write(cfg, container: container)
            lastPush = Date()
        } catch {
            lastMessage = "Ghi cấu hình thất bại"
        }
    }

    // MARK: Heartbeat

    func pollHeartbeat() {
        guard let container = containerPath else { return }
        let hb = BridgeIO.readHeartbeat(container: container)
        heartbeat = hb
        heartbeatAge = BridgeIO.heartbeatAge(container: container)
    }

    private func startTicking() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.pollHeartbeat()
            }
        }
    }

    func resetToDefault() {
        armed = false
        aimOn = false
        triggerOn = false
        espOn = false
        radar = false
        noRecoil = false
        fov = 140
        smooth = 0.35
        prediction = 0.20
        maxDistance = 120
        targetMode = 0
        priority = 0
        espBox = true
        espLine = false
        espHealth = true
        espDistance = true
        lastMessage = "Đã đưa về mặc định"
    }
}
