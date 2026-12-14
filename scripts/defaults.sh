#!/bin/sh
# macOS defaults, Safari autofill, and the Caps Lock -> Escape remap.
# NSGlobalDomain keyboard/text/dialog/window settings fully apply after a
# logout; the rest apply when Finder, Dock, SystemUIServer and ControlCenter
# restart, which happens below whenever a key changed.
# shellcheck source=scripts/lib.sh
. "$(dirname "$0")/lib.sh"

mkdir -p "$HOME/Pictures/Screenshots"

# pref DOMAIN KEY TYPE VALUE (see lib.sh); TYPE is boolean, integer, float or string.
# Finder
pref com.apple.finder ShowPathbar boolean true
pref com.apple.finder ShowStatusBar boolean true # item count + free space
pref com.apple.finder AppleShowAllFiles boolean true
pref com.apple.finder FXPreferredViewStyle string Nlsv # list view
pref com.apple.finder _FXSortFoldersFirst boolean true
pref com.apple.finder FXDefaultSearchScope string SCcf # search current folder
pref com.apple.finder FXEnableExtensionChangeWarning boolean false
pref com.apple.finder _FXShowPosixPathInTitle boolean true
pref com.apple.finder ShowHardDrivesOnDesktop boolean true
pref com.apple.finder ShowExternalHardDrivesOnDesktop boolean true
pref com.apple.finder ShowMountedServersOnDesktop boolean true
pref com.apple.finder ShowRemovableMediaOnDesktop boolean true
pref com.apple.finder QuitMenuItem boolean true          # Cmd+Q quits Finder
pref com.apple.finder QLEnableTextSelection boolean true # select text in Quick Look
pref com.apple.finder WarnOnEmptyTrash boolean false
pref com.apple.finder NewWindowTarget string PfHm        # new windows -> Home
pref com.apple.finder FXRemoveOldTrashItems boolean true # auto-empty after 30d
pref com.apple.finder _FXSortFoldersFirstOnDesktop boolean true
pref com.apple.finder ShowRecentTags boolean false
pref com.apple.finder FXPreferredGroupBy string Kind

# Dock
pref com.apple.dock autohide boolean true
pref com.apple.dock autohide-delay float 0
pref com.apple.dock autohide-time-modifier float 0 # no show/hide animation
pref com.apple.dock tilesize float 36
pref com.apple.dock mouse-over-hilite-stack boolean true # highlight stack items on hover
pref com.apple.dock slow-motion-allowed boolean true     # needed on Tahoe+ for mineffect to apply
pref com.apple.dock mineffect string suck                # minimize animation
pref com.apple.dock springboard-show-duration float 0.1  # faster Launchpad/Apps
pref com.apple.dock springboard-hide-duration float 0.1
pref com.apple.dock springboard-page-duration float 0.2
pref com.apple.dock show-recents boolean false
pref com.apple.dock mru-spaces boolean false
pref com.apple.dock static-only boolean false # keep pinned apps in the Dock
pref com.apple.dock minimize-to-application boolean true
pref com.apple.dock enable-spring-load-actions-on-all-items boolean true
pref com.apple.dock showhidden boolean true
pref com.apple.dock scroll-to-open boolean true
pref com.apple.dock expose-group-apps boolean true      # Mission Control groups windows by app
pref com.apple.dock expose-animation-duration float 0.1 # faster Mission Control animation
# Hot corners off (1 = "-" in System Settings; unset falls back to macOS's
# Quick Note on the bottom-right corner).
for corner in tl tr bl br; do
    pref com.apple.dock "wvous-$corner-corner" integer 1
    pref com.apple.dock "wvous-$corner-modifier" integer 0
done

