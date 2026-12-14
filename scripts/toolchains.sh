#!/bin/sh
# Language toolchains on top of the Homebrew-installed managers.
# shellcheck source=scripts/lib.sh
. "$(dirname "$0")/lib.sh"

# Java via mise: Temurin, plus Zulu for 8 (Temurin has no arm64 Java 8).
# Every listed major is installed (mise
# resolves the newest patch); the last becomes the global default, and
# .tool-versions / mise.toml switch per directory.
JAVA_VERSIONS="zulu-8 temurin-11 temurin-17 temurin-21"

# Python: latest CPython 3 via uv.
PYTHON_VERSION="3"

# ---- Node: latest LTS via fnm, set as the fnm default ----
# fnm always prints "Installing Node ..." even when it's already installed
# (followed by "warning: Version already installed"), so a real install is
# only that first line WITHOUT the warning.
out=$(fnm install --lts 2>&1)
fnm default lts-latest
case "$out" in
    *"already installed"*) ;;
    *"Installing Node"*) changed "node (fnm lts)" ;;
esac

# ---- Rust: Homebrew's rustup ships no toolchain; install stable ----
out=$(rustup default stable 2>&1)
case "$out" in
    *unchanged*) ;;
    *) changed "rust stable" ;;
esac

# ---- Java via mise ----
default=""
for v in $JAVA_VERSIONS; do
    mise where "java@$v" >/dev/null 2>&1 || changed "java@$v"
    mise install --quiet "java@$v"
    default=$v
done
mise use --global --quiet "java@$default" >/dev/null

# ---- Python via uv ----
out=$(uv python install "$PYTHON_VERSION" 2>&1)
case "$out" in
    *Installed*) changed "python $PYTHON_VERSION" ;;
esac
