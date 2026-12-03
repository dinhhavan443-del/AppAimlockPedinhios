import SwiftUI

struct DashboardView: View {
    @EnvironmentObject private var engine: AimEngine
    @State private var showInfo = false

    var body: some View {
        ZStack {
            NeonBackground()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 16) {
                    header
                    masterBlock
                    targetCard
                    aimCard
                    visualCard
                    patchCard
                    systemCard
                    footer
                }
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 28)
            }
        }
        .animation(.easeInOut(duration: 0.28), value: engine.armed)
        .sheet(isPresented: $showInfo) { InfoSheet() }
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(Neon.brand.opacity(0.18))
                    .frame(width: 44, height: 44)
                    .overlay(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .strokeBorder(Neon.brand.opacity(0.8), lineWidth: 1)
                    )
                    .neonGlow(Neon.cyan, radius: 10, opacity: 0.5)
                Image(systemName: "scope")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(Neon.cyan)
                    .neonGlow(Neon.cyan, radius: 8, opacity: 0.9)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("PEDINHIOS")
                    .font(.system(size: 17, weight: .heavy, design: .rounded))
                    .tracking(3)
                    .foregroundStyle(Neon.brand)
                    .neonGlow(Neon.purple, radius: 8, opacity: 0.45)
                Text("AIMLOCK · CYBER NEON")
                    .font(.system(size: 9.5, weight: .bold, design: .rounded))
                    .tracking(1.4)
                    .foregroundColor(Neon.textDim)
            }

            Spacer(minLength: 0)

            Button {
                showInfo = true
            } label: {
                Image(systemName: "info.circle")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(Neon.textDim)
                    .padding(6)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: Master

    private var masterBlock: some View {
        VStack(spacing: 14) {
            MasterSwitch(isOn: $engine.armed)

            VStack(spacing: 6) {
                Text(engine.armed ? "AIMLOCK ĐANG BẬT" : "AIMLOCK ĐANG TẮT")
                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                    .tracking(1.6)
                    .foregroundColor(engine.armed ? Neon.cyan : Neon.textDim)
                    .neonGlow(Neon.cyan, radius: engine.armed ? 10 : 0, opacity: 0.6)

                HStack(spacing: 8) {
                    StatusPill(
                        text: engine.payloadStateText,
                        level: engine.bridgeAlive ? .ok : .idle,
                        pulsing: engine.bridgeAlive
                    )
                    StatusPill(
                        text: engine.houseArrestOK ? "QUYỀN OK" : "THIẾU QUYỀN",
                        level: engine.houseArrestOK ? .ok : .warn
                    )
                }
            }
        }
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
    }

    // MARK: Target

    private var targetCard: some View {
        NeonCard(title: "App đích", subtitle: "container đang trỏ tới", icon: "gamecontroller.fill", accent: Neon.purple) {
            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    ForEach(ContainerAccess.targets) { app in
                        let selected = engine.targetID == app.id
                        Button {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                                engine.targetID = app.id
                            }
                        } label: {
                            Text(app.short)
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .tracking(0.8)
                                .foregroundColor(selected ? Neon.black : Neon.textDim)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(
                                    Capsule().fill(selected ? AnyShapeStyle(Neon.brand) : AnyShapeStyle(Color.white.opacity(0.06)))
                                )
                                .overlay(
                                    Capsule().strokeBorder(
                                        selected ? Color.clear : Color.white.opacity(0.12),
                                        lineWidth: 1
                                    )
                                )
                                .neonGlow(Neon.cyan, radius: selected ? 10 : 0, opacity: selected ? 0.5 : 0)
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer(minLength: 0)
                }

                HStack(spacing: 6) {
                    Image(systemName: engine.containerPath == nil ? "exclamationmark.triangle.fill" : "checkmark.seal.fill")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(engine.containerPath == nil ? Neon.warn : Neon.ok)
                    Text(engine.containerPath == nil
                         ? "Chưa mở được container — kiểm tra quyền HouseArrest"
                         : "Đã mở: \(engine.containerPath ?? "")")
                        .font(.system(size: 9.5, weight: .regular, design: .monospaced))
                        .foregroundColor(Neon.textDim)
                        .lineLimit(2)
                        .truncationMode(.middle)
                    Spacer(minLength: 0)
                }
            }
        }
    }

    // MARK: Aim

    private var aimCard: some View {
        NeonCard(title: "Aim Core", subtitle: "khoá mục tiêu", icon: "target", accent: Neon.cyan) {
            VStack(spacing: 12) {
                ToggleRow(title: "Aimlock", detail: "bám mục tiêu trong FOV", icon: "scope",
                          isOn: $engine.aimOn, accent: Neon.cyan, disabled: !engine.armed)

                ToggleRow(title: "Auto Trigger", detail: "tự khai hoả khi khoá", icon: "bolt.fill",
                          isOn: $engine.triggerOn, accent: Neon.magenta, disabled: !engine.armed)

                ToggleRow(title: "No Recoil", detail: "giảm giật khi bắn", icon: "waveform.path",
                          isOn: $engine.noRecoil, accent: Neon.purple, disabled: !engine.armed)

                Divider().overlay(Neon.cardStroke)

                TuneRow(title: "FOV", unit: " px", value: $engine.fov, range: 40...400, step: 5, accent: Neon.cyan)
                TuneRow(title: "Smooth", unit: "%", value: Binding(
                    get: { engine.smooth * 100 },
                    set: { engine.smooth = $0 / 100 }
                ), range: 5...100, step: 1, accent: Neon.purple)
                TuneRow(title: "Prediction", unit: "%", value: Binding(
                    get: { engine.prediction * 100 },
                    set: { engine.prediction = $0 / 100 }
                ), range: 0...100, step: 1, accent: Neon.magenta)
                TuneRow(title: "Khoảng cách tối đa", unit: " m", value: $engine.maxDistance, range: 20...300, step: 5, accent: Neon.cyan)

                HStack(spacing: 8) {
                    smallPicker(title: "Điểm ngắm", options: ["Đầu", "Ngực", "Gần tâm"], selection: $engine.targetMode)
                    smallPicker(title: "Ưu tiên", options: ["Gần nhất", "Máu thấp"], selection: $engine.priority)
                }
            }
        }
    }

    // MARK: Visual

    private var visualCard: some View {
        NeonCard(title: "Visual", subtitle: "ESP / radar", icon: "eye.fill", accent: Neon.magenta) {
            VStack(spacing: 10) {
                ToggleRow(title: "ESP", detail: "vẽ khung địch", icon: "rectangle.dashed",
                          isOn: $engine.espOn, accent: Neon.magenta, disabled: !engine.armed)
                ToggleRow(title: "Khung box", detail: "viền quanh địch", icon: "square.dashed",
                          isOn: $engine.espBox, accent: Neon.cyan, disabled: !engine.espOn)
                ToggleRow(title: "Đường chỉ", detail: "line tới địch", icon: "line.diagonal",
                          isOn: $engine.espLine, accent: Neon.purple, disabled: !engine.espOn)
                ToggleRow(title: "Máu + Khoảng cách", detail: "hiện chỉ số", icon: "heart.text.square",
                          isOn: $engine.espHealth, accent: Neon.ok, disabled: !engine.espOn)
                ToggleRow(title: "Radar", detail: "vị trí quanh bạn", icon: "location.north.circle",
                          isOn: $engine.radar, accent: Neon.cyan, disabled: !engine.armed)
            }
        }
    }

    // MARK: Patch 3105

    private var patchCard: some View {
        NeonCard(title: "Patch 3105", subtitle: "thay asset trong container game", icon: "shippingbox.fill", accent: Neon.warn) {
            VStack(spacing: 10) {
                if engine.targetPatches.isEmpty {
                    HStack(spacing: 6) {
                        Image(systemName: "tray")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(Neon.textDim)
                        Text("Không có gói nào cho \(engine.targetName)")
                            .font(.system(size: 10.5, weight: .regular, design: .rounded))
                            .foregroundColor(Neon.textDim)
                        Spacer(minLength: 0)
                    }
                } else {
                    ForEach(engine.targetPatches) { pkg in
                        let applied = engine.appliedPatchID == pkg.id
                        HStack(spacing: 9) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(pkg.name)
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundColor(Neon.text)
                                Text("\(pkg.author) · \(pkg.rules(for: engine.targetID).first?.sizeText ?? "—")")
                                    .font(.system(size: 9.5, weight: .regular, design: .monospaced))
                                    .foregroundColor(Neon.textDim)
                            }
                            Spacer(minLength: 6)

                            Button {
                                withAnimation(.easeInOut(duration: 0.2)) { engine.applyPatch(pkg) }
                            } label: {
                                Text(applied ? "ĐANG DÙNG" : "ÁP")
                                    .font(.system(size: 10, weight: .heavy, design: .rounded))
                                    .tracking(0.8)
                                    .foregroundColor(applied ? Neon.black : Neon.warn)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(
                                        Capsule().fill(applied ? AnyShapeStyle(Neon.ok) : AnyShapeStyle(Neon.warn.opacity(0.14)))
                                    )
                                    .overlay(
                                        Capsule().strokeBorder(applied ? Color.clear : Neon.warn.opacity(0.45), lineWidth: 1)
                                    )
                                    .neonGlow(Neon.warn, radius: applied ? 0 : 8, opacity: 0.35)
                            }
                            .buttonStyle(.plain)
                            .disabled(engine.containerPath == nil)
                        }
                        .padding(.vertical, 3)
                    }

                    Divider().overlay(Neon.cardStroke)

                    HStack(spacing: 10) {
                        NeonButton(title: "Khôi phục gốc", icon: "arrow.uturn.backward", tint: Neon.purple) {
                            withAnimation(.easeInOut(duration: 0.2)) { engine.restorePatches() }
                        }
                        NeonButton(title: "Kiểm tra", icon: "checkmark.shield.fill", tint: Neon.cyan) {
                            engine.refreshPatchStatus()
                        }
                    }
                }

                if !engine.patchMessage.isEmpty {
                    Text(engine.patchMessage)
                        .font(.system(size: 10, weight: .regular, design: .rounded))
                        .foregroundColor(Neon.textDim)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    // MARK: System

    private var systemCard: some View {
        NeonCard(title: "Hệ thống", subtitle: "quyền & cầu nối", icon: "cpu", accent: Neon.ok) {
            VStack(spacing: 9) {
                statusLine("MobileHouseArrest", engine.houseArrestOK ? "đã cấp" : "chưa cấp", engine.houseArrestOK)
                statusLine("task_for_pid", engine.taskForPidOK ? "đã cấp" : "chưa cấp", engine.taskForPidOK)
                statusLine("Kernel R/W (3105)", "cần module exploit", false)
                statusLine("Payload trong game", engine.bridgeAlive ? "đang chạy" : "chưa thấy", engine.bridgeAlive)
                if let lastPush = engine.lastPush {
                    statusLine("Đẩy cấu hình", lastPush.formatted(date: .omitted, time: .standard), true)
                }
                if !engine.lastMessage.isEmpty {
                    Text(engine.lastMessage)
                        .font(.system(size: 10, weight: .regular, design: .rounded))
                        .foregroundColor(Neon.textDim)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                HStack(spacing: 10) {
                    NeonButton(title: "Đẩy lại", icon: "arrow.up.circle.fill", tint: Neon.cyan) {
                        engine.refreshEnvironment()
                        engine.pushNow()
                    }
                    NeonButton(title: "Mặc định", icon: "arrow.counterclockwise", tint: Neon.purple) {
                        engine.resetToDefault()
                    }
                }
                .padding(.top, 4)
            }
        }
    }

    private var footer: some View {
        VStack(spacing: 4) {
            Text("PEDINHIOS AIMLOCK v1.0")
                .font(.system(size: 9.5, weight: .bold, design: .rounded))
                .tracking(1.6)
                .foregroundColor(Neon.textDim)
            Text("Cấu hình được ghi vào container của game · payload đọc lại và áp dụng")
                .font(.system(size: 9, weight: .regular, design: .rounded))
                .foregroundColor(Color.white.opacity(0.28))
                .multilineTextAlignment(.center)
        }
        .padding(.top, 4)
    }

    // MARK: Helpers

    private func statusLine(_ title: String, _ value: String, _ good: Bool) -> some View {
        HStack(spacing: 8) {
            Circle()
                .fill(good ? Neon.ok : Neon.textDim.opacity(0.6))
                .frame(width: 5, height: 5)
            Text(title)
                .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                .foregroundColor(Neon.text.opacity(0.86))
            Spacer(minLength: 6)
            Text(value)
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundColor(good ? Neon.ok : Neon.textDim)
        }
    }

    private func smallPicker(title: String, options: [String], selection: Binding<Int>) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title.uppercased())
                .font(.system(size: 8.5, weight: .bold, design: .rounded))
                .tracking(1.2)
                .foregroundColor(Neon.textDim)
            HStack(spacing: 4) {
                ForEach(Array(options.enumerated()), id: \.offset) { idx, name in
                    let active = selection.wrappedValue == idx
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) { selection.wrappedValue = idx }
                    } label: {
                        Text(name)
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                            .foregroundColor(active ? Neon.black : Neon.textDim)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .background(
                                Capsule().fill(active ? AnyShapeStyle(Neon.brand) : AnyShapeStyle(Color.white.opacity(0.06)))
                            )
                    }
                    .buttonStyle(.plain)
                }
                Spacer(minLength: 0)
            }
        }
    }
}

