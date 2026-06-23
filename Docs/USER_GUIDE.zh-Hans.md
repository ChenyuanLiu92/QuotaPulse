# QuotaPulse 用户指南

语言: [English](USER_GUIDE.md) | 简体中文

这份指南面向在 iPhone 和已配对 Apple Watch 上安装和使用 QuotaPulse 的用户。

## 你需要什么

- 一台已安装并登录 Codex CLI 的 Mac
- 一台运行 QuotaPulse 的 iPhone
- 如果要使用手表展示或复杂功能，需要一块已与 iPhone 配对的 Apple Watch
- iPhone 到 Mac 后端之间可达的网络路径

QuotaPulse 不会直接在 iPhone 上读取 Codex 数据。Mac 后端负责读取本地 Codex 账号数据，iPhone 应用连接这个后端。

## 启动后端

在 Mac 的项目目录里运行：

```sh
QUOTAPULSE_BACKEND_HOST=0.0.0.0 bash Backend/run_quotapulse_backend.sh
```

脚本会打印后端 URL，并创建 token 文件：

```text
~/.quotapulse/backend_token
```

只有在可信 LAN 或私有 VPN 中才使用 `0.0.0.0`。如果只使用 iOS 模拟器，默认 loopback 模式就够了：

```sh
bash Backend/run_quotapulse_backend.sh
```

## 配置 iPhone 应用

打开 iPhone 上的 QuotaPulse，进入设置页。

把 `URL` 设置为 iPhone 能访问到的地址：

- 同一 Wi-Fi：`http://<mac-lan-ip>:8787`
- Tailscale：`http://<mac-tailscale-ip>:8787`
- Tailscale MagicDNS：`http://<mac-name>:8787`
- iOS 模拟器：`http://127.0.0.1:8787`

把 `Token` 设置为下面命令输出的值：

```sh
cat ~/.quotapulse/backend_token
```

然后点击 `Test Connection`。成功后回到首页，点击 `Refresh`。

## 配置 Apple Watch

正常 companion 模式下，手表不需要单独配置后端 URL。iPhone 是主要网络客户端：

1. 先在 iPhone 上成功刷新一次。
2. 打开 Apple Watch 上的 QuotaPulse。
3. 手表会从 iPhone 请求最近一次保存的 snapshot。

当手机暂时不可用时，手表会继续显示最近一次同步的数据，并通过现有缓存元数据标记数据已过期。

## 同一网络设置

只有当 iPhone 和 Mac 位于同一个可信网络时，才使用 Mac 的 LAN IP。

示例：

```text
http://192.168.1.10:8787
```

常见错误：

- 不要在物理 iPhone 上使用 `127.0.0.1`。它指向 iPhone 自己。
- 确认后端是用 `QUOTAPULSE_BACKEND_HOST=0.0.0.0` 启动的。
- 确认 macOS Firewall 允许后端进程或端口 `8787`。
- 避免在公共或不可信 Wi-Fi 上传输后端 token。

## 不同网络设置

如果 iPhone 使用蜂窝网络，或移动到另一个 Wi-Fi，Mac LAN IP 通常会失效。建议使用 Tailscale 这样的私有网络 overlay。

推荐路径：

1. 在 Mac 和 iPhone 上安装 Tailscale。
2. 登录同一个 Tailscale 账号。
3. 保持 iPhone 上的 Tailscale 已连接。
4. 在 QuotaPulse 里使用 Mac 的 Tailscale IP 或 MagicDNS 名称。

完整说明见 [TAILSCALE_ACCESS.zh-Hans.md](TAILSCALE_ACCESS.zh-Hans.md)。

## 登录后自动运行后端

安装 LaunchAgent：

```sh
bash Backend/install_launchd.sh --lan
```

这会在你登录 Mac 后自动启动后端，并监听 `0.0.0.0`，适合可信 LAN/private VPN 访问。

查看日志：

```sh
tail -f ~/.quotapulse/logs/backend.out.log
tail -f ~/.quotapulse/logs/backend.err.log
```

卸载：

```sh
bash Backend/uninstall_launchd.sh
```

## 排障

运行后端 doctor：

```sh
bash Backend/run_quotapulse_backend.sh doctor
```

`Backend unreachable` 通常表示 iPhone 访问不到这个 URL。检查 Mac IP、Tailscale 状态、防火墙，以及后端是否监听 `0.0.0.0`。

`Token rejected` 表示应用里的 token 和 `~/.quotapulse/backend_token` 不一致。

`Codex unavailable` 表示 Codex CLI 未登录，或后端运行环境里不可用 `codex app-server --stdio`。

Widget 或 complication 只有在至少一次应用刷新成功后才会显示数据。