# NSGlobalDomain: keyboard, text, dialogs, windows
pref NSGlobalDomain AppleShowAllExtensions boolean true
pref NSGlobalDomain KeyRepeat float 1         # faster than the UI's fastest (2)
pref NSGlobalDomain InitialKeyRepeat float 15 # shortest UI delay-until-repeat
pref NSGlobalDomain ApplePressAndHoldEnabled boolean false
pref NSGlobalDomain NSAutomaticQuoteSubstitutionEnabled boolean false
pref NSGlobalDomain NSAutomaticDashSubstitutionEnabled boolean false
pref NSGlobalDomain NSAutomaticSpellingCorrectionEnabled boolean false
pref NSGlobalDomain NSAutomaticCapitalizationEnabled boolean false
pref NSGlobalDomain NSAutomaticPeriodSubstitutionEnabled boolean false
pref NSGlobalDomain NSAutomaticInlinePredictionEnabled boolean false    # inline text prediction (also a typing-lag fix)
pref NSGlobalDomain WebAutomaticSpellingCorrectionEnabled boolean false # autocorrect in web views too
pref NSGlobalDomain AppleKeyboardUIMode integer 3                       # full keyboard access
pref NSGlobalDomain com.apple.keyboard.fnState boolean true             # F1-F12 as function keys
pref NSGlobalDomain NSNavPanelExpandedStateForSaveMode boolean true
pref NSGlobalDomain NSNavPanelExpandedStateForSaveMode2 boolean true
pref NSGlobalDomain PMPrintingExpandedStateForPrint boolean true
pref NSGlobalDomain PMPrintingExpandedStateForPrint2 boolean true
pref NSGlobalDomain NSDocumentSaveNewDocumentsToCloud boolean false
pref NSGlobalDomain AppleInterfaceStyle string Dark # forces Dark mode
pref NSGlobalDomain com.apple.springing.enabled boolean true
pref NSGlobalDomain com.apple.springing.delay float 0.1
pref NSGlobalDomain NSQuitAlwaysKeepsWindows boolean false # disable resume
pref NSGlobalDomain AppleSpacesSwitchOnActivate boolean true
pref NSGlobalDomain AppleICUForce24HourTime boolean true
pref NSGlobalDomain com.apple.sound.beep.feedback integer 1
pref NSGlobalDomain NSWindowShouldDragOnGesture boolean true
pref NSGlobalDomain NSWindowResizeTime float 0.001                   # near-instant window resize animation
pref NSGlobalDomain NSAutomaticWindowAnimationsEnabled boolean false # no window open/close animations
pref NSGlobalDomain NSDisableAutomaticTermination boolean true       # don't quit idle apps behind your back
pref NSGlobalDomain AppleShowScrollBars string Always

# Per-app domains (Control Center, screenshots, trackpad, etc.)
pref com.apple.desktopservices DSDontWriteNetworkStores boolean true
pref com.apple.desktopservices DSDontWriteUSBStores boolean true
pref com.apple.controlcenter BatteryShowPercentage boolean true
pref --current-host com.apple.controlcenter Bluetooth integer 18 # always show in menu bar
pref --current-host com.apple.controlcenter Sound integer 18     # always show in menu bar
pref com.apple.screencapture location string "$HOME/Pictures/Screenshots"
pref com.apple.screencapture type string png
pref com.apple.screencapture disable-shadow boolean true # no window shadow in window shots
pref com.apple.AppleMultitouchTrackpad Clicking integer 1
pref com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking integer 1
pref --current-host NSGlobalDomain com.apple.mouse.tapBehavior integer 1
pref com.apple.TextEdit RichText integer 0 # plain text default
pref com.apple.print.PrintingPrefs 'Quit When Finished' boolean true
pref com.apple.ActivityMonitor ShowCategory integer 100   # all processes
pref com.apple.ActivityMonitor DiskGraphType integer 1    # graph data, not I/O
pref com.apple.ActivityMonitor NetworkGraphType integer 1 # graph data, not packets
pref com.apple.AdLib allowApplePersonalizedAdvertising boolean false
pref com.apple.WindowManager EnableStandardClickToShowDesktop boolean false
pref com.apple.ImageCapture disableHotPlug boolean true
pref --current-host com.apple.ImageCapture disableHotPlug boolean true # Photos doesn't open on device plug-in
pref com.apple.CrashReporter DialogType string none
pref com.apple.TimeMachine DoNotOfferNewDisksForBackup boolean true # no prompt per new drive

# QuickTime Player: don't reopen or remember recent files.
pref com.apple.QuickTimePlayerX NSQuitAlwaysKeepsWindows boolean false
pref com.apple.QuickTimePlayerX NSRecentDocumentsLimit integer 0
quicktime_no_recents() {
    case "$1" in
        check) defaults read com.apple.QuickTimePlayerX.LSSharedFileList RecentDocuments | grep -q 'MaxAmount = 0;' ;;
        apply) defaults write com.apple.QuickTimePlayerX.LSSharedFileList RecentDocuments -dict-add MaxAmount 0 ;;
    esac
}
ensure "QuickTime: no recent documents" quicktime_no_recents

# Icon views (desktop and icon-view windows) snap to a grid. These keys are
# nested, which `defaults write` can't reach, so plutil edits an exported copy
# that is imported back through cfprefsd. Editing the plist file directly
# would race cfprefsd's cached copy. plutil -replace only creates the last key
# of a path, so missing parent dicts are inserted first.
finder_grid() { # finder_grid check|apply
    plist="$(mktemp "${TMPDIR:-/tmp}/whothis.XXXXXX")"
    defaults export com.apple.finder "$plist"
    for view in DesktopViewSettings FK_StandardViewSettings StandardViewSettings; do
        key="$view.IconViewSettings.arrangeBy"
        [ "$(plutil -extract "$key" raw -o - "$plist" 2>/dev/null)" != grid ] || continue
        if [ "$1" = check ]; then
            rm -f "$plist"
            return 1
        fi
        for dict in "$view" "$view.IconViewSettings"; do
            plutil -type "$dict" "$plist" >/dev/null 2>&1 \
                || plutil -insert "$dict" -dictionary "$plist"
        done
        plutil -replace "$key" -string grid "$plist"
    done
    if [ "$1" = apply ]; then
        defaults import com.apple.finder "$plist"
    fi
    rm -f "$plist"
}
ensure "Finder icon views arranged by grid" finder_grid

