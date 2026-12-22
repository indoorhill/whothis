#!/bin/sh
# Git hooks for this repo. Git never enables a repo's hooks by itself (a clone
# would otherwise run its code), so this asks first, then points this clone's
# core.hooksPath at the tracked .githooks/ folder.
#
# WHOTHIS_GIT_HOOKS (set by `setup.sh --git-hooks=yes|no`):
#   ask (default)  show the hooks and prompt; without a terminal, skip
#   yes            enable without asking
#   no             don't enable, and stop asking (an enabled hook stays on)
# shellcheck source=scripts/lib.sh
. "$(dirname "$0")/lib.sh"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
choice="${WHOTHIS_GIT_HOOKS:-ask}"

# tests/vm.sh copies the working tree without .git.
if ! git -C "$ROOT" rev-parse --git-dir >/dev/null 2>&1; then
    echo "Git hooks: $ROOT is not a git checkout; skipped."
    exit 0
fi

hooks_enabled() {
    [ "$(git -C "$ROOT" config --local core.hooksPath)" = .githooks ]
}

enable_hooks() {
    git -C "$ROOT" config --local core.hooksPath .githooks
    git -C "$ROOT" config --local --unset whothis.gitHooks || true
    changed "git hooks enabled (core.hooksPath=.githooks)"
}

decline_hooks() {
    git -C "$ROOT" config --local whothis.gitHooks declined
    echo "Git hooks left off. Enable later with: ./setup.sh --git-hooks=yes provision"
}

case "$choice" in
    yes)
        hooks_enabled || enable_hooks
        ;;
    no)
        hooks_enabled || [ "$(git -C "$ROOT" config --local whothis.gitHooks)" = declined ] || decline_hooks
        ;;
    ask)
        if hooks_enabled || [ "$(git -C "$ROOT" config --local whothis.gitHooks)" = declined ]; then
            exit 0
        fi
        if ! { : </dev/tty; } 2>/dev/null; then
            echo "Git hooks: no terminal to ask on; skipped (use setup.sh --git-hooks=yes|no)."
            exit 0
        fi
        echo
        echo "==> Enable git hooks for this repo?"
        echo "Before each commit, git would run these files from $ROOT:"
        for hook in "$ROOT"/.githooks/*; do
            echo
            echo "--- ${hook#"$ROOT"/} ---"
            cat "$hook"
        done
        echo
        echo "--- which runs these justfile recipes ---"
        just --justfile "$ROOT/justfile" --show check
        just --justfile "$ROOT/justfile" --show test
        echo
        printf 'Enable them? [y/N] '
        read -r answer </dev/tty
        case "$answer" in
            [yY] | [yY][eE][sS]) enable_hooks ;;
            *) decline_hooks ;;
        esac
        ;;
    *)
        warn "WHOTHIS_GIT_HOOKS must be ask, yes or no (got: $choice)"
        exit 1
        ;;
esac
