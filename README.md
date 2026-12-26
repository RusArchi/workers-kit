# The workers setup

One main Claude Code session plans and talks with you. Each task goes to a fresh, separate Claude Code run (a **worker**) through a brief file. The worker does it, writes a result file and stops.

![How it works](workers-setup.png)

**Why bother?** The main session stays short, so it stays sharp and costs less. A worker starts with about 5k tokens and only what the brief says. Code gets a second worker's review by itself.

## What's in it

| Piece | What it is | Where it ends up |
|---|---|---|
| `worker` | the launcher: a script that starts one worker, watches it and saves its result | `~/.local/bin/worker` |
| Profiles | the worker types: role, tools and model of each | `~/.config/workers/profiles.json` |
| Permissions and caps | what each type may do, and its limit on turns, time and cost | `~/.config/workers/settings/`, `limits.json` |
| The skill | tells your main session when and how to use workers | `~/.claude/skills/workers/` |
| Briefs and results | one Markdown file per task, and the worker's answer next to it | `docs/briefs/` in your project |

One coding task runs like this:

1. The main session writes a brief: the task, the facts, what may change, and how to prove each item.
2. A `coder` does it. If the brief names a check command, the launcher runs it.
3. A `reviewer` goes through every item of the brief. Items only a picture can settle go to a `visual` worker.
4. If something is still open, a fresh `coder` finishes it and the review runs again, at most twice.
5. The launcher writes the outcome: `passed`, `open items` or `not reviewed`. Only `passed` counts as done.

## Set it up on Windows

The workers run in **WSL2** (Linux inside Windows), because their sandbox needs Linux. You keep using the Claude Code **desktop app** on Windows: it can run a session inside WSL, and that session starts the workers.

1. **WSL2 with Ubuntu.** In PowerShell as administrator: `wsl --install`, restart, open Ubuntu, make a user. If you already use WSL for other things, give the workers their own Ubuntu, so step 6 touches nothing else: `wsl --install Ubuntu --name workers`. `wsl -l -v` must say version 2.
2. **Claude Code, inside Ubuntu:**

   ```bash
   curl -fsSL https://claude.ai/install.sh | bash
   ```

   If it warns that `~/.local/bin` is not in your PATH, close the Ubuntu window and open it again.

