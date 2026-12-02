#!/usr/bin/env bash
set -Eeuo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run this installer with sudo." >&2
  exit 1
fi

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
admin_user="${CYBER_ADMIN_USER:-${SUDO_USER:-}}"

if [[ -z "$admin_user" || "$admin_user" == "root" ]]; then
  echo "Set CYBER_ADMIN_USER to the existing non-root sudo user." >&2
  exit 1
fi

if ! id "$admin_user" >/dev/null 2>&1; then
  echo "User does not exist: $admin_user" >&2
  exit 1
fi

if [[ ! "$admin_user" =~ ^[a-z_][a-z0-9_-]*[$]?$ ]]; then
  echo "Refusing an unexpected Linux username: $admin_user" >&2
  exit 1
fi

# shellcheck disable=SC1091
source /etc/os-release
if [[ "${ID:-}" != "ubuntu" ]]; then
  echo "This release supports Ubuntu only. Detected: ${ID:-unknown}" >&2
  exit 1
fi

case "${VERSION_CODENAME:-}" in
  jammy|noble) ;;
  *)
    echo "Supported Ubuntu releases are 22.04 (jammy) and 24.04 (noble)." >&2
    exit 1
    ;;
esac

if [[ "$(dpkg --print-architecture)" != "amd64" ]]; then
  echo "The automated Chrome install is currently validated on amd64 only." >&2
  exit 1
fi

for required in cyber-browser-start.sh cyber-browser-control cyber-browser.service; do
  if [[ ! -f "$script_dir/$required" ]]; then
    echo "Missing installer asset: $required" >&2
    exit 1
  fi
done

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y \
  ca-certificates curl gnupg openssl xauth xvfb openbox x11vnc novnc websockify \
  fail2ban vnstat

if ! command -v tailscale >/dev/null 2>&1; then
  install -d -m 0755 /usr/share/keyrings
  tmp_key="$(mktemp)"
  tmp_list="$(mktemp)"
  cleanup_repo_files() {
    rm -f "$tmp_key" "$tmp_list"
  }
  trap cleanup_repo_files EXIT
  curl --fail --silent --show-error --location \
    "https://pkgs.tailscale.com/stable/ubuntu/${VERSION_CODENAME}.noarmor.gpg" \
    --output "$tmp_key"
  curl --fail --silent --show-error --location \
    "https://pkgs.tailscale.com/stable/ubuntu/${VERSION_CODENAME}.tailscale-keyring.list" \
    --output "$tmp_list"
  install -o root -g root -m 0644 "$tmp_key" /usr/share/keyrings/tailscale-archive-keyring.gpg
  install -o root -g root -m 0644 "$tmp_list" /etc/apt/sources.list.d/tailscale.list
  apt-get update
  apt-get install -y tailscale
  cleanup_repo_files
  trap - EXIT
fi

if ! command -v google-chrome >/dev/null 2>&1; then
  chrome_tmp_dir="$(mktemp -d)"
  cleanup_chrome() {
    rm -rf -- "$chrome_tmp_dir"
  }
  trap cleanup_chrome EXIT
  curl --fail --silent --show-error --location \
    "https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb" \
    --output "$chrome_tmp_dir/google-chrome.deb"
  apt-get install -y "$chrome_tmp_dir/google-chrome.deb"
  cleanup_chrome
  trap - EXIT
fi

if ! id cyber-browser >/dev/null 2>&1; then
  useradd --system --user-group --create-home \
    --home-dir /var/lib/cyber-browser --shell /usr/sbin/nologin cyber-browser
fi

install -d -o cyber-browser -g cyber-browser -m 0700 /var/lib/cyber-browser
install -d -o root -g root -m 0755 /opt/cyber-commute /usr/local/sbin
install -o root -g root -m 0755 \
  "$script_dir/cyber-browser-start.sh" /opt/cyber-commute/cyber-browser-start.sh
install -o root -g root -m 0755 \
  "$script_dir/cyber-browser-control" /usr/local/sbin/cyber-browser-control
install -o root -g root -m 0644 \
  "$script_dir/cyber-browser.service" /etc/systemd/system/cyber-browser.service

sudoers_file=/etc/sudoers.d/cyber-commute-browser
cat >"$sudoers_file" <<EOF
$admin_user ALL=(root) NOPASSWD: /usr/local/sbin/cyber-browser-control start
$admin_user ALL=(root) NOPASSWD: /usr/local/sbin/cyber-browser-control stop
$admin_user ALL=(root) NOPASSWD: /usr/local/sbin/cyber-browser-control restart
$admin_user ALL=(root) NOPASSWD: /usr/local/sbin/cyber-browser-control status
EOF
chmod 0440 "$sudoers_file"
visudo -cf "$sudoers_file"

sysctl_file=/etc/sysctl.d/99-cyber-commute.conf
cat >"$sysctl_file" <<'EOF'
net.ipv4.ip_forward = 1
net.ipv6.conf.all.forwarding = 1
EOF
sysctl -p "$sysctl_file"

fail2ban_file=/etc/fail2ban/jail.d/cyber-commute-sshd.local
if [[ -e "$fail2ban_file" ]]; then
  cp -a "$fail2ban_file" "${fail2ban_file}.bak.$(date +%Y%m%d-%H%M%S)"
fi
cat >"$fail2ban_file" <<'EOF'
[sshd]
enabled = true
backend = systemd
port = ssh
maxretry = 5
findtime = 10m
bantime = 1h
ignoreip = 127.0.0.1/8 ::1 100.64.0.0/10
EOF

fail2ban-client -t
systemctl daemon-reload
systemctl enable --now tailscaled fail2ban vnstat
systemctl restart fail2ban
systemctl disable cyber-browser.service >/dev/null 2>&1 || true
systemctl stop cyber-browser.service >/dev/null 2>&1 || true

cat <<EOF

Server components installed.

Next, as the administrator:
  1. sudo tailscale up
  2. sudo tailscale set --advertise-exit-node
  3. Approve "Use as exit node" in the Tailscale admin console.
  4. sudo bash "$script_dir/verify.sh"

The browser is intentionally off and its VNC/noVNC ports are not public.
EOF
