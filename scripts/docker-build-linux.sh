#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
case "${1:-arm64}" in
  all) arches=(arm64 amd64) ;;
  arm64|amd64) arches=("${1:-arm64}") ;;
  *) echo "usage: $0 [arm64|amd64|all]" >&2; exit 2 ;;
esac
mkdir -p out/release out/verify
for arch in "${arches[@]}"; do
  image="daymark-linux-build:$arch"
  docker build --platform "linux/$arch" -t "$image" - < scripts/Dockerfile.linux
  docker run --rm -i --platform "linux/$arch" \
    -v "$ROOT:/src:ro" -v "$ROOT/out:/artifacts" \
    -v "daymark-linux-tc-$arch:/toolchain" \
    -e "ARCH=$arch" "$image" bash -seu -o pipefail <<'BUILD'
cp -R /src/{workspace.blood,assets,cmd,scripts,src,src_store,src_sync} /work/
bash scripts/install-toolchain.sh
bash scripts/test.sh
bash scripts/build-linux.sh
cd out/release
sha256sum -c ./*.sha256
dpkg-deb -f ./*.deb Depends | grep -F 'libc6 (>= 2.38)'
dpkg -i ./*.deb
bin=/usr/bin/daymark
"$bin" --version
home="$(mktemp -d)"
printf '%s\n' \
  '{"jsonrpc":"2.0","id":0,"method":"initialize","params":{"protocolVersion":"2025-11-25","capabilities":{},"clientInfo":{"name":"linux-smoke","version":"1"}}}' \
  '{"jsonrpc":"2.0","method":"notifications/initialized","params":{}}' \
  '{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{}}' \
  | "$bin" mcp --home "$home" > replies.jsonl
python3 - <<'PY'
import json
with open("replies.jsonl") as f:
    init, listing = map(json.loads, f)
assert "result" in init
tools = listing["result"]["tools"]
names = {t["name"] for t in tools}
assert len(tools) == 25 and {"daymark_note_delete", "daymark_note_patch", "daymark_note_rename", "daymark_note_outline"} <= names
assert {"daymark_omnisearch", "daymark_card_update", "daymark_project_summary", "daymark_task_create", "daymark_workspace_stats"} <= names
assert sum(t["annotations"]["readOnlyHint"] for t in tools) == 14
print("mcp ok: 25 tools")
PY
"$bin" --bench 5
icds=(/usr/share/vulkan/icd.d/lvp_icd*.json)
test -f "${icds[0]}"
export VK_DRIVER_FILES="${icds[0]}"
for view in editor tasks board; do
  png="linux-$ARCH-$view.png"
  "$bin" --home "$home" --view "$view" --headless-render "$png" --frames 3
  test "$(stat -c %s "$png")" -gt 10240
  cp "$png" /artifacts/verify/
done
cp ./*.tar.gz ./*.deb ./*.sha256 /artifacts/release/
BUILD
done
