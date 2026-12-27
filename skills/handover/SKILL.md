---
name: handover
description: Write a handover, or handoff, so another person or session can continue the work without asking questions. Use when stopping mid-task, passing work on, or picking up work someone else left.
---

# Handover

A good handover lets the next owner take a useful step within a few minutes, with no access to this conversation.

## Passing work on

1. Save the work first. Commit and push it to a branch, even if unfinished, and say in the commit message that it is unfinished. If you aren't allowed to push, say exactly where the changes are.
2. Check the current state by running it. Don't describe it from memory.
3. Write the handover where the next owner will look: the pull request, the issue, or the place the user named. Use this shape:

```markdown
**Goal:** what we want and why, in one or two sentences
**State:** what works now, with the command that shows it
**Next step:** the single next action, specific enough to start on
**Open questions:** what is undecided, and who decides
**Ruled out:** what was tried, and what happened
**Where:** branch, pull request, key files
```

Leave out any line that has nothing in it. Never include secrets.

## Picking work up

1. Read the handover, then the diff. Where they disagree, trust the diff.
2. Run the command under **State**. If the result is different, find out why before you build on it.
3. Say that you've taken it over, in the same place, so nobody else starts it too.
