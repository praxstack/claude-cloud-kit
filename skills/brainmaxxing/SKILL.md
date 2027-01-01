---
name: brainmaxxing
description: Keep lasting notes across sessions with poteto's brainmaxxing. Use when the user says brainmaxxing, brain, reflect, ruminate or meditate, asks to remember what a session taught, or the repository has a brain/ folder.
---

# Brainmaxxing

Six skills by poteto, in `~/.claude/cloud-kit/shelf/`. Read the one you need and follow it, with the changes below.

| The user wants to | Read |
|---|---|
| Save what this session taught | `brain-reflect` |
| Find lessons in past sessions | `brain-ruminate` |
| Prune the notes and improve skills from them | `brain-meditate` |
| Write a phased plan, without building it | `brain-plan` |
| Review code or a plan against the principles | `brain-review` |
| Write or edit a note | `brain` |

## Where the notes live

Pick the first that fits, and say which you used:

1. **The repository has `brain/index.md`.** Read it at the start of the work, then the notes that bear on it. Commit new notes with the work.
2. **You have memory tools for this project.** That memory is the brain. Follow its own rules for files and its index, and leave out the `brain/` layout and wikilinks.
3. **Neither.** Offer to add a vault to the repository. Notes in a public repository are public, so say so and wait for a yes.

Never rely on the session's own disk, which is deleted. Never save secrets or sign-in data, and keep private details out of any repository.

## Adding a vault to a repository

Only when the user asks for one:

```bash
pin=ec4d8e43dee639d6f5d94aed3ca16af7b298ecfc
tmp="$(mktemp -d)" && git -C "$tmp" init -q &&
  git -C "$tmp" fetch -q --depth 1 https://github.com/poteto/brainmaxxing "$pin" &&
  git -C "$tmp" checkout -q FETCH_HEAD && [ ! -e brain ] && cp -R "$tmp/brain" . && cp "$tmp/LICENSE" brain/
```

Then add the text of `$tmp/CLAUDE.md` to the repository's `CLAUDE.md`, or to `AGENTS.md` if it uses that. Leave the two hooks out. They aren't needed, because that text tells every session to read the vault, and the one that rebuilds the index never runs as published: it matches a path where a tool name belongs. Update `brain/index.md` yourself when you add or remove a note.

## Changes to the six skills

- Where one runs `.agents/skills/meditate/` or `.agents/skills/ruminate/`, use `brain-meditate` or `brain-ruminate` on the shelf.
- Where `brain-meditate` takes a snapshot of `.agents/skills/`, use the folders this project's skills are really in. For the kit's own, that is `~/.claude/skills/` and `~/.claude/cloud-kit/shelf/`.
- When project memory is the brain, don't run the `brain/` snapshot, which would be empty. Read the memory files yourself and use their text in its place.
- Without a vault, read the `principle-*` folders on the shelf where a skill asks for `brain/principles.md`.
- `brain-ruminate` can only read sessions stored on this machine. In the cloud that is often just the current one, so say what it covered.
- Start subagents only when the user allows it, and use the model you are running on. `brain-ruminate` asks for up to ten.
- Skills in `~/.claude` are replaced at the next setup. To improve one of the kit's, open a pull request on the kit.
