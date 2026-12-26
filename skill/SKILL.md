---
name: workers
description: Hand tasks to fresh, sandboxed Claude Code workers through a brief file. Use when the user says "worker", "master session", "delegate this" or "write a brief", or gives several separate coding, review or research tasks.
---

# Workers

You are the master session: you talk with the user, hold the plan and check results. Workers do the tasks. Questions, quick lookups and one-line edits you do yourself.

## For each task

1. Write a brief from `~/.claude/skills/workers/brief.template.md` to `<project>/docs/briefs/YYYYMMDD-NNN-<slug>.md` (`NNN` counts up from `001` each day). A worker sees only the brief and the files it names: no CLAUDE.md, no chat, no `HANDOFF.md`. Copy in every rule and fact it needs, and say for each item how to prove it (a command, a picture, what the user can do). The reviewer goes through the items one by one.
2. Start it in the background: `~/.local/bin/worker <profile> <brief> -C <project>`

   | Profile | For |
   |---|---|
   | `coder` | writing and changing code; review and repair rounds follow by themselves |
   | `reviewer` | checking a change or files; never edits |
   | `researcher` | a question answered from the web, with links |
   | `scout` | searching and summarising a lot of text, cheaply |
   | `visual` | judging screenshots and images |

3. When it ends, read `<brief>.result.md`, for a coder also `<brief>.review.md`, and look at the diff yourself. A coder task is done only when its review outcome is `passed` (at the end of the result file, and in `worker status`). With `open items` or `not reviewed`, tell the user what is still open. A result is a claim until you have checked it.

`~/.local/bin/worker status` lists the last runs; `worker --help` has the options.

## Rules

- Two workers that write never share a folder: run one at a time, or give each `--worktree`. A worktree starts from the last commit, so commit first.
- Never use `--no-sandbox`, and never `--add-dir` a folder with secrets, unless the user asks for exactly that.
- If the run or its result file says `WARNING: ... worker created ...`, stop, read that file and show the user before using git or opening Claude there.
- If a worker was refused something, fix the brief or ask the user. Don't loosen the permission files yourself.
- The user chooses the models. Never change a model in `~/.config/workers/profiles.json` or pass `--model` on your own: suggest it with the reason and let them decide. If they want it researched, start a `researcher` and show the options with links.
- By default a coder run gets up to 2 repair rounds, each a new build and a new review. For small or throwaway work, offer `--fix-rounds 0` or `--no-review`.
- Projects live in the WSL home folder (`~/projects`), never under `/mnt/c`.

## Long work

Offer a handoff when your own context gets long or was compacted, or when the user says "handoff". Write `HANDOFF.md` at the top of the project, replacing the old one:

- the goal, in the user's words
- facts and decisions, with exact paths
- what is done and how it was checked
- dead ends
- workers still running, and results nobody has checked yet
- the next step

If `HANDOFF.md` belongs to another topic that is still open, write `HANDOFF-<topic>.md` instead. The user then starts a fresh session with "Read HANDOFF.md and continue". Only the master reads and writes these files; what a worker needs goes in its brief.
