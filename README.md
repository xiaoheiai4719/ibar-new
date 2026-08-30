<p align="center">
  <img src="Resources/AppIconSource.png" width="128" height="128" alt="ibar_new icon">
</p>

<h1 align="center">ibar_new</h1>

<p align="center">一款原生、轻量的 macOS 菜单栏图标整理工具。</p>

<p align="center">
  <a href="https://ibar-new-macos-menu.bigcat.chatgpt.site">产品网站</a> ·
  <a href="docs/PRD.md">产品需求文档</a> ·
  <a href="CONTRIBUTING.md">参与贡献</a>
</p>

## 功能

- 将菜单栏图标划分为“始终显示 / 隐藏 / 始终隐藏”三个区域；
- 点击入口、全局快捷键、菜单栏空白处或鼠标悬停唤出隐藏图标；
- 普通展开模式和独立悬浮聚合栏；
- 聚合栏展示真实图标、持续刷新状态，并可触发原菜单项；
- 图标扫描、镜像去重、分类移动和布局刷新；
- 自动收起、登录时启动和四档菜单栏间距；
- 原生 Swift / AppKit / SwiftUI 实现，无第三方运行时依赖。

## 系统要求

- macOS 13 或更高版本；
- Apple Silicon；
- Xcode 15 或包含 Swift 5.10 的命令行工具。

## 快速开始

```bash
git clone https://github.com/xiaoheiai4719/ibar-new.git
cd ibar-new
swift test
./Scripts/build_app.sh
open .build/ibar_new.app
```

生成本地 DMG 和 ZIP：

```bash
./Scripts/package_app.sh
```

执行无需修改真实隐私设置的运行时检查：

```bash
./Scripts/verify_runtime.sh
```

## 项目结构

```text
Sources/      macOS 应用源码
Tests/        状态机、分类、去重和窗口策略测试
Resources/    Info.plist、图标和签名权限
Scripts/      构建、打包、签名和运行时验证脚本
Design/       应用图标设计稿
docs/         PRD 等产品文档
website/      产品介绍与下载网站源码
```

网站是无依赖的静态页面，可直接预览，也可构建为 Cloudflare Workers 兼容产物：

```bash
cd website
npm run build
python3 -m http.server 4173
```

## macOS 权限

ibar_new 根据功能申请以下权限：

- **辅助功能**：移动、显示、隐藏和触发其他应用的菜单栏项目；
- **屏幕录制**：识别菜单栏图标和名称，不读取菜单栏以外的内容；
- **用户配置**：用户主动调整图标间距时写入当前账户的系统配置。

日期、时钟、控制中心、Siri 和通知中心等系统项目受 macOS 保护，第三方应用无法可靠移动。

## 当前验证

- 29 项 Swift 单元测试通过；
- 普通展开、显示全部、收起和聚合模式运行验证通过；
- 普通模式与聚合模式的布局分类保持一致；
- 同一图标在不同 Space 或隐藏位置产生的镜像会被去重。

更多细节见 [IMPLEMENTATION_STATUS.md](IMPLEMENTATION_STATUS.md)。

## 参与贡献

欢迎提交 Issue 和 Pull Request。开始前请阅读 [CONTRIBUTING.md](CONTRIBUTING.md)。产品网站也提供“扫码提需求”入口。

## 支持与反馈

<table>
  <tr>
    <td align="center"><strong>好用，请我喝杯可乐</strong></td>
    <td align="center"><strong>遇到问题或有新需求</strong></td>
  </tr>
  <tr>
    <td align="center">
      <img src="website/assets/support/wechat-tip.jpg" width="280" alt="微信支付收款码，金额 3 元">
    </td>
    <td align="center">
      <img src="website/assets/support/feature-request.jpg" width="280" alt="问题与需求反馈微信二维码">
    </td>
  </tr>
  <tr>
    <td align="center">微信支付 · ¥3</td>
    <td align="center">微信扫码添加好友 · 请备注 ibar_new</td>
  </tr>
</table>

## 声明

本项目是独立的开源实现，不隶属于 iBar 或 Better365，也未包含其源代码和商业素材。`docs/PRD.md` 仅记录公开可观察的产品行为，用于研究与实现。

## License

[MIT](LICENSE)
