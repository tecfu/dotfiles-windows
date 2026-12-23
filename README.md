# Configuration Files for Windows

## Installation

To install the configuration files (`.bashrc`, `.inputrc`, `alacritty.toml`), the PowerShell profile (bashmarks + vi-mode PSReadLine config), and `oh-my-bash`:

1. Open Git Bash in this repository's directory.
2. Run the installation script:
   ```bash
   ./INSTALL.sh
   ```
   This script will:
   - Backup your existing configuration files (appending `.bak`).
   - Create symlinks to the files in this repository.
   - Install [oh-my-bash](https://github.com/ohmybash/oh-my-bash) if it is not already installed.
   - Render `profile.ps1` to your real PowerShell `$PROFILE` path (baking in
     this repo's absolute path so it can dot-source `bashmarks.plugin.ps1`).
   - On native Windows (not WSL), repoint the Start Menu "Git Bash" shortcut
     at Alacritty, so opening "Git Bash" launches bash inside Alacritty
     instead of the default mintty window (see Alacritty Configuration below).

## Bashmarks

`bm`/`s`/`g`/`p`/`d` (save/goto/print/delete directory bookmarks) work the
same way in both Git Bash and PowerShell, and share the same bookmark file
(`~/.sdirs`), so a bookmark saved in one shell is immediately available in
the other. The bash version is `bashmarks.plugin.sh` (sourced from
`.bashrc`); the PowerShell port is `bashmarks.plugin.ps1` (dot-sourced from
`profile.ps1`).

## Predictions / Tab Completion

PowerShell is configured with inline "ghost text" suggestions (based on
command history) plus vi-mode-aware Tab completion. WSL/Git Bash uses plain
GNU Readline vi-mode (see below) - no inline suggestion feature is
configured there.

### PowerShell

- Configured in `profile.ps1` via **PSReadLine** (requires PSReadLine 2.2+;
  installed/upgraded automatically by `INSTALL.sh`'s `ensure_ps_readline`,
  since Windows PowerShell 5.1 only ships 2.0.0 built in).
- `Set-PSReadLineOption -PredictionSource History -PredictionViewStyle InlineView`
  enables the gray inline suggestion as you type.
- `Tab` (vi Insert mode) is bound to a custom handler: it accepts the
  inline suggestion if one is showing, otherwise falls back to normal vi
  tab-completion (paths, commands, parameters).
- `v` (vi Command mode) is bound to `ViEditVisually`, which opens the
  current command line in nvim (`$env:VISUAL`/`$env:EDITOR`) for editing,
  mirroring bash vi-mode's `v` key.

### WSL / Git Bash

- Bash uses vi keybindings via `.inputrc`'s `set editing-mode vi`, plus
  GNU Readline's built-in history search/completion. There is no
  ghost-text/inline history suggestion feature configured for WSL/Git Bash
  (unlike the PowerShell setup above).
- In Git Bash, `.bashrc` converts `XDG_CONFIG_HOME` to an MSYS/POSIX path.
  This prevents Vim's system filetype rules from interpreting Windows path
  backslashes as regular-expression back-references.

## Alacritty Configuration

Install Alacritty at `~/Applications/Alacritty.exe` (this path is not on
PATH by default, but `.bashrc` aliases `alacritty` to it, and the AutoHotkey
scripts and INSTALL.sh-rendered configs also expect it there).

`INSTALL.sh` renders the Git Bash config to `~/.alacritty.toml` and to
`%APPDATA%\alacritty\alacritty.toml` for native launches without an explicit
config. It renders the PowerShell 7 config to `~/.config/alacritty/alacritty.ps.toml`.
Running the installer inside WSL renders `~/.alacritty.toml` for Linux
Alacritty instead. Use `bash INSTALL.sh --alacritty-only` to refresh these
configs without reinstalling shell profiles or shortcuts.

Click an HTTP(S) or file link, or use `Ctrl+Shift+O` to select one with the
keyboard, to open it in Karen rather than the system default browser. Karen
must be checked out with its Windows Electron dependencies installed at
`~/Documents/github/karen/` (under the Windows user profile, including when
launched from WSL). This does not change the system default browser.

### Making "Git Bash" open in Alacritty

By default, the Windows "Git Bash" shortcut launches `git-bash.exe`, which
opens its own mintty window and never touches Alacritty. `INSTALL.sh`
repoints that shortcut's target at `~/Applications/Alacritty.exe
--config-file ~/.alacritty.toml`, so opening "Git Bash" from the Start Menu
or search now opens an Alacritty window running bash instead. The original
shortcut is backed up to `Git Bash.lnk.bak` in the same folder. The
`alacritty` alias in `.bashrc` uses the same `--config-file` flag, so running
`alacritty` from an existing shell behaves the same way.

**Architecture:** Alacritty is the terminal emulator itself (its own native,
GPU-rendered window) - Windows Terminal is not involved at all. Per
`terminal.shell` in `.alacritty.git-bash.toml`, Alacritty spawns `bash.exe`
(Git Bash) directly as a child process, communicating through a hidden
Windows ConPTY (a `conhost.exe --headless` helper process you won't see a
window for). Confirmed via process tree - `bash.exe`'s parent process ID is
Alacritty's:

```
Alacritty.exe                        <- the terminal emulator/window
 +- conhost.exe --headless ...       <- Windows' ConPTY backend (invisible plumbing)
 +- bash.exe --login -i              <- Git Bash shell, direct child of Alacritty
```

This is unrelated to the `Win+N` Neovim hotkey in the AutoHotkey scripts,
which intentionally opens Neovim inside Windows Terminal (`wt`) instead -
that hotkey's `WindowsTerminal.exe`/`OpenConsole.exe` process tree is
completely separate from Alacritty's.

### Ctrl+Alt+T hotkey opens in $HOME, not the repo folder

`application-shortcuts.v2.ahk` runs `SetWorkingDir A_ScriptDir` at startup,
setting the AutoHotkey script's own working directory to wherever the
`.ahk` file lives - normally this repo's folder. Without an explicit
working directory, a process launched via `Run()` inherits that cwd, so the
`Ctrl+Alt+T` Alacritty hotkey used to open its shell inside
`dotfiles-windows` instead of `$HOME`. The hotkey now passes
`--working-directory` (Alacritty's own flag for this) pointing at
`%USERPROFILE%`, so it starts in `$HOME` like the other Alacritty entry
points (the Start Menu shortcut and the `alacritty` bash alias). After
updating the PowerShell shortcut script, reload AutoHotkey to pick up the
rendered config path.

## AutoHotkey

`desktop-switching.v2.ahk` explicitly requires AutoHotkey v2.0. `Ctrl+Alt+Left`
and `Ctrl+Alt+Right` switch virtual desktops without moving the focused
window. `Ctrl+Shift+Left/Right` move the focused window to the adjacent
virtual desktop and follow it, keeping it focused.
At the first or last desktop, moving beyond the edge does nothing.

Windows sometimes leaves no window focused after a desktop switch, even though
one looks active, which made these hotkeys silently do nothing. Switching now
focuses the topmost window when nothing has focus, and the move hotkeys fall
back to that window too. If the shell's window cache has gone stale (common
after sleep), the move refreshes it and retries.

Window moves use Windows 11 24H2/25H2 shell COM interfaces instead of changing
window styles. These internal interfaces are Windows-version-dependent and
may need updating after a Windows upgrade. No external DLL is required.

- Install AutoHotkey by downloading the [zip file from Github](https://github.com/AutoHotkey/AutoHotkey/releases), store version will likely blocked on corporate devices

- Run Script at Startup

```
Press Win + R
-> Type shell:startup
-> Right-click inside the Startup folder
-> New
-> Shortcut
-> Browse to your .ahk file -> Next -> Finish)
```
