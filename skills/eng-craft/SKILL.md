---
name: eng-craft
description: Choose the right engineering skill from pstack, tstack, Matt Pocock's skills and Superpowers. Use for a hard bug, an unclear or large change, architecture, a plan, tests, delegating to subagents, or taking a pull request to ready.
---

# Engineering craft

These skills are installed in `~/.claude/cloud-kit/shelf/`, but they aren't in your skill list. Read `~/.claude/cloud-kit/shelf/<name>/SKILL.md` and follow it from that folder. When one names another skill, look for it there too. `superpowers:name` means `name`.

Small, clear tasks need none of this. Otherwise pick **one** skill for the step you are on. Several of them cover the same step, and running two costs time without adding certainty.

| Step | Use | Instead, when |
|---|---|---|
| Work out what the user wants | `brainstorming` | `grilling`: they want their plan questioned |
| Understand code | `how` | `why`: the question is how it came to be this way |
| Research from primary sources | `research` | |
| Name and model the domain | `domain-modeling` | |
| Design types and modules | `architect` | `codebase-design`: where a module boundary goes. `improve-codebase-architecture`: existing code |
| Try an idea cheaply | `prototype` | `arena`: compare several full attempts |
| Plan a long change | `writing-plans` | |
| Carry out a plan | `executing-plans` | `subagent-driven-development`: tasks are independent and subagents are allowed |
| Run work in parallel | `dispatching-parallel-agents` | `swarm`: many workers. `using-git-worktrees`: separate checkouts |
| Find a bug | `systematic-debugging` | `diagnosing-bugs`: hard to reproduce, or slow. `figure-it-out`: nothing obvious worked |
| Write tests first | `test-driven-development` | `tdd`: deciding which seam to test |
| See what a change could break | `blast-radius` | |
| Challenge a finished change | `interrogate` | `requesting-code-review`: one reviewer is enough |
| Answer a review | `receiving-code-review` | |
| Prove it works | the listed prove-it skill | `verification-before-completion`. `create-verification-skill`: the check will be repeated |
| Open or watch a pull request | `file-pr`, `babysit-pr` | `modernize`: it is out of date. `takeover`: someone else started it |
| Comment on a pull request | `leaving-pr-comments` | |
| Finish a branch | `finishing-a-development-branch` | |
| Keep a record of decisions | `show-me-your-work` | |
| Guide a person through manual steps | `wizard` | |
| Write skills or agent instructions | `writing-for-agents` | |

For a judgment call, the `principle-*` folders hold one short rule each, such as `principle-fix-root-causes` and `principle-subtract-before-you-add`.

## Limits on every shelf skill

- The user's instructions, the shared rules and the repository's conventions come first. That includes how pull requests are opened, signed and watched.
- A skill can't approve anything. Merging, force-pushing, closing someone's work and posting in the user's name still need the user's go-ahead.
- Start subagents only when the user or the project allows it. Otherwise do the steps yourself, in order.
- Use whatever model you are running on. If a skill suggests a particular model, treat it as optional.
