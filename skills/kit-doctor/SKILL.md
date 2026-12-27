---
name: kit-doctor
description: Check, repair or update the shared cloud setup (claude-cloud-kit). Use when shared rules or skills are missing or stale, setup reported a problem, or the user asks if an environment is set up.
---

# Kit doctor

## Check

1. Read `~/.claude/cloud-kit/report.md`. It gives the version, the skills installed and any problems.
2. If there is no report, setup never finished here. If `~/.claude/CLAUDE.md` has a cloud-kit note, it says why. If not, the environment has no loader in its Setup script, or the one-line setup could not reach `raw.githubusercontent.com`.
3. Compare the version with the newest one:

```bash
git -C ~/.claude/cloud-kit/src log -1 --format=%H
git ls-remote "$(git -C ~/.claude/cloud-kit/src remote get-url origin)" main
```

Being a day or two behind is normal, because environments keep a cached copy for about two days.

## Repair or update this session

```bash
git -C ~/.claude/cloud-kit/src pull --ff-only && bash ~/.claude/cloud-kit/src/install.sh
```

If the folder is missing, use the command in the cloud-kit note, or clone the repository into it first. This changes only the current session. New rules are read when a session starts, so read `~/.claude/CLAUDE.md` now if you need them here.

## Fix it for every session

- **No loader:** add the setup line from the kit's README to the environment's Setup script, above anything already there. If you have a tool that edits this environment, propose the change with it. Otherwise give the user the line to paste.
- **Old copy:** saving any change to the Setup script rebuilds the cache.
- **Could not fetch:** the environment's network access must allow `github.com` and `raw.githubusercontent.com`.
- **A wrong rule or skill:** change it in the kit's repository with a pull request. Edits under `~/.claude` are lost.

## Report

Say which version is running, whether it is current, and what was wrong. Name the one action the user needs to take, if there is one.
