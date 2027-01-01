# claude-cloud-kit

One set of working rules and skills for every Claude Code cloud environment. You add one line to each environment once. After that, you change things here and every environment picks them up.

```mermaid
flowchart LR
    R["This repository<br/>rules, skills, tools"]
    L["Loader<br/>in each environment's Setup script"]
    S["Every session<br/>starts with the rules and skills"]
    R -->|"fetched at each rebuild,<br/>about every two days"| L --> S
    S -->|"a better rule or skill,<br/>as a pull request"| R
```

## Set up an environment

1. Open the environment at [claude.ai/code](https://claude.ai/code) and select **Setup script**.
2. Add this line, and save. If there's already a script, put the line right under its first line (`#!/bin/bash`) and keep the rest.

   ```bash
   curl -fsSL --retry 3 --max-time 20 https://raw.githubusercontent.com/praxstack/claude-cloud-kit/main/loader.sh | bash || true
   ```

   It runs [`loader.sh`](loader.sh). You can paste that whole file instead, which also tells Claude when GitHub couldn't be reached.
3. Start a new session and ask: "Is the cloud kit set up?"

The environment's network access must allow `github.com` and `raw.githubusercontent.com`. The default **Limited** level does.

## What's inside

| Part | What it does |
|---|---|
| [`rules/shared.md`](rules/shared.md) | How to work: a high bar, teamwork, helping the community, safety, plain reporting. Every session reads it at the start. |
| [`skills/coordinate`](skills/coordinate/SKILL.md) | Split work across people or sessions without collisions |
| [`skills/handover`](skills/handover/SKILL.md) | Pass work on, or pick it up, without a meeting |
| [`skills/prove-it`](skills/prove-it/SKILL.md) | Check that work really works before calling it done |
| [`skills/contribute`](skills/contribute/SKILL.md) | Be a good contributor to projects you don't own |
| [`skills/kit-doctor`](skills/kit-doctor/SKILL.md) | Check, repair or update this setup |
| [`skills/ui-craft`](skills/ui-craft/SKILL.md) | Pick the right design, motion or review skill for interface work |
| [`skills/eng-craft`](skills/eng-craft/SKILL.md) | Pick the right engineering skill from pstack, tstack, Matt Pocock and Superpowers |
| [`skills/teach-me`](skills/teach-me/SKILL.md) | Teach a topic, by quizzing, by lessons or both |
| [`skills/brainmaxxing`](skills/brainmaxxing/SKILL.md) | Keep lasting notes across sessions, somewhere that survives the session |
| [`skills/sources.txt`](skills/sources.txt) | Skills from other public repositories, each pinned to an exact commit |
| [`skills/shelf.txt`](skills/shelf.txt) | More of the same, installed but not listed. A listed skill points to them, so they take no room in the skill list. |
| [`tools/`](tools) | Ubuntu, npm and Python packages that cloud sessions don't already have. The Python ones make PDFs and stay in the kit's own folder. |
| [`tools/gstack.txt`](tools/gstack.txt) | The gstack version to install, if any. It takes about 750 MB. To leave it out of one environment, end the setup line with `KIT_GSTACK=0 bash` in place of `bash`. |

## How it behaves

- **It never blocks a session.** If something fails, the session still starts, and Claude is told what is missing.
- **It only touches its own files.** Your existing `~/.claude/CLAUDE.md` text and skills stay as they are.
- **It leaves a report** at `~/.claude/cloud-kit/report.md`.

## Changing it

Open a pull request. `bash tests/run.sh` checks the files and runs the real loader in throwaway folders.

The loader follows `main`, and what it fetches runs as root in every environment. Review changes to `install.sh`, `skills/sources.txt`, `skills/shelf.txt` and `tools/` with that in mind. To hold an environment at one version, paste all of `loader.sh` into its Setup script and set `KIT_REF` there to a tag. The one-line setup always follows `main`.

Rules and skill descriptions take up room in every session, so the bar for adding one is high:

- It helps in almost every project. Anything specific belongs in that project's own `CLAUDE.md` or `.claude/skills`.
- It changes what Claude does. If Claude already does it, leave it out.
- It contains nothing personal and no secrets. This repository is public.

## Use it yourself

Fork it, change the address in `loader.sh` and in the setup line to your fork, and make the rules your own. [Apache 2.0 licensed](LICENSE).
