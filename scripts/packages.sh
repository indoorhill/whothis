#!/bin/sh
# Homebrew packages from the Brewfile, then the Docker CLI plugin config.
# shellcheck source=scripts/lib.sh
. "$(dirname "$0")/lib.sh"

BREWFILE="$(dirname "$0")/../Brewfile"

brewfile() {
    case "$1" in
        check) brew bundle check --no-upgrade --file="$BREWFILE" ;;
        apply) brew bundle install --no-upgrade --file="$BREWFILE" ;;
    esac
}
ensure "Brewfile" brewfile

# Homebrew's docker-buildx/docker-compose install to a dir the docker CLI
# doesn't search by default; point it there without clobbering other keys
# (e.g. colima's currentContext). /usr/bin/python3 comes with the Command
# Line Tools, which setup.sh guarantees.
mkdir -p "$HOME/.docker"
chmod 700 "$HOME/.docker"
/usr/bin/python3 - "$HOME/.docker/config.json" "$(brew --prefix)/lib/docker/cli-plugins" <<'EOF' | write_file "$HOME/.docker/config.json" 0600
import json, sys
path, plugins = sys.argv[1:]
try:
    with open(path) as f:
        config = json.load(f)
except FileNotFoundError:
    config = {}
config["cliPluginsExtraDirs"] = [plugins]
print(json.dumps(config, indent=4, sort_keys=True))
EOF
