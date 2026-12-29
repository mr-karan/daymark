#!/usr/bin/env bash
# Verify a Daymark.app: strict signature, system-only linkage, no $HOME paths in the binary.
set -euo pipefail

APP="${1:?usage: check-app.sh path/to/Daymark.app}"
BIN="$APP/Contents/MacOS/Daymark"

codesign --verify --strict --deep "$APP"

foreign="$(otool -L "$BIN" | awk 'NR > 1 { print $1 }' | grep -Ev '^(/System/|/usr/lib/)' || true)"
if [[ -n "$foreign" ]]; then
  printf 'check-app FAIL: %s links outside /System/ and /usr/lib/:\n%s\n' "$BIN" "$foreign" >&2
  exit 1
fi

leaks="$(strings - "$BIN" | grep -F "$HOME" || true)"
if [[ -n "$leaks" ]]; then
  printf 'check-app FAIL: %s embeds %s lines containing $HOME:\n%s\n' "$BIN" "$(printf '%s\n' "$leaks" | wc -l | tr -d ' ')" "$leaks" >&2
  exit 1
fi

bash scripts/check-seal.sh "$BIN"
printf 'check-app ok: %s (signature, linkage, seal, 0 $HOME strings)\n' "$APP"
