# 参与贡献

感谢你帮助改进 ibar_new。

## 提交问题

- Bug 请附上 macOS 版本、ibar_new 版本、复现步骤和预期行为；
- 功能建议请说明使用场景，而不仅是具体界面方案；
- 请勿在 Issue 中上传密码、访问令牌或其他敏感信息。

也可以访问[产品网站](https://ibar-new-macos-menu.bigcat.chatgpt.site)，使用“扫码提需求”入口联系维护者。

## 本地开发

```bash
swift test
./Scripts/build_app.sh
./Scripts/verify_runtime.sh
```

提交 Pull Request 前，请确保测试通过、没有调试日志，并说明改动目的和验证方式。

## 代码风格

- 保持模块职责清晰，通用策略优先放在 `iBarKit`；
- UI 与系统交互代码放在 `iBarApp`；
- 修复可回归的行为时补充对应测试；
- 不提交 `.build`、DMG、ZIP、证书、令牌或本机配置。
