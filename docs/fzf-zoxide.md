# fzf and zoxide

Two small tools that change how you move around the shell. Both are set up in [`zsh/.zshrc`](../zsh/.zshrc); the helper functions are in [`zsh/.config/zsh/aliases.zsh`](../zsh/.config/zsh/aliases.zsh).

## fzf: fuzzy finder

Whenever you need to pick something from a list, fzf opens a search box. Type parts of words in any order: `yoc wor cou` finds `yocto-course/work/...`.

Inside every fzf list:

- **↑/↓** or **Ctrl-K/J** move, and **Enter** picks.
- **Esc** cancels.
- **Tab** marks several items, where that's allowed.
- **Search syntax:** `'exact` matches exact text, `^start` matches the start, `end$` matches the end, `!not` excludes, and a space means AND.

### The three shortcuts

| Keys | What it does | Try |
|---|---|---|
| **Ctrl-R** | search your command history | Ctrl-R, type `stow`, Enter puts the command on your prompt |
| **Ctrl-T** | pick a file (with bat preview) and paste its path | type `zed `, then Ctrl-T, pick a file, Enter |
| **Alt-C** | pick a subfolder and cd into it | in `~`, Alt-C, type `proj src`, Enter |

On a Mac-layout keyboard such as the Logitech MX Keys, **Alt is the Opt key**.

Files and folders come from `fd`, so hidden files are included and `.git` is skipped.

### `**` plus Tab: fzf in the middle of a command

```bash
cd ~/projects/**<Tab>      # pick a folder
bat **<Tab>                # pick a file
kill -9 **<Tab>            # pick a process to kill
ssh **<Tab>                # pick a host from known_hosts
```

### Plain Tab: fzf-tab

Normal Tab completion also opens fzf (the fzf-tab plugin). `git checkout <Tab>` gives a searchable branch list, and `cd <Tab>` previews the folders. Use **<** and **>** to switch between groups.

### Shortcuts built on fzf

| Command | What it does |
|---|---|
| `zf [query]` | pick a file (with preview) and open it in Zed |
| `rgz pattern` | ripgrep search, pick a match, and Zed opens at that line |
| `fzfp` | plain fzf with a bat preview |

## zoxide: a smarter `cd`

zoxide remembers the folders you visit and jumps to them by part of a name. Here **`cd` itself is zoxide**, and normal paths still work exactly as before. `z` and `zi` work too.

### Step 1: let it learn

Visit folders the normal way once:

```bash
cd ~/projects/my-app
cd ~/dotfiles
```

### Step 2: jump from anywhere

```bash
cd app            # → ~/projects/my-app
cd dot            # → ~/dotfiles
cd proj app       # several words narrow it: path must match "proj" then "app"
cd -              # back to the previous folder
cd ..             # normal paths work as always
```

### When several folders match

```bash
cdi               # interactive: fzf list of all remembered folders, ranked
cdi proj          # same, pre-filtered
cd proj<Space><Tab>   # pick among matches with fzf
```

### Manage it

```bash
zoxide query -ls          # see remembered folders and their scores
zoxide remove ~/old/dir   # forget one
```

The ranking weights how often and how recently you visit, so the folders you use most win.

## Together with tmux

In tmux, prefix `o` (`Ctrl-Space`, then `o`) opens a session picker that also lists your zoxide folders. Pick one and you get a tmux session in that folder. See [tmux.md](tmux.md).

## A 30-second exercise

1. Press **Ctrl-R**, type `bootstrap` and press Enter. Your earlier command is back on the prompt.
2. Run `cd ~`, then `cd dot`. You're in `~/dotfiles`.
3. Run `zf readme`. The README opens in Zed.
