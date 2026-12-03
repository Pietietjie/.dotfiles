# .dotfiles

> *My personal dotfile config* 🔫(≧◡≦)🤏

---

## 🚀 Install

**NixOS**
```bash
git clone https://github.com/Pietietjie/.dotfiles ~/.dotfiles
sudo nixos-rebuild switch --flake ~/.dotfiles#<hostname>
```

**Windows (bootstrap)**
```powershell
Invoke-WebRequest -Uri "https://raw.githubusercontent.com/Pietietjie/.dotfiles/main/bootstrap.ps1" -OutFile "$env:TEMP\bootstrap.ps1"
& "$env:TEMP\bootstrap.ps1"
```

## ⚠️ Troubleshooting

| Problem | Fix |
|---|---|
| nvim says "no parser for 'markdown' language" | `:TSInstall markdown markdown_inline` |

## 📋 TODO

**General**
- [ ] Move `scrp` to its own [CLI tool](https://github.com/charmbracelet/bubbletea) project that also manages the install & uninstall of the environment like a mini-me

**Neovim**
- [x] Open links in the browser
- [ ] fix random new lines when pasting
- [ ] fix tailwind sort
- [ ] fix blade formatting & other LSP stuff
- [ ] Fix emojis breaking spacing on Windows (caused by LSP, snippets, Tokyo night theme, & `termguicolors`)
- [ ] Add a [debugger](https://github.com/mfussenegger/nvim-dap)
- [ ] Copy code with highlighting (like VS Code does for Word)
- [ ] Make that telescope buffers do not filter out buffers of pages that would be filtered by the normal file filters
- [ ] Telescope to replace undo tree

**NixOS**
- [x] make that nix shell is more like the normal shell (theme etc)
- [x] Make that the fans spin increases when the temp increases
- [x] Weasel
- [x] look at fcitx's clipboard history
- [ ] Customize regreet or whatever it is called
- [ ] add fingerprint support (drivers does not support my device)
- [x] make that niri workspaces are automatically there
- [ ] change the screen saver
- [ ] make that the fuzzy finder for launching apps is either a shortcut on the bar or a 
- [ ] make that some tools are only installed for the main user 

**Windows**
- [ ] Customizing
- [ ] Improve install & uninstall
- [ ] make that the debloat is part of the install
- [ ] Make that more of my apps are managed via the installed & config is handled by dotfiles
- [ ] Look at some kind of tiling window manager
- [ ] Look at having apps launch automatically

**AI Skills**
- [ ] Add skills that look at updates that happened to plugins/software/skills etc. It should look at the fallout & the benefits.
- [ ] Look into pstack/skills & mattpocock/skills
- [ ] [blast radius](https://github.com/cursor/plugins/blob/main/pstack/skills/blast-radius/SKILL.md)
- [ ] [automate me](https://github.com/cursor/plugins/blob/main/pstack/skills/automate-me/SKILL.md)
- [ ] [fig it out](https://github.com/cursor/plugins/blob/main/pstack/skills/figure-it-out/SKILL.md)

## 🔧 Tools to look at

**CLI tools**

| Tool | Description |
|---|---|
| [zoxide](https://github.com/ajeetdsouza/zoxide) | A smarter `cd` |
| [eza](https://github.com/eza-community/eza) | Improved `ls` |
| [bat](https://github.com/sharkdp/bat) | Improved `cat` with syntax highlighting |
| [mmv-go](https://github.com/itchyny/mmv) | Bulk renaming |
| [stylix](https://nix-community.github.io/stylix/) | System level styling for nix|


**Neovim plugins**

| Plugin | Description |
|---|---|
| [supermaven](https://github.com/supermaven-inc/supermaven-nvim) / [avante](https://github.com/yetone/avante.nvim) | AI plugins |
| [mini.test](https://nvim-mini.org/mini.nvim/readmes/mini-test.html) | Testing framework |
| [mini.misc](https://nvim-mini.org/mini.nvim/readmes/mini-misc.html) | Miscellaneous utilities |
| [mini.cursorword](https://nvim-mini.org/mini.nvim/readmes/mini-cursorword.html) | Highlight word under cursor |
| [mini.indentscope](https://nvim-mini.org/mini.nvim/readmes/mini-indentscope.html) | Better `ii` indentation scope |
| [mini.align](https://github.com/nvim-mini/mini.align) | Align text |
| [refactoring.nvim](https://github.com/ThePrimeagen/refactoring.nvim) | Refactoring tools |
| [trouble.nvim](https://github.com/folke/trouble.nvim) | Diagnostics list |
| [big plugin list](https://github.com/yutkat/my-neovim-pluginlist) | Curated plugin list |

## 🌱 Inspiration

| Repo | Note |
|---|---|
| [dotfiles.github.io](https://dotfiles.github.io/) | Community directory |
| [jessarcher/dotfiles](https://github.com/jessarcher/dotfiles) | Laravel-focused nvim |
| [Amitabha37377/Awful-DOTS](https://github.com/Amitabha37377/Awful-DOTS/tree/master) | Riced Linux example |
| [yutkat/dotfiles](https://github.com/yutkat/dotfiles/tree/main) | Comprehensive dotfiles |
| [nixos ryan4yin](https://github.com/ryan4yin/nix-config) | nixos dotfiles |
| [shxfee/dotfiles](https://github.com/shxfee/dotfiles/tree/master) | Laravel dev |
| [ThePrimeagen/.dotfiles](https://github.com/ThePrimeagen/.dotfiles) | ThePrimeagen |

