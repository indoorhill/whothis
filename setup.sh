#!/bin/sh

# whothis - macOS bootstrap
#
# Gets a fresh Mac to the point where `just` can run the justfile, then runs
# `just provision`. With no arguments: full bootstrap (Command Line Tools,
# clone/update ~/code/indoorhill/whothis, provision, fresh shell).
# Afterwards, use `just`.

set -e

REPO_URL="https://github.com/indoorhill/whothis.git"
INSTALL_DIR="${HOME}/code/indoorhill/whothis"

UNAME=$(uname -s)
if [ "$UNAME" != "Darwin" ]; then
    echo "error: Unsupported operating system: $UNAME"
    echo "whothis supports macOS only."
    exit 1
fi

# Homebrew paths (absolute; PATH may not be set up yet on a fresh Mac).
# The justfile makes the same arch -> prefix decision for its PATH;
# dotfiles/zsh/.zsh/.zprofile independently probes both prefixes at shell
# startup so login shells work without the repo.
if [ "$(uname -m)" = "arm64" ]; then
    BREW_PREFIX="/opt/homebrew"
else
    BREW_PREFIX="/usr/local"
fi
BREW="$BREW_PREFIX/bin/brew"
JUST="$BREW_PREFIX/bin/just"

# Resolves to the checkout containing this script for `provision`.
# (Meaningless when the script is curl-piped, but the no-argument bootstrap path
# re-runs the fresh checkout's copy before it's used.)
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# Homebrew refuses to run as root, so neither do we. Running the whole
# bootstrap under sudo is the most common setup mistake; fail early with a
# clear message instead of letting Homebrew abort halfway through.
if [ "$(id -u)" -eq 0 ]; then
    echo "error: do not run whothis as root or with sudo."
    echo "Run it as your normal admin user. You'll be prompted for your password"
    echo "when a step that needs it (like installing Homebrew) runs."
    exit 1
fi

ensure_clt() {
    # Command Line Tools. `xcode-select -p` succeeding is NOT enough: the active
    # developer directory can point at a broken/partial Xcode.app (e.g. a half-
    # finished App Store download), which makes make/clang fail with "unable to
    # locate xcodebuild". So verify the toolchain actually resolves, and fall back
    # to the Command Line Tools if it doesn't.
    CLT_DIR="/Library/Developer/CommandLineTools"
    if ! xcode-select -p >/dev/null 2>&1; then
        touch /tmp/.com.apple.dt.CommandLineTools.installondemand.in-progress
        CLT_PACKAGE=$(softwareupdate --list | grep "Label: Command Line Tools" | head -1 | awk -F: '{print $2}' | xargs)
        echo "Installing Command Line Tools..."
        softwareupdate -i "$CLT_PACKAGE" --agree-to-license
        echo "Command Line Tools successfully installed."
        rm /tmp/.com.apple.dt.CommandLineTools.installondemand.in-progress
    elif ! /usr/bin/make --version >/dev/null 2>&1; then
        echo "warning: active developer dir ($(xcode-select -p)) has no working toolchain."
        if [ -x "$CLT_DIR/usr/bin/make" ]; then
            echo "Pointing xcode-select at the Command Line Tools (needs sudo)..."
            sudo xcode-select --switch "$CLT_DIR"
        else
            echo "error: no working toolchain and no Command Line Tools present."
            echo "Install them with: xcode-select --install"
            exit 1
        fi
    else
        echo "Command Line Tools already installed."
    fi
}

