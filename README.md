# whothis

A macOS bootstrap and configuration management tool that automates the setup of a new MacBook from scratch.
One script to install all development tools, applications, and personal dotfiles.

## Quick Start

Run this single command on a fresh Mac:

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/indoorhill/whothis/main/setup.sh)"
```

Or clone and run manually:

```bash
git clone https://github.com/indoorhill/whothis.git ~/code/indoorhill/whothis
cd ~/code/indoorhill/whothis
./setup.sh
```

The setup script will:
1. Ensure a working Xcode Command Line Tools toolchain (installs it if missing,
   and repairs the case where `xcode-select` points at a broken developer dir)
2. Clone the repository to `~/code/indoorhill/whothis`
3. Install Homebrew (prompts for your password interactively) and
   [just](https://github.com/casey/just)
4. Run `just provision`, which installs packages and apps, symlinks dotfiles
   with GNU stow, provisions language toolchains, applies macOS defaults, and
   hardens security settings

Pass `WHOTHIS_FORCE=1` (env) to hard-reset an existing clone on `main` to
`origin/main`; this discards local commits, changes and untracked files. A
clone on another branch is never updated: run `./setup.sh provision` in it.

## What Gets Installed

The authoritative lists live in the files that install them; they are not
duplicated here because the list used to drift:

- [`Brewfile`](Brewfile): CLI tools and GUI apps (casks), installed with
  `brew bundle`.
- [`scripts/toolchains.sh`](scripts/toolchains.sh): Node LTS (mise), Rust
  stable (rustup), Java 8/11/17/21 and Maven (mise, Java 21 as default) and
  Python 3 (uv).
- [`scripts/followups.sh`](scripts/followups.sh): apps with no distribution
  outside the App Store (Keynote, Numbers, Pages, and several Safari
  extensions, which Apple requires to ship via the App Store). We stopped using
  `mas` to install these because it now needs sudo and can't check sign-in
  status, so provisioning just prints their App Store links for a one-time
  manual install/update.

Beyond installs, provisioning also applies a large set of macOS `defaults`
(Finder, Dock, keyboard, trackpad, etc.; [`scripts/defaults.sh`](scripts/defaults.sh)),
and runs security hardening (firewall, Touch ID for sudo, disable Remote Login,
and more; [`scripts/hardening.sh`](scripts/hardening.sh)).

## Project Structure

```
whothis/
├── Brewfile                 # Homebrew formulae and casks
├── justfile                 # Provisioning steps (`just` lists them)
├── scripts/                 # The steps the justfile runs
├── tests/                   # lib.bats (fast, fakes) and vm.sh (throwaway macOS VM)
├── dotfiles/                # Stow-managed configuration files
│   ├── cache/               # dumping ground for various programs' temp files
│   ├── claude/              # Claude Code settings
│   ├── config/              # XDG ~/.config files (e.g. gh)
│   ├── git/                 # Git configuration
│   ├── ideavim/             # IdeaVim configuration (JetBrains IDEs)
│   ├── ssh/                 # SSH configuration
│   ├── vim/                 # Vim configuration
│   ├── wezterm/             # WezTerm terminal configuration
│   └── zsh/                 # zsh configuration 
├── setup.sh                 # Fresh-Mac bootstrap (gets to `just provision`)
└── README.md
```

## Dotfiles

Dotfiles are managed using [GNU stow](https://www.gnu.org/software/stow/).
Each subdirectory in `dotfiles/` mirrors the home directory structure and gets symlinked automatically.

To manually stow a specific config:
```bash
cd dotfiles
stow zsh   # Symlinks zsh config to ~
stow vim   # Symlinks vim config to ~
```

## Home Folder Layout

Code and data each have one place, by what they are rather than which tool
made them. `just home` creates the folders
([`scripts/home.sh`](scripts/home.sh)):

```
~/code/indoorhill/<repo>     my own repos
~/code/<org>/<repo>          an organization's repos; create by hand
~/code/oss/<owner>/<repo>    everyone else's clones
~/code/scratch/<name>        experiments; the IDEs' new-project default
~/data/datasets/<name>/      datasets, each with a SOURCE.md (origin, licence, date)
~/data/models/<name>/        model weights
~/data/runs/<project>/       eval and training outputs
```

`cd <repo>` works from anywhere (zsh `cdpath`, set in `.zshrc`). `~/data` is
excluded from Time Machine (it stays searchable in Spotlight). Library caches (Hugging Face and the like) stay
in `~/.cache`; `~/data` holds what you chose to keep.

## Commands

`setup.sh` only gets a fresh Mac to the point where `just` works:

```bash
./setup.sh                # full bootstrap: preflight + clone/update + provision
./setup.sh provision      # Homebrew + just, then `just provision` (no clone/update)
```

After that, run steps individually with `just` from
`~/code/indoorhill/whothis`. Every step is safe to re-run.

```bash
just                      # list recipes
just provision            # every step below, in order
just packages             # brew bundle (Brewfile) + Docker CLI plugin config
just dotfiles             # stow dotfiles into ~
just home                 # ~/code and ~/data folders; ~/data out of Time Machine
just toolchains           # Node, Rust, Java, Maven, Python
just defaults             # macOS defaults, Safari autofill, Caps Lock -> Escape
just login-items          # apps launched at login
just hardening            # firewall, Remote Login, updates, Touch ID for sudo
just followups            # print the manual steps
just verify               # everything installed and on PATH in a login shell
just check                # shellcheck, shfmt and justfile format
just test                 # fast tests of scripts/lib.sh (bats, fake `defaults`)
just test-ci              # run the GitHub Actions workflow locally (act, on this Mac)
just test-vm              # provision a throwaway macOS VM (tests/vm.sh)
```

## Customization

- `Brewfile` - CLI tools and GUI apps
- `scripts/toolchains.sh` - Java versions (all installed; the first is the
  mise global default) and Python versions
- `scripts/defaults.sh` - macOS `defaults` entries, one
  `pref DOMAIN KEY TYPE VALUE` line each. Anything that isn't a plain
  `defaults` key gets a small `check|apply` function run through
  `ensure NAME FUNCTION` (see `scripts/lib.sh`), which reports, verifies and
  stays idempotent for you
- `scripts/login-items.sh` - apps registered to launch at login
- `scripts/followups.sh` - apps to print App Store links for (no `mas` install)
- `dotfiles/` - every subdirectory is a stow package; add one and `just dotfiles` links it
- `scripts/verify.sh` - what `just verify` checks. Every command a Brewfile
  formula ships is checked automatically; add checks here only for things
  that aren't commands (plugins, toolchains)

## Manual Steps

A few things can't be automated and need doing once after the first run:

- **sudo password**: `just hardening` prompts for your password once for the
  privileged settings (some casks may also ask while installing).
- **Mac App Store apps**: provisioning prints App Store links for the handful
  of apps that have no other distribution (`scripts/followups.sh`, mostly
  Safari extensions). Install/update those manually; sign in to the App Store
  app first if you haven't.
- **Xcode**: installed via `xcodes` (not the App Store). Run
  `xcodes install --latest` once and sign in with your Apple ID when prompted.
- **FileVault**: not auto-enabled (it generates a recovery key you must save).
  `just hardening` warns if full-disk encryption is off; turn it on in System
  Settings > Privacy & Security > FileVault and store the recovery key safely.
- **Remote Login**: disabling it via `systemsetup` may need Full Disk Access for
  your terminal. If `just hardening` can't turn it off, it warns; disable it in
  System Settings > General > Sharing > Remote Login, or grant FDA and re-run
  `just hardening`.
- **Touch ID for sudo**: the first `just hardening` writes `/etc/pam.d/sudo_local`,
  and macOS asks to let your terminal administer system files. It waits until
  you answer; allow it (or grant the terminal Full Disk Access beforehand).
- **TextMate as the plain-text default**: macOS asks you to confirm the change
  in a dialog; `just defaults` waits 60s for it, then warns and asks again on
  the next run.
- **Password autofill**: the Proton Pass Mac app is not a system AutoFill
  provider; it fills passwords through its browser extensions. Install
  **Proton Pass for Safari** (linked by `just followups`) and enable it in
  Safari > Settings > Extensions. `just defaults` unticks Safari's own
  "User names and passwords" autofill so it doesn't compete; that needs Full
  Disk Access for your terminal, and `just defaults` warns if it can't.
- **JetBrains Toolbox shell launchers**: open Toolbox, turn on *Generate shell
  scripts* in Settings, and set the scripts location to `~/.local/bin` (already
  on `PATH` via `.zprofile`). IDEs are then launchable from the terminal. The
  per-IDE launcher names are editable in each tool's settings.
- **JetBrains default project directory**: in each IDE, Settings > Appearance
  & Behavior > System Settings > *Default project directory*: `~/code/scratch`.

## Requirements

- macOS 15 Sequoia or later (developed against macOS 26 Tahoe)
- Administrator account (Homebrew requires it; the script refuses to run as root)
- Internet connection
- Apple ID (for Mac App Store apps)
