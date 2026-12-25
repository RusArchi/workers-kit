#!/usr/bin/env bash
# Tests install.sh --lock-windows / --unlock-windows with a fake WSL kernel name. Throwaway machine only.
set -euo pipefail
kit=$(cd "$(dirname "$0")/.." && pwd -P)
mkdir -p /tmp/fake; printf '#!/bin/sh\n[ "$1" = -r ] && echo 6.6-microsoft-standard-WSL2 || exec /usr/bin/uname "$@"\n' >/tmp/fake/uname
chmod +x /tmp/fake/uname; export PATH="/tmp/fake:$PATH"
printf '[boot]\nsystemd=true\n[user]\ndefault=u\n' | sudo tee /etc/wsl.conf >/dev/null; cp /etc/wsl.conf /tmp/before
bash "$kit/install.sh" --lock-windows >/dev/null; bash "$kit/install.sh" --lock-windows >/dev/null
cat /etc/wsl.conf
~/.local/bin/worker doctor | grep "skipped: starting a Windows program"
grep -q systemd=true /etc/wsl.conf; grep -q default=u /etc/wsl.conf; [ "$(grep -c enabled=false /etc/wsl.conf)" = 2 ]
bash "$kit/install.sh" --unlock-windows >/dev/null; cmp /etc/wsl.conf /tmp/before
echo "Lock and unlock work."
