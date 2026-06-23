# QuotaPulse Codex 后端

语言: [English](README.md) | 简体中文

QuotaPulse 通过一个运行在已登录 Codex 的 Mac 上的小型本地后端读取 Codex 使用情况。Watch app 通过 HTTP 调用这个后端。

## 启动

```sh
bash Backend/run_quotapulse_backend.sh
```

后端默认监听 `127.0.0.1:8787`，并提供：

- `GET /health`
- `GET /v1/providers/codex/usage`
- `GET /v1/diagnostics`

`/health` 是最小化的未认证 liveness check。`/v1/diagnostics` 和 `/v1/providers/codex/usage` 需要后端 bearer token。

如果要把后端暴露给可信 LAN 或私有 VPN，需要显式开启：

```sh
QUOTAPULSE_BACKEND_HOST=0.0.0.0 bash Backend/run_quotapulse_backend.sh
```

`GET /pairing` 默认关闭，因为它会返回后端 token。只在本地调试时用 `QUOTAPULSE_ENABLE_PAIRING=1` 临时开启；开启后也只接受 loopback 客户端。

如果没有设置 `QUOTAPULSE_BACKEND_TOKEN`，`run_quotapulse_backend.sh` 会创建并复用 `~/.quotapulse/backend_token`。

## Watch 配置

在 Watch app 中点击齿轮并设置：

- URL：只有当后端使用 `QUOTAPULSE_BACKEND_HOST=0.0.0.0` 启动时，才使用 `http://<mac-lan-ip>:8787`；也可以使用你的私有 VPN/tunnel URL
- Token：`bash Backend/run_quotapulse_backend.sh pairing` 打印的 token，或 `~/.quotapulse/backend_token` 里的值

模拟器通常可以使用 `http://127.0.0.1:8787`。物理 Apple Watch 必须使用 Mac 的 LAN IP 或私有网络地址。

也可以把 helper 输出的 pairing JSON 粘贴到 Watch app 的 Pairing 区域：

```sh
bash Backend/run_quotapulse_backend.sh pairing
```

如果物理手表刷新失败，先在 Mac 上检查后端：

```sh
curl -sS -H 'Authorization: Bearer <printed-token>' http://127.0.0.1:8787/v1/providers/codex/usage
```

然后在 Watch app 中使用 `run_quotapulse_backend.sh` 打印的 LAN URL。不要在物理手表上使用 `127.0.0.1`，那会指向手表自己。

## LaunchAgent

安装用户级 LaunchAgent，让后端在登录时自动启动：

```sh
bash Backend/install_launchd.sh
```

默认 LaunchAgent 监听 `127.0.0.1`，只适合 iOS 模拟器和 Mac 本机检查。物理 iPhone 或 Apple Watch 要通过可信 LAN/private VPN 访问时，使用 LAN 模式安装：

```sh
bash Backend/install_launchd.sh --lan
```

卸载：

```sh
bash Backend/uninstall_launchd.sh
```

日志写入 `~/.quotapulse/logs/`。

## Pairing Payload

打印当前 Watch URL 和 token：

```sh
bash Backend/print_pairing_payload.sh
```

## 调试

打印后端运行细节和 Codex app-server 请求耗时：

```sh
QUOTAPULSE_BACKEND_DEBUG=1 QUOTAPULSE_BACKEND_TOKEN=dev-token bash Backend/run_quotapulse_backend.sh
```

调试输出包含 Python 路径、进程 ID、host、port、Codex binary 路径、timeout、history 文件路径、pairing 状态和每次 Codex 请求耗时。启动输出不会打印完整 token；配置 Watch app 时使用 pairing 命令或 token 文件。

在不启动第二个后端的情况下运行本地状态检查：

```sh
bash Backend/run_quotapulse_backend.sh doctor
```

## 环境变量

- `QUOTAPULSE_BACKEND_HOST`：默认 `127.0.0.1`；只有可信 LAN/private VPN 访问时才设为 `0.0.0.0`
- `QUOTAPULSE_BACKEND_PORT`：默认 `8787`
- `QUOTAPULSE_BACKEND_TOKEN`：可选；省略时 launcher 会生成随机 token 并保存
- `QUOTAPULSE_BACKEND_TOKEN_FILE`：默认 `~/.quotapulse/backend_token`
- `QUOTAPULSE_ENABLE_PAIRING`：默认关闭；设为 `1` 后只向 loopback 客户端暴露 `/pairing`
- `QUOTAPULSE_CODEX_BIN`：默认 `codex`
- `QUOTAPULSE_CODEX_TIMEOUT`：默认 `8`
- `QUOTAPULSE_BACKEND_DEBUG`：设为 `1` 打印调试日志
- `QUOTAPULSE_HISTORY_PATH`：默认 `~/.quotapulse/codex_history.json`

脚本要求同一个 shell 中可用 `codex app-server --stdio`。
