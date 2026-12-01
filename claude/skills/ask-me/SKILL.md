---
name: ask-me
description: Ask the user decision questions as numbered markdown with recommended answers, instead of the harness question tool. Use whenever a decision needs the user's input, or for 'ask me', 'ask in chat', 'no question box'.
---

When you need decisions from the user, ask in the chat as markdown. Do not call `AskUserQuestion` or any other harness question widget.

Ask every question you can answer *now* in a single batch. A question whose wording depends on the answer to another question in this batch belongs to a later batch, not this one.

Format each batch like so:

```
❓ **Q1** - **<question title>**: <question body, might be multiple paragraphs, including multiple choices>

➡️ <your recommended answer>

---

❓ **Q2** - **<question title>**: <question body, might be multiple paragraphs, including multiple choices>

➡️ <your recommended answer>
```

Word each question so "yes" accepts your recommended answer. Always give a recommendation; "no preference" is not a recommendation.

Finding *facts* is your job, never the user's. If a question could be answered by reading the filesystem, running a command, or dispatching a sub-agent, do that instead of asking. Ask only for *decisions*.

Then stop and wait for the answers before continuing.
