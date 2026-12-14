#!/bin/sh
# Manual follow-ups, printed last so they're the last thing visible.

echo "Xcode.app is not installed automatically (needs an interactive Apple ID"
echo "+ 2FA login). Run \`xcodes install --latest\` to install it."
echo

# mas is not used: Apple locked down the private installd API it relied on
# (installs now need sudo) and long ago removed the ones behind
# `mas account`/`purchase`. These apps have no non-App-Store distribution
# (mostly Safari App Extensions, which Apple requires to ship via the App
# Store), so just print the links so they're one click away.
echo "App Store apps to install/update manually:"
while read -r id name; do
    echo "  $name: https://apps.apple.com/app/id$id"
done <<'EOF'
409183694 Keynote
409203825 Numbers
409201541 Pages
6720708363 Obsidian Web Clipper
6502835663 Proton Pass for Safari
1584519802 Vimlike
EOF

# No supported command-line setting.
echo
echo "Home folder layout (scripts/home.sh), set once by hand in each JetBrains IDE:"
echo "  Settings > Appearance & Behavior > System Settings >"
echo "  Default project directory: ~/code/scratch"
