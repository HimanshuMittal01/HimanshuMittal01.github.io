#!/usr/bin/env bash
# Build the site and screenshot every page in both themes at desktop and phone widths.
# macOS only (sed -i ''). Uses Zen (Firefox-based, the browser on this machine) and
# falls back to Chrome or Playwright's Chromium; set SHOOT_BROWSER to force a binary.
# The browser runs headless in a throwaway profile; only pids this script started are
# killed, never the user's running browser.
set -euo pipefail

OUT=${1:?usage: shoot.sh <output-dir>}
ROOT=$(cd "$(dirname "$0")/../../../.." && pwd)
ZEN="/Applications/Zen.app/Contents/MacOS/zen"
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
PW_CHROMIUM=$(ls -d "$HOME"/Library/Caches/ms-playwright/chromium_headless_shell-*/chrome-mac/headless_shell 2>/dev/null | tail -1 || true)
BROWSER=${SHOOT_BROWSER:-}
if [ -z "$BROWSER" ]; then
    for b in "$ZEN" "$CHROME" "$PW_CHROMIUM"; do [ -n "$b" ] && [ -x "$b" ] && { BROWSER=$b; break; }; done
fi
[ -n "$BROWSER" ] || { echo "No browser found: install Zen or Chrome, or set SHOOT_BROWSER"; exit 1; }
case "$BROWSER" in *zen*|*firefox*) ENGINE=gecko ;; *) ENGINE=chromium ;; esac
echo "Screenshots with $BROWSER" >&2
PROFILE=$(mktemp -d)   # one throwaway profile for the run, never the real one
PAGES=("" "writing" "projects" "philosophy" "writing/red-teaming-genai-safety")

cd "$ROOT"
rm -rf "$OUT" && mkdir -p "$OUT"
# Build into the output folder, not _site: a running `yarn start` writes images to
# _site too, and two builds sharing it can hang the image step.
SITE="$OUT/.site"
npx @11ty/eleventy --quiet --output="$SITE" >/dev/null

# With no stored preference theme-switch.js follows the OS, so an unpinned run just
# screenshots whatever the machine happens to be set to. Serve a copy per theme with
# the preference already written, so each set is the theme it claims to be.
theme_copy() { # <dir> <light|dark>
    cp -R "$SITE" "$1"
    find "$1" -name '*.html' -exec sed -i '' \
      "s|<head>|<head><script>localStorage.setItem('color-mode','$2')</script>|" {} +
}
LIGHT="$OUT/.light-site"; DARK="$OUT/.dark-site"
theme_copy "$LIGHT" light
theme_copy "$DARK" dark

# Headless Chrome writes the png in a couple of seconds and then sits there forever
# instead of exiting, so waiting on it wastes minutes per shot. Wait for the file,
# then kill that one pid — never a broad pkill, which would take the user's real
# browser windows with it. Zen/Firefox exits by itself; the same wait covers both.
snap() { # <w,h> <outfile> <url>
    local size=$1 file=$2 url=$3 pid i
    if [ "$ENGINE" = gecko ]; then
        # Firefox wants single-dash flags; -no-remote keeps it off the running Zen.
        MOZ_HEADLESS=1 "$BROWSER" -headless -no-remote -profile "$PROFILE" \
            -window-size "$size" -screenshot "$file" "$url" >/dev/null 2>&1 &
    else
    "$BROWSER" --headless --disable-gpu --hide-scrollbars --no-first-run \
        --no-default-browser-check --disable-extensions --disable-background-networking \
        --disable-sync --disable-component-update --mute-audio --virtual-time-budget=3000 \
        --user-data-dir="$PROFILE" --window-size="$size" --screenshot="$file" "$url" \
        >/dev/null 2>&1 &
    fi
    pid=$!
    for i in $(seq 60); do [ -s "$file" ] && break; sleep 0.5; done
    sleep 0.5
    kill "$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
    [ -s "$file" ] || { echo "FAILED: $file"; return 1; }
}

shoot() { # <site-dir> <port> <theme>
    local dir=$1 port=$2 theme=$3 pid page name
    python3 -m http.server "$port" -d "$dir" >/dev/null 2>&1 &
    pid=$!
    sleep 1
    for page in "${PAGES[@]}"; do
        name=$(echo "${page:-home}" | tr / -)
        # Section padding on this site is vh-based, so a tall window inflates every
        # gap. The fold shot is the honest one for vertical rhythm; the tall one is
        # only for sweeping content that would otherwise be below the cut.
        snap 1440,900  "$OUT/$name-fold-$theme.png"    "http://localhost:$port/$page"
        snap 1440,2600 "$OUT/$name-desktop-$theme.png" "http://localhost:$port/$page"
        # 500 is the narrowest window headless Chrome honours — ask for 390 and it
        # silently lays out at 500 and crops, which looks exactly like a real overflow
        # bug. Kept at 500 under Zen too so runs compare. Narrow, not a true phone.
        snap 500,3000  "$OUT/$name-narrow-$theme.png"  "http://localhost:$port/$page"
    done
    kill "$pid" 2>/dev/null || true
}

shoot "$LIGHT" 8899 light
shoot "$DARK" 8900 dark
rm -rf "$LIGHT" "$DARK" "$SITE"
ls -1 "$OUT"
