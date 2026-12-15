# whothis managed .zprofile

# ~/.zsh/.zprofile - Sourced for LOGIN shells (before .zshrc)
# For PATH modifications and one-time login environment setup

# Homebrew environment first (PATH, FPATH, MANPATH) so `brew` is available
# to later steps. Loops both arches and silently skips if brew isn't installed.
# (setup.sh owns the arch -> prefix decision for provisioning; this probe is
# deliberately independent so login shells work without the repo.)
for _brew in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if [[ -x "$_brew" ]]; then
        eval "$("$_brew" shellenv)"
        break
    fi
done
unset _brew

# mise shims (Java, Node, Maven), so non-interactive login shells (IDEs,
# scripts) find the default JDK, Node and mvn too; interactive shells also get
# JAVA_HOME from `mise activate` in .zshrc.
export PATH="$HOME/.local/share/mise/shims:$PATH"

# Homebrew's rustup is keg-only: its cargo/rustc proxies live in the keg, not
# in ~/.cargo/bin (that only holds `cargo install`ed tools, added below).
[[ -n "$HOMEBREW_PREFIX" ]] && export PATH="$HOMEBREW_PREFIX/opt/rustup/bin:$PATH"

# Personal bin dirs, prepended after brew so they take priority
mkdir -p "$HOME/.local/bin"
export PATH="$HOME/.local/bin:$PATH"
export PATH="$HOME/.cargo/bin:$PATH"
