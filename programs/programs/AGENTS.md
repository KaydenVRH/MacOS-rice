# Working in ~/programs

Every folder here is its own project, and most are their own git repo
(github.com/KaydenVRH/<name>): kshell, kshell-private (kshell's private
add-ons, linked into kshell and never committed there), ked, lwp, yt-tui,
recall, netsight, homebrew-tap, fleet, FlickLock, skyfish, wallpapers, vox,
portfolio, and `projects` (KaydenVRH/Projects: now only the old Python lwp).
Commit and push inside the repo you changed. A project's own notes (README,
CLAUDE.md, AGENTS.md) come first.

This file lives in ~/dotfiles (programs/programs/AGENTS.md), linked here by
Stow.

## Telling the user you are done, or stuck

The desktop shell is `kshell`, which has its own notification centre. Do not
assume the user is watching the terminal: say so there when a task finishes,
and especially when you are blocked on them.

```sh
~/dotfiles/scripts/agent-notify.sh done      opencode "ked builds and tests pass"
~/dotfiles/scripts/agent-notify.sh attention opencode "need a decision on X"
~/dotfiles/scripts/agent-notify.sh error     opencode "cross-build failed"
```

- **Always** send `done` when you finish a piece of work — a card is the
  signal that you are done, not a courtesy. `attention` the moment you need an
  answer or an approval, `error` when you stopped without finishing.
- Start the turn with `~/dotfiles/scripts/agent-notify.sh stamp <agent>` and
  short turns stay quiet (under 8 s by default); `attention` always speaks.
- Prefix with `KSHELL_NOTIFY_ALWAYS=1` so it is never suppressed: a terminal
  can be frontmost while your pane is not the one on screen (several agents
  share one window), so focus is not a good reason to stay quiet.
- It falls back to a macOS banner if kshell isn't running, so it is always
  safe to call.
- The project name comes from the working directory, so call it from the
  project you were working in.
- OpenCode and Claude Code already do this automatically through their hooks;
  this section is for every other agent or harness.

## Committing

- **Commit and push when the change is substantial.** The user's standing
  instruction: a big change (a feature, a fix with tests, a refactor) lands as
  a commit on `main` and is pushed, without asking first.
- Group by intent, not by timestamp. Never mix unrelated projects in one
  commit.
- **No secrets, ever.** `.env`, tokens, keys, credentials, private URLs — none
  of them belong in a commit. Check `git diff` before staging; if something
  looks like a credential, stop and ask.
- Small things (a typo, a one-line comment) can ride along with the next real
  change rather than getting a commit of their own.

## Builds the user runs

`~/.local/bin` links to each project's release build, so finish with one:
`cargo build --release` for the Rust ones (lwp, yt-tui, recall, netsight,
ked), `scripts/build.sh` for kshell (it signs the binary; see its CLAUDE.md).
