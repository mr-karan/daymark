#!/usr/bin/env bash
# Exercise the real binaries against two disposable homes. Pass a fresh directory to keep the result.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ $# == 1 ]]; then
  root=$1
  mkdir "$root"
else
  root=$(mktemp -d "${TMPDIR:-/tmp}/dm-sync.XXXXXX")
fi
cleanup() {
  if [[ -n ${pid:-} ]]; then
    kill "$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
  fi
  if [[ $keep == 0 ]]; then rm -rf "$root"; fi
}
keep=$#
trap cleanup EXIT
port=$(python3 -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')
remote="http://127.0.0.1:$port"
a="$root/ws_a"
b="$root/ws_b"
export DAYMARK_SYNC_TOKEN="$(python3 -c 'import secrets; print(secrets.token_hex(24))')"
.build/daymark-sync serve --data "$root/server" --bind "127.0.0.1:$port" &
pid=$!
curl -fs --retry-connrefused --retry 4 "$remote/health" | grep -q '"status":"ok"'
[[ $(curl -s -o /dev/null -w '%{http_code}' "$remote/v1/changes") == 401 ]]
[[ $(curl -s -o /dev/null -w '%{http_code}' -H 'Authorization: Bearer wrong' "$remote/v1/changes") == 401 ]]
echo 'health 200, missing and wrong bearer 401'
auth=(-H "Authorization: Bearer $DAYMARK_SYNC_TOKEN" -H 'Content-Type: application/json')
[[ $(curl -s -o /dev/null -w '%{http_code}' "${auth[@]}" -d '[{"id":"../escape","base_rev":0,"body":"","deleted":false,"updated_at":1}]' "$remote/v1/push") == 400 ]]
[[ $(python3 -c 'print("a" * 1048577)' | curl -s -o /dev/null -w '%{http_code}' "${auth[@]}" --data-binary @- "$remote/v1/push") == 413 ]]
echo 'invalid id 400, oversized body 413'
edit() {
  mkdir -p "$root/import/notes"
  printf '%s\n' "$2" > "$root/import/notes/shared.md"
  .build/daymark --home "$1" --import-md "$root/import"
}
sync_home() {
  .build/daymark-sync "$1" --remote "$remote" --home "$2"
}
note() {
  sqlite3 "$1/daymark.sqlite" "SELECT body FROM notes WHERE id='notes/shared'"
}
copy_count() {
  sqlite3 "$1/daymark.sqlite" "SELECT count(*) FROM notes WHERE id LIKE 'conflicts/%' AND trim(body,char(10))='$2'"
}
sync_home status "$b"
[[ ! -e "$b/daymark.sqlite" ]]
edit "$a" initial
sync_home status "$a" | grep -q '"pending":1'
sync_home sync "$a"
sync_home pull "$b"
[[ $(note "$b") == initial ]]
echo 'delta ws_a -> server -> ws_b ok'
edit "$a" winner
edit "$b" divergent
sync_home push "$a"
sync_home sync "$b"
[[ $(note "$b") == winner && $(copy_count "$b" divergent) == 1 ]]
sync_home sync "$b"
sync_home sync "$a"
[[ $(copy_count "$a" divergent) == 1 && $(copy_count "$b" divergent) == 1 ]]
echo 'push conflict preserved both texts on both clients'
edit "$a" latest
edit "$b" second
sync_home sync "$a"
sync_home pull "$b"
sync_home pull "$b"
[[ $(note "$b") == latest && $(copy_count "$b" second) == 1 ]]
echo 'pull conflict preserved both texts, replay created no duplicate'
sqlite3 "$a/daymark.sqlite" "PRAGMA foreign_keys=ON; DELETE FROM notes WHERE id='notes/shared'"
sync_home sync "$a"
sync_home sync "$b"
[[ -z $(note "$b") && $(copy_count "$b" divergent) == 1 && $(copy_count "$b" second) == 1 ]]
[[ $(sqlite3 "$b/daymark.sqlite" 'PRAGMA user_version') == 4 ]]
[[ $(sqlite3 "$root/server/sync.sqlite" 'PRAGMA journal_mode') == wal ]]
.build/daymark --home "$b" --export-md "$root/export"
[[ ! -f "$root/export/notes/shared.md" ]]
sync_home status "$b"
echo 'deletion propagated, conflict copies exported, schema v4, server WAL'

edit "$b" remote
sync_home push "$b"
mkdir -p "$root/large/notes" "$root/later/notes"
python3 -c 'print("x" * 1048577)' > "$root/large/notes/oversized.md"
.build/daymark --home "$a" --import-md "$root/large"
echo later > "$root/later/notes/later.md"
.build/daymark --home "$a" --import-md "$root/later"
if sync_home sync "$a" 2>"$root/rejected.err"; then
  echo 'expected a non-zero exit for an oversized note' >&2
  exit 1
fi
grep -F 'rejected note notes/oversized' "$root/rejected.err"
[[ $(note "$a") == remote ]]
sync_home pull "$b"
[[ $(sqlite3 "$b/daymark.sqlite" "SELECT body FROM notes WHERE id='notes/later'") == later ]]
echo 'oversized note reported, later note pushed, remote note pulled'
