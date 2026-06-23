# 安全策略

语言: [English](SECURITY.md) | 简体中文

## 报告漏洞

如果漏洞可能暴露 token、本地账号数据或其他敏感信息，请不要创建公开 issue。

在项目发布专用安全联系方式之前，请通过仓库 owner 的 GitHub profile 联系方式私下报告。

## 本地敏感数据

不要在 issues、pull requests、截图或 release artifacts 中包含以下文件或内容：

- `~/.quotapulse/backend_token`
- `~/.quotapulse/logs/`
- Codex 账号或 session 文件
- Xcode provisioning profiles、签名证书或私钥
- 个人 bundle identifiers、Apple Team IDs 或 App Group identifiers，除非它们是刻意共享的示例

## 支持版本

安全修复默认面向最新公开 `main` 分支。未来如创建 release branches，再另行说明。

## 后端暴露范围

后端设计为只在可信本地网络或私有 VPN 中使用。不要直接暴露到公网。优先使用 Tailscale、其他私有 VPN，或带访问保护的 HTTPS tunnel。
