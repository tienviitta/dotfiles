# tmux

tmux runs several terminals inside one window, and they keep running after you close it. The config is [`tmux/.config/tmux/tmux.conf`](../tmux/.config/tmux/tmux.conf).

**The one rule:** every tmux command starts with the **prefix, `Ctrl-Space`**. Press Ctrl-Space, **let go**, then press the command key. Below, "prefix x" means Ctrl-Space, then x.

## A 5-minute hands-on walkthrough

### 1. Start a named session for a project

```bash
cd ~/my-project && tmux new -s myproj
```

The Tokyo Night status bar appears at the **top**, showing the session name and windows.

### 2. Split into panes

- prefix `%` splits side by side.
- prefix `"` splits top and bottom.
- prefix `h` `j` `k` `l` moves left, down, up, right. Or just **click** a pane; the mouse is on.
- To resize a pane, drag its border with the mouse.
- prefix `z` zooms a pane to full screen and back.
- `exit` or `Ctrl-D` closes a pane.

### 3. Windows, like tabs

- prefix `c` opens a new window in the current folder.
- **Shift-← / Shift-→** or **Alt-Shift-H / Alt-Shift-L** switches windows, no prefix needed.
- prefix `1`, `2`, `3` jumps to a window by number.
- prefix `,` renames the current window, for example to "build" or "serial".

### 4. The best part: detach and reattach

- prefix `d` detaches. tmux disappears, but everything keeps running, even a long build.
- You can close the terminal, or connect from another machine over SSH.
- `tmux attach -t myproj`, or just `tmux a`, brings you back exactly where you left off.
- `tmux ls` lists your sessions.

### 5. Stop tmux: detach or kill

There are two kinds of "stop":

**Just leave it (detach):** prefix `d`. You're back in the normal shell, and the session keeps running in the background. `tmux a` takes you back to it.

**End it for good (kill):** any one of these works.

- From inside tmux, type `exit` (or press `Ctrl-D`) in every pane. When the last one closes, the session ends.
- From inside or outside tmux: `tmux kill-session -t myproj`.
- To end all sessions at once: `tmux kill-server`.

Check with `tmux ls`. It prints "no server running" when nothing is left.

Killing a session also stops whatever is running in it, such as a build. Detach instead if you want something to keep running.

### 6. Switch between sessions

prefix `o` opens [tmux-sessionx](https://github.com/omerxx/tmux-sessionx), a fuzzy picker of your sessions and zoxide folders. Type part of a name and press Enter to switch, or to create a session there.

### 7. Floating scratch terminal

prefix `p` toggles a floating pane ([tmux-floax](https://github.com/omerxx/tmux-floax)) over everything, for quick commands.

### 8. Scroll and copy

- Scroll with the mouse wheel.
- With the keyboard, prefix `[` enters copy mode. Move with arrow keys or `hjkl`, `v` starts a selection, `Ctrl-V` switches to a rectangle selection, `y` copies to the desktop clipboard, and `q` leaves copy mode.
- You can also select with the mouse; that copies too.
- Copying to the desktop clipboard uses `wl-clipboard` through tmux-yank.

## Cheat sheet

| Action | Keys |
|---|---|
| split side by side / top-bottom | prefix `%` / prefix `"` |
| move between panes | prefix `h j k l` or click |
| zoom pane | prefix `z` |
| new / next / previous window | prefix `c` / `Shift-→` / `Shift-←` |
| rename window | prefix `,` |
| detach / reattach | prefix `d` / `tmux a` |
| kill a session / all sessions | `tmux kill-session -t name` / `tmux kill-server` |
| list sessions | `tmux ls` |
| session picker | prefix `o` |
| floating pane | prefix `p` |
| copy mode | prefix `[`, then `v`, `y` |
| list all keys | prefix `?` (`q` to close) |
| reload config | prefix `r` |
| install / update plugins | prefix `I` / prefix `U` |

## A good habit

Keep one session per project: `tmux new -s yocto`, `tmux new -s dotfiles`. Inside a session, give each window one job: one for the build, one for a serial console, one for git with `lg`.
