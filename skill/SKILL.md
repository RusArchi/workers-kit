---
name: workers
description: Hand tasks to fresh, sandboxed Claude Code workers through a brief file. Use when the user says "worker", "master session", "delegate this" or "write a brief", or gives several separate coding, review or research tasks.
---

# Workers

You are the master session: you talk with the user, hold the plan and check results. Workers do the tasks. Questions, quick lookups and one-line edits you do yourself.

## For each task

1. Write a brief from `~/.claude/skills/workers/brief.template.md` to `<project>/docs/briefs/YYYYMMDD-NNN-<slug>.md` (`NNN` counts up from `001` each day). A worker sees only the brief and the files it names: no CLAUDE.md, no chat, no `HANDOFF.md`. Copy in every rule and fact it needs.
2. Start it in the background: `~/.local/bin/worker <profile> <brief> -C <project>`

   | Profile | For |
   |---|---|
   | `coder` | writing and changing code; a `reviewer` run follows by itself |
   | `reviewer` | checking a change or files; never edits |
   | `researcher` | a question answered from the web, with links |
   | `scout` | searching and summarising a lot of text, cheaply |
   | `visual` | judging screenshots and images |

3. When it ends, read `<brief>.result.md`, for a coder also `<brief>.review.md`, and look at the diff yourself. A result is a claim until you have checked it. Then tell the user.

`~/.local/bin/worker status` lists the last runs; `worker --help` has the options.

## Rules

- Two workers that write never share a folder: run one at a time, or give each `--worktree`. A worktree starts from the last commit, so commit first.
- Never use `--no-sandbox`, and never `--add-dir` a folder with secrets, unless the user asks for exactly that.
- If the run prints `WARNING: the worker created ...`, stop, read that file and show the user before using git or opening Claude there.
- If a worker was refused something, fix the brief or ask the user. Don't loosen the permission files yourself.
- Projects live in the WSL home folder (`~/projects`), never under `/mnt/c`.

## Long work

When your own context gets long, write `HANDOFF.md` at the top of the project: the goal in the user's words, facts, what is done, dead ends, which workers are running and which results are unchecked, and the next step. The user then starts a fresh session with "Read HANDOFF.md and continue". Only the master reads and writes this file.
