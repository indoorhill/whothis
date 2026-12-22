# whothis: provision this Mac. Run `just` to list recipes.
#
# Every step is idempotent and prints "changed: ..." lines only when it
# changed something (tests/vm.sh relies on that).

set shell := ["bash", "-euo", "pipefail", "-c"]

# setup.sh runs `just provision` before any login shell has put Homebrew on
# PATH. Same arch -> prefix decision as setup.sh.
export PATH := (if arch() == "aarch64" { "/opt/homebrew" } else { "/usr/local" }) + "/bin:" + env("PATH")

[private]
default:
    @just --list --unsorted

# Every step below, in order (what setup.sh runs)
provision: packages dotfiles home git-hooks toolchains defaults login-items hardening followups

# Homebrew formulae and casks from the Brewfile, plus Docker CLI plugin config
packages:
    @scripts/packages.sh

# Symlink every dotfiles/ package into ~ with GNU stow
dotfiles:
    @scripts/dotfiles.sh

# Home folder layout: ~/code and ~/data (scripts/home.sh), ~/data kept out of Time Machine
home:
    @scripts/home.sh

# Offer to enable this repo's pre-commit hook (`just check test`); asks first
git-hooks:
    @scripts/git-hooks.sh

# Node, Java and Maven (mise), Rust (rustup) and Python (uv)
toolchains:
    @scripts/toolchains.sh

# macOS defaults, Safari autofill, Caps Lock -> Escape
defaults:
    @scripts/defaults.sh

# Apps launched at login
login-items:
    @scripts/login-items.sh

# Firewall, Remote Login, updates, Touch ID for sudo, ... (asks for your password)
hardening:
    @scripts/hardening.sh

# Print the steps that can't be automated
followups:
    @scripts/followups.sh

# Check everything is installed and resolves in a login shell
verify:
    @scripts/verify.sh

# Lint and format-check the shell scripts and the justfile
check:
    shellcheck setup.sh tests/vm.sh scripts/*.sh tests/*.bats tests/fakes/* .githooks/*
    shfmt --diff setup.sh tests/vm.sh scripts/*.sh tests/*.bats tests/fakes/* .githooks/*
    just --fmt --check

# Fast tests of the shared helpers in scripts/lib.sh (fake `defaults`/`sudo`)
test:
    bats tests/

# Provision a throwaway macOS VM from this working tree (--keep to leave it running)
test-vm *args:
    tests/vm.sh {{ args }}

# Run the GitHub Actions workflow locally with act; macos-latest jobs run on this Mac, not in a container
test-ci:
    act push -P macos-latest=-self-hosted --env HOMEBREW_NO_INSTALL_UPGRADE=1 --env HOMEBREW_NO_AUTO_UPDATE=1
