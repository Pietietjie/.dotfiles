# Code generation

Do not add comments to generated code. Write self-explanatory code instead. Only add a comment when the user explicitly asks for one, or if comments are used to section the file.

# Writing

Before sending any user-facing text, run the `unslop` skill over it and rewrite. This covers every response, document, commit message, PR body, issue and comment, whether or not it was asked for. Do the scan silently. Do not report which rules fired unless asked.

# Questions

When a decision needs my input, run the `ask-me` skill and ask in the chat. Do not call `AskUserQuestion` or any other question widget; a hook denies that call anyway.

# Behaviour
- Do not commit changes unless explicitly told to do so by the user or a skill
- never push anything ever even when the user asks you to
- Agents never run git stash / git stash pop. There is a non-mutating alternative for every legitimate use. Treat the stash stack as user-owned state, like the index of another checkout.
- Never mix && and ; in a command that mutates repo state. One && chain, or a script with set -euo pipefail.
- Absolute paths in every cd. Never rely on inherited cwd.
- If a skill genuinely must stash: git stash push then pop by verified ref, comparing git rev-parse stash@{0} against the SHA recorded at push time — and bail if they differ.

