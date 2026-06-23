# 贡献指南

语言: [English](CONTRIBUTING.md) | 简体中文

感谢你为 QuotaPulse 做贡献。

## 开发环境

要求：

- 安装 Xcode 的 macOS
- Python 3
- 如需测试后端集成，Mac 上需要已登录 Codex CLI
- iPhone 和已配对的 Apple Watch，或 iOS/watchOS 模拟器

用 Xcode 打开 `QuotaPulse.xcodeproj`，选择 `QuotaPulse` scheme 运行 iPhone app。Watch app 会嵌入到 iPhone app 中。

## 签名设置

仓库默认使用占位 identifiers：

- iPhone app：`com.example.quotapulse`
- Watch app：`com.example.quotapulse.watchkitapp`
- iOS widget：`com.example.quotapulse.widget`
- Watch widget：`com.example.quotapulse.watchkitapp.widget`
- App Group：`group.com.example.quotapulse`

运行到物理设备前，请替换成你自己的 Apple Developer 账号下的 identifiers，并在 Xcode 中选择你自己的 Development Team。

## 后端设置

本地启动后端：

```sh
bash Backend/run_quotapulse_backend.sh
```

物理 iPhone 需要通过可信 LAN 或私有 VPN 访问时：

```sh
QUOTAPULSE_BACKEND_HOST=0.0.0.0 bash Backend/run_quotapulse_backend.sh
```

不要提交生成的 tokens、logs 或本地账号文件。

## Pull Request 前检查

```sh
PYTHONPYCACHEPREFIX=/tmp/quotapulse-pycache python3 -m py_compile Backend/quotapulse_codex_backend.py
bash -n Backend/run_quotapulse_backend.sh Backend/install_launchd.sh Backend/uninstall_launchd.sh Backend/print_pairing_payload.sh Packaging/build_backend_dmg.sh
plutil -lint QuotaPulse/Info.plist QuotaPulse/en.lproj/InfoPlist.strings QuotaPulse/zh-Hans.lproj/InfoPlist.strings "QuotaPulse Watch App/Info.plist"
plutil -lint "Shared/en.lproj/Localizable.strings" "Shared/zh-Hans.lproj/Localizable.strings"
xcodebuild -project QuotaPulse.xcodeproj -scheme "QuotaPulse" -destination "generic/platform=iOS" CODE_SIGNING_ALLOWED=NO build-for-testing
xcodebuild -project QuotaPulse.xcodeproj -scheme "QuotaPulse Watch App" -destination "generic/platform=watchOS" CODE_SIGNING_ALLOWED=NO build-for-testing
```

## Pull Request 约定

- 保持改动聚焦，并说明用户可见行为变化。
- 对网络、Watch 同步和无障碍相关改动，附上测试或手动验证说明。
- 不要提交个人签名设置、Xcode 用户数据、生成的 DMG、logs 或后端 token 文件。
