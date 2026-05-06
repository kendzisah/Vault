# Vault

Privacy-first envelope budgeting for iPhone. No bank linking. No account. No network calls. Pay $5.99 once.

See [SPEC.md](SPEC.md) for the full product and engineering specification.

## Build

Requires Xcode 15.3+ (Swift 5.9, iOS 17 SDK) and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
brew install xcodegen
xcodegen generate
open Vault.xcodeproj
```

The generated `.xcodeproj` is gitignored — regenerate after editing `project.yml`.

## Test

```bash
xcodebuild -scheme Vault -destination 'platform=iOS Simulator,name=iPhone 15' test
```

## Privacy audit

```bash
./Scripts/privacy-audit.sh
```

Run before every release. Verifies:

1. Binary symbol table contains no non-Apple network references.
2. Source tree contains no `http://`/`https://` literals outside `Vault/Constants/Links.swift`.
3. `project.yml` declares zero Swift Package or CocoaPod dependencies.

## Targets

- `Vault` — main iPhone app (`com.flocktechnologies.vault.app`)
- `VaultWidget` — home-screen widget extension (`com.flocktechnologies.vault.app.VaultWidget`)
- `VaultTests` — unit tests
- `VaultUITests` — XCUITest end-to-end flows

App Group: `group.com.flocktechnologies.vault.app` (used only for the widget snapshot — never for sync to a server).