clone_or_update() {
    # Default is a non-destructive fast-forward. Set WHOTHIS_FORCE=1 to discard
    # local commits and changes (including untracked files) and hard-reset to
    # upstream.
    if [ -d "$INSTALL_DIR" ]; then
        # Only main is updated: on any other branch a fast-forward to
        # origin/main fails, and WHOTHIS_FORCE would move that branch there.
        branch="$(git -C "$INSTALL_DIR" symbolic-ref --short -q HEAD || true)"
        if [ "$branch" != main ]; then
            echo "error: $INSTALL_DIR is on ${branch:-a detached commit}, not main, so it won't be updated."
            echo "To provision that checkout as it is, run: $INSTALL_DIR/setup.sh provision"
            exit 1
        fi
        git -C "$INSTALL_DIR" fetch origin
        if [ "${WHOTHIS_FORCE:-0}" = "1" ]; then
            echo "WHOTHIS_FORCE=1: discarding local commits and changes, resetting to origin/main..."
            git -C "$INSTALL_DIR" reset --hard origin/main
            git -C "$INSTALL_DIR" clean -fd
        else
            echo "Updating (fast-forward only)..."
            if ! git -C "$INSTALL_DIR" merge --ff-only origin/main; then
                echo "error: local commits or uncommitted changes block a fast-forward update."
                echo "Push or rebase the commits and commit or stash the changes, or re-run with"
                echo "WHOTHIS_FORCE=1 to discard them all (untracked files included)."
                exit 1
            fi
        fi
    else
        echo "Cloning whothis..."
        git clone "$REPO_URL" "$INSTALL_DIR"
    fi
}

install_homebrew() {
    if [ -x "$BREW" ]; then
        echo "$("$BREW" --version | head -1) is already installed."
    else
        # Homebrew requires admin privileges
        if ! dseditgroup -o checkmember -m "$(whoami)" admin >/dev/null 2>&1; then
            echo "error: User must be an Administrator to install Homebrew."
            echo "Add this user to the admin group in System Settings > Users & Groups."
            exit 1
        fi
        echo "Installing Homebrew..."
        # Download first: a failed curl inside "$(...)" as an argument would
        # not trip set -e, and bash would run an empty script.
        installer="$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
        /bin/bash -c "$installer"
    fi
}

# Homebrew + just, then everything else from the justfile in this checkout.
provision() {
    echo "=== whothis $(git -C "$SCRIPT_DIR" describe --tags --always 2>/dev/null || echo dev) on macos $(sw_vers -productVersion) ==="
    install_homebrew
    if [ ! -x "$JUST" ]; then
        echo "Installing just..."
        "$BREW" install just
    fi
    "$JUST" --justfile "$SCRIPT_DIR/justfile" provision
}

usage() {
    cat <<'EOF'
Usage: setup.sh [--git-hooks=yes|no] [command]

  (no command)   full bootstrap: Command Line Tools, clone/update
                 ~/code/indoorhill/whothis, then provision from the fresh
                 checkout and start a new shell
  provision      Homebrew + just, then `just provision` (no clone/update)

Options:
  --git-hooks=yes  enable this repo's pre-commit hook without asking
  --git-hooks=no   don't enable it, and don't ask again
                   (default: show the hook and ask, if there's a terminal)

After bootstrapping, run `just` in ~/code/indoorhill/whothis to list the
individual steps.

Environment:
  WHOTHIS_FORCE=1        hard-reset an existing clone on main to origin/main,
                         discarding local commits, changes and untracked files
EOF
}

# Options come before the command. Exported, so the re-run of the fresh
# checkout's setup.sh and the justfile's steps see them too.
while :; do
    case "${1:-}" in
        --git-hooks=yes | --git-hooks=no)
            export WHOTHIS_GIT_HOOKS="${1#--git-hooks=}"
            shift
            ;;
        --git-hooks=*)
            echo "error: --git-hooks takes yes or no"
            exit 1
            ;;
        *) break ;;
    esac
done

CMD="${1:-bootstrap}"

case "$CMD" in
    bootstrap)
        ensure_clt
        clone_or_update
        # Provision with the fresh checkout's copy of this script, so a
        # curl-piped (possibly stale) copy never drives the provisioning.
        sh "$INSTALL_DIR/setup.sh" provision
        # Start fresh shell with new configuration
        exec zsh -l
        ;;
    provision) provision ;;
    help | -h | --help) usage ;;
    *)
        echo "error: unknown command: $CMD"
        usage
        exit 1
        ;;
esac
