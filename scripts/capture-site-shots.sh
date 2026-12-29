#!/usr/bin/env bash
# Run on macOS with a bootstrapped Daymark checkout.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
bin="${DAYMARK_BIN:-}"
if [[ -z "$bin" ]]; then
  if [[ -x out/daymark ]]; then bin="$root/out/daymark"
  elif [[ -x .build/daymark ]]; then bin="$root/.build/daymark"
  else
    bash scripts/build.sh
    bin="$root/out/daymark"
  fi
fi
"$bin" --version
mkdir -p "$root/out"
work="$(mktemp -d "$root/out/site-shots.XXXXXXXX")"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/full" "$work/shots" "$work/md/notes" "$work/home/assets" "$work/brand"

capture() {
  local name="$1" width
  shift
  local png="$work/full/$name.png"
  "$bin" --home "$work/home" "$@" --headless-render "$png" --frames 3
  for width in 1280 2560; do
    sips --resampleWidth "$width" "$png" --out "$work/shots/$name-$width.png" >/dev/null
  done
  echo "$name"
}

capture daymark-dark --theme daymark-dark
capture daymark-light --theme daymark-light
capture daymark-omnisearch --theme daymark-dark --palette river
capture daymark-cards-dark --view cards --theme daymark-dark
capture daymark-cards-light --view cards --theme daymark-light
capture daymark-projects --theme daymark-dark --view board
capture daymark-tasks --theme daymark-dark --view tasks
capture daymark-help --theme daymark-dark --help-ui
capture daymark-agent --theme daymark-dark --agent-setup
capture nord-themes --theme nord --themes
capture catppuccin-mocha --theme catppuccin-mocha

cp "$root/assets/brand/daymark-logo.png" "$work/home/assets/logo.png"
cat > "$work/md/notes/Ferry crossings.md" <<'MD'
# Ferry crossings

Take the ==east bank== past ~~Old Bridge~~. See [[River Guide|the route map]].

| Stop | Crossing | Access |
|---|---|---|
| Old Mill | 08:15 | Footpath |
| Ferry Dock | 09:30 | Bikes |

```python
for stop in ["Old Mill", "Ferry Dock"]:
    print(stop)
```

![Daymark](logo.png)
MD
"$bin" --home "$work/home" --import-md "$work/md"
capture daymark-read-rich --theme daymark-dark --note "notes/Ferry crossings" --read
capture daymark-live-preview --theme daymark-dark --note "notes/Ferry crossings" --live
for image in "$work"/{full,shots}/*.png; do
  [[ $(stat -f %z "$image") -gt 10240 ]] || { echo "Small render: $image" >&2; exit 1; }
done

# Trim the transparent margins of the 1254 px master.
sips --cropToHeightWidth 904 904 "$root/assets/brand/daymark-logo.png" --out "$work/mark.png" >/dev/null
for width in 128 180; do
  sips --resampleWidth "$width" "$work/mark.png" --out "$work/brand/daymark-mark-$width.png" >/dev/null
done
swift "$root/scripts/site-card.swift" "$work"
cp "$work/brand/daymark-mark-64.png" "$work/brand/favicon.png"
[[ $(stat -f %z "$work/og-card.png") -le 250000 ]]
mkdir -p "$root/assets/screenshots" "$root/site/assets/brand" "$root/site/assets/shots"
cp "$work/full/"*.png "$root/assets/screenshots/"
cp "$work/shots/"*.png "$root/site/assets/shots/"
cp "$work/brand/"*.png "$root/site/assets/brand/"
cp "$work/og-card.png" "$root/site/assets/"
echo '13 captures, 26 derivatives, 4 marks and social card ready'
