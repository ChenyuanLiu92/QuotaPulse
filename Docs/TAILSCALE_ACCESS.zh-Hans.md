# Tailscale 访问指南

语言: [English](TAILSCALE_ACCESS.md) | 简体中文

当 iPhone 可能使用蜂窝网络、连接到另一个 Wi-Fi，或移动到其他网段时，使用 Tailscale。这种情况下，类似 `http://192.168.1.10:8787` 的 URL 只在手机能路由到该局域网地址时有效。

Tailscale 会给 Mac 和 iPhone 提供一条私有网络路径。QuotaPulse 仍然访问同一个 Mac 后端，只是地址变了。

## 什么时候使用

适合使用 Tailscale 的情况：

- Mac 留在家里或办公室网络中。
- iPhone 经常离开这个网络。
- 你不想把后端暴露到公网。
- 你想给 Mac 一个稳定的私有 IP 或主机名。

除非额外加入更强的公网访问保护，否则不要用路由器端口转发暴露这个后端。这个后端设计目标是可信本地/私有访问，不是直接公网访问。

## 设置

1. 在 Mac 上安装 Tailscale。
2. 在 iPhone 上安装 Tailscale。
3. 两台设备登录同一个 Tailscale 账号。
4. 在 iPhone 的 Tailscale app 中确认能看到 Mac。
5. 保持 iPhone 上的 Tailscale 已连接。

在 Mac 上启动 QuotaPulse 后端：

```sh
QUOTAPULSE_BACKEND_HOST=0.0.0.0 bash Backend/run_quotapulse_backend.sh
```

在 iPhone 应用中使用 Mac 的 Tailscale IP：

```text
http://<mac-tailscale-ip>:8787
```

如果 Tailscale 启用了 MagicDNS，也可以使用 Mac 的 Tailscale 主机名：

```text
http://<mac-name>:8787
```

然后填入 token：

```sh
cat ~/.quotapulse/backend_token
```

点击 `Test Connection`，然后点击 `Refresh`。

## 常驻后端

日常使用时，建议把后端安装为 LAN/private VPN 模式的 LaunchAgent：

```sh
bash Backend/install_launchd.sh --lan
```

这会把 `QUOTAPULSE_BACKEND_HOST=0.0.0.0` 写入 LaunchAgent plist，让后端在登录后可以通过 Tailscale 访问。

日志：

```sh
tail -f ~/.quotapulse/logs/backend.out.log
tail -f ~/.quotapulse/logs/backend.err.log
```

## URL 选择

优先级建议：

1. 如果你的设置里稳定可用，优先使用 Tailscale MagicDNS 主机名。
2. 使用 Tailscale IP 地址。
3. 只有当手机和 Mac 在同一局域网时，才使用 LAN IP 地址。

不要在物理 iPhone 上使用 `127.0.0.1`。这个地址指向 iPhone，不是 Mac。

## 安全模型

使用 Tailscale 时，后端仍然只对 tailnet 中的设备私有可见。QuotaPulse 仍使用自己的 bearer token，因此需要同时满足网络成员身份和 app token。

保持这些默认设置：

- 除非本地调试，否则保持 `/pairing` 关闭。
- 不要把 token 放进截图或共享日志。
- 不要把 QuotaPulse token 复用于其他服务。
- 如果怀疑 token 泄露，重新生成 `~/.quotapulse/backend_token`。

## 排障

如果 `Test Connection` 失败：

1. 打开 iPhone 上的 Tailscale app，确认已连接。
2. 确认 Mac 在 Tailscale 中在线。
3. 确认 Mac 后端正在运行。
4. 确认后端监听 LAN/private VPN 模式，而不是只监听 loopback。
5. 如果 MagicDNS 主机名失败，改试 Tailscale IP。
6. 检查 macOS Firewall 是否拦截 Python 或端口 `8787`。

在 Mac 上本地测试后端：

```sh
bash Backend/run_quotapulse_backend.sh doctor
curl -sS http://127.0.0.1:8787/health
```

在同一个 tailnet 的另一台设备上，对应 URL 应该是：

```text
http://<mac-tailscale-ip>:8787/health
```

如果本地 health 成功但 Tailscale health 失败，问题通常在路由、Tailscale 状态、host binding 或防火墙。如果两者都失败，先调试后端。
