#!/usr/bin/env bash
# Tests what install.sh does with settings that are already there. Every case gets its own temporary home folder,
# so it is safe to run anywhere.
set -uo pipefail
src=$(cd "$(dirname "$0")/.." && pwd -P)
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
export PATH=/usr/bin:/bin GIT_CONFIG_GLOBAL=/dev/null   # no claude in the PATH: install.sh stops before the doctor
n=0 fails=0
check() { if eval "$2"; then echo "  ok    $1"; else echo "  FAIL  $1"; fails=$((fails + 1)); fi; }
install() { out=$(bash "$kit/install.sh" 2>&1); }
edit() { jq "$2" "$1" >"$tmp/x" && cat "$tmp/x" >"$1"; }   # edit <file> <jq filter>
get() { jq -r "$1" "$p"; }
fresh() {  # a new home folder and a new copy of the kit, installed
  n=$((n + 1)); export HOME=$tmp/$n/home
  kit=$tmp/$n/kit conf=$HOME/.config/workers p=$HOME/.config/workers/profiles.json kp=$tmp/$n/kit/config/profiles.json
  mkdir -p "$HOME" "$kit"; cp -r "$src"/{bin,config,skill,install.sh} "$kit"; install
}

echo "Nothing edited"
fresh
edit "$kp" '.reviewer.prompt="NEW"'; echo NEW >>"$kit/config/review.template.md"; install
check "the new settings are installed" '[ "$(get .reviewer.prompt)" = NEW ] && grep -q NEW "$conf/review.template.md"'
check "no leftover .new files" '[ ! -e "$p.new" ] && [ ! -e "$conf/review.template.md.new" ]'

echo "Your model and your own worker type"
fresh
edit "$p" '.coder.model="mine" | .writer={"model":"w","prompt":"w","tools":["Read"]}'
edit "$kp" '.coder.prompt="NEW" | .scout.model="kit-scout"'; install
check "your model and worker type stay" '[ "$(get .coder.model)" = mine ] && [ "$(get .writer.model)" = w ]'
check "the kit's other changes arrive" '[ "$(get .coder.prompt)" = NEW ] && [ "$(get .scout.model)" = kit-scout ]'
check "the file from before is kept" '[ -e "$p.before-update" ] && [ "$(jq -r .coder.prompt "$p.before-update")" != NEW ]'
edit "$kp" '.coder.prompt="NEWER"'; install
check "the update after that works too" '[ "$(get .coder.prompt)" = NEWER ] && [ "$(get .coder.model)" = mine ]'

echo "You and the kit changed the same thing"
fresh
edit "$p" '.coder.model="mine"'; echo MINE >>"$conf/review.template.md"
edit "$conf/settings/coder.json" '.permissions.deny+=["Bash(mine)"]'
edit "$kp" '.coder.model="kit"'; echo KIT >>"$kit/config/review.template.md"
edit "$kit/config/settings/coder.json" '.permissions.deny+=["Bash(kit)"]'; install
check "yours stays" '[ "$(get .coder.model)" = mine ] && grep -q MINE "$conf/review.template.md" && grep -q "Bash(mine)" "$conf/settings/coder.json"'
check "the kit's lies next to it" '[ "$(jq -r .coder.model "$p.new")" = kit ] && grep -q KIT "$conf/review.template.md.new" && grep -q "Bash(kit)" "$conf/settings/coder.json.new"'
check "the installer says so" '[ "$(grep -c "kept your" <<<"$out")" = 3 ]'

echo "Broken settings file"
fresh; echo '{ broken' >"$p"; edit "$kp" '.coder.model="kit"'; install
check "left alone" '[ "$(cat "$p")" = "{ broken" ] && [ -e "$p.new" ]'

echo "Installed by an older kit, which kept no record"
fresh; [ ! -d "$conf/.kit" ] || mv "$conf/.kit" "$tmp/$n/record"
git -C "$kit" init -q; git -C "$kit" add -A; git -C "$kit" -c user.name=t -c user.email=t@t commit -qm old
edit "$kp" '.reviewer.prompt="NEW"'; edit "$kit/config/limits.json" '.coder.max_turns=7'; edit "$conf/limits.json" '.scout.max_turns=9'; install
check "unedited: replaced" '[ "$(get .reviewer.prompt)" = NEW ]'
check "edited: kept, the kit's next to it" '[ "$(jq .scout.max_turns "$conf/limits.json")" = 9 ] && [ -e "$conf/limits.json.new" ]'

if [ "$fails" = 0 ]; then echo "Updates work."; else echo "$fails failed"; exit 1; fi
