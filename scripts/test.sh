#!/usr/bin/env bash
# Run Daymark line-budget check, Blood tests, and Blood lint.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
bash "$ROOT/scripts/bootstrap.sh"

# 1. Enforce <= 800 lines per .blood file under core, store, sync and command packages.
fail=0
while IFS= read -r f; do
  lines="$(wc -l < "$f" | tr -d ' ')"
  if (( lines > 800 )); then
    printf 'line-budget FAIL: %s has %s lines (limit 800)\n' "$f" "$lines" >&2
    fail=1
  fi
done < <(find src src_store src_sync cmd -name '*.blood' -type f | sort)
if (( fail != 0 )); then
  exit 1
fi

# 2. Collect all test files (explicit *_tests.blood or inline `test "`).
TEST_FILES=()
while IFS= read -r f; do
  [[ -n "$f" ]] && TEST_FILES+=("$f")
done < <(
  {
    find src src_store src_sync cmd -name '*_tests.blood' -type f
    grep -rl '^test "' src src_store src_sync cmd 2>/dev/null || true
  } | sort -u
)

if (( ${#TEST_FILES[@]} == 0 )); then
  echo "test.sh: no Blood test files found" >&2
  exit 1
fi

bash "$ROOT/scripts/store.sh" test "${TEST_FILES[@]}"

# 3. Lint core, store, sync and command packages and require zero findings.
LINT_OUT="$(bash "$ROOT/scripts/store.sh" lint src src_store src_sync cmd 2>&1)" || true
printf '%s\n' "$LINT_OUT"
printf '%s\n' "$LINT_OUT" | grep -q 'ok: 0 lint findings'
