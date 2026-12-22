#!/bin/sh
# Apps launched at login, as one LaunchAgent each that runs `open -a APP`.
# Unlike System Events login items, this needs no Automation permission. They
# appear under System Settings > General > Login Items & Extensions > Allow in
# the Background. Names must match /Applications/<name>.app, so this runs after
# the casks are installed.
# shellcheck source=scripts/lib.sh
. "$(dirname "$0")/lib.sh"

AGENTS="$HOME/Library/LaunchAgents"
PREFIX="com.whothis.login."
mkdir -p "$AGENTS"

wanted=""
for app in "Rectangle" "Proton Pass" "OneDrive" "JetBrains Toolbox"; do
    label="$PREFIX$(printf '%s' "$app" | tr '[:upper:] ' '[:lower:]-')"
    wanted="$wanted $label.plist"
    write_file "$AGENTS/$label.plist" 0644 <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<!-- Managed by whothis (scripts/login-items.sh). -->
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>$label</string>
  <key>ProgramArguments</key>
  <array>
    <string>/usr/bin/open</string>
    <string>-a</string>
    <string>$app</string>
  </array>
  <key>RunAtLoad</key>
  <true/>
</dict>
</plist>
PLIST
done

# Remove agents for apps dropped from the list above.
for plist in "$AGENTS/$PREFIX"*.plist; do
    [ -e "$plist" ] || continue
    case " $wanted " in
        *" ${plist##*/} "*) ;;
        *)
            rm "$plist"
            changed "removed $plist"
            ;;
    esac
done
