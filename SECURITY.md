# Security Policy

Language: English | [简体中文](SECURITY.zh-Hans.md)

## Reporting a Vulnerability

Please do not open a public issue for vulnerabilities that could expose tokens,
local account data, or other sensitive information.

Until a dedicated security contact is published, report privately through the
repository owner's GitHub profile contact method.

## Sensitive Local Data

Do not include these files or values in issues, pull requests, screenshots, or
release artifacts:

- `~/.quotapulse/backend_token`
- `~/.quotapulse/logs/`
- Codex account or session files
- Xcode provisioning profiles, signing certificates, or private keys
- Personal bundle identifiers, Apple Team IDs, or App Group identifiers unless
  they are intentionally shared examples

## Supported Versions

Security fixes target the latest public `main` branch unless release branches
are explicitly created in the future.

## Backend Exposure

The backend is designed for trusted local or private VPN access. Do not expose
it directly to the public internet. Prefer Tailscale, another private VPN, or a
protected HTTPS tunnel.
