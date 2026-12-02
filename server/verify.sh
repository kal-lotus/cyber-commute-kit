#!/usr/bin/env bash
set -Eeuo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run this verifier with sudo." >&2
  exit 1
fi

failed=0

check_equal() {
  local label="$1" actual="$2" expected="$3"
  if [[ "$actual" == "$expected" ]]; then
    printf '[OK] %s: %s\n' "$label" "$actual"
  else
    printf '[FAIL] %s: got %s, expected %s\n' "$label" "$actual" "$expected" >&2
    failed=1
  fi
}

check_equal "IPv4 forwarding" "$(sysctl -n net.ipv4.ip_forward)" "1"
check_equal "IPv6 forwarding" "$(sysctl -n net.ipv6.conf.all.forwarding)" "1"
check_equal "tailscaled" "$(systemctl is-active tailscaled)" "active"
check_equal "fail2ban" "$(systemctl is-active fail2ban)" "active"
check_equal "vnstat" "$(systemctl is-active vnstat)" "active"

if tailscale status >/dev/null 2>&1; then
  echo "[OK] Tailscale is authenticated."
else
  echo "[ACTION] Tailscale still needs interactive login: sudo tailscale up"
fi

prefs="$(tailscale debug prefs 2>/dev/null || true)"
if grep -q '"0.0.0.0/0"' <<<"$prefs" && grep -q '"::/0"' <<<"$prefs"; then
  echo "[OK] Exit routes are advertised."
else
  echo "[ACTION] Exit routes are not advertised yet: sudo tailscale set --advertise-exit-node"
fi

systemctl start cyber-browser.service
sleep 3

listeners="$(ss -ltnH '( sport = :15901 or sport = :16081 )')"
if [[ -z "$listeners" ]]; then
  echo "[FAIL] Browser ports did not start." >&2
  failed=1
else
  echo "$listeners"
  if awk '{print $4}' <<<"$listeners" | grep -Evq '^127\.0\.0\.1:|^\[::1\]:'; then
    echo "[FAIL] A browser port is not restricted to loopback." >&2
    failed=1
  else
    echo "[OK] VNC and noVNC listen on loopback only."
  fi
fi

systemctl stop cyber-browser.service

if [[ "$failed" -ne 0 ]]; then
  echo "Verification failed. Do not expose or use the browser until corrected." >&2
  exit 1
fi

echo "Verification passed. Browser stopped after the test."
