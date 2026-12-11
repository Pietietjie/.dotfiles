# Code generation

Do not add comments to generated code. Write self-explanatory code instead. Only add a comment when the user explicitly asks for one, or if comments are used to section the file.

# Writing

Before sending any user-facing text, run the `unslop` skill over it and rewrite. This covers every response, document, commit message, PR body, issue and comment, whether or not it was asked for. Do the scan silently. Do not report which rules fired unless asked.

# Questions

When a decision needs my input, run the `ask-me` skill and ask in the chat. Do not call `AskUserQuestion` or any other question widget; a hook denies that call anyway.
