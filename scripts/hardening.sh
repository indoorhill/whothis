#!/bin/sh
# Security hardening and automatic updates. Settings that can't be changed
# unattended print a warning with the manual fix instead of failing.
# shellcheck source=scripts/lib.sh
. "$(dirname "$0")/lib.sh"

sudo -v

FW=/usr/libexec/ApplicationFirewall/socketfilterfw

# ---- Firewall ----
if sudo "$FW" --getglobalstate | grep -q disabled; then
    sudo "$FW" --setglobalstate on >/dev/null
    changed "application firewall"
fi
# Stealth mode: don't answer pings/scans.
if sudo "$FW" --getstealthmode | grep -q disabled; then
    sudo "$FW" --setstealthmode on >/dev/null
    changed "firewall stealth mode"
fi
# Downloaded signed apps must ask before accepting incoming connections;
# Apple's built-in signed software stays allowed.
if sudo "$FW" --getallowsigned | grep -q 'downloaded signed software ENABLED'; then
    sudo "$FW" --setallowsignedapp off >/dev/null
    changed "firewall: no auto-allow for downloaded signed apps"
fi

# ---- Gatekeeper and SIP ----
# Both are on by default; only warn if something turned them off (SIP can
# only be re-enabled from Recovery).
if ! spctl --status 2>/dev/null | grep -q 'assessments enabled'; then
    warn "Gatekeeper is disabled. Re-enable it with: sudo spctl --global-enable"
fi
if ! csrutil status 2>/dev/null | grep -q 'enabled\.'; then
    warn "System Integrity Protection is not fully enabled. Re-enable it from" \
        "Recovery: csrutil enable"
fi

# ---- System settings ----
pref --sudo /Library/Preferences/com.apple.loginwindow GuestEnabled boolean false
pref --sudo /Library/Preferences/com.apple.mDNSResponder NoMulticastAdvertisements boolean true # no Bonjour advertisements
pref --sudo /Library/Preferences/com.apple.loginwindow showInputMenu boolean true               # input menu on the login window
pref --sudo /Library/Preferences/com.apple.loginwindow AdminHostInfo string HostName            # click the login-window clock for host info
# Stop submitting diagnostics and usage data to Apple, and crash data to app developers.
pref --sudo "/Library/Application Support/CrashReporter/DiagnosticMessagesHistory" AutoSubmit boolean false
pref --sudo "/Library/Application Support/CrashReporter/DiagnosticMessagesHistory" ThirdPartyDataSubmit boolean false

# ---- Siri ----
# Off, and opted out of sharing Siri audio/data with Apple (2 = don't share).
pref com.apple.assistant.support "Assistant Enabled" boolean false
pref com.apple.assistant.support "Siri Data Sharing Opt-In Status" integer 2
pref com.apple.Siri StatusMenuVisible boolean false

# ---- Handoff ----
# Don't advertise or receive activities to/from nearby devices. Also turns
# off Continuity features built on it, such as Universal Clipboard.
pref --current-host com.apple.coreservices.useractivityd ActivityAdvertisingAllowed boolean false
pref --current-host com.apple.coreservices.useractivityd ActivityReceivingAllowed boolean false

# ---- Network ----
# Cloudflare DNS for Wi-Fi (replaces the DNS servers DHCP hands out).
if networksetup -listallnetworkservices | grep -qx 'Wi-Fi'; then
    if [ "$(networksetup -getdnsservers Wi-Fi | tr '\n' ' ')" != "1.1.1.1 1.0.0.1 " ]; then
        sudo networksetup -setdnsservers Wi-Fi 1.1.1.1 1.0.0.1
        changed "Wi-Fi DNS: Cloudflare"
    fi
fi
# No Wake for network access (Power Nap stays on).
if pmset -g custom | awk '$1 == "womp" && $2 != 0 { found = 1 } END { exit !found }'; then
    sudo pmset -a womp 0
    changed "wake for network access off"
fi

