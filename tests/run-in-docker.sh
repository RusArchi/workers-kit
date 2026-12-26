#!/usr/bin/env bash
# Install the kit in a clean Ubuntu container dressed up like WSL, then run the doctor and all tests.
# --privileged only so that bwrap can start inside a container.
set -euo pipefail
kit=$(cd "$(dirname "$0")/.." && pwd -P)
docker run --rm --privileged -v "$kit:/kit:ro" "${1:-ubuntu:24.04}" bash -c '
  set -e
  apt-get update -qq >/dev/null; apt-get install -y -qq sudo python3 bubblewrap jq git >/dev/null 2>&1
  useradd -m -s /bin/bash u; echo "u ALL=(ALL) NOPASSWD:ALL" >/etc/sudoers.d/u
  mkdir -p /mnt/c /run/WSL; echo WINDOWS >/mnt/c/secret.txt; touch /run/docker.sock
  cp -r /kit /home/u/workers-kit; chown -R u /home/u
  su - u -c "cd ~/workers-kit; bash install.sh || true; bash tests/escape.sh && bash install.sh && bash tests/lock.sh && bash tests/update.sh"'