struct NeonButton: View {
    var title: String
    var icon: String
    var tint: Color
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 11, weight: .bold))
                Text(title).font(.system(size: 11.5, weight: .bold, design: .rounded))
            }
            .foregroundColor(tint)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(tint.opacity(0.10), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(tint.opacity(0.45), lineWidth: 1)
            )
            .neonGlow(tint, radius: 8, opacity: 0.28)
        }
        .buttonStyle(.plain)
    }
}

struct InfoSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            NeonBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("PEDINHIOS AIMLOCK")
                            .font(.system(size: 15, weight: .heavy, design: .rounded))
                            .tracking(2)
                            .foregroundStyle(Neon.brand)
                        Spacer()
                        Button { dismiss() } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(Neon.textDim)
                                .font(.system(size: 19))
                        }
                        .buttonStyle(.plain)
                    }

                    info("1. Cách hoạt động",
                         "App này là bảng điều khiển. Nó mở container của game bằng quyền MobileHouseArrest, ghi cấu hình aimlock.json vào Documents/Pedinhios, payload nằm trong game đọc file đó rồi áp dụng.")
                    info("2. Cần payload trong game",
                         "Muốn khoá tâm thật sự thì phải có dylib nạp vào Free Fire và bộ offset bộ nhớ đúng với phiên bản game. Thiếu offset thì chỉ có giao diện, không có aim.")
                    info("3. Patch 3105",
                         "Gói .3105 là một project patch: giải mã AES-256-GCM ra danh sách rule, mỗi rule thay 1 file trong container game (ví dụ assetindexer của avatar). App tự sao lưu bản gốc trước khi ghi, bấm 'Khôi phục gốc' là trả lại như cũ.")
                    info("4. Ký app",
                         "Build ra ipa chưa ký. Ký bằng TrollStore (giữ entitlement) hoặc cert riêng. Nếu quyền HouseArrest bị bỏ, container sẽ không mở được.")
                    Spacer(minLength: 12)
                    Text("v1.1 · patch 3105 + aim panel")
                        .font(.system(size: 9.5, design: .monospaced))
                        .foregroundColor(Neon.textDim)
                }
                .padding(20)
            }
        }
    }

    private func info(_ title: String, _ body: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(Neon.cyan)
            Text(body)
                .font(.system(size: 11.5, weight: .regular, design: .rounded))
                .foregroundColor(Neon.text.opacity(0.78))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Neon.cardFill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Neon.cardStroke, lineWidth: 1)
        )
    }
}
