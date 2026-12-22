#!/bin/sh
# Language toolchains on top of the Homebrew-installed managers. Each check
# asks the manager for its current state; like the Brewfile (--no-upgrade),
# nothing here upgrades what's already installed.
# shellcheck source=scripts/lib.sh
. "$(dirname "$0")/lib.sh"

# Java via mise: Temurin, plus Zulu for 8 (Temurin has no arm64 Java 8).
# Every listed major is installed (mise resolves the newest patch); the first
# is the global default, and .tool-versions / mise.toml switch per directory.
JAVA_VERSIONS="temurin-21 temurin-17 temurin-11 zulu-8"

# Python: latest CPython 3 via uv.
PYTHON_VERSION="3"

# ---- Node: the current LTS via mise, as the global default ----
# `mise where` accepts any installed release of the LTS line, so a new patch
# release isn't drift; a new LTS line is, because the config asks for "lts".
node_lts() {
    case "$1" in
        check) [ "$(mise config get --global tools.node)" = lts ] && mise where node@lts ;;
        apply) mise use --global --quiet node@lts >/dev/null ;;
    esac
}
ensure "node LTS (mise global default)" node_lts
# Honour .nvmrc / .node-version files, which mise ignores by default.
node_version_files() {
    case "$1" in
        check) mise settings get idiomatic_version_file_enable_tools | grep -q '"node"' ;;
        apply) mise settings add idiomatic_version_file_enable_tools node ;;
    esac
}
ensure "mise reads .nvmrc / .node-version" node_version_files

# ---- Rust: Homebrew's rustup ships no toolchain; install stable ----
rust_stable() {
    case "$1" in
        check) rustup toolchain list | grep -q '^stable-.*default' ;;
        apply) rustup default stable ;;
    esac
}
ensure "rust stable (default)" rust_stable

# ---- Java via mise ----
# Every version is listed in mise's global config, not just installed: `mise
# prune` deletes installed versions that no config selects.
java_versions() { # java_versions check|apply VERSION...
    java_mode=$1
    shift
    case "$java_mode" in
        check)
            # mise prints one version bare and several as ["a", "b"].
            java_want=""
            for v in "$@"; do
                mise where "java@$v" || return 1
                java_want="$java_want${java_want:+, }\"$v\""
            done
            if [ "$#" -eq 1 ]; then java_want=$1; else java_want="[$java_want]"; fi
            [ "$(mise config get --global tools.java)" = "$java_want" ]
            ;;
        apply)
            for v in "$@"; do
                set -- "$@" "java@$v"
                shift
            done
            mise use --global --quiet "$@" >/dev/null
            ;;
    esac
}
set --
for v in $JAVA_VERSIONS; do
    set -- "$@" "$v"
done
ensure "java: $JAVA_VERSIONS (first is the default)" java_versions "$@"

# ---- Maven via mise ----
# Not Homebrew's: its mvn falls back to Homebrew's own OpenJDK whenever
# JAVA_HOME is unset (IDEs, scripts). mise's shim runs mvn with the JDK mise
# selects for the directory.
maven_latest() {
    case "$1" in
        check) [ "$(mise config get --global tools.maven)" = latest ] && mise where maven@latest ;;
        apply) mise use --global --quiet maven@latest >/dev/null ;;
    esac
}
ensure "maven (mise global default)" maven_latest

# ---- Python via uv ----
# --managed-python: a system python3 (e.g. the Command Line Tools') doesn't count.
python_installed() { # python_installed check|apply VERSION
    case "$1" in
        check) uv python find --managed-python "$2" ;;
        apply) uv python install "$2" ;;
    esac
}
ensure "python $PYTHON_VERSION" python_installed "$PYTHON_VERSION"
