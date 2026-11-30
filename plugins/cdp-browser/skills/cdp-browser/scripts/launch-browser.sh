#!/bin/sh
# Launch a dedicated Chrome or Edge instance with the remote debugging port open.
# Usage: launch-browser.sh [chrome|edge] [port]
# Env:   CDP_PROFILE_DIR overrides the profile directory.
#
# Since Chrome 136 the debugging flag is ignored for the default data directory,
# so a separate --user-data-dir is required. Log in once by hand in that window;
# the profile directory keeps the session for next time.
set -eu
BROWSER="${1:-chrome}"
PORT="${2:-${CDP_PORT:-9222}}"

case "$(uname -s)-$BROWSER" in
  Darwin-chrome) BIN="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" ;;
  Darwin-edge)   BIN="/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge" ;;
  Linux-chrome)  BIN="$(command -v google-chrome || command -v google-chrome-stable || command -v chromium || true)" ;;
  Linux-edge)    BIN="$(command -v microsoft-edge || command -v microsoft-edge-stable || true)" ;;
  *) echo "unsupported: $(uname -s) $BROWSER (use chrome or edge)" >&2; exit 1 ;;
esac
[ -n "$BIN" ] && [ -x "$BIN" ] || { echo "browser not found: $BROWSER" >&2; exit 1; }

PROFILE="${CDP_PROFILE_DIR:-$HOME/.$BROWSER-debug-profile}"

if lsof -nP -iTCP:"$PORT" -sTCP:LISTEN >/dev/null 2>&1; then
  echo "port $PORT is already listening:"
  curl -s "http://127.0.0.1:$PORT/json/version" || true
  exit 0
fi

mkdir -p "$PROFILE"
# --profile-directory skips the profile picker that can appear on a fresh data dir.
nohup "$BIN" --remote-debugging-port="$PORT" --user-data-dir="$PROFILE" \
  --profile-directory=Default >/dev/null 2>&1 &

i=0
until curl -s "http://127.0.0.1:$PORT/json/version" >/dev/null 2>&1; do
  i=$((i + 1))
  [ "$i" -ge 20 ] && { echo "browser did not open port $PORT" >&2; exit 1; }
  sleep 0.5
done
echo "ready on 127.0.0.1:$PORT (profile: $PROFILE)"
curl -s "http://127.0.0.1:$PORT/json/version"
