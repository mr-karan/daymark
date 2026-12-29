#!/usr/bin/env bash
# Test, build and smoke the packaged app: headless renders, MCP stdio, benchmarks, size and peak RSS.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

bash scripts/test.sh
bash scripts/build.sh

BIN=out/daymark
SHOTS=out/verify
# Every run gets --home under WORK so the smoke never opens the real workspace.
WORK="$(mktemp -d -t daymark-verify)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$SHOTS"

render() {
  local png="$SHOTS/$1.png"
  shift
  rm -f "$png"
  "$BIN" --home "$WORK/home" "$@" --headless-render "$png" --frames 3
  local bytes
  bytes="$(stat -f %z "$png")"
  if (( bytes <= 10240 )); then
    printf 'verify-ui FAIL: %s is %s bytes (need > 10240)\n' "$png" "$bytes" >&2
    exit 1
  fi
  printf 'render ok: %s (%s bytes)\n' "$png" "$bytes"
}

render daymark-dark --theme daymark-dark
render daymark-help --help-ui
render daymark-agent --agent-setup
render daymark-light --theme daymark-light
render catppuccin-mocha --theme catppuccin-mocha
render nord-themes --theme nord --themes
render dracula-tasks --theme dracula --view tasks
render rose-pine-board --theme rose-pine --view board
render light-review --theme daymark-light --view review
render daymark-find --theme daymark-dark --find river
render daymark-outline --theme daymark-dark --note "projects/River Guide"

mkdir -p "$WORK/md/notes" "$WORK/home/assets"
cp assets/brand/daymark-logo.png "$WORK/home/assets/logo.png"
cat > "$WORK/md/notes/Rich Showcase.md" <<'MD'
# Field Showcase

A ==highlighted route== with ~~old detour~~, **bold ink**, *calm notes*, and [[River Guide|Map]].

| Stop | Window | Status |
|---|---|---|
| Old Mill | 08:00-09:00 | Done |
| Ferry Dock | 09:30-10:30 | Open |

![Daymark emblem](logo.png)

```python
for stop in ["mill", "bridge", "ferry"]:
    print(stop)
```
MD
"$BIN" --home "$WORK/home" --import-md "$WORK/md"
render daymark-live-preview --theme daymark-dark --note "notes/Rich Showcase" --live
render daymark-read-rich --theme daymark-dark --note "notes/Rich Showcase" --read

DAYMARK_STATS=1 "$BIN" --home "$WORK/stats-home" --headless-render "$WORK/stats.png" --frames 3
grep -q 'first_frame_us=' "$WORK/stats-home/stats.txt"
grep -q 'avg_step_us=' "$WORK/stats-home/stats.txt"
printf 'stats ok: %s\n' "$(tr '\n' ' ' < "$WORK/stats-home/stats.txt")"

printf '%s\n' \
  '{"jsonrpc":"2.0","id":0,"method":"initialize","params":{"protocolVersion":"2025-11-25","capabilities":{},"clientInfo":{"name":"verify-ui","version":"1"}}}' \
  '{"jsonrpc":"2.0","method":"notifications/initialized","params":{}}' \
  '{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{}}' \
  '{"jsonrpc":"2.0","id":2,"method":"tools/call","params":{"name":"daymark_themes_list","arguments":{}}}' \
  '{"jsonrpc":"2.0","id":3,"method":"resources/list"}' \
  '{"jsonrpc":"2.0","id":4,"method":"resources/templates/list"}' \
  '{"jsonrpc":"2.0","id":5,"method":"resources/read","params":{"uri":"daymark://tasks/open"}}' \
  '{"jsonrpc":"2.0","id":6,"method":"prompts/list"}' \
  '{"jsonrpc":"2.0","id":7,"method":"prompts/get","params":{"name":"daily_briefing"}}' \
  | "$BIN" mcp --home "$WORK/home" > "$WORK/mcp.out" 2> "$WORK/mcp.err"

# plutil prints the element count for an array key path.
reply_count() {
  sed -n "${1}p" "$WORK/mcp.out" > "$WORK/reply.json"
  plutil -extract "$2" raw -o - "$WORK/reply.json"
}
[[ "$(reply_count 4 result.resources)" == 3 ]]
[[ "$(reply_count 5 result.resourceTemplates)" == 1 ]]
[[ "$(reply_count 6 result.contents)" == 1 ]]
[[ "$(reply_count 7 result.prompts)" == 4 ]]
[[ "$(reply_count 8 result.messages)" == 1 ]]
tools="$(reply_count 2 result.tools)"
themes="$(reply_count 3 result.structuredContent.themes)"
stderr_bytes="$(wc -c < "$WORK/mcp.err" | tr -d ' ')"
if [[ "$tools" != 25 || "$themes" != 10 || "$stderr_bytes" != 0 ]]; then
  printf 'verify-ui FAIL: MCP smoke got %s tools, %s themes, %s stderr bytes (need 25, 10, 0)\n' "$tools" "$themes" "$stderr_bytes" >&2
  exit 1
fi
grep -q 'daymark_note_patch' "$WORK/mcp.out"
grep -q 'daymark_note_rename' "$WORK/mcp.out"
grep -q 'daymark_note_outline' "$WORK/mcp.out"
printf 'mcp ok: %s tools, %s built-in themes, %s stderr bytes\n' "$tools" "$themes" "$stderr_bytes"

"$BIN" --bench 7

du -sh out/Daymark.app

/usr/bin/time -l "$BIN" --home "$WORK/home" --headless-render "$SHOTS/rss-check.png" --frames 3 2> "$WORK/time.err"
awk '/maximum resident set size/ { printf "peak RSS: %d bytes (%.1f MB)\n", $1, $1 / 1048576 }' "$WORK/time.err"
printf 'ok: verified %s, renders kept in %s\n' out/Daymark.app "$SHOTS"
