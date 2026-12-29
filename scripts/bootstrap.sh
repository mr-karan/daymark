#!/usr/bin/env bash
# Link the pinned Blood compiler and sync gitignored pkg/* from staging.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/scripts/toolchain.sh"
if [[ ! -x "$LIVE_TC_DIR/bin/blood" ]]; then
  echo "bootstrap.sh: missing $LIVE_TC_DIR/bin/blood (run bash scripts/install-toolchain.sh)" >&2
  exit 1
fi
if [[ ! -f "$LIVE_TC_DIR/pkg/http/package.blood" ]]; then
  echo "bootstrap.sh: missing $LIVE_TC_DIR/pkg/http/package.blood (run bash scripts/install-toolchain.sh)" >&2
  exit 1
fi
ln -sfn "$LIVE_TC_DIR/bin/blood" "$BLOOD_LINK"

CUR_VINTAGE="$(BLOOD_TOOLCHAIN=local "$BLOOD_LINK" --version 2>/dev/null | head -n 1 | tr -d '\r' || true)"
if [[ -n "$CUR_VINTAGE" && -d "$ROOT/.blood/store" && "$(cat "$ROOT/.blood/.store-version" 2>/dev/null || true)" != "$CUR_VINTAGE" ]]; then
  echo "bootstrap.sh: compiler vintage changed; clearing stale .blood/store"
  rm -rf "$ROOT/.blood/store"
fi
mkdir -p "$ROOT/.blood"
if [[ -n "$CUR_VINTAGE" ]]; then
  printf '%s\n' "$CUR_VINTAGE" > "$ROOT/.blood/.store-version"
fi

if [[ "${BLOOD_SYNC_PKGS:-0}" == "1" \
      || ! -f "$ROOT/pkg/ui/package.blood" \
      || ! -f "$ROOT/pkg/bsqlite/package.blood" \
      || ! -f "$ROOT/pkg/fuzzy/package.blood" \
      || ! -f "$ROOT/pkg/diff/package.blood" \
      || ! -f "$ROOT/pkg/time/package.blood" \
      || ! -f "$ROOT/pkg/jsonrpc/package.blood" \
      || ! -f "$ROOT/pkg/mcp/package.blood" \
      || ! -f "$ROOT/pkg/html/package.blood" \
      || ! -f "$ROOT/pkg/schedule/package.blood" \
      || ! -f "$ROOT/pkg/tls/package.blood" \
      || ! -f "$ROOT/pkg/tls/io/package.blood" \
      || ! -f "$ROOT/pkg/http/package.blood" \
      || ! -f "$ROOT/pkg/image/package.blood" \
      || "$(cat "$ROOT/pkg/.pkg-revision" 2>/dev/null || true)" != "$BLOOD_PKG_COMMIT" ]]; then
  rm -rf "$ROOT/pkg"
  mkdir -p "$ROOT/pkg"
  cp -R "$LIVE_TC_DIR/pkg/." "$ROOT/pkg/"
fi
