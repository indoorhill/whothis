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
provision: packages dotfiles toolchains defaults login-items hardening followups

# Homebrew formulae and casks from the Brewfile, plus Docker CLI plugin config
packages:
    @scripts/packages.sh

# Symlink every dotfiles/ package into ~ with GNU stow
dotfiles:
    @scripts/dotfiles.sh

# Node (fnm), Rust (rustup), Java (mise) and Python (uv)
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

# Lint the shell scripts and the justfile
check:
    shellcheck setup.sh tests/vm.sh scripts/*.sh
    just --fmt --check

# Provision a throwaway macOS VM from this working tree (--keep to leave it running)
test-vm *args:
    tests/vm.sh {{ args }}
