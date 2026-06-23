# iPhone Companion 模式

语言: [English](IPHONE_COMPANION.md) | 简体中文

QuotaPulse 现在把 iPhone app 视为主要网络客户端。Apple Watch app 读取从手机同步过来的额度数据，因此手表不需要直接访问 Mac mini 后端。

## 流程

1. 在 Mac mini 上运行后端。默认监听 `127.0.0.1`；只有在暴露给可信私有网络时，才设置 `QUOTAPULSE_BACKEND_HOST=0.0.0.0`。
2. 通过你选择的私有路径让 iPhone 能访问后端，例如 Tailscale、VPN 或 Cloudflare Tunnel。
3. 在 iPhone 上打开 QuotaPulse。
4. 在设置中输入后端 URL 和 token。
5. 点击 Test Connection，然后点击 Refresh。
6. 在 Apple Watch 上打开 QuotaPulse。它会从 iPhone 请求最近缓存的额度数据。

## 行为

- iPhone 直接刷新后端，并保存最近一次成功的 snapshot。
- iPhone 通过 WatchConnectivity 把每次成功的 snapshot 推送到 Apple Watch。
- 当 iPhone 不可用时，Apple Watch 显示最近一次同步的 snapshot，并通过现有缓存元数据标记为 stale。
- iPhone 主屏幕小组件读取 iPhone cache。
- Watch complications 在同步后读取 watch cache。

## 推荐远程 URL

条件允许时，使用稳定的 HTTPS URL。仅 VPN 访问时，只要 iPhone 能访问，Tailscale MagicDNS 或私有 VPN 主机名也可以。

除非正在本地配对，否则保持后端 `/pairing` 关闭。iPhone app 只需要后端 URL 和 bearer token。
不要在不可信 Wi-Fi 上传输 bearer token；远程访问优先使用 Tailscale、VPN 或 HTTPS tunnel。
