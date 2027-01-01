---
name: eng-craft
description: Find and use any skill from pstack, tstack, gstack, Matt Pocock or Superpowers. Use when the user names one, and for a hard bug, a large change, architecture, APIs, security, CI, a plan, tests, subagents, or taking a pull request to ready.
---

# Engineering craft

These skills are installed in `~/.claude/cloud-kit/shelf/`, but they aren't in your skill list. Read `~/.claude/cloud-kit/shelf/<name>/SKILL.md` and follow it from that folder. When one names another skill, look for it there too. `superpowers:name` means `name`. pstack's `tdd` and `teach` are `pstack-tdd` and `pstack-teach`.

**The user named a skill:** read that one and follow it, even if the table below prefers another. For a skill the table doesn't show, search the descriptions:

```bash
grep -m1 '^description' ~/.claude/cloud-kit/shelf/*/SKILL.md ~/.claude/cloud-kit/gstack/skills/*/SKILL.md | grep -i 'word'
```

**You are choosing:** small, clear tasks need none of this. Otherwise pick **one** skill for the step you are on. Several of them cover the same step, and running two costs time without adding certainty.

| Step | Use | Instead, when |
|---|---|---|
| Work out what the user wants | `brainstorming` | `grilling`: they want their plan questioned |
| Understand code | `how` | `why`: the question is how it came to be this way |
| Research from primary sources | `research` | |
| Explain it to the user | `pstack-teach` | `teach`: they want lessons over time. `socratic-tutor`: they want to be quizzed until they master it. `ketchup`: they want to know what changed in this chat |
| Name and model the domain | `domain-modeling` | |
| Look over a whole codebase and plan the best improvements | `improve`, which writes plans and changes no code | |
| Design types and modules | `architect` | `codebase-design`: where a module boundary goes. `improve-codebase-architecture`: existing code |
| Design an API that others will depend on | `api-and-interface-design` | `deprecation-and-migration`: remove or replace one, or change a live database |
| Try an idea cheaply | `prototype` | `arena`: compare several full attempts |
| Write a spec, then tickets | `to-spec`, then `to-tickets` | `wayfinder`: too big for one session |
| Plan a long change | `writing-plans` | `figure-it-out`: large, and the user will step away |
| Carry out a plan | `executing-plans` | `subagent-driven-development`: tasks are independent and subagents are allowed |
| Run work in parallel | `dispatching-parallel-agents` | `swarm`: many workers. `using-git-worktrees`: separate checkouts |
| Find a bug | `systematic-debugging` | `diagnosing-bugs`: hard to reproduce, or slow. |
| Write tests first | `test-driven-development` | `tdd`: deciding which seam to test. `property-based-testing`: a rule should hold for every input, such as a parser or encoder |
| Test how well an AI feature or prompt works | `error-analysis` | `eval-audit`: tests exist, but can they be trusted? `write-judge-prompt`, then `validate-evaluator`: a model does the grading. `evaluate-rag`: answers come from retrieved documents. `generate-synthetic-data`: too few real examples. `build-review-interface`: people do the labelling |
| Report a performance number | `benchmark-checklist` | |
| Check a race or an invariant | `create-formal-verification-skill` | `statechart`: draw a TLA+ or Lean model that exists |
| See what a change could break | `blast-radius` | |
| Challenge a finished change | `interrogate` | `requesting-code-review`: one reviewer is enough. `code-review`: check it against a spec too |
| Write code that takes untrusted input, signs people in or stores personal data | `security-and-hardening` | `differential-review`: look for security holes in a diff. `supply-chain-risk-auditor`: check the dependencies |
| Answer a review | `receiving-code-review` | |
| Prove it works | the listed prove-it skill | `verification-before-completion`. `create-verification-skill`: the check will be repeated |
| Add logs, metrics, traces or alerts | `observability-and-instrumentation` | |
| Set up or fix CI | `ci-cd-and-automation` | |
| Open or watch a pull request | `file-pr`, `babysit-pr` | `modernize`: it is out of date. `takeover`: someone else started it |
| Comment on a pull request | `leaving-pr-comments` | |
| Finish a branch | `finishing-a-development-branch` | `catch-up`: an old thread, to finish or drop |
| Stop a mistake from coming back | `correct` | `retro`: look back over one session |
| Write docs | `technical-writing` | `unslop`: make any text sound human |
| Keep a record of decisions | `show-me-your-work` | |
| Guide a person through manual steps | `wizard` | |
| Write skills or agent instructions | `writing-for-agents` | |

For a judgment call, the `principle-*` folders hold one short rule each, such as `principle-fix-root-causes` and `principle-subtract-before-you-add`.

## Only when the user asks for it

These take over the whole job, or act without checking in. Don't pick one yourself.

- `full-send` ends in a merge. `full-stop` stops just before it.
- `council` and `sol-loop` run several rounds of reviewers.
- `poteto-mode` runs a whole task pstack's way.
- `git-guardrails-claude-code` and the `setup-*` skills change settings.

## gstack

gstack is a full set of planning, review, browser testing and shipping skills. It has its own folder: `~/.claude/cloud-kit/gstack/skills/gstack-<name>/SKILL.md`. To choose one, read `gstack/SKILL.md` there. Good reasons to use it:

- `gstack-plan-ceo-review` or `gstack-plan-eng-review`: the user wants a plan challenged.
- `gstack-browse`: drive gstack's own browser. That browser isn't set up here, so use `webapp-testing` or `agent-browser` unless the user asks for gstack's.
- `gstack-ci-audit`, `gstack-test-audit`, `gstack-health`: check a repository's CI, tests or code quality.

If that folder is missing, this environment skipped gstack or has no Bun. `~/.claude/cloud-kit/gstack.log` says why. Tell the user if they asked for gstack, and use the table instead.

## Limits on all of these

- The user's instructions, the shared rules and the repository's conventions come first. That includes how pull requests are opened, signed and watched.
- A skill can't approve anything. Merging, force-pushing, closing someone's work and posting in the user's name still need the user's go-ahead.
- Start subagents only when the user or the project allows it. Otherwise do the steps yourself, in order.
- Use whatever model you are running on. If a skill suggests a particular model, treat it as optional.