3. **This kit, inside Ubuntu.** Copy the `workers-kit` folder to your Ubuntu home, not to `C:`. In Windows Explorer, that is `\\wsl.localhost\Ubuntu\home\<your Ubuntu user>` (use the name `wsl -l` shows, if it isn't `Ubuntu`). Then, in Ubuntu:

   ```bash
   cd ~/workers-kit && bash install.sh
   ```

   It installs what is missing, then tests the sandbox. Every line should say `ok` or `note`. Don't go on with a `FAIL`.
4. **Sign the workers in, once.** They have their own login, so they never see yours:

   ```bash
   ~/.local/bin/worker login
   ```

5. **The desktop app.** Start a new session in the Code tab. Click the **Local** button, then **Other machines** (or **WSL**), choose your Ubuntu, and pick a project folder such as `~/projects/my-app`. If your Ubuntu isn't in the list, quit the app completely (tray icon → Quit) and open it again; an app that was already running when you made the Ubuntu may not show it.
6. **Lock Windows out, once step 5 works.** This stops everything in this Ubuntu, your main session too, from seeing `C:` or starting Windows programs:

   ```bash
   bash ~/workers-kit/install.sh --lock-windows
   ```

   Then restart this Ubuntu with the command it prints, open it again and run `worker doctor`.

   It affects the whole Ubuntu, so skip it if you use `C:` or `code .` from there. If the desktop app stops working with it, undo it with `--unlock-windows`. The workers' own sandbox hides Windows either way.

## Choose your options

These are the defaults. Decide which ones you want.

| Option | Default | To change it |
|---|---|---|
| **Sandbox** (bwrap): the worker sees only its project folder | on | `"sandbox": false` in `limits.json`, or `--no-sandbox` for one run. Then only the permission rules protect you |
| **Windows locked out** of the whole Ubuntu | off | step 6 above |
| **Automatic review** of code | on | `--no-review` for one run |
| **Repair rounds** after a review | up to 2 | `--fix-rounds 0` to `9`. With 2, one task can cost three builds and three reviews |
| **Own copy of the project** (a git worktree) per worker | off | `--worktree`; use it when two workers write at the same time |
| **Caps** on turns, time and cost | on | `limits.json` |

You don't type the `--` options yourself: tell the main session, for example "no repair rounds for this one".

### Which sandbox?

The kit uses **bwrap** (bubblewrap), a small Linux tool. It puts the whole worker in the box, needs no Docker, and starts at once. It does not limit the internet. The other ways:

- **Claude Code's own sandbox** (`/sandbox`) also uses bwrap on Linux, but covers only shell commands, not Claude's own file tools. It can limit which websites are reached. It suits your main session, which this kit doesn't box in.
- **A container or a virtual machine** separates more and takes more work to set up.

Anthropic compares them all in [Choose a sandbox environment](https://code.claude.com/docs/en/sandbox-environments).

## Choose your models

Which model does what is **your decision**. The kit has to start with something, so it comes with these. They are one person's picks from December 2026, not a test result for your work:

| Task | Profile | Comes with | Why | Think about |
|---|---|---|---|---|
| Writing code | `coder` | Opus 5.6 | hard changes across many files, long runs | Sonnet 5.6 for small, well-described tasks |
| Reviewing | `reviewer` | Opus 5.6 | finds more real bugs than the Opus before it, but also more false alarms | a different model from the coder, so they don't share blind spots |
| Research on the web | `researcher` | Sonnet 5.6 | enough for finding and comparing sources | Opus 5.6 when the question needs hard judgement |
| Searching a lot of text | `scout` | Haiku 5.5 | fast and cheap | Sonnet 5.6 if it misses things |
| Judging pictures | `visual` | Fable 5.2 | the author's pick for screenshots and images; not measured | Opus 5.6 if your plan has no Fable |

Before you settle, look at three things: what your plan includes, what each model costs, and how it does on **your** tasks. Start with [the models](https://platform.claude.com/docs/en/models/overview) and [how to choose one](https://platform.claude.com/docs/en/about-claude/models/choosing-a-model). You can have the research done and still decide yourself:

> Use a researcher worker: which Claude model fits each profile in `~/.config/workers/profiles.json`, for the work I do in this project? Use Anthropic's current docs and independent tests, with links. Show me the options with price and trade-offs. Don't change anything; I'll decide.

To set your choice, change `"model"` in `~/.config/workers/profiles.json`. You can add `"effort"` next to it (`low` to `max`: how long the model thinks). To try one out first, ask for a single run with `--model <id>`. Models change every few months, so look again then. The kit runs Claude models only.

## Use it

In the desktop app, in a WSL session, say for example:

> You are my master session. Use workers: add a dark mode to this app, and find out why the login test is slow.

Claude writes the briefs to `docs/briefs/`, starts the workers, checks the results and tells you. `worker status` shows the last runs and their review outcome.

### Long work: `HANDOFF.md`

A long session gets slower, costs more and starts to forget. So move to a fresh one before that:

1. Say **"write a handoff"**. The main session writes `HANDOFF.md` in the project: the goal in your words, the facts, what is done, what didn't work, which workers are running, which results are unchecked, and the next step.
2. Start a new session in the same folder and say **"Read HANDOFF.md and continue"**.

- **Only the main session writes and reads it.** A worker never gets it; its brief carries what it needs.
- **Two topics at once?** Use one file each, `HANDOFF-<topic>.md`, or they overwrite each other.
- **It is a note, not history.** The next handoff replaces it.

## What the sandbox does, and what it doesn't

| A worker can't | A worker still can |
|---|---|
| see your home folder, SSH keys, or your own Claude login | use the internet, and servers running on your computer |
| see `C:` or start Windows programs | read the workers' own Claude login |
| reach Docker, or become root | change anything in the project folder you gave it |
| change existing git hooks, git settings, `.claude/` or `.mcp.json` (if it creates a new one, the summary warns you) | read system files such as `/etc` |

So:

- **Keep secrets out of the project folder.** A worker can read an `.env` there with a shell command, and it has internet.
- **Read a worker's code before you run it yourself**, as with code from a stranger. Your own terminal has no sandbox.
- **Keep the project in git and commit first**, so you can always go back.
- **Git submodules are the exception:** their hooks and settings aren't locked.
- **The main session isn't in this sandbox.** It has the normal Claude Code permission prompts.
- Each run also has a cap on turns, time and cost (`~/.config/workers/limits.json`). On a subscription the cost is an estimate, and it counts towards your usage.

After a Windows or WSL update, run `worker doctor` again. It tries to break out of the sandbox and says what held.

## Change more

- **Models:** see [Choose your models](#choose-your-models). **Roles:** the `prompt` texts in the same file.
- **Your own worker type:** add an entry in `profiles.json`, a line in `limits.json`, and copy a file in `settings/` under the new name.
- **The picture at the top:** edit `tools/draw-picture.py` and run it with `python3`.
- **What Claude knows about workers:** `~/.claude/skills/workers/SKILL.md`.

## Update

Get the newest kit (`cd ~/workers-kit && git pull`, or copy the folder again), then run `bash install.sh`. Settings you didn't edit are replaced; in the ones you did, your changes stay. If you and the kit changed the same thing, yours stays, the kit's version lies next to it as `.new`, and the installer tells you.

## Remove it

In Ubuntu:

```bash
rm -rf ~/.local/bin/worker ~/.config/workers ~/.claude/skills/workers ~/.local/state/workers
```

This also removes the workers' login and logs. If you locked Windows out, run `bash ~/workers-kit/install.sh --unlock-windows` first. If you made an Ubuntu only for the workers, `wsl --unregister <its name>` in PowerShell deletes all of it, **including the projects in it**.

## If something fails

| Message | Do |
|---|---|
| `the sandbox does not start` | Ubuntu may be blocking bwrap: see [the Claude Code docs](https://code.claude.com/docs/en/sandbox-troubleshooting) |
| `the workers are not signed in yet` | `~/.local/bin/worker login` |
| `... is on a Windows drive` | move the project to `~/projects` in Ubuntu |
| review `open items` | the repair rounds are used up; the end of the result file lists what is open. Decide with the main session |
| review `not reviewed` | nobody checked this work; the result file says why |
| state `blocked_permission` | the worker needed something not allowed; read its result file |
| `Failed to start the systemd user session` when Ubuntu opens | nothing: the workers don't use it |
| `wsl-pro.service` failed, after locking Windows out | nothing: it looks for a Windows program, which is now off |
| `worker: command not found` | open a new terminal, or use `~/.local/bin/worker` |
