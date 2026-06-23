# Contributing

Language: English | [简体中文](CONTRIBUTING.zh-Hans.md)

Thanks for contributing to QuotaPulse.

## Development Setup

Requirements:

- macOS with Xcode
- Python 3
- Codex CLI signed in on the Mac for backend integration testing
- An iPhone and paired Apple Watch, or iOS/watchOS simulators

Open `QuotaPulse.xcodeproj` in Xcode and select the `QuotaPulse` scheme for the
iPhone app. The Watch app is embedded in the iPhone app.

## Signing Setup

The repository uses placeholder identifiers by default:

- iPhone app: `com.example.quotapulse`
- Watch app: `com.example.quotapulse.watchkitapp`
- iOS widget: `com.example.quotapulse.widget`
- Watch widget: `com.example.quotapulse.watchkitapp.widget`
- App Group: `group.com.example.quotapulse`

Before running on physical devices, replace these with identifiers from your
own Apple Developer account and select your own Development Team in Xcode.

## Backend Setup

Start the backend locally:

```sh
bash Backend/run_quotapulse_backend.sh
```

For a physical iPhone on a trusted LAN or private VPN:

```sh
QUOTAPULSE_BACKEND_HOST=0.0.0.0 bash Backend/run_quotapulse_backend.sh
```

Do not commit generated tokens, logs, or local account files.

## Checks Before Opening a Pull Request

```sh
PYTHONPYCACHEPREFIX=/tmp/quotapulse-pycache python3 -m py_compile Backend/quotapulse_codex_backend.py
bash -n Backend/run_quotapulse_backend.sh Backend/install_launchd.sh Backend/uninstall_launchd.sh Backend/print_pairing_payload.sh Packaging/build_backend_dmg.sh
plutil -lint QuotaPulse/Info.plist QuotaPulse/en.lproj/InfoPlist.strings QuotaPulse/zh-Hans.lproj/InfoPlist.strings "QuotaPulse Watch App/Info.plist"
plutil -lint "Shared/en.lproj/Localizable.strings" "Shared/zh-Hans.lproj/Localizable.strings"
xcodebuild -project QuotaPulse.xcodeproj -scheme "QuotaPulse" -destination "generic/platform=iOS" CODE_SIGNING_ALLOWED=NO build-for-testing
xcodebuild -project QuotaPulse.xcodeproj -scheme "QuotaPulse Watch App" -destination "generic/platform=watchOS" CODE_SIGNING_ALLOWED=NO build-for-testing
```

## Pull Request Guidelines

- Keep changes focused and explain the user-visible behavior change.
- Include tests or manual verification notes for networking, Watch sync, and accessibility-sensitive changes.
- Do not include personal signing settings, Xcode user data, generated DMGs, logs, or backend token files.
