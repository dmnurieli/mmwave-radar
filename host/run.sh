#!/usr/bin/env bash
# Serve the Web Serial viewer for the CYD radar firmware.
# Chrome/Edge only (Web Serial). Does not flash or transmit.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VIEWER="$ROOT/firmware/viewer"
PORT="${1:-8000}"
if [ ! -f "$VIEWER/index.html" ]; then
  echo "Viewer not found at $VIEWER/index.html"
  exit 1
fi
cd "$VIEWER"
echo "CYD radar viewer: http://127.0.0.1:$PORT/"
echo "Open that URL in Chrome or Edge, then click Verbinden / Connect"
echo "and pick the CYD serial port (cu.wchusbserial* / cu.usbserial*), 460800 baud."
echo "Ctrl-C to stop."
exec python3 -m http.server "$PORT"
