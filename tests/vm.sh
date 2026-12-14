#!/usr/bin/env bash
# Provision a throwaway VM from this working tree (uncommitted changes
# included) and check it the way a real machine would be used:
#
#   1. ./setup.sh provision            must succeed on a fresh Mac
#   2. ./setup.sh provision (again)    must print no "changed:" lines (idempotence)
#   3. just verify                     every tool resolves in a login shell
#
# Usage: tests/vm.sh [--keep]
#   Tart VM from the Cirrus Labs vanilla macOS image (brew install openai/tools/tart)
#   --keep  leave the VM running afterwards and print how to get a shell in it
#
# Runs on the host Mac, never inside a provisioned machine. Logs go to a
# fresh directory under $TMPDIR, printed at the start.

set -euo pipefail

KEEP=0
case "${1:-}" in
    "") ;;
    --keep) KEEP=1 ;;
    *)
        echo "usage: tests/vm.sh [--keep]" >&2; exit 2
        ;;
esac

VM="whothis-test"
MACOS_IMAGE="ghcr.io/cirruslabs/macos-golden-gate-vanilla:27.0"
# Pinned like the openai/tools/tart-guest-agent formula (bump both together).
AGENT_URL="https://github.com/openai/tart-guest-agent/releases/download/v0.14.1/tart-guest-agent-darwin-all.tar.gz"
AGENT_SHA256="96596675452c8a4eed6f93c86a05b6a1e0c4bd2b0e381931b19ddeee3220eb23"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LOGS="$(mktemp -d "${TMPDIR:-/tmp}/whothis-vm.XXXXXX")"
echo "Logs: $LOGS"

# ---- Tart VM: vm_up, guest (runs a shell snippet, stdin passed through), vm_down, vm_hint

tart_ssh() {
    ssh -i "$LOGS/id" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
        -o LogLevel=ERROR -o ServerAliveInterval=30 "admin@$VM_IP" "$@"
}

vm_up() {
    # A VM left over from an interrupted run would make the clone fail.
    tart delete "$VM" 2>/dev/null || true
    tart clone "$MACOS_IMAGE" "$VM"
    tart set "$VM" --cpu 8 --memory 16384 --disk-size 120
    tart run --no-graphics "$VM" >"$LOGS/tart-run.log" 2>&1 &
    VM_IP="$(tart ip "$VM" --wait 300)"
    # Vanilla images only have password auth (admin/admin): install a
    # throwaway key once via SSH_ASKPASS, then use the key.
    ssh-keygen -q -t ed25519 -N '' -f "$LOGS/id"
    printf '#!/bin/sh\necho admin\n' >"$LOGS/askpass"
    chmod +x "$LOGS/askpass"
    for _ in $(seq 60); do
        if SSH_ASKPASS="$LOGS/askpass" SSH_ASKPASS_REQUIRE=force DISPLAY=:0 \
            ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR \
            -o PubkeyAuthentication=no -o ConnectTimeout=5 "admin@$VM_IP" \
            'mkdir -p ~/.ssh && cat >> ~/.ssh/authorized_keys' <"$LOGS/id.pub"; then
            break
        fi
        sleep 5
    done
    # Homebrew's installer and the provisioning scripts need sudo without a
    # prompt over a non-interactive session; a real Mac gets a password prompt.
    # !authenticate rather than NOPASSWD: hardening.sh's `sudo -v` still
    # prompts under NOPASSWD, because the stock %admin rule also matches
    # and sudo's verifypw=all default wants every matching rule passwordless.
    tart_ssh "echo admin | sudo -S sh -c 'echo \"Defaults:admin !authenticate\" > /etc/sudoers.d/whothis-test'"
    # The NAT's DNS forwarder (the gateway) can go unanswered when the host
    # runs a VPN or DNS filter, while direct DNS works; resolve directly.
    tart_ssh "sudo networksetup -setdnsservers Ethernet 1.1.1.1 1.0.0.1"
    # Writing /etc/pam.d asks to let the responsible app administer system
    # files, and nobody can answer that under `tart exec`, so hardening.sh
    # would wait forever. Over SSH it doesn't ask: seed the same file here,
    # and hardening.sh's write is then a no-op.
    tart_ssh "sudo tee /etc/pam.d/sudo_local >/dev/null && sudo chmod 0444 /etc/pam.d/sudo_local" <"$ROOT/scripts/sudo_local"
    # SSH is only the way in: `just hardening` turns Remote
    # Login off mid-run. Install Tart's guest agent (outside Homebrew,
    # so the Mac still looks fresh) as a global agent; `tart exec` then
    # runs commands in the logged-in GUI session, like Terminal would.
    curl -fsSL "$AGENT_URL" -o "$LOGS/agent.tar.gz"
    echo "$AGENT_SHA256  $LOGS/agent.tar.gz" | shasum -a 256 -c -
    tart_ssh 'sudo mkdir -p /usr/local/bin && sudo tar xzf - -C /usr/local/bin tart-guest-agent' <"$LOGS/agent.tar.gz"
    tart_ssh "sudo tee /Library/LaunchAgents/whothis.tart-guest-agent.plist >/dev/null && launchctl bootstrap gui/\$(id -u) /Library/LaunchAgents/whothis.tart-guest-agent.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>whothis.tart-guest-agent</string>
  <key>ProgramArguments</key>
  <array><string>/usr/local/bin/tart-guest-agent</string><string>--run-rpc</string></array>
  <key>EnvironmentVariables</key>
  <dict><key>PATH</key><string>/usr/bin:/bin:/usr/sbin:/sbin</string></dict>
  <key>WorkingDirectory</key><string>/Users/admin</string>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
</dict>
</plist>
PLIST
    for _ in $(seq 30); do
        tart exec "$VM" true 2>/dev/null && return 0
        sleep 2
    done
    echo "tart guest agent never came up" >&2
    return 1
}
guest() { tart exec -i "$VM" sh -c "$1"; }
vm_down() {
    tart stop "$VM" || true
    tart delete "$VM"
}
vm_hint() { echo "Shell: tart exec -it $VM zsh -l   Remove: tart stop $VM; tart delete $VM"; }

