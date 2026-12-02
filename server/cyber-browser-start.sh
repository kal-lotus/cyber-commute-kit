#!/usr/bin/env bash
set -Eeuo pipefail

export HOME=/var/lib/cyber-browser
export DISPLAY=:97
export XAUTHORITY="$HOME/.Xauthority"
umask 077

mkdir -p "$HOME/profile" "$HOME/.config/openbox"

cookie="$(openssl rand -hex 16)"
touch "$XAUTHORITY"
xauth -f "$XAUTHORITY" add "$DISPLAY" . "$cookie"

Xvfb "$DISPLAY" -screen 0 1280x800x24 -nolisten tcp \
  -auth "$XAUTHORITY" >/dev/null 2>&1 &

for _ in $(seq 1 50); do
  if [[ -S /tmp/.X11-unix/X97 ]]; then
    break
  fi
  sleep 0.1
done

if [[ ! -S /tmp/.X11-unix/X97 ]]; then
  echo "Xvfb did not create its display socket." >&2
  exit 1
fi

openbox >/dev/null 2>&1 &

# These services deliberately have no password and therefore MUST remain on loopback.
x11vnc -display "$DISPLAY" -auth "$XAUTHORITY" \
  -localhost -rfbport 15901 -forever -shared -nopw -quiet \
  >/dev/null 2>&1 &

websockify --web=/usr/share/novnc \
  127.0.0.1:16081 127.0.0.1:15901 >/dev/null 2>&1 &

exec /usr/bin/google-chrome \
  --user-data-dir="$HOME/profile" \
  --no-first-run \
  --no-default-browser-check \
  --disable-session-crashed-bubble \
  --disable-dev-shm-usage \
  --window-size=1280,800 \
  about:blank