# zsh's compinit refuses (or warns about) completion dirs that are
# group/world-writable ("insecure directories"). Homebrew leaves
# <prefix>/share group-writable by admin on some setups (seen on the Intel
# machine under /usr/local), which taints the fpath dirs that .zshrc adds.
# Tighten just the completion-related paths.
share="$(brew --prefix)/share"
loose=$(
    find "$share" -maxdepth 0 -type d \( -perm -g+w -o -perm -o+w \) 2>/dev/null
    find "$share/zsh" "$share/zsh-completions" \( -perm -g+w -o -perm -o+w \) 2>/dev/null
) || true
if [ -n "$loose" ]; then
    printf '%s\n' "$loose" | tr '\n' '\0' | sudo xargs -0 chmod g-w,o-w
    changed "zsh completion dir permissions"
fi

# ---- Remote Login (inbound SSH) ----
# Toggling it via systemsetup often needs Full Disk Access for the terminal.
if sudo systemsetup -getremotelogin 2>/dev/null | grep -q On; then
    if sudo systemsetup -f -setremotelogin off >/dev/null 2>&1; then
        changed "remote login off"
    else
        warn "Could not disable Remote Login automatically (usually needs Full Disk" \
            "Access for your terminal). Turn it off in System Settings > General >" \
            "Sharing > Remote Login, or grant FDA and re-run \`just hardening\`."
    fi
fi

# ---- FileVault ----
# Not auto-enabled: it generates a recovery key you must save.
if ! sudo fdesetup status 2>/dev/null | grep -q 'FileVault is On'; then
    warn "FileVault is NOT enabled. Turn on full-disk encryption in System" \
        "Settings > Privacy & Security > FileVault and store the recovery key safely."
fi
# Without a secure token this account can't unlock FileVault or manage other
# accounts' tokens.
if ! sysadminctl -secureTokenStatus "$(id -un)" 2>&1 | grep -q ENABLED; then
    warn "$(id -un) has no secure token (needed to unlock FileVault)."
fi

# ---- Screen lock ----
# sysadminctl refuses to change this without the user's password, so it
# can't run unattended; print the one-liner instead.
lock=$(sysadminctl -screenLock status 2>&1) || true
case "$lock" in
    *immediate*) ;;
    *) warn "The screen doesn't lock immediately after sleep/screensaver." \
        "Run: sysadminctl -screenLock immediate -password -" ;;
esac

# ---- Software updates ----
# softwareupdated doesn't read an AutomaticCheckEnabled key; the schedule is
# only settable through the CLI.
if ! softwareupdate --schedule | grep -q 'turned on'; then
    sudo softwareupdate --schedule on >/dev/null
    changed "automatic update checks"
fi
# Download + install security responses, system data files and Background
# Security Improvements (SplatEnabled, 26.1+) automatically. Full macOS
# upgrades (AutomaticallyInstallMacOSUpdates) are left to you.
for key in AutomaticDownload CriticalUpdateInstall ConfigDataInstall SplatEnabled; do
    pref --sudo /Library/Preferences/com.apple.SoftwareUpdate "$key" boolean true
done
pref --sudo /Library/Preferences/com.apple.SoftwareUpdate ScheduleFrequency integer 1 # check daily
pref --sudo /Library/Preferences/com.apple.commerce AutoUpdate boolean true           # App Store apps

# ---- Touch ID for macOS password dialogs ----
# "Use Touch ID to unlock your Mac" also lets macOS's own password dialogs
# (System Settings changes, installers) accept a fingerprint. Only on Macs with
# Touch ID; enrolling a finger stays manual (System Settings > Touch ID & Password).
if bioutil -r -s 2>/dev/null | grep -q 'Biometrics functionality: 1'; then
    if ! bioutil -r 2>/dev/null | grep -q 'Biometrics for unlock: 1'; then
        bioutil -w -u 1 >/dev/null
        changed "Touch ID for unlock and password dialogs"
    fi
    if bioutil -c 2>/dev/null | grep -q ' 0 biometric template'; then
        warn "No fingerprint enrolled: add one in System Settings > Touch ID & Password."
    fi
fi

# ---- Touch ID for sudo ----
# Last on purpose: once pam_tid is active, sudo prompts for a fingerprint
# whenever its cached credentials expire. Via /etc/pam.d/sudo_local so it
# survives OS updates. macOS guards /etc/pam.d: the first write asks to let
# your terminal administer system files (Full Disk Access also covers it),
# and waits until that prompt is answered.
write_file --sudo /etc/pam.d/sudo_local 0444 <"$(dirname "$0")/sudo_local"