# ---- Passwords ----
# Proton Pass fills passwords through its Safari extension; untick Safari >
# Settings > AutoFill > "User names and passwords" so Apple's Passwords
# doesn't compete with it. That checkbox is AutoFillPasswordsInSafari in
# Safari's sandboxed container (AutoFillPasswords no longer controls it), so
# writing it needs Full Disk Access for the terminal; warn instead of failing
# when it's not granted.
if ! { pref --app Safari AutoFillPasswordsInSafari boolean false \
    && pref --app Safari ShowSidebarInTopSites boolean false; } 2>/dev/null; then
    warn "Could not write Safari's settings (usually needs Full Disk Access" \
        "for your terminal). Grant FDA and re-run \`just defaults\`, or untick" \
        "Safari > Settings > AutoFill > \"Usernames and passwords\" manually."
fi

# ---- Default apps ----
# What Finder's Get Info > Open with > Change All does, through Launch Services
# via JavaScript for Automation (built into macOS). macOS applies the change
# only after you confirm a dialog, so ensure waits up to 60s for it, reading
# the handler back from a fresh process each time (a process may cache it).
ls_handler() { # ls_handler get UTI | ls_handler set UTI BUNDLE_ID
    osascript -l JavaScript - "$@" <<'JS'
ObjC.import('CoreServices');
function run(argv) {
    var type = $(argv[1]), all = 0xFFFFFFFF;  // kLSRolesAll
    if (argv[0] === "set") {
        var err = $.LSSetDefaultRoleHandlerForContentType(type, all, $(argv[2]));
        if (err !== 0) throw new Error("LSSetDefaultRoleHandlerForContentType " + argv[1] + ": " + err);
        return "";
    }
    var ref = $.LSCopyDefaultRoleHandlerForContentType(type, all);
    return ref ? ObjC.unwrap(ObjC.castRefToObject(ref)).toLowerCase() : "";
}
JS
}
default_app() { # default_app check|apply UTI BUNDLE_ID
    case "$1" in
        check) [ "$(ls_handler get "$2")" = "$(printf '%s' "$3" | tr '[:upper:]' '[:lower:]')" ] ;;
        apply)
            ls_handler set "$2" "$3" >/dev/null
            echo "Confirm the macOS dialog to open $2 files with $3 (waiting up to 60s)..."
            ;;
    esac
}
ensure --wait 60 \
    --or-warn "TextMate isn't the default for plain text yet: confirm macOS's dialog, or re-run \`just defaults\`." \
    "default app for plain text: TextMate" default_app public.plain-text com.macromates.TextMate

# ---- Keyboard: Caps Lock -> Escape ----
# hidutil mappings reset at logout, so a LaunchAgent reapplies it at every
# login, and ensure applies it to the current session.
# 0x39 = Caps Lock, 0x29 = Escape (hidutil reports 0x700000039 as 30064771129).
REMAP='{"UserKeyMapping":[{"HIDKeyboardModifierMappingSrc":0x700000039,"HIDKeyboardModifierMappingDst":0x700000029}]}'
mkdir -p "$HOME/Library/LaunchAgents"
write_file "$HOME/Library/LaunchAgents/com.whothis.capslock-escape.plist" 0644 <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<!-- Managed by whothis. -->
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>com.whothis.capslock-escape</string>
  <key>ProgramArguments</key>
  <array>
    <string>/usr/bin/hidutil</string>
    <string>property</string>
    <string>--set</string>
    <string>$REMAP</string>
  </array>
  <key>RunAtLoad</key>
  <true/>
</dict>
</plist>
PLIST
capslock_escape_now() {
    case "$1" in
        check) hidutil property --get UserKeyMapping | grep -q 30064771129 ;;
        apply) hidutil property --set "$REMAP" >/dev/null ;;
    esac
}
ensure "Caps Lock -> Escape in this session" capslock_escape_now

# Last, so any change above takes effect: restart what caches these settings.
if has_changed; then
    killall Finder Dock SystemUIServer ControlCenter cfprefsd 2>/dev/null || true
    # Makes input settings (e.g. tap to click) take effect without a logout.
    /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
fi
