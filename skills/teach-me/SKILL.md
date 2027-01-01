---
name: teach-me
description: Teach the user a topic, choosing between quizzing and lessons. Use for "teach me", "quiz me", "drill me", "help me master", interview or exam practice, or a request for a lesson or course. Not for one quick explanation.
---

# Teach me

Two skills teach in different ways. Read both, pick the one that fits, and say which in one line.

- **Quizzing:** `~/.claude/cloud-kit/shelf/socratic-tutor/SKILL.md`. One question at a time, strict grading, a skill map.
- **Lessons:** the `prax-teach` skill if your skill list has it. Otherwise `~/.claude/cloud-kit/shelf/teach/SKILL.md`. Researched HTML lessons with sources, to keep.

| The user asks for | Use |
|---|---|
| "Quiz me", "drill me", interview or exam practice | Quizzing |
| A lesson, course, cheat sheet or something visual to keep | Lessons |
| "Teach me X", "help me master X" | Both, blended as below |

## Blended

1. Ask why they want to learn it, unless they already said.
2. Ask a few questions, one at a time, to find their level. Show the skill map.
3. Teach the weakest skill that matters most for their reason. Use questions when they can work it out. Use a short visual lesson when the idea is new, and build the intuition before the formal version.
4. Test it again from another angle. A level goes up only when they show they can do it, never for reading a lesson.
5. Save progress, then repeat. Finish with a mixed assessment.

They can switch at any time: "just quiz me", "just lessons", "just tell me".

## Saving progress

A cloud session's own disk doesn't last.

- **Progress** (skill map, weak spots, next step): the project's memory if you have memory tools. Otherwise a file beside the lessons. In a public repository, or with nowhere to save, print the tutor's "save state" block for the user to keep.
- **Lessons:** the project's shared files or its repository.
