# QuotaPulse 真机手表运行指南

语言: [English](REAL_WATCH.md) | 简体中文

## 1. 准备 Apple Watch

1. 确认 iPhone 和 Apple Watch 已配对。
2. iPhone、Apple Watch、Mac 尽量连接同一个 Wi-Fi。
3. 在 Xcode 打开 `QuotaPulse.xcodeproj`。
4. Scheme 选择 `QuotaPulse Watch App`。
5. Destination 选择你的 Apple Watch，或选择配对 iPhone 下的 Watch 设备。

如果 Xcode 提示没有可用 watchOS 设备，先在 iPhone 的 Watch App 里确认手表已配对，并在 Xcode `Window > Devices and Simulators` 里确认 iPhone/Watch 都可见。

## 2. 签名和 App Group

仓库默认使用占位签名 identifiers。运行到物理设备前，请替换成你自己的 Apple Developer 账号下的 identifiers：

- Team：选择你自己的 Apple Developer Team
- Watch App bundle id: `com.example.quotapulse.watchkitapp`
- Widget bundle id: `com.example.quotapulse.watchkitapp.widget`
- App Group: `group.com.example.quotapulse`

在 Xcode 里检查两个 target：

- `QuotaPulse Watch App`
- `QuotaPulse Widget`

两个 target 都需要启用 `Signing & Capabilities > App Groups`，并勾选你自己的 App Group。如果这个 App Group 不存在，先让 Xcode 自动创建，或在 Apple Developer 账号里手动创建。

## 3. 启动 Mac 后端

在项目根目录运行：

```sh
bash Backend/run_quotapulse_backend.sh
```

默认后端只监听 Mac 本机 `127.0.0.1`。如果要让真机 iPhone/Apple Watch 通过可信局域网直连 Mac，需要显式开启 LAN 监听：

```sh
QUOTAPULSE_BACKEND_HOST=0.0.0.0 bash Backend/run_quotapulse_backend.sh
```

脚本会输出：

```text
QuotaPulse backend URL for Apple Watch: http://<mac-lan-ip>:8787
QuotaPulse backend token file: ~/.quotapulse/backend_token
```

第一次启动时 token 会保存到 `~/.quotapulse/backend_token`，之后重启后端会继续使用同一个 token，避免手表端配置失效。

## 4. 在手表上填写配置

打开手表上的 QuotaPulse：

1. 点齿轮。
2. URL 填脚本打印的 `http://<mac-lan-ip>:8787`，或你的 Tailscale/VPN/HTTPS tunnel URL。
3. Token 填 `~/.quotapulse/backend_token` 里的 token，或使用下面的 pairing JSON。
4. 点 `Test Connection`。
5. 成功后回首页点 `Refresh`。

物理 Apple Watch 不能使用 `http://127.0.0.1:8787`，因为那指向手表自己，不是 Mac。不要在不可信 Wi-Fi 上明文传输后端 token；远程访问优先使用 Tailscale、VPN 或 HTTPS tunnel。

Codex 详情页会显示使用情况柱状图。当前 Codex app-server 只返回每日总 token，因此图表显示总量；如果后续接口返回 CLI / Uncategorized 分类，App 会按分类显示堆叠柱。

也可以用配对 JSON 少填一次：

```sh
bash Backend/run_quotapulse_backend.sh pairing
```

把输出的 `{"url":"...","token":"..."}` 粘贴到手表设置页的 `配对 JSON`，点 `应用配对`。App 会自动填 URL/token，并立即测试连接。

后端 HTTP `/pairing` 接口默认关闭；如果临时调试需要访问它，使用 `QUOTAPULSE_ENABLE_PAIRING=1` 启动，且它只接受 Mac 本机 loopback 请求。

## 5. 常驻后端

如果想让 Mac 登录后自动启动后端：

```sh
bash Backend/install_launchd.sh
```

默认安装只监听 `127.0.0.1`，适合模拟器或 Mac 本机检查。真机 iPhone/Apple Watch 要通过可信局域网或私有 VPN 访问时，使用 LAN 模式安装：

```sh
bash Backend/install_launchd.sh --lan
```

查看日志：

```sh
tail -f ~/.quotapulse/logs/backend.out.log
tail -f ~/.quotapulse/logs/backend.err.log
```

卸载常驻服务：

```sh
bash Backend/uninstall_launchd.sh
```

## 6. 配对信息

可以打印当前 URL/token：

```sh
bash Backend/print_pairing_payload.sh
```

它会输出 URL、token 和一段 JSON pairing payload。当前手表端仍以手动填写为准；后续如果加 iPhone companion 或二维码扫描，可以直接复用这段 payload。

## 7. 常见问题

- 先运行 `bash Backend/run_quotapulse_backend.sh doctor`，确认端口、Codex 命令和后端监听状态。
- `Backend unreachable`: 检查 Mac 和手表是否同一 Wi-Fi、URL 是否是 Mac LAN IP、Mac 防火墙是否拦截 Python/端口 `8787`。
- `Token rejected`: 手表里 token 和 `~/.quotapulse/backend_token` 不一致，重新复制。
- `Codex unavailable`: Mac 上 Codex CLI 没登录，或 `codex app-server --stdio` 不可用。
- Widget 没数据: 先在 App 内成功刷新一次；Widget 只读最后一次成功缓存。
- 通知不弹: 检查手表通知权限和设置页的 `Low quota alerts` 是否开启。
- Widget 显示数据过期: 说明 30 分钟内没有成功刷新；打开 App 手动刷新或检查 Mac 后端。
