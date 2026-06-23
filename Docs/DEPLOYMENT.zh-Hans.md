# QuotaPulse 部署指南

语言: [English](DEPLOYMENT.md) | 简体中文

这个项目有两个可部署部分：

1. 从 `QuotaPulse.xcodeproj` 构建的 iPhone + Apple Watch app。
2. `Backend/` 里的 Mac 侧后端脚本。

当前项目没有 macOS app target。DMG 适合打包 Mac 后端脚本和文档，但不是安装 iPhone 或 Apple Watch app 的正确格式。

## 推荐的开源 Release 形态

GitHub release 建议发布：

- GitHub 自动生成的源码包。
- 可选的 `QuotaPulse-Backend-<version>.dmg`，给只需要 Mac 后端脚本和文档的用户。
- Release notes，明确说明 app 需要用 Xcode 自行构建，或通过 TestFlight/App Store 分发。

不要发布本地运行时秘密：

- `~/.quotapulse/backend_token`
- `~/.quotapulse/logs/`
- Codex 账号文件
- Xcode DerivedData 或本地 provisioning profiles

## iPhone 和 Apple Watch 分发

对开源用户来说，最简单的路径是：

1. Clone 仓库。
2. 用 Xcode 打开 `QuotaPulse.xcodeproj`。
3. 选择 `QuotaPulse` scheme。
4. 按需设置自己的 Apple Developer Team 和 bundle identifiers。
5. 运行到 iPhone。Watch app 会嵌入在 iPhone app 中。

如果要做更大范围 beta 或公开分发，使用 Apple 的标准分发路径：

- TestFlight 用于 beta 测试。
- App Store 用于公开发布。
- Xcode archive/export 用于签名 release builds。

Apple 当前的分发和 notarization 细节以官方文档为准：

- <https://developer.apple.com/documentation/xcode/distributing-your-app-for-beta-testing-and-releases>
- <https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution>

## 后端部署

手动启动后端：

```sh
bash Backend/run_quotapulse_backend.sh
```

物理 iPhone 需要访问可信 LAN/private VPN 时：

```sh
QUOTAPULSE_BACKEND_HOST=0.0.0.0 bash Backend/run_quotapulse_backend.sh
```

常驻 LaunchAgent：

```sh
bash Backend/install_launchd.sh --lan
```

当 iPhone 和 Mac 不在同一 LAN 时，使用 Tailscale 或其他私有 VPN。见 [TAILSCALE_ACCESS.zh-Hans.md](TAILSCALE_ACCESS.zh-Hans.md)。

## 构建后端 DMG

在仓库根目录运行：

```sh
bash Packaging/build_backend_dmg.sh 0.1.0
```

输出：

```text
dist/QuotaPulse-Backend-0.1.0.dmg
```

如果不传 version，脚本会使用 `git describe --tags --always --dirty`，失败时退回当前日期。

DMG 包含：

- `Backend/`
- `Docs/`
- `README.md`
- `README.zh-Hans.md`
- `CONTRIBUTING.md`
- `CONTRIBUTING.zh-Hans.md`
- `SECURITY.md`
- `SECURITY.zh-Hans.md`
- `QUICKSTART.txt`
- 如果存在，包含 `LICENSE`

DMG 有意不包含：

- iPhone/watch build artifacts
- 后端 token 文件
- 日志
- Codex 账号数据
- 本地 signing 或 provisioning 文件

## 手动 DMG 命令

如果不想用 helper script，可以先把文件 staging 到一个目录，然后创建压缩 DMG：

```sh
hdiutil create \
  -volname "QuotaPulse Backend 0.1.0" \
  -srcfolder dist/QuotaPulse-Backend-0.1.0 \
  -ov \
  -format UDZO \
  dist/QuotaPulse-Backend-0.1.0.dmg
```

## DMG 签名和 Notarization

这个 helper DMG 是脚本/文档包，不是签名的 macOS app。对小型开源后端工具来说通常足够。

如果之后新增 macOS app 或 installer package 并面向公众分发，需要先做 Developer ID 签名和 Apple notarization，再发布 DMG。这个流程应和 iOS/watchOS 的 App Store 或 TestFlight 流程分开处理。

## Release Checklist

创建 GitHub release 前：

1. 运行后端检查：

   ```sh
   PYTHONPYCACHEPREFIX=/tmp/quotapulse-pycache python3 -m py_compile Backend/quotapulse_codex_backend.py
   bash -n Backend/run_quotapulse_backend.sh Backend/install_launchd.sh Backend/uninstall_launchd.sh Backend/print_pairing_payload.sh Packaging/build_backend_dmg.sh
   ```

2. 校验 plist 和 strings：

   ```sh
   plutil -lint QuotaPulse/Info.plist QuotaPulse/en.lproj/InfoPlist.strings QuotaPulse/zh-Hans.lproj/InfoPlist.strings "QuotaPulse Watch App/Info.plist"
   plutil -lint "Shared/en.lproj/Localizable.strings" "Shared/zh-Hans.lproj/Localizable.strings"
   ```

3. 构建 iPhone 和 watch targets：

   ```sh
   xcodebuild -project QuotaPulse.xcodeproj -scheme "QuotaPulse" -destination "generic/platform=iOS" CODE_SIGNING_ALLOWED=NO build-for-testing
   xcodebuild -project QuotaPulse.xcodeproj -scheme "QuotaPulse Watch App" -destination "generic/platform=watchOS" CODE_SIGNING_ALLOWED=NO build-for-testing
   ```

4. 构建后端 DMG：

   ```sh
   bash Packaging/build_backend_dmg.sh <version>
   ```

5. 挂载 DMG 并做 smoke test：

   ```sh
   hdiutil attach dist/QuotaPulse-Backend-<version>.dmg
   bash /Volumes/QuotaPulse\ Backend\ <version>/Backend/run_quotapulse_backend.sh doctor
   hdiutil detach /Volumes/QuotaPulse\ Backend\ <version>
   ```

6. 发布源码包、DMG、release notes，以及 TestFlight/App Store 相关信息。
