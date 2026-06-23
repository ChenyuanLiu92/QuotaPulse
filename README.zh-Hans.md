# QuotaPulse

语言: [English](README.md) | 简体中文

QuotaPulse 是一个 iPhone + Apple Watch 应用，用来查看 Codex 额度和使用情况。它会在已登录 Codex CLI 的 Mac 上运行一个小型后端，然后把额度数据展示到 iPhone、Apple Watch、小组件和复杂功能里。

## 功能

- iPhone 额度看板，包含 Codex 额度、使用图表和剩余额度
- Apple Watch 看板，通过 WatchConnectivity 从 iPhone 同步数据
- 后端 URL/token 配置和连接诊断
- 手动刷新、启动刷新、过期缓存展示和清晰的连接错误
- 低额度和危险额度通知
- iPhone 主屏幕小组件和 watchOS 复杂功能
- 中文和英文 localization

## 要求

- 安装 Xcode 的 macOS
- iPhone 和已配对的 Apple Watch，或 iOS/watchOS 模拟器
- Mac 上已登录 Codex CLI
- Python 3

## 快速开始：同一网络

当 Mac 和 iPhone 位于同一个可信 Wi-Fi，或同一个私有 VPN 时，使用这个路径。

1. 在 Mac 上启动后端：

   ```sh
   QUOTAPULSE_BACKEND_HOST=0.0.0.0 bash Backend/run_quotapulse_backend.sh
   ```

2. 复制脚本打印的 URL，例如：

   ```text
   http://192.168.1.10:8787
   ```

3. 复制后端 token：

   ```sh
   cat ~/.quotapulse/backend_token
   ```

4. 用 Xcode 打开 `QuotaPulse.xcodeproj`，选择 `QuotaPulse` scheme，并运行到 iPhone。

5. 在 iPhone 应用设置里填写 Mac 后端 URL 和 token，点击 `Test Connection`，然后回到首页点击 `Refresh`。

6. iPhone 刷新成功后打开 Apple Watch 应用。手表会从 iPhone 读取最近一次缓存的额度数据。

iOS 模拟器通常可以使用 `http://127.0.0.1:8787`。物理 iPhone 上的 `127.0.0.1` 指向手机自己，所以真机要使用 Mac 的局域网 IP 或私有 VPN 地址。

## 快速开始：Tailscale

当 iPhone 可能离开 Mac 所在局域网时，使用这个路径。

1. 在 Mac 和 iPhone 上安装并登录 Tailscale。

2. 启动后端，让它接受私有网络流量：

   ```sh
   QUOTAPULSE_BACKEND_HOST=0.0.0.0 bash Backend/run_quotapulse_backend.sh
   ```

3. 在 iPhone 应用里填写 Mac 的 Tailscale URL：

   ```text
   http://<mac-tailscale-ip>:8787
   ```

   如果启用了 MagicDNS，也可以使用类似 `http://<mac-name>:8787` 的主机名。

4. 填入 `~/.quotapulse/backend_token` 里的 token，点击 `Test Connection`，然后刷新。

如果要让后端常驻运行，用 LAN/private VPN 模式安装 LaunchAgent：

```sh
bash Backend/install_launchd.sh --lan
```

完整设置和排障说明见 [Docs/TAILSCALE_ACCESS.zh-Hans.md](Docs/TAILSCALE_ACCESS.zh-Hans.md)。

## 文档

- [Docs/README.zh-Hans.md](Docs/README.zh-Hans.md)：中文文档索引
- [Docs/README.md](Docs/README.md)：English documentation index
- [Docs/USER_GUIDE.zh-Hans.md](Docs/USER_GUIDE.zh-Hans.md)：用户设置、日常使用和排障
- [Docs/DEVELOPER_GUIDE.zh-Hans.md](Docs/DEVELOPER_GUIDE.zh-Hans.md)：架构、targets、脚本和验证命令
- [Docs/DEPLOYMENT.zh-Hans.md](Docs/DEPLOYMENT.zh-Hans.md)：开源 release、iPhone/watch 分发和后端 DMG 打包
- [Docs/TAILSCALE_ACCESS.zh-Hans.md](Docs/TAILSCALE_ACCESS.zh-Hans.md)：iPhone 和 Mac 不在同一局域网时使用 Tailscale
- [Docs/IPHONE_COMPANION.zh-Hans.md](Docs/IPHONE_COMPANION.zh-Hans.md)：iPhone 作为 Apple Watch 同步主客户端
- [Docs/REAL_WATCH.zh-Hans.md](Docs/REAL_WATCH.zh-Hans.md)：Apple Watch 真机设置说明
- [Backend/README.zh-Hans.md](Backend/README.zh-Hans.md)：后端 API、LaunchAgent、环境变量和调试
- [CONTRIBUTING.zh-Hans.md](CONTRIBUTING.zh-Hans.md)：贡献和签名配置说明
- [SECURITY.zh-Hans.md](SECURITY.zh-Hans.md)：安全报告和敏感数据处理
- [LICENSE](LICENSE)：MIT license

## 安全说明

- 后端设计为只在可信本地网络或私有 VPN 中使用。
- 默认情况下，后端只监听 `127.0.0.1`；物理设备访问需要显式开启 LAN/private VPN 模式。
- iPhone 应用会把后端 token 存在 Keychain。
- companion 模式下，Watch 应用不需要保存后端 URL/token。
- 不要把后端直接暴露到公网。优先使用 Tailscale、其他私有 VPN，或有访问保护的 HTTPS tunnel。
- 除本地调试外，保持 HTTP `/pairing` 关闭。

## 开发检查

```sh
PYTHONPYCACHEPREFIX=/tmp/quotapulse-pycache python3 -m py_compile Backend/quotapulse_codex_backend.py
bash -n Backend/run_quotapulse_backend.sh Backend/install_launchd.sh Backend/uninstall_launchd.sh Backend/print_pairing_payload.sh
plutil -lint "Shared/en.lproj/Localizable.strings" "Shared/zh-Hans.lproj/Localizable.strings"
xcodebuild -project QuotaPulse.xcodeproj -scheme "QuotaPulse" -destination "generic/platform=iOS" CODE_SIGNING_ALLOWED=NO build-for-testing
xcodebuild -project QuotaPulse.xcodeproj -scheme "QuotaPulse Watch App" -destination "generic/platform=watchOS" CODE_SIGNING_ALLOWED=NO build-for-testing
```

## 状态

QuotaPulse 当前聚焦 Codex。Claude Code 支持目前刻意隐藏/保留，供未来开发。
