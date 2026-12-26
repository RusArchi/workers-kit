#!/usr/bin/env bash
# Installs the workers for the current user. Run it inside WSL2 (or Linux): bash install.sh
#   bash install.sh                    install or update (your changes to the settings are kept)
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
# Settings: files you didn't edit are replaced. In the ones you did, your changes are merged with the kit's.
# ~/.config/workers/.kit holds the kit's version of the last install, to tell the two apart.
python3 - "$here" ~/.config/workers <<'P'
import json, pathlib, subprocess, sys

kit, conf = map(pathlib.Path, sys.argv[1:])
GONE = object()


def merge(old, mine, new):
    """Key by key: the side that changed wins. ValueError when both changed the same thing."""
    if mine == new or new == old:
        return mine
    if mine == old:
        return new
    if all(isinstance(x, dict) for x in (old, mine, new)):
        out = {k: merge(*(d.get(k, GONE) for d in (old, mine, new))) for k in [*new, *(k for k in mine if k not in new)]}
        return {k: v for k, v in out.items() if v is not GONE}
    raise ValueError("both changed")


def in_history(data):
    """Without a record: is this file as some earlier version of the kit had it? Needs a kit made with git clone."""
    def git(*args, **kw):
        return subprocess.run(["git", "-C", str(kit), *args], capture_output=True, **kw)
    sha = git("hash-object", "--no-filters", "--stdin", input=data).stdout.decode().strip()
    return bool(sha) and git("cat-file", "-e", sha).returncode == 0


for src in sorted(p for p in (kit / "config").rglob("*") if p.is_file()):
    name = src.relative_to(kit / "config")
    dst, base = conf / name, conf / ".kit" / name
    beside, before = (dst.with_name(dst.name + end) for end in (".new", ".before-update"))
    new = src.read_bytes()
    mine = dst.read_bytes() if dst.exists() else None
    old = base.read_bytes() if base.exists() else None
    if old is None and mine is not None and in_history(mine):
        old = mine
    if mine is None or mine in (new, old):
        result = new
    elif old == new:   # your changes, and nothing new from the kit
        continue
    else:
        try:
            if old is None or src.suffix != ".json":
                raise ValueError("cannot merge")
            merged = merge(*(json.loads(x) for x in (old, mine, new)))
        except ValueError:   # also a file that isn't valid JSON
            beside.write_bytes(new)
            print(f"kept your {dst}. The kit's version is {beside}: take over what is new, or ask Claude to. "
                  "Workers may not work right until then.")
            continue
        result = (json.dumps(merged, indent=2, ensure_ascii=False) + "\n").encode()
        before.write_bytes(mine)
        print(f"updated {dst} and kept your changes (the file from before: {before})")
    for path, data in ((dst, result), (base, new)):
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
    beside.unlink(missing_ok=True)
P
say "Installed: ~/.local/bin/worker, ~/.config/workers, the skill ~/.claude/skills/workers"

export PATH="$HOME/.local/bin:$PATH"
if ! command -v claude >/dev/null; then
  say "" "Claude Code is not installed in here yet. Run:  curl -fsSL https://claude.ai/install.sh | bash" "then:  bash install.sh"
  exit 1
fi
say ""
~/.local/bin/worker doctor || exit 1
[ -f "${XDG_STATE_HOME:-$HOME/.local/state}/workers/claude/.credentials.json" ] || say "" "Last step, once:  ~/.local/bin/worker login"
