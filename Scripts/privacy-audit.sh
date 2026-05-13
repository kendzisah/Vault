#!/bin/bash
# §5.5 release-gate privacy audit. Run before every TestFlight + App Store submit.
# Exits non-zero on any violation so CI can block the release.

set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

ESC_RED=$'\033[0;31m'
ESC_GREEN=$'\033[0;32m'
ESC_YEL=$'\033[1;33m'
ESC_RESET=$'\033[0m'

failures=0

pass() { printf "%b %s\n" "${ESC_GREEN}✓${ESC_RESET}" "$1"; }
fail() { printf "%b %s\n" "${ESC_RED}✗${ESC_RESET}" "$1"; failures=$((failures + 1)); }
warn() { printf "%b %s\n" "${ESC_YEL}!${ESC_RESET}" "$1"; }

# -------- Check 1: source tree contains no http(s) URLs outside Links.swift.
banned=$(grep -RInE "https?://" \
    --include="*.swift" \
    --include="*.plist" \
    --include="*.entitlements" \
    --include="*.storekit" \
    --include="*.yml" \
    Vault VaultWidget Shared 2>/dev/null \
    | grep -v "Vault/Constants/Links.swift" \
    | grep -vE "DOCTYPE plist PUBLIC.*apple\.com/DTDs/PropertyList" \
    || true)

if [[ -n "$banned" ]]; then
    fail "Source tree contains URL literals outside Vault/Constants/Links.swift:"
    printf "%s\n" "$banned" | sed 's/^/    /'
else
    pass "No URL literals outside Vault/Constants/Links.swift"
fi

# -------- Check 2: Swift Package and CocoaPod dependencies must be empty.
if [[ -f Package.resolved ]]; then
    if grep -q '"pin"' Package.resolved 2>/dev/null; then
        fail "Package.resolved declares Swift Package dependencies"
    fi
fi

if grep -q "^[[:space:]]*packages:" project.yml 2>/dev/null; then
    fail "project.yml declares Swift Package dependencies"
else
    pass "project.yml declares zero Swift Packages"
fi

if [[ -f Podfile || -d Pods || -f *.xcworkspace ]]; then
    fail "CocoaPods artifacts detected"
else
    pass "No CocoaPods artifacts"
fi

# -------- Check 2b: AttributionService must never use network APIs.
ATTR_FILE="Vault/Services/AttributionService.swift"
if [[ -f "$ATTR_FILE" ]]; then
    leaks=$(grep -nE "URLSession|NWConnection|CFSocket|URLRequest" "$ATTR_FILE" || true)
    if [[ -n "$leaks" ]]; then
        fail "AttributionService.swift references network APIs:"
        printf "%s\n" "$leaks" | sed 's/^/    /'
    else
        pass "AttributionService.swift has no network references"
    fi
fi

# -------- Check 3: built binary contains no non-Apple network references.
APP_PATH=""
DERIVED="$HOME/Library/Developer/Xcode/DerivedData"
if [[ -d "$DERIVED" ]]; then
    APP_PATH=$(find "$DERIVED" -name "Vault.app" -path "*/Build/Products/Debug-iphonesimulator/*" -print 2>/dev/null | head -1)
fi

if [[ -z "$APP_PATH" || ! -d "$APP_PATH" ]]; then
    warn "Binary not built yet — run 'xcodebuild -scheme Vault build' before this check (skipped)"
else
    BIN="$APP_PATH/Vault"
    if [[ ! -f "$BIN" ]]; then
        warn "Binary not found at $BIN (skipped)"
    else
        bad=$(nm -gU "$BIN" 2>/dev/null \
            | grep -iE "(URLSession|URLRequest|WKWebView|XPCConnection)" \
            | grep -v "^_OBJC_" \
            | grep -vE "Apple|CFNetwork|Foundation|CoreFoundation" \
            || true)
        if [[ -n "$bad" ]]; then
            fail "Binary symbol table contains non-Apple network references:"
            printf "%s\n" "$bad" | head -10 | sed 's/^/    /'
        else
            pass "Binary symbol table is clean (Apple frameworks only)"
        fi
    fi
fi

echo
if [[ $failures -eq 0 ]]; then
    pass "Privacy audit PASSED"
    exit 0
else
    fail "Privacy audit FAILED ($failures violations)"
    exit 1
fi
