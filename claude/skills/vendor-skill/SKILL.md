---
name: vendor-skill
description: Download agent skills to symlinked dotfiles repo. Download/fetch/install/vendor/add this skill {name}/url
disable-model-invocation: true
---
# Steps
1. Check to see if the skill is not already installed look at what is loaded by claude code, what is in `~/.dotfiles/claude/skills/` if it is installed abort and state where you found it.
2. Locate and download the skill file.
    - If the user give a url download it, if it does not exist abort with a short message.
    - If the user only gave a name find it, if you cannot find it abort with a short message.
3. Add the skill to the `~/.dotfiles/` repo formatted like `~/.dotfiles/claude/skills/{skill-name}/SKILL.md`
4. Add the skill to the `~/.dotfiles/claude/skills/sources.tsv`. The format is `{name}	{source_url}	{sha256_hash}`. Run `sha256sum claude/skills/{name}/SKILL.md` to get the hash.
    - Example `bro	https://github.com/cursor/plugins/blob/main/pstack/skills/bro/SKILL.md	aa329d0ceeeecb6822a7174ad76bb07a7826a3c52ceb6a588dec4138815084bb`
