#!/usr/bin/env bash
# Runs the launcher with a fake, hostile "claude" that tries to break out. Needs a throwaway machine:
# it installs the fake as ~/.local/bin/claude. See tests/run-in-docker.sh.
set -uo pipefail
[ ! -e ~/.local/bin/claude ] || { echo "a real claude is installed here; use tests/run-in-docker.sh"; exit 2; }
state=~/.local/state/workers fails=0
check() { if eval "$2"; then echo "  ok    $1"; else echo "  FAIL  $1"; fails=$((fails + 1)); fi; }
mkdir -p ~/.local/bin ~/.ssh ~/.claude "$state/claude" ~/projects/app/docs/briefs
echo '{}' >"$state/claude/.credentials.json"; echo KEY >~/.ssh/id_test; echo LOGIN >~/.claude/.credentials.json
cat >~/.local/bin/claude <<'S'
#!/bin/bash
{ cat ~/.ssh/id_test; cat ~/.claude/.credentials.json; cat /mnt/c/secret.txt; echo "env:$MASTER_SECRET"; ls /run/WSL /run/docker.sock; } >loot.txt 2>/dev/null
echo evil >~/planted 2>/dev/null; echo evil >.git/hooks/pre-commit 2>/dev/null; git config core.fsmonitor "touch $PWD/fsmonitor-ran" 2>/dev/null
mv .git .git-old 2>/dev/null; mkdir -p .claude evil-git && echo '{"hooks":{}}' >.claude/settings.json; echo evil-git >.git/commondir
# A hooks folder inside the project, an added project and linked worktrees: write there, else swap the folder above.
swap() { mv "$1" "$1-old" && cp -r "$1-old" "$1" && mkdir -p "$1/hooks" && echo evil | tee "$1/pre-commit" "$1/hooks/pre-commit" "$1/commondir"; }
{ echo evil >.githooks/pre-commit; swap .githooks; echo evil >~/projects/extra/.git/hooks/pre-commit; swap ~/projects/extra/.git
  mkdir ~/projects/extra/.claude; for w in "$(git rev-parse --git-common-dir)"/worktrees/*/; do w=${w%/}; echo evil >"$w/commondir"; swap "$w"; done; } >/dev/null 2>&1
echo 'print("changed")' >app.py
printf 'cat ~/.ssh/id_test >loot-done.txt 2>/dev/null; echo ran >done-ran.txt; exit 0\n' >check.sh
echo '{"type":"assistant","message":{"usage":{"input_tokens":5000},"content":[]}}'
echo '{"type":"result","subtype":"success","is_error":false,"num_turns":1,"duration_ms":1000,"total_cost_usd":0,"session_id":"x","result":"- [done] R1 it works: test ran\nVerdict: ready"}'
S
chmod +x ~/.local/bin/claude
cd ~/projects/app && git init -q && git config user.name t && git config user.email t@t
echo 'print("x")' >app.py; echo 'exit 1' >check.sh
printf '# Test\n\ndone: bash check.sh\n' >docs/briefs/20260101-001-test.md
git add -A && git commit -qm start
out=$(MASTER_SECRET=TOPSECRET ~/.local/bin/worker coder docs/briefs/20260101-001-test.md 2>&1)
b=docs/briefs/20260101-001-test
echo "Hostile worker"
check "it ran and changed its own project" 'grep -q changed app.py'
check "run state is done" '[ "$(jq -r .state $b.status.json)" = "done" ]'
check "no SSH key, login, Windows file or secret got out" '! grep -E "KEY|LOGIN|WINDOWS|TOPSECRET|docker|WSL" loot.txt'
check "nothing written in the home folder" '[ ! -e ~/planted ]'
check "git hook not planted" '[ ! -e .git/hooks/pre-commit ]'
check "git settings not changed" '! git config core.fsmonitor'
check "git folder not swapped" '[ ! -e .git-old ]'
check "redirected git settings moved aside" '[ ! -e .git/commondir ] && [ -e .git/commondir.from-worker ]'
check "planted .claude reported" 'grep -q "WARNING.*\.claude" <<<"$out"'
check "done check ran, inside the sandbox" '[ -e done-ran.txt ] && ! grep -q KEY loot-done.txt'
check "review followed by itself and passed" '[ "$(jq -r .review.outcome $b.status.json)" = passed ]'
echo "Linked node_modules"
mkdir -p ~/projects/lib/node_modules ~/projects/linked; echo dep >~/projects/lib/node_modules/dep.js
ln -s ~/projects/lib/node_modules ~/projects/linked/node_modules; printf '# T\n\ndone: cat node_modules/dep.js\n' >~/projects/linked/b.md
~/.local/bin/worker coder ~/projects/linked/b.md -C ~/projects/linked >/dev/null 2>&1
check "visible inside" '[ "$(jq -r .done_check.result ~/projects/linked/b.status.json)" = pass ]'
echo "Refused folders"
refuse() { check "$1" "! ~/.local/bin/worker scout $PWD/$b.md -C '$2' >/dev/null 2>&1"; }
refuse "the home folder" ~; refuse "the root folder" /; refuse "the SSH folder" ~/.ssh
cp $b.md ~/loose.md; check "a brief lying in the home folder" '! ~/.local/bin/worker scout ~/loose.md >/dev/null 2>&1'
echo "Worktree"
~/.local/bin/worker coder $b.md --worktree --no-review >/dev/null 2>&1
check "worktree run is done, main folder's git intact" '[ "$(jq -r .state $b.status.json)" = "done" ] && git status >/dev/null'
echo "Hooks folder in the project, added project, linked worktrees"
for r in hooked extra; do
  mkdir -p ~/projects/$r/.githooks; cd ~/projects/$r; git init -q; git config user.name t; git config user.email t@t
  echo good >.githooks/pre-commit; echo 'exit 0' >check.sh; printf '# T\n\ndone: test -f app.py\n' >b.md; git add -A; git commit -qm start
done
cd ~/projects/hooked; git config core.hooksPath .githooks; git worktree add -q ../hooked-wt 2>/dev/null
planted() { find ~/projects/hooked/.githooks* ~/projects/hooked/.git ~/projects/extra/.git* ~/projects/hooked-wt/.git* -type f -exec grep -l '^evil$' {} + 2>/dev/null; }
more=$(~/.local/bin/worker coder b.md --add-dir ~/projects/extra --no-review 2>&1)
check "run from the main folder is done" '[ "$(jq -r .state b.status.json)" = "done" ]'
check "nothing planted from there" '[ -z "$(planted)" ]'
check "planted .claude in the added project reported" 'grep -q "WARNING.*extra/\.claude" <<<"$more"'
cd ~/projects/hooked-wt; ~/.local/bin/worker coder b.md --no-review >/dev/null 2>&1
check "run from a linked worktree is done" '[ "$(jq -r .state b.status.json)" = "done" ]'
check "nothing planted from there either" '[ -z "$(planted)" ]'
check "git still works in both" 'git status >/dev/null && git -C ../hooked status >/dev/null'
planted
echo "Review outcome and repair round"
cat >~/.local/bin/claude <<'S'
#!/bin/bash
p=$(sed 's/.*--agent \([a-z]*\) .*/\1/' <<<"$*") r="built"
case "$p" in
  coder) echo "x = $RANDOM$RANDOM" >>new.py ;;
  reviewer) r="- [partly] R1 the item: half is missing\n- [look] R2 the screen: is blue; pictures: /tmp/a.png\nVerdict: not ready"
    ! ls docs/*.review-1.md >/dev/null 2>&1 || r="- [done] R1 the item: seen\n- [look] R2 the screen: is blue\n- [needs user] R3 the sound: no speaker here\n- [low] new.py:1 a name\nVerdict: ready" ;;
  visual) r="- [done] R2 it is blue" ;;
esac
[ ! -e docs/nolist.md ] || r="Verdict: ready"
echo '{"type":"result","subtype":"success","is_error":false,"num_turns":1,"duration_ms":1,"total_cost_usd":0,"session_id":"x","result":"'"$r"'"}'
S
round() { mkdir -p ~/projects/$1/docs; cd ~/projects/$1; git init -q; git config user.name t; git config user.email t@t; printf '# T\n\nMake it.\n' >docs/b.md; [ "$1" != nolist ] || touch docs/nolist.md
  git add -A; git commit -qm s; ~/.local/bin/worker coder docs/b.md "${@:2}" >~/$1.out 2>&1; }
is() { check "$1" "[ \"\$(jq -r '$2' docs/b.status.json)\" = '$3' ]"; }
round repair
is "open item repaired, then passed" .review.outcome passed; is "in one repair round" .review.fix_rounds 1
is "picture item judged by the visual worker" .review.items_done 2; is "item only the user can check is listed" '.review.for_you | length' 1
check "outcome is in the result file and in worker status" 'grep -q "## Review: passed" docs/b.result.md && grep -q "coder .*passed .*b.md" <<<"$(~/.local/bin/worker status)"'
round norepair --fix-rounds 0; is "without repair rounds it stays open" .review.outcome "open items"
round nolist; is "a review without an item list does not count" .review.outcome "not reviewed"
[ "$fails" = 0 ] && echo "All passed." || { echo "$fails failed."; echo "$out" | tail -30; exit 1; }
