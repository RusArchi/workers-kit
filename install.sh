#!/usr/bin/env bash
# Installs the workers for the current user. Run it inside WSL2 (or Linux): bash install.sh
#   bash install.sh                    install or update (your edited config files are kept)
#   bash install.sh --lock-windows     WSL only: turn off Windows drives and Windows programs in this distro
#   bash install.sh --unlock-windows   undo that
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd -P)
say() { printf '%s\n' "$@"; }
die() { printf 'install: %s\n' "$*" >&2; exit 1; }
conf=/etc/wsl.conf backup=/etc/wsl.conf.before-workers

[ "$(uname -s)" = Linux ] || die "run this inside WSL2 or Linux"
[ "$(id -u)" != 0 ] || die "run this as your normal user, not as root"

is_wsl() { case "$(uname -r)" in *[Mm]icrosoft*) return 0 ;; *) return 1 ;; esac; }
restart_note() {  # restarts only this distro; `wsl --shutdown` would stop all of them
  say "It takes effect after a restart of this Ubuntu. In Windows PowerShell, run:  wsl --terminate ${WSL_DISTRO_NAME:-<its name in wsl -l>}" \
    "Then open it again and run:  worker doctor"
}

case "${1:-}" in
  "") ;;
  --lock-windows)
    is_wsl || die "this is not WSL"
    [ -e "$backup" ] || { if [ -e "$conf" ]; then sudo cp "$conf" "$backup"; else sudo touch "$backup"; fi; }
    sudo python3 - "$conf" <<'P'
import configparser, sys
c = configparser.ConfigParser(interpolation=None)
c.optionxform = str
c.read(sys.argv[1])
for section, key in (("automount", "enabled"), ("interop", "enabled"), ("interop", "appendWindowsPath")):
    if not c.has_section(section):
        c.add_section(section)
    c.set(section, key, "false")
with open(sys.argv[1], "w") as f:
    c.write(f, space_around_delimiters=False)
P
    say "Written to $conf (the old one is $backup)."; restart_note; exit 0 ;;
  --unlock-windows)
    [ -e "$backup" ] || die "nothing to undo"
    sudo mv "$backup" "$conf"; restart_note; exit 0 ;;
  *) die "unknown option $1" ;;
esac

missing=()
for pair in bwrap:bubblewrap jq:jq git:git python3:python3 findmnt:util-linux; do
  command -v "${pair%%:*}" >/dev/null || missing+=("${pair#*:}")
done
if [ ${#missing[@]} -gt 0 ]; then
  command -v apt-get >/dev/null || die "install these first: ${missing[*]}"
  say "Installing ${missing[*]} (asks for your WSL password)"
  sudo apt-get update -qq && sudo apt-get install -y -qq "${missing[@]}"
fi

mkdir -p ~/.local/bin ~/.config/workers/settings ~/.claude/skills/workers
install -m 755 "$here/bin/worker" ~/.local/bin/worker
install -m 644 "$here/skill/SKILL.md" "$here/skill/brief.template.md" ~/.claude/skills/workers/
while IFS= read -r f; do   # config you changed stays; the new version lands next to it
  dst=~/.config/workers/$f
  if [ -e "$dst" ] && ! cmp -s "$here/config/$f" "$dst"; then
    cp "$here/config/$f" "$dst.new"; say "kept your $dst (the kit's version: $dst.new)"
  else cp "$here/config/$f" "$dst"; fi
done < <(cd "$here/config" && find . -type f | sed 's|^\./||')
say "Installed: ~/.local/bin/worker, ~/.config/workers, the skill ~/.claude/skills/workers"

export PATH="$HOME/.local/bin:$PATH"
if ! command -v claude >/dev/null; then
  say "" "Claude Code is not installed in here yet. Run:  curl -fsSL https://claude.ai/install.sh | bash" "then:  bash install.sh"
  exit 1
fi
say ""
~/.local/bin/worker doctor || exit 1
[ -f "${XDG_STATE_HOME:-$HOME/.local/state}/workers/claude/.credentials.json" ] || say "" "Last step, once:  ~/.local/bin/worker login"
