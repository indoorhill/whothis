#!/bin/sh
# Smoke test through the real interface: everything in the Brewfile is
# installed, and a fresh zsh login shell finds every CLI tool and toolchain.
# Read-only; run after provisioning.

BREWFILE="$(dirname "$0")/../Brewfile"
failed=""

# check NAME ZSH_SNIPPET: the snippet must succeed in a login shell.
check() {
    if zsh -lic "$2" </dev/null >/dev/null 2>&1; then
        echo "ok    $1"
    else
        echo "FAIL  $1: $2"
        failed="$failed $1"
    fi
}

# bin NAME: NAME resolves, and NOT to /usr/bin or /bin, which would mean a
# macOS system stub/older copy is shadowing ours.
bin() {
    check "$1" "p=\$(command -v $1) && [[ \$p != /usr/bin/* && \$p != /bin/* ]]"
}

if brew bundle check --no-upgrade --file="$BREWFILE" >/dev/null 2>&1; then
    echo "ok    Brewfile"
else
    echo "FAIL  Brewfile: run \`brew bundle check --verbose --no-upgrade\`"
    failed="$failed Brewfile"
fi

for b in act bats cargo colima docker fido2-token fnm gh git gls just limactl mise \
    mvn node pass-cli rg shellcheck shfmt starship stow tldr uv vim watch witr xcodes; do
    bin "$b"
done
check docker-buildx 'docker buildx version'
check docker-compose 'docker compose version'
check java "[[ -n \$JAVA_HOME ]] && java -version" # macOS /usr/bin/java is a stub that fails without a JDK
check python 'uv python find 3'
check zsh-completions "(( \${fpath[(Ie)\$HOMEBREW_PREFIX/share/zsh-completions]} ))" # on fpath
check zsh-syntax-highlighting "(( \${+ZSH_HIGHLIGHT_VERSION} ))"                     # plugin actually sourced

if [ -n "$failed" ]; then
    echo "failed:$failed"
    exit 1
fi
