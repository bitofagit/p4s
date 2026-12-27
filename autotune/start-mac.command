#!/bin/bash
cd "$(dirname "$0")"
PORT=8765
echo "Starting Keybooth on your MacBook..."
python3 -m http.server "$PORT" --bind 127.0.0.1 >/tmp/keybooth-server.log 2>&1 &
SERVER_PID=$!
sleep 0.5
open "http://127.0.0.1:${PORT}"
echo "Keybooth is open at http://127.0.0.1:${PORT}"
echo "Press Start singing, allow the microphone, then sing."
echo "Close this Terminal window to stop the server."
wait "$SERVER_PID"
