#!/usr/bin/env bash
# Wrapper for the pinned Blood compiler against the repo-local store.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/scripts/toolchain.sh"
BLOOD="$BLOOD_LINK"
DB="${BLOOD_DB:-$ROOT/.blood/store}"

if [[ ! -x "$BLOOD" ]]; then
  bash "$ROOT/scripts/bootstrap.sh"
fi

CMD="${1:-}"
if [[ "$CMD" == "test" ]]; then
  if [[ $PLATFORM == linux-* ]]; then
    export DAYMARK_TEST_LINK=1
  fi
  exec env BLOOD_TOOLCHAIN=local "$BLOOD" --db "$DB" "$@"
fi
exec env BLOOD_TOOLCHAIN=local "$BLOOD" --db "$DB" --store-branch main "$@"
