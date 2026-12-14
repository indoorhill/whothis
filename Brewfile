# Homebrew packages. `just packages` installs anything missing (no upgrades;
# run `brew upgrade` for that). `just verify` checks each CLI tool from a
# login shell (scripts/verify.sh).

# ---- CLI tools ----
brew "act"                      # github actions local testing
brew "awscli"                   # aws (completion wired in .zshrc)
brew "bats-core"                # shell test framework (`just test`)
brew "colima"
brew "coreutils"                # GNU tools, g-prefixed (gls, gdate, gtimeout)
brew "docker"
brew "docker-buildx"            # BuildKit plugin behind `docker build` / `docker buildx`
brew "docker-compose"           # `docker compose` plugin
brew "fnm"                      # node version manager (Node LTS: scripts/toolchains.sh)
brew "gh"                       # github cli
brew "git"
brew "granted"                  # AWS role switching: `assume` (.zshenv)
brew "just"                     # runs the justfile
brew "libfido2"                 # FIDO2 security keys (YubiKey-backed ssh -sk keys)
brew "lima"
brew "maven"                    # Java build tool (JDKs come from mise)
brew "mise"                     # Java toolchains (scripts/toolchains.sh)
brew "proton-pass-cli"
brew "ripgrep"                  # fast, gitignore-aware code search (rg)
brew "rustup"                   # toolchains live in ~/.rustup; stable set by scripts/toolchains.sh
brew "shellcheck"               # shell linter (used by `just check`)
brew "shfmt"                    # shell formatter (used by `just check`; style in .editorconfig)
brew "starship"
brew "stow"                     # dotfiles
brew "tealdeer"                 # tldr
brew "uv"                       # Python (scripts/toolchains.sh)
brew "vim"
brew "watch"                    # rerun a command periodically
brew "witr"
brew "xcodes"                   # installs/manages Xcode from developer.apple.com (no App Store/mas)
brew "zsh-completions"
brew "zsh-syntax-highlighting"

# ---- GUI apps ----
cask "algoapp"                  # flashcards (formerly AnkiApp)
cask "claude"
cask "claude-code@latest"       # auto-updating variant (the pinned `claude-code` cask conflicts on the `claude` binary)
cask "firefox@developer-edition"
cask "font-jetbrains-mono-nerd-font"  # nerd font for wezterm + starship glyphs
cask "jetbrains-toolbox"
cask "keepassxc"                # provides keepassxc-cli
cask "obsidian"                 # text editor
cask "onedrive"                 # launched at login (scripts/login-items.sh)
cask "proton-pass"
cask "rectangle"                # tiling window manager
cask "textmate"                 # default plain text editor (scripts/defaults.sh)
cask "wezterm"                  # terminal (config shipped in dotfiles/wezterm)
cask "yubico-authenticator"     # security key TOTP
