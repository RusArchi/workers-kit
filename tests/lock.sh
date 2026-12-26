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
# The list of program types is shared by all running distros: an entry in it doesn't mean this one may start Windows programs.
mkdir -p /tmp/binfmt; touch /tmp/binfmt/WSLInterop; export WORKERS_BINFMT=/tmp/binfmt
~/.local/bin/worker doctor | grep "ok    Windows programs are off"
printf '#!/bin/sh\n[ "$1" = -rn ] && echo /mnt/c || exec /usr/bin/findmnt "$@"\n' >/tmp/fake/findmnt; chmod +x /tmp/fake/findmnt
{ ~/.local/bin/worker doctor || true; } | grep "note  .*after a restart"   # the drives are still there
rm /tmp/fake/findmnt
grep -q systemd=true /etc/wsl.conf; grep -q default=u /etc/wsl.conf; [ "$(grep -c enabled=false /etc/wsl.conf)" = 2 ]
bash "$kit/install.sh" --unlock-windows >/dev/null; cmp /etc/wsl.conf /tmp/before
~/.local/bin/worker doctor | grep "note  Windows programs can be started"
echo "Lock and unlock work."
