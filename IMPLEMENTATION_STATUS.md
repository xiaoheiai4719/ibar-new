# ibar_new 实现与验证状态

更新日期：2026-08-30

## 核心能力映射

| PRD 核心能力 | 实现位置 | 当前证据 |
| --- | --- | --- |
| 始终显示 / 隐藏 / 始终隐藏三区 | `SectionStateMachine.swift`、`StatusItemController.swift` | 状态机单测；运行态窗口宽度检查 |
| 展开、收起、显示全部、一键全部隐藏 | `StatusItemController.swift` | 主入口切换验证：收起 `5016/5016`；普通展开 `26/5016`；显示全部 `26/32` |
| 左键、右键菜单、快捷键 | `StatusItemController.swift`、`HotKeyManager.swift` | 编译通过；菜单设置完成 |
| 点击/悬停菜单栏空白处 | `MenuBarHoverMonitor.swift` | 编译通过；默认关闭，用户可选开启 |
| 自动收起 | `AutoHidePolicy.swift`、`AppCoordinator.swift` | 3 项策略单测；菜单栏交互会重置计时 |
| 图标扫描与名称识别 | `MenuBarItemScanner.swift` | 本机运行态成功列出菜单栏项目 |
| 三类图标布局与排序 | `LayoutViewModel.swift`、`MenuBarItemMover.swift`、`DividerExpansionPolicy.swift` | 分类单测；布局检查期间临时恢复真实分隔符宽度；普通/聚合模式实机显示相同分类；刷新/移动后恢复操作前展开状态；移动需辅助功能权限 |
| 普通模式 | `StatusItemController.swift` | 运行态验证三区分隔宽度变化 |
| 聚合模式 | `AggregatePanelController.swift`、`AggregateBarViewModel.swift` | 默认使用跟随入口定位的横向悬浮栏；最左侧固定自身图标用于打开设置，隐藏图标区域宽度自适应、支持滚动、真实图标和点击外部关闭；0.75 秒刷新 |
| 设置窗口适配 | `SettingsWindowController.swift`、`SettingsWindowFramePolicy.swift` | 依据当前屏幕可视区域居中并夹取尺寸，保留 12px 边距；支持安全缩放，长列表仅在窗口内部滚动 |
| 扫描去重 | `MenuBarItemScanner.swift`、`MenuBarItemDeduplicator.swift` | 合并同一菜单栏项目的 Space/隐藏镜像窗口，保留最靠近活动显示器的实例；不同命名项目不合并；`Item-N` 回退为应用名称 |
| 四档图标间隙 | `MenuBarSpacingManager.swift` | 映射单测；为避免更改本机系统设置，未在自动化中实际写入 |
| 辅助功能与屏幕录制权限 | `PermissionManager.swift` | 权限页通过可访问性树与截图检查 |
| 开机启动 | `LoginItemManager.swift` | 使用 macOS 13+ `SMAppService.mainApp`；需在打包产物中由用户启用 |
| 应用图标与分发包 | `Resources/AppIconSource.png`、`Scripts/build_icon.sh`、`Scripts/package_app.sh` | 三套图标方案；正式 ICNS 已接入；DMG/ZIP 解包、签名、版本和资源验证通过 |
| 配置持久化和升级兼容 | `SettingsRepository.swift`、`AppSettings.swift` | 往返、损坏数据回退、旧配置迁移单测 |
| 首次布局保护 | `AppCoordinator.swift`、`SettingsView.swift` | 无冲突实机运行超过自动收起时限后，两个分隔符仍保持 `26/32`，全部图标可见 |
| 其他菜单栏管理器冲突提示 | `PermissionManager.swift`、`SettingsView.swift` | 本机检测到已安装 iBar 并成功显示提示 |

## 自动化结果

- `swift test`：29 项通过，0 失败；
- Release 构建：通过；
- `.app` 打包与本机稳定开发证书签名：通过；
- `Scripts/verify_runtime.sh`：自动验证主入口普通展开/收起、布局刷新不改变展开状态、显示隐藏区、显示全部、悬浮聚合栏及二次点击关闭；测试模式切换不写入用户真实设置；
- `Info.plist`：Bundle ID、菜单栏应用形态、权限用途文案核对通过；
- `0.1.7 (8)` DMG、ZIP：文件完整性、解包后签名、AppIcon 资源检查通过；
- 构建脚本语法：通过；
- 设置窗口：通用、布局、权限三页已完成视觉与可访问性检查；
- 布局状态：同一物理菜单栏在普通/聚合模式下逐项比对，16 个条目分类一致；微信等镜像条目无重复；
- 首次启动：自动打开设置并保持全部图标可见；未完成初始布局前不会自动或手动收起；
- 未授权降级：布局页禁用自动分类，控制中心/Siri/通知中心保持锁定，聚合条禁用图标操作；
- 测试进程已结束，未退出或修改用户原有 `/Applications/iBar.app`。

## 仍需手动完成的系统级验证

以下行为受到 macOS 隐私控制，自动化未代替用户修改安全设置：

1. 授予 `.build/ibar_new.app` 辅助功能权限后，从布局页把一个第三方图标依次移动到三类区域；
2. 在聚合显示条中点击一个隐藏图标，确认其原菜单正常弹出；
3. 用户主动选择非默认间隙并重启电脑，确认系统级间隙生效；
4. 用户主动启用登录启动，注销并重新登录后确认自动启动。
