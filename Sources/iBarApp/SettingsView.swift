import AppKit
import SwiftUI
import iBarKit

struct SettingsView: View {
    @ObservedObject var settingsStore: AppSettingsStore
    @ObservedObject var permissionManager: PermissionManager
    @ObservedObject var layoutViewModel: LayoutViewModel
    let hotKeyError: () -> String?
    let setLaunchAtLogin: (Bool) -> Void
    let setMenuBarSpacing: (MenuBarSpacing) -> Void
    let completeInitialLayout: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            if !settingsStore.settings.hasCompletedInitialLayout {
                HStack(spacing: 10) {
                    Image(systemName: "hand.draw.fill")
                    VStack(alignment: .leading, spacing: 2) {
                        Text("首次布局：当前保持全部图标可见")
                            .font(.headline)
                        Text("在“菜单栏布局”中完成分类后再收起，避免现有图标意外消失。")
                            .font(.caption)
                    }
                    Spacer()
                    Button("完成布局并收起", action: completeInitialLayout)
                        .buttonStyle(.borderedProminent)
                }
                .padding(10)
                .background(.blue.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
            }
            if let manager = permissionManager.competingManagerName {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                    Text("检测到 \(manager) 正在运行。两个菜单栏管理器会互相干扰，请只保留一个运行。")
                    Spacer()
                }
                .foregroundStyle(.orange)
                .padding(10)
                .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
            }
            TabView {
                generalPane
                    .tabItem { Label("通用", systemImage: "gearshape") }
                layoutPane
                    .tabItem { Label("菜单栏布局", systemImage: "menubar.rectangle") }
                permissionPane
                    .tabItem { Label("权限", systemImage: "lock.shield") }
            }
        }
        .padding(18)
        .frame(
            minWidth: 560,
            idealWidth: 720,
            maxWidth: .infinity,
            minHeight: 420,
            idealHeight: 520,
            maxHeight: .infinity
        )
        .alert(
            "操作未完成",
            isPresented: Binding(
                get: { layoutViewModel.errorMessage != nil },
                set: { if !$0 { layoutViewModel.errorMessage = nil } }
            )
        ) {
            Button("好", role: .cancel) {
                layoutViewModel.errorMessage = nil
            }
        } message: {
            Text(layoutViewModel.errorMessage ?? "未知错误")
        }
    }

    private var generalPane: some View {
        Form {
            Section("工作模式") {
                Picker("当前模式", selection: modeBinding) {
                    Text("悬浮聚合栏（推荐）").tag(MenuBarMode.aggregate)
                    Text("菜单栏原位展开").tag(MenuBarMode.normal)
                }
                Text(settingsStore.settings.mode == .normal
                    ? "点击 ibar_new 图标，在系统菜单栏原位置展开或收起图标。"
                    : "点击 ibar_new 图标，在菜单栏下方集中展示隐藏图标；再次点击或点击外部关闭。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("显示") {
                Picker("ibar_new 图标", selection: iconStyleBinding) {
                    Text("胶囊").tag(MenuBarIconStyle.capsule)
                    Text("双箭头").tag(MenuBarIconStyle.chevrons)
                    Text("圆点").tag(MenuBarIconStyle.dot)
                    Text("透明").tag(MenuBarIconStyle.transparent)
                }
                Toggle("展开时显示区域分隔符", isOn: showDividersBinding)
                Picker("菜单栏图标间隙", selection: spacingBinding) {
                    Text("默认间隙").tag(MenuBarSpacing.systemDefault)
                    Text("较小间隙").tag(MenuBarSpacing.compact)
                    Text("小间隙").tag(MenuBarSpacing.small)
                    Text("无间隙").tag(MenuBarSpacing.none)
                }
                Text("间隙设置写入当前用户配置，可能需要重启电脑后完全生效。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("自动收起") {
                Toggle("自动收起隐藏图标", isOn: autoHideBinding)
                HStack {
                    Text("延迟")
                    Slider(value: autoHideDelayBinding, in: 1...30, step: 1)
                    Text("\(Int(settingsStore.settings.autoHideDelay)) 秒")
                        .monospacedDigit()
                        .frame(width: 48, alignment: .trailing)
                }
                .disabled(!settingsStore.settings.autoHideEnabled)
            }

            Section("快捷操作") {
                Toggle("点击菜单栏右侧空白处展开", isOn: menuBarClickBinding)
                Toggle("光标停留在菜单栏时展开", isOn: hoverBinding)
                Toggle("启用全局快捷键", isOn: hotKeyEnabledBinding)
                Picker("显示/隐藏快捷键", selection: hotKeyPresetBinding) {
                    ForEach(HotKeyConfiguration.presets, id: \.displayName) { preset in
                        Text(preset.displayName).tag(preset.displayName)
                    }
                }
                .disabled(!settingsStore.settings.hotKey.enabled)
                if let error = hotKeyError() {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }

            Section("启动") {
                Toggle("登录时自动启动", isOn: Binding(
                    get: { settingsStore.settings.launchAtLogin },
                    set: { setLaunchAtLogin($0) }
                ))
            }
        }
        .formStyle(.grouped)
    }

    private var layoutPane: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("菜单栏布局")
                        .font(.title2.bold())
                    Text("可用下拉菜单分类，也可按住 Command 在菜单栏中直接拖动图标跨越分隔符。")
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    layoutViewModel.refresh()
                } label: {
                    Label("刷新图标", systemImage: "arrow.clockwise")
                }
                .disabled(layoutViewModel.isWorking)
            }

            if !permissionManager.hasAccessibilityPermission {
                Label("需要辅助功能权限后才能使用分类下拉和自动排序。", systemImage: "exclamationmark.shield.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
            if !permissionManager.hasScreenRecordingPermission {
                Label("未授予屏幕录制权限，部分系统项目只能显示拥有者名称。", systemImage: "eye.slash")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if layoutViewModel.items.isEmpty && !layoutViewModel.isWorking {
                VStack(spacing: 10) {
                    Image(systemName: "menubar.rectangle")
                        .font(.system(size: 34))
                        .foregroundStyle(.secondary)
                    Text("尚未读取到图标")
                        .font(.headline)
                    Text("点击“刷新图标”；若名称不可见，请授予屏幕录制权限。")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(layoutViewModel.items) { item in
                    HStack(spacing: 10) {
                        menuBarItemIcon(for: item)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.displayName)
                            Text(item.ownerName)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Picker("分类", selection: sectionBinding(for: item)) {
                            Text("始终显示").tag(MenuBarSection.visible)
                            Text("隐藏").tag(MenuBarSection.hidden)
                            Text("始终隐藏").tag(MenuBarSection.alwaysHidden)
                        }
                        .labelsHidden()
                        .frame(width: 130)
                        .disabled(
                            !item.isMovable ||
                            layoutViewModel.isWorking ||
                            !permissionManager.hasAccessibilityPermission
                        )
                    }
                    .padding(.vertical, 3)
                }
                .overlay {
                    if layoutViewModel.isWorking {
                        ProgressView()
                            .controlSize(.large)
                    }
                }
            }
        }
        .onAppear {
            layoutViewModel.refresh()
        }
    }

    @ViewBuilder
    private func menuBarItemIcon(for item: MenuBarItemDescriptor) -> some View {
        ZStack(alignment: .bottomTrailing) {
            Group {
                if let systemSymbol = MenuBarItemPolicy.systemSymbolName(
                    ownerName: item.ownerName,
                    title: item.title
                ) {
                    Image(systemName: systemSymbol)
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(.secondary)
                        .font(.system(size: 16, weight: .medium))
                } else if
                    let application = NSRunningApplication(processIdentifier: item.ownerPID),
                    let icon = application.icon
                {
                    Image(nsImage: icon)
                        .resizable()
                        .scaledToFit()
                } else {
                    Image(systemName: "app.dashed")
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(.secondary)
                        .font(.system(size: 16, weight: .medium))
                }
            }
            .frame(width: 22, height: 22)

            if !item.isMovable {
                Image(systemName: "lock.fill")
                    .font(.system(size: 7, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 11, height: 11)
                    .background(.black.opacity(0.78), in: Circle())
                    .offset(x: 2, y: 2)
            }
        }
        .frame(width: 26, height: 24)
        .accessibilityHidden(true)
    }

    private var permissionPane: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("系统权限")
                .font(.title2.bold())
            permissionRow(
                title: "辅助功能",
                detail: "用于移动、显示和隐藏其他应用的菜单栏图标。",
                granted: permissionManager.hasAccessibilityPermission,
                request: permissionManager.requestAccessibilityPermission,
                openSettings: permissionManager.openAccessibilitySettings
            )
            Divider()
            permissionRow(
                title: "屏幕录制",
                detail: "用于读取菜单栏项目名称和后续聚合显示；不会采集菜单栏以外内容。",
                granted: permissionManager.hasScreenRecordingPermission,
                request: permissionManager.requestScreenRecordingPermission,
                openSettings: permissionManager.openScreenRecordingSettings
            )
            Spacer()
            HStack {
                Button("刷新权限状态") {
                    permissionManager.refresh()
                }
                Spacer()
                Text("权限可随时在“系统设置 → 隐私与安全性”中撤回。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(8)
    }

    private func permissionRow(
        title: String,
        detail: String,
        granted: Bool,
        request: @escaping () -> Void,
        openSettings: @escaping () -> Void
    ) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: granted ? "checkmark.shield.fill" : "exclamationmark.shield.fill")
                .font(.title)
                .foregroundStyle(granted ? .green : .orange)
            VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.headline)
                Text(detail).foregroundStyle(.secondary)
                Text(granted ? "已授权" : "未授权")
                    .font(.caption.bold())
                    .foregroundStyle(granted ? .green : .orange)
            }
            Spacer()
            if granted {
                Button("打开系统设置", action: openSettings)
            } else {
                Button("授权", action: request)
                    .buttonStyle(.borderedProminent)
            }
        }
    }

    private var iconStyleBinding: Binding<MenuBarIconStyle> {
        Binding(
            get: { settingsStore.settings.iconStyle },
            set: { value in settingsStore.update { $0.iconStyle = value } }
        )
    }

    private var modeBinding: Binding<MenuBarMode> {
        Binding(
            get: { settingsStore.settings.mode },
            set: { value in settingsStore.update { $0.mode = value } }
        )
    }

    private var showDividersBinding: Binding<Bool> {
        Binding(
            get: { settingsStore.settings.showSectionDividers },
            set: { value in settingsStore.update { $0.showSectionDividers = value } }
        )
    }

    private var spacingBinding: Binding<MenuBarSpacing> {
        Binding(
            get: { settingsStore.settings.spacing },
            set: { setMenuBarSpacing($0) }
        )
    }

    private var autoHideBinding: Binding<Bool> {
        Binding(
            get: { settingsStore.settings.autoHideEnabled },
            set: { value in settingsStore.update { $0.autoHideEnabled = value } }
        )
    }

    private var autoHideDelayBinding: Binding<Double> {
        Binding(
            get: { settingsStore.settings.autoHideDelay },
            set: { value in settingsStore.update { $0.autoHideDelay = value } }
        )
    }

    private var hotKeyEnabledBinding: Binding<Bool> {
        Binding(
            get: { settingsStore.settings.hotKey.enabled },
            set: { value in settingsStore.update { $0.hotKey.enabled = value } }
        )
    }

    private var hoverBinding: Binding<Bool> {
        Binding(
            get: { settingsStore.settings.revealOnMenuBarHover },
            set: { value in settingsStore.update { $0.revealOnMenuBarHover = value } }
        )
    }

    private var menuBarClickBinding: Binding<Bool> {
        Binding(
            get: { settingsStore.settings.revealOnMenuBarClick },
            set: { value in settingsStore.update { $0.revealOnMenuBarClick = value } }
        )
    }

    private var hotKeyPresetBinding: Binding<String> {
        Binding(
            get: { settingsStore.settings.hotKey.displayName },
            set: { displayName in
                guard var preset = HotKeyConfiguration.presets.first(where: { $0.displayName == displayName }) else {
                    return
                }
                preset.enabled = settingsStore.settings.hotKey.enabled
                settingsStore.update { $0.hotKey = preset }
            }
        )
    }

    private func sectionBinding(for item: MenuBarItemDescriptor) -> Binding<MenuBarSection> {
        Binding(
            get: { layoutViewModel.section(for: item) },
            set: { layoutViewModel.move(item, to: $0) }
        )
    }
}
