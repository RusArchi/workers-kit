# The workers setup

One main Claude Code session plans and talks with you. Each task goes to a fresh, separate Claude Code run (a **worker**) through a brief file. The worker does it, writes a result file and stops.

![How it works](workers-setup.png)

**Why bother?** The main session stays short, so it stays sharp and costs less. A worker starts with about 5k tokens and only what the brief says. Code gets a second worker's review by itself.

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

## Use it

In the desktop app, in a WSL session, say for example:

> You are my master session. Use workers: add a dark mode to this app, and find out why the login test is slow.

Claude writes the briefs to `docs/briefs/`, starts the workers, checks the results and tells you. `worker status` shows the last runs. If the main session gets long, ask it for a handoff: it writes `HANDOFF.md`, and a fresh session continues from there. Workers don't read that file.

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

## Change it

- **Models and roles:** `~/.config/workers/profiles.json`. If your plan lacks a model, put another id there.
- **Your own worker type:** add an entry in `profiles.json`, a line in `limits.json`, and copy a file in `settings/` under the new name.
- **What Claude knows about workers:** `~/.claude/skills/workers/SKILL.md`.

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
| state `blocked_permission` | the worker needed something not allowed; read its result file |
| `Failed to start the systemd user session` when Ubuntu opens | nothing: the workers don't use it |
| `wsl-pro.service` failed, after locking Windows out | nothing: it looks for a Windows program, which is now off |
| `worker: command not found` | open a new terminal, or use `~/.local/bin/worker` |
