#!/usr/bin/env bash
set -Eeuo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run this uninstaller with sudo." >&2
  exit 1
fi

if [[ "${1:-}" != "--confirm" ]]; then
  echo "This removes only Cyber Commute browser files and its Fail2ban/sysctl snippets."
  echo "It does not uninstall Chrome, Tailscale, Fail2ban or vnStat."
  echo "Re-run with --confirm to continue."
  exit 2
fi

systemctl disable --now cyber-browser.service >/dev/null 2>&1 || true
rm -f /etc/systemd/system/cyber-browser.service
rm -f /usr/local/sbin/cyber-browser-control
rm -f /etc/sudoers.d/cyber-commute-browser
rm -f /etc/fail2ban/jail.d/cyber-commute-sshd.local
rm -f /etc/sysctl.d/99-cyber-commute.conf
rm -rf -- /opt/cyber-commute

systemctl daemon-reload
systemctl restart fail2ban >/dev/null 2>&1 || true

echo "Program files removed."
echo "Browser profile remains at /var/lib/cyber-browser for manual backup or deletion."
echo "Tailscale exit-node advertising remains unchanged; disable it separately if desired."
