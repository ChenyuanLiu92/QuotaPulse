# QuotaPulse Docs

Language: English | [简体中文](README.zh-Hans.md)

Start here when choosing which setup guide to read.

## For Users

- [USER_GUIDE.md](USER_GUIDE.md): normal iPhone, Apple Watch, backend, and troubleshooting guide
- [TAILSCALE_ACCESS.md](TAILSCALE_ACCESS.md): use QuotaPulse when the iPhone is not on the Mac's LAN
- [REAL_WATCH.md](REAL_WATCH.md): physical Apple Watch setup and common real-device issues

## For Developers

- [DEVELOPER_GUIDE.md](DEVELOPER_GUIDE.md): architecture, targets, scripts, verification, and implementation notes
- [DEPLOYMENT.md](DEPLOYMENT.md): open-source release, iPhone/watch distribution, and backend DMG packaging
- [IPHONE_COMPANION.md](IPHONE_COMPANION.md): iPhone companion mode and WatchConnectivity data flow
- [../Backend/README.md](../Backend/README.md): backend API, runtime environment, LaunchAgent, and diagnostics
- [../CONTRIBUTING.md](../CONTRIBUTING.md): contribution and signing setup notes
- [../SECURITY.md](../SECURITY.md): security reporting and sensitive-data handling

## Recommended Reading Paths

Same Wi-Fi setup:

1. [../README.md](../README.md) Quick Start: Same Network
2. [USER_GUIDE.md](USER_GUIDE.md)
3. [REAL_WATCH.md](REAL_WATCH.md), if using a physical Apple Watch

Different network or cellular setup:

1. [../README.md](../README.md) Quick Start: Tailscale
2. [TAILSCALE_ACCESS.md](TAILSCALE_ACCESS.md)
3. [USER_GUIDE.md](USER_GUIDE.md)

Code changes:

1. [DEVELOPER_GUIDE.md](DEVELOPER_GUIDE.md)
2. [../Backend/README.md](../Backend/README.md), for backend changes
3. [IPHONE_COMPANION.md](IPHONE_COMPANION.md), for iPhone/watch sync changes

Open-source release:

1. [DEPLOYMENT.md](DEPLOYMENT.md)
2. [../Backend/README.md](../Backend/README.md), for backend release details
