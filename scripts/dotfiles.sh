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

# A checkout that moved, or an older clone elsewhere, leaves links stow
# doesn't own and refuses to replace. Remove a link only when it points at
# this same file under another dotfiles/ directory; anything else in the way
# is left for stow to report.
real_dir() { (cd "$1" 2>/dev/null && pwd -P); }
for pkg in "$@"; do
    files=$(cd "$DOTFILES/$pkg" && find . -type f)
    while IFS= read -r rel; do
        rel=${rel#./}
        link="$HOME/$rel"
        [ -L "$link" ] || continue
        target=$(readlink "$link")
        case "$target" in
            /*"/dotfiles/$pkg/$rel") target_dir=$(dirname "$target") ;;
            *"dotfiles/$pkg/$rel") target_dir="$(dirname "$link")/$(dirname "$target")" ;;
            *) continue ;;
        esac
        if [ "$(real_dir "$target_dir")" != "$(real_dir "$(dirname "$DOTFILES/$pkg/$rel")")" ]; then
            rm "$link"
            changed "removed $link (linked to another checkout: $target)"
        fi
    done <<EOF
$files
EOF
done

# One package at a time, so a conflict in one doesn't block the others (stow
# aborts everything it was asked to do on any conflict). Finder's .DS_Store
# files are never linked.
linked=""
failed=""
for pkg in "$@"; do
    if out=$(stow -v --no-folding --override='.*' --ignore='\.DS_Store' -d "$DOTFILES" -t "$HOME" "$pkg" 2>&1); then
        if printf '%s\n' "$out" | grep 'LINK:'; then
            linked=1
        fi
    else
        echo "$out" >&2
        failed="$failed $pkg"
    fi
done
if [ -n "$linked" ]; then
    changed "dotfiles"
fi
if [ -n "$failed" ]; then
    echo "error: not linked:$failed. Each file named above exists in ~ as a real file, and stow never overwrites one. Compare it with the copy under dotfiles/, keep one (move yours into the repo, or delete it), then re-run \`just dotfiles\`." >&2
    exit 1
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
