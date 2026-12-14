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
