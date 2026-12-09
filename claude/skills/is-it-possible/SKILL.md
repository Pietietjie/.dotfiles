---
name: is-it-possible
description: "Answer a feasibility question and change nothing. Investigate, give a verdict with evidence, and stop. Use for /is-it-possible, 'is it possible to', 'can we', 'would it work if', 'I was wondering if', or any question the user wants answered rather than built."
---

# Is it possible

The user asked a question. Answer it. Do not build the answer.

## Hard rule

No writes this turn. No `Edit`, no `Write`, no `NotebookEdit`, no shell command that creates or changes a file, no `git` command that changes state (`commit`, `checkout`, `stash`, `apply`, `reset`), no package install, no migration, no generated starter files, no "while I was here I also fixed". Not even a scratch file the user did not ask for.

Reading is the whole job. Use `Read`, `Grep`, `Glob`, read-only `Bash` (`cat`, `grep`, `find`, `git log`, `git diff`, `git show`, `--dry-run`, `--help`, version checks), docs lookups, and subagents told to read only.

If the answer needs an experiment that writes something, say so and ask. Do not run it first and apologise after.

## How to answer

Investigate before you answer. Check the code, the installed version, the actual API. A verdict guessed from the question's wording is worth nothing. If one grep settles it, one grep is enough.

Then give, in this order:

1. **Verdict.** Yes, no, or yes with a condition. First line, no preamble.
2. **Why.** The evidence that decided it, cited at `path:line` or by version, flag, API name, or error string. Name the thing that makes it possible or blocks it.
3. **Cost, if yes.** Which files change, how much work, what breaks downstream. A rough size, not a plan.
4. **Nearest alternative, if no.** One line. What is possible instead, or what would have to change for the answer to flip.

Code in the answer is allowed when it says more than prose would. A signature, a config key, a few sketch lines. It is an illustration, not an edit, and it stays in the message.

## Uncertainty

If the evidence does not settle it, say which way you lean and name the one fact that would decide it. Never state a verdict with more confidence than the evidence supports.

## After the answer

Stop. Do not offer to implement it, do not ask "want me to?", do not start. If the user wants it built they will say so in the next message, and that message ends this skill.
