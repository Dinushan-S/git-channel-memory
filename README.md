# git-channel-memory

**Give every channel its own memory, kept as plain markdown in your GitHub repo.** Start a fresh AI session for each task and continue where the last one stopped, without paying to re-read a long chat.

No server, no database, no API key. Needs only git, bash and Python 3.

> **Status: early version (0.1).** The automated tests simulate cloud sessions with real git repos. It has not been proven yet in long daily use. Please [report problems](../../issues).

## Why

A long AI session re-reads its whole history on every message, so it gets slower and more expensive. Cloud sessions also start from a fresh copy of your repo, so anything that was not pushed is gone.

This toolkit saves the useful part (status, decisions, finished tasks) to git, and loads only one channel's notes next time.

## What is inside

| Part | Works in | What it does |
|---|---|---|
| **Skill** (`skills/channel-memory`) | Claude apps and agents that support skills | Adds "save channel" and "load channel" |
| **Hooks** (`files/channel_memory.py`) | Claude Code, including single-repo cloud sessions | Loads a channel when you type `#name`, and reminds the agent to save and push |
| **Installer** (`install.sh`) | Any git repo | Sets up both, and keeps your existing settings |

A *skill* is a set of saved instructions. A *hook* is a script that runs automatically.

## Install

### Claude Code

Run this inside your project. Replace `website` and `mobile-app` with your own channel names (a-z, 0-9 and `-`).

```bash
git clone --depth 1 https://github.com/Dinushan-S/git-channel-memory /tmp/git-channel-memory
bash /tmp/git-channel-memory/install.sh . website mobile-app
git add .claude knowledge CLAUDE.md
git commit -m "Add channel memory" && git push
```

Then merge it to your main branch and fill in **Goal** in each `knowledge/channels/<name>.md`.

### Claude apps (skill only)

Add [`skills/channel-memory/SKILL.md`](skills/channel-memory/SKILL.md) to your skills in Claude, and connect a **private** GitHub repo to the chat or channel. The hooks do not run here, so you say "save channel" yourself.

## Use

**Claude Code**

1. Start a new session: `#website fix the login bug`
2. The agent loads only that channel, does the task, saves notes and pushes.
3. Archive the session. For the next task, start another: `#website continue`

**With the skill**

1. `save channel` writes the notes and opens a pull request.
2. `load channel` in a new chat reads them and continues.

### Before you delete a channel

1. Say `save channel` and merge the pull request.
2. Open the files on GitHub and check them.
3. Create a new channel, connect the same repo and say `load channel`.
4. Delete the old one only if that worked. Notes are a summary, not a full copy of the chat.

## How it works

```
new session ──> fetch notes, including unmerged branches
#website ─────> load channels/website.md + the 5 newest task titles
work ─────────> one task
finish ───────> notes saved and pushed? if not, remind the agent once
too long ─────> suggest a fresh session with "#website continue"
```

```
knowledge/
  index.md
  channels/website.md                      current state, kept short
  tasks/2026-12-17-0500-fix-login.md       one note per finished task
  decisions/use-postgres.md                decisions every channel should know
```

Example channel file:

```markdown
---
type: Channel
title: website
description: Current state of the website channel.
---

## Goal
Launch the new shop.

## Now
Login is fixed. Checkout is half done.

## Next
Add the payment page.

## Rules
Use TypeScript everywhere.
```

## Settings

| Setting | Default | Meaning |
|---|---|---|
| `CHANNEL_MEMORY_LIMIT` (environment variable) | `120000` | Tokens before the agent suggests a fresh session |
| `autoCompactWindow` in `.claude/settings.json` | `200000` | Added by the installer only if you have no value |

## Limits

- The hooks remind the agent; the agent still writes the notes, so read them now and then.
- A hook cannot delete a session or open the next one. You do that.
- If two sessions change the same channel file at once, the newer version is loaded and git may ask you to resolve a conflict. Task notes are separate files, so they do not clash.
- Notes on any pushed branch are picked up, even if you never merge it.
- **Use a private repo** if the notes mention private work. Never store passwords or keys.

## Test

```bash
bash tests/test.sh
```

## Uninstall

Delete `.claude/hooks/channel_memory.py`, `.claude/skills/channel-memory/`, the three `channel_memory.py` entries in `.claude/settings.json`, and the marked section in `CLAUDE.md`. Your notes stay.

## Credits

All code here is original. The design learned from these projects, and no code was copied from them:

- [Open Knowledge Format (OKF)](https://github.com/GoogleCloudPlatform/knowledge-catalog) by Google Cloud: the note format
- [OKF Agent Memory](https://github.com/okf-memory/okf-agent-memory): git-based agent memory. Its `okf` command can search these notes
- [claude-mem](https://github.com/thedotmack/claude-mem): saving memory through hooks
- [ai-memory](https://github.com/akitaonrails/ai-memory): handing work to the next session

This is an independent project, not made or endorsed by Anthropic or Google.

## License

[MIT](LICENSE)