VM_READY=0
cleanup() {
    if [ "$VM_READY" = 0 ]; then cat "$LOGS/vm-up.log"; fi
    if [ "$KEEP" = 1 ]; then vm_hint; else vm_down >/dev/null 2>&1 || true; fi
}
trap cleanup EXIT

echo "==> Creating $VM"
# A plain call, not `vm_up || ...`: bash ignores set -e inside a function
# called from a condition, so a failed step would carry on. On failure,
# cleanup prints the log.
vm_up >"$LOGS/vm-up.log" 2>&1
VM_READY=1

echo "==> Copying working tree"
# Tracked files deleted in the working tree are still listed; skip them.
git -C "$ROOT" ls-files -z -co --exclude-standard \
    | while IFS= read -r -d '' f; do if [ -e "$ROOT/$f" ]; then printf '%s\0' "$f"; fi; done \
    | COPYFILE_DISABLE=1 tar -C "$ROOT" --no-xattrs --null -T - -czf - \
    | guest 'mkdir -p ~/code/indoorhill/whothis && tar xzf - -C ~/code/indoorhill/whothis'

failures=()

echo "==> Provision (1st run) -> $LOGS/provision-1.log"
if ! guest 'cd ~/code/indoorhill/whothis && ./setup.sh provision' </dev/null >"$LOGS/provision-1.log" 2>&1; then
    tail -40 "$LOGS/provision-1.log"
    echo "FAIL: first provision failed (full log above)"
    exit 1
fi

# Second run: every step prints "changed: ..." only when it changed something.
echo "==> Provision (2nd run) -> $LOGS/provision-2.log"
if guest 'cd ~/code/indoorhill/whothis && ./setup.sh provision' </dev/null >"$LOGS/provision-2.log" 2>&1; then
    if grep -q '^changed:' "$LOGS/provision-2.log"; then
        echo "Not idempotent: 2nd run changed:"
        grep '^changed:' "$LOGS/provision-2.log" | sed 's/^/  /'
        failures+=("idempotence")
    fi
else
    tail -40 "$LOGS/provision-2.log"
    failures+=("second provision")
fi

echo "==> Verify -> $LOGS/verify.log"
if ! guest 'zsh -lc "cd ~/code/indoorhill/whothis && just verify"' </dev/null >"$LOGS/verify.log" 2>&1; then
    grep '^FAIL' "$LOGS/verify.log" | sed 's/^/  /' || tail -20 "$LOGS/verify.log"
    failures+=("verify")
fi

if [ "${#failures[@]}" -gt 0 ]; then
    echo "FAILED: ${failures[*]}"
    exit 1
fi
echo "PASSED"
