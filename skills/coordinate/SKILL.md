---
name: coordinate
description: Split work across several people, sessions or subagents without collisions, then bring it back together. Use when work runs in parallel or several sessions share a repository.
---

# Coordinate

Parallel work is only faster when the pieces don't touch. Decide that before anyone starts.

## 1. Decide whether to split

List the pieces and the files each one changes. Split only the pieces that share no files and don't need each other's results. Do the rest in order, in one place. When in doubt, don't split.

Settle anything the pieces share first, such as an interface, a schema or a name, and commit it. Then branch from that commit.

## 2. Give each piece an owner

Each owner needs a brief that stands on its own:

- **Outcome:** what is true when it's finished, and how to check it
- **Yours:** the files or area this owner may change
- **Not yours:** what others are changing
- **Context:** the documents to read and what has been ruled out
- **Report:** what to send back, and where

Give each owner a separate branch or worktree.

## 3. Keep in step

- Record who has what in one shared place, such as the tracking issue.
- If you need to change something outside your area, ask its owner first.
- Report when you finish, when you're blocked, or when a shared assumption turns out to be wrong. Skip the routine updates.

## 4. Bring it together

1. Merge one piece at a time and run the checks after each.
2. Read each result yourself. "Done" from another session is a claim to check.
3. Test the combined result. Pieces that pass alone can still fail together.
4. Close out the shared record, and say what was dropped.
