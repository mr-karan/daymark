#!/usr/bin/env bash
# Verify Daymark declares no .Net capability and links/imports no network APIs.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

for manifest in workspace.blood src_store/package.blood src/package.blood cmd/daymark/package.blood; do
  if [[ -f "$manifest" ]] && grep -Eq '\.Net\b' "$manifest"; then
    printf 'check-seal FAIL: .Net capability found in %s\n' "$manifest" >&2
    exit 1
  fi
done
printf 'seal ok: manifests declare no .Net capability\n'

BIN="${1:-}"
if [[ -z "$BIN" ]]; then
  exit 0
fi
if [[ ! -f "$BIN" ]]; then
  printf 'check-seal FAIL: binary not found: %s\n' "$BIN" >&2
  exit 1
fi

OS="$(uname -s)"
if [[ "$OS" == "Darwin" ]]; then
  bad_libs="$(otool -L "$BIN" | awk 'NR > 1 { print $1 }' | grep -iE 'CFNetwork|Network\.framework|libcurl|libssl|libcrypto' || true)"
  if [[ -n "$bad_libs" ]]; then
    printf 'check-seal FAIL: forbidden network libraries in %s:\n%s\n' "$BIN" "$bad_libs" >&2
    exit 1
  fi
  bad_syms="$(nm -u "$BIN" | grep -E 'NSURLSession|CFNetwork|CFReadStream|curl_easy|SSL_connect|getaddrinfo|gethostbyname|inet_pton|sendto|recvfrom|_connect$|_socket$' || true)"
  if [[ -n "$bad_syms" ]]; then
    printf 'check-seal FAIL: forbidden network symbols in %s:\n%s\n' "$BIN" "$bad_syms" >&2
    exit 1
  fi
  printf 'seal ok: %s (macOS linkage and imports have no network APIs)\n' "$BIN"
elif [[ "$OS" == "Linux" ]]; then
  bad_libs="$(ldd "$BIN" | grep -iE 'libcurl|libssl|libcrypto|libnghttp|libgnutls|libsoup' || true)"
  if [[ -n "$bad_libs" ]]; then
    printf 'check-seal FAIL: forbidden network libraries in %s:\n%s\n' "$BIN" "$bad_libs" >&2
    exit 1
  fi
  bad_syms="$(nm -uD "$BIN" | grep -E 'curl_easy|SSL_connect|getaddrinfo|gethostbyname|inet_pton|sendto|recvfrom|([[:space:]]|^)connect@|([[:space:]]|^)socket@' || true)"
  if [[ -n "$bad_syms" ]]; then
    printf 'check-seal FAIL: forbidden network symbols in %s:\n%s\n' "$BIN" "$bad_syms" >&2
    exit 1
  fi
  printf 'seal ok: %s (Linux linkage and imports have no network APIs)\n' "$BIN"
else
  printf 'check-seal FAIL: unsupported OS %s\n' "$OS" >&2
  exit 1
fi
