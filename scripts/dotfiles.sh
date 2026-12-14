#!/bin/sh
# Symlink every package under dotfiles/ into ~ with GNU stow.
# shellcheck source=scripts/lib.sh
. "$(dirname "$0")/lib.sh"

DOTFILES="$(cd "$(dirname "$0")/../dotfiles" && pwd)"

# Every subdirectory is a stow package; hidden ones (.claude, .DS_Store) aren't.
set --
for dir in "$DOTFILES"/*/; do
    dir=${dir%/}
    set -- "$@" "${dir##*/}"
done

if ! out=$(stow -v --no-folding --override='.*' -d "$DOTFILES" -t "$HOME" "$@" 2>&1); then
    echo "$out" >&2
    exit 1
fi
if printf '%s\n' "$out" | grep 'LINK:'; then
    changed "dotfiles"
fi

# Per-machine host configs (ephemeral lab hosts, local key/agent bindings)
# that must never be tracked in git, so not part of the ssh package. The
# ssh config Includes this directory.
if [ ! -d "$HOME/.ssh/hosts.d" ]; then
    mkdir -m 700 "$HOME/.ssh/hosts.d" # ~/.ssh exists: the ssh package is stowed above
    changed "$HOME/.ssh/hosts.d"
fi

# zsh's compinit refuses (or warns about) completion dirs that are
# group/world-writable ("insecure directories"). Homebrew leaves
# <prefix>/share group-writable by admin on some setups (seen on the Intel
# machine under /usr/local), which taints the fpath dirs that .zshrc adds.
# Tighten just the completion-related paths.
share="$(brew --prefix)/share"
loose_completion_dirs() {
    find "$share" -maxdepth 0 -type d \( -perm -g+w -o -perm -o+w \) 2>/dev/null || true
    find "$share/zsh" "$share/zsh-completions" \( -perm -g+w -o -perm -o+w \) 2>/dev/null || true
}
completion_dirs_private() {
    case "$1" in
        check) [ -z "$(loose_completion_dirs)" ] ;;
        apply) loose_completion_dirs | tr '\n' '\0' | sudo xargs -0 chmod g-w,o-w ;;
    esac
}
ensure "zsh completion dir permissions" completion_dirs_private
