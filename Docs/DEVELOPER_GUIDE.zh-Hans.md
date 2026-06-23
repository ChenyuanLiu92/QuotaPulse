# QuotaPulse 开发者指南

语言: [English](DEVELOPER_GUIDE.md) | 简体中文

这份指南面向修改或调试 QuotaPulse 代码库的开发者。

## 项目结构

- `QuotaPulse/`：iPhone app 入口和 iPhone 专属 UI
- `QuotaPulse Watch App/`：watchOS app 入口、手表 UI 和同步设置
- `QuotaPulse iOS Widget/`：iPhone 主屏幕小组件
- `QuotaPulse Widget/`：watchOS complication/widget
- `Shared/`：共享 Swift models、网络、缓存、设置、图表、localization 和 WatchConnectivity 同步
- `Backend/`：运行/安装在 macOS 上的 Python 后端和 shell 脚本
- `Docs/`：用户、开发者、真机和网络相关文档

## 运行时架构

QuotaPulse 有三个运行时部分：

1. Mac 后端通过 `codex app-server --stdio` 读取 Codex 使用情况，并暴露一个小型 HTTP API。
2. iPhone 应用连接后端、校验 token、刷新使用情况并保存最新 snapshot。
3. Apple Watch 应用通过 WatchConnectivity 从 iPhone 接收 snapshot，并读取本地 watch cache。

正常 companion 模式下，手表不应该需要直接访问后端。

## 后端 API

后端暴露：

- `GET /health`
- `GET /v1/diagnostics`
- `GET /v1/providers/codex/usage`

`/health` 是最小化的未认证 liveness check。diagnostics 和 usage 需要 `~/.quotapulse/backend_token` 中的 bearer token，除非显式提供 `QUOTAPULSE_BACKEND_TOKEN`。

后端实现位于：

- `Backend/quotapulse_codex_backend.py`
- `Backend/run_quotapulse_backend.sh`
- `Backend/install_launchd.sh`
- `Backend/print_pairing_payload.sh`

## 网络模式

Loopback 模式是默认模式：

```sh
bash Backend/run_quotapulse_backend.sh
```

它绑定到 `127.0.0.1`，适合 Mac 本机和 iOS 模拟器。

LAN/private VPN 模式必须显式开启：

```sh
QUOTAPULSE_BACKEND_HOST=0.0.0.0 bash Backend/run_quotapulse_backend.sh
```

如果使用 LaunchAgent：

```sh
bash Backend/install_launchd.sh --lan
```

只在可信 LAN 或 Tailscale 这类私有 VPN 中使用这个模式。不要通过路由器端口转发把后端直接暴露到公网。

## iPhone Target 注意事项

iPhone target 使用显式 `QuotaPulse/Info.plist`，因为物理设备访问本地/私有网络 HTTP 地址需要 app 级配置。

相关 key：

- `NSAppTransportSecurity -> NSAllowsArbitraryLoadsInLocalNetworking`
- `NSLocalNetworkUsageDescription`

Local Network 权限文案通过以下文件本地化：

- `QuotaPulse/en.lproj/InfoPlist.strings`
- `QuotaPulse/zh-Hans.lproj/InfoPlist.strings`

## Watch 同步注意事项

`Shared/PhoneWatchSyncService.swift` 负责 WatchConnectivity 激活和消息处理。

重要行为：

- `WCSession.activate()` 是异步的。
- 需要 activation 的请求应该等待 activation 完成或超时。
- activation 超时后必须允许后续刷新重新尝试 activation。
- iPhone 仍然是后端凭据和新鲜网络数据的来源。

## 无障碍和本地化

共享 UI 字符串位于：

- `Shared/en.lproj/Localizable.strings`
- `Shared/zh-Hans.lproj/Localizable.strings`

修改图表或控件时，保持这些要求：

- 图表需要向 VoiceOver 暴露关键数值，而不只是图表名称。
- 可交互控件的触控区域应至少保持 44x44 pt。
- 额度/详情文本需要适配 Dynamic Type 和中文 localization，避免截断。

## 验证

运行后端检查：

```sh
PYTHONPYCACHEPREFIX=/tmp/quotapulse-pycache python3 -m py_compile Backend/quotapulse_codex_backend.py
bash -n Backend/run_quotapulse_backend.sh Backend/install_launchd.sh Backend/uninstall_launchd.sh Backend/print_pairing_payload.sh
```

校验 plist 和 strings：

```sh
plutil -lint QuotaPulse/Info.plist QuotaPulse/en.lproj/InfoPlist.strings QuotaPulse/zh-Hans.lproj/InfoPlist.strings "QuotaPulse Watch App/Info.plist"
plutil -lint "Shared/en.lproj/Localizable.strings" "Shared/zh-Hans.lproj/Localizable.strings"
```

构建 iPhone 和 watch targets：

```sh
xcodebuild -project QuotaPulse.xcodeproj -scheme "QuotaPulse" -destination "generic/platform=iOS" CODE_SIGNING_ALLOWED=NO build-for-testing
xcodebuild -project QuotaPulse.xcodeproj -scheme "QuotaPulse Watch App" -destination "generic/platform=watchOS" CODE_SIGNING_ALLOWED=NO build-for-testing
```

网络相关修改至少测试一条物理 iPhone 路径：

- 同一 Wi-Fi 下使用 Mac LAN IP
- 使用 Tailscale IP 或 MagicDNS 主机名

## 手动后端检查

Health check：

```sh
curl -sS http://127.0.0.1:8787/health
```

Usage check：

```sh
curl -sS -H "Authorization: Bearer <token>" http://127.0.0.1:8787/v1/providers/codex/usage
```

Diagnostics：

```sh
curl -sS -H "Authorization: Bearer <token>" http://127.0.0.1:8787/v1/diagnostics
```
