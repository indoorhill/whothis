#!/bin/sh
# Smoke test through the real interface: everything in the Brewfile is
# installed, a fresh zsh login shell finds every command the Brewfile's
# formulae ship (and finds Homebrew's copy, not a macOS one), the toolchains
# work, and the login items point at installed apps. Read-only; run after
# provisioning.

BREWFILE="$(dirname "$0")/../Brewfile"
PREFIX=$(brew --prefix)
failed=""

ok() { echo "ok    $1"; }
fail() {
    echo "FAIL  $1: $2"
    failed="$failed $1"
}

# check NAME ZSH_SNIPPET: the snippet must succeed in a login shell.
check() {
    if zsh -lic "$2" </dev/null >/dev/null 2>&1; then
        ok "$1"
    else
        fail "$1" "$2"
    fi
}

# ---- Brewfile ----
if brew bundle check --no-upgrade --file="$BREWFILE" >/dev/null 2>&1; then
    ok Brewfile
else
    fail Brewfile "run \`brew bundle check --verbose --no-upgrade\`"
fi
# Drift the other way (installed but not in the Brewfile) is only reported:
# trying something out shouldn't fail verify.
extra=$(brew bundle cleanup --file="$BREWFILE" 2>/dev/null | grep -Ecv '^(Would|Run )')
if [ "$extra" -gt 0 ]; then
    echo "note  $extra installed things aren't in the Brewfile (dependencies included): \`brew bundle cleanup --file=Brewfile\` lists them"
fi

# Every command each formula ships must resolve, in a login shell, under the
# Homebrew prefix (keg-only ones like rustup's included). Formulae without
# commands (zsh plugins) get specific checks below.
commands=$(awk -F'"' '/^brew "/ { print $2 }' "$BREWFILE" | while read -r formula; do
    name=${formula##*/}
    for cmd in "$PREFIX/opt/$name/bin/"*; do
        [ -e "$cmd" ] && echo "$name ${cmd##*/}"
    done
done)
# One login shell resolves them all; it prints "FORMULA COMMAND WHERE" for
# each one that's missing or shadowed.
problems=$(printf '%s\n' "$commands" | zsh -lic '
    while read -r formula cmd; do
        where=$(whence -p -- "$cmd") || where="not found"
        [[ $where == $HOMEBREW_PREFIX/* ]] || print -r -- "$formula $cmd $where"
    done' 2>/dev/null)
for formula in $(printf '%s\n' "$commands" | cut -d' ' -f1 | uniq); do
    bad=$(printf '%s\n' "$problems" | awk -v f="$formula" '$1 == f { $1 = ""; printf "%s;", $0 }')
    if [ -z "$bad" ]; then ok "$formula"; else fail "$formula" "$bad"; fi
done

check docker-buildx 'docker buildx version'
check docker-compose 'docker compose version'
check zsh-completions "(( \${fpath[(Ie)\$HOMEBREW_PREFIX/share/zsh-completions]} ))" # on fpath
check zsh-syntax-highlighting "(( \${+ZSH_HIGHLIGHT_VERSION} ))"                     # plugin actually sourced

# ---- Toolchains (scripts/toolchains.sh) ----
check node 'node --version'
check rust 'cargo --version'                       # rustup's proxy fails without a default toolchain
check java "[[ -n \$JAVA_HOME ]] && java -version" # macOS /usr/bin/java is a stub that fails without a JDK
check maven 'mvn -v'
# Outside interactive shells nothing exports JAVA_HOME (IDEs, scripts): mvn
# must still run on the JDK mise selects, not on some other one.
if env -u JAVA_HOME zsh -lc 'mvn -v' </dev/null 2>/dev/null | grep -q 'runtime: .*/mise/installs/java/'; then
    ok "maven uses mise's JDK"
else
    fail "maven uses mise's JDK" "in a non-interactive login shell, \`mvn -v\` reports a different Java runtime"
fi
check python 'uv python find --managed-python 3'

# ---- Login items (scripts/login-items.sh) ----
# Each agent must be a valid plist that opens an installed app. They load at
# the next login, so whether they're running isn't checked.
for plist in "$HOME/Library/LaunchAgents/com.whothis.login."*.plist; do
    [ -e "$plist" ] || continue
    app=$(plutil -extract ProgramArguments.2 raw "$plist" 2>/dev/null)
    if plutil -lint -s "$plist" && [ -d "/Applications/$app.app" ]; then
        ok "login item: $app"
    else
        fail "login item: ${plist##*/}" "invalid, or /Applications/$app.app is missing"
    fi
done

if [ -n "$failed" ]; then
    echo "failed:$failed"
    exit 1
fi
