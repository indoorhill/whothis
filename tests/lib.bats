#!/usr/bin/env bats
# Tests for the shared helpers in scripts/lib.sh, through the same interface
# the provisioning scripts use. `defaults` and `sudo` are fakes
# (tests/fakes/) so nothing touches the real Mac. Run with `just test`.

setup() {
    ROOT="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
    export FAKE_DEFAULTS_DIR="$BATS_TEST_TMPDIR/defaults"
    mkdir -p "$FAKE_DEFAULTS_DIR"
    export PATH="$ROOT/tests/fakes:$PATH"
    export TMPDIR="$BATS_TEST_TMPDIR"
}

# lib CMD ARGS...: runs one lib.sh command in a fresh sh, like a script would.
lib() {
    sh -c '. "$0"; "$@"' "$ROOT/scripts/lib.sh" "$@"
}

writes() {
    cat "$FAKE_DEFAULTS_DIR/writes" 2>/dev/null || true
}

# ---- pref ----

@test "pref writes a missing key and reports it" {
    run lib pref com.example key integer 5
    [ "$status" -eq 0 ]
    [ "$output" = "changed: com.example key" ]
    [ "$(writes)" = "global com.example key -integer 5" ]
}

@test "pref is silent when the key already has that type and value" {
    lib pref com.example key integer 5
    run lib pref com.example key integer 5
    [ "$status" -eq 0 ]
    [ "$output" = "" ]
    [ "$(writes | wc -l | tr -d ' ')" = 1 ]
}

@test "pref compares booleans as defaults stores them (1/0)" {
    lib pref com.example flag boolean true
    run lib pref com.example flag boolean true
    [ "$output" = "" ]
    run lib pref com.example flag boolean false
    [ "$output" = "changed: com.example flag" ]
}

@test "pref rewrites a key stored with a different type" {
    lib pref com.example flag integer 1
    run lib pref com.example flag boolean true
    [ "$output" = "changed: com.example flag" ]
    [ "$(writes | tail -1)" = "global com.example flag -boolean true" ]
}

@test "pref --current-host keeps a separate value from the global key" {
    lib pref com.example key integer 1
    run lib pref --current-host com.example key integer 1
    [ "$output" = "changed: com.example key (current host)" ]
    [ "$(writes | tail -1)" = "current com.example key -integer 1" ]
}

@test "pref --app writes the app's container domain" {
    run lib pref --app Safari AutoFillPasswordsInSafari boolean false
    [ "$output" = "changed: -app Safari AutoFillPasswordsInSafari" ]
    [ "$(writes)" = "global app:Safari AutoFillPasswordsInSafari -boolean false" ]
}

@test "pref --sudo reads and writes through sudo" {
    run lib pref --sudo com.example key string on
    [ "$output" = "changed: com.example key" ]
    grep -q '^defaults write com.example key -string on$' "$FAKE_DEFAULTS_DIR/sudo"
}

@test "pref handles keys with spaces" {
    run lib pref com.example "Assistant Enabled" boolean false
    [ "$output" = "changed: com.example Assistant Enabled" ]
    run lib pref com.example "Assistant Enabled" boolean false
    [ "$output" = "" ]
}

# ---- write_file ----

@test "write_file creates a file with the given mode" {
    target="$BATS_TEST_TMPDIR/out"
    run lib write_file "$target" 0600 <<<"hello"
    [ "$output" = "changed: $target" ]
    [ "$(cat "$target")" = "hello" ]
    [ "$(stat -f %Lp "$target")" = 600 ]
}

@test "write_file is silent when content and mode already match" {
    target="$BATS_TEST_TMPDIR/out"
    lib write_file "$target" 0600 <<<"hello"
    run lib write_file "$target" 0600 <<<"hello"
    [ "$output" = "" ]
}

@test "write_file fixes the mode alone" {
    target="$BATS_TEST_TMPDIR/out"
    lib write_file "$target" 0600 <<<"hello"
    chmod 644 "$target"
    run lib write_file "$target" 0600 <<<"hello"
    [ "$output" = "changed: $target" ]
    [ "$(stat -f %Lp "$target")" = 600 ]
}

@test "write_file replaces changed content" {
    target="$BATS_TEST_TMPDIR/out"
    lib write_file "$target" 0644 <<<"old"
    run lib write_file "$target" 0644 <<<"new"
    [ "$output" = "changed: $target" ]
    [ "$(cat "$target")" = "new" ]
}

@test "write_file --sudo installs through sudo" {
    target="$BATS_TEST_TMPDIR/out"
    run lib write_file --sudo "$target" 0444 <<<"x"
    [ "$output" = "changed: $target" ]
    grep -q "^install -m 0444 .* $target\$" "$FAKE_DEFAULTS_DIR/sudo"
}

# ---- changed / has_changed ----

@test "has_changed is false until changed is called" {
    run sh -c '. "$0"; has_changed' "$ROOT/scripts/lib.sh"
    [ "$status" -eq 1 ]
    run sh -c '. "$0"; changed x >/dev/null; has_changed' "$ROOT/scripts/lib.sh"
    [ "$status" -eq 0 ]
}

@test "pref fails when a write doesn't stick" {
    FAKE_DEFAULTS_LOSE_WRITES=1 run lib pref com.example key integer 5
    [ "$status" -ne 0 ]
    [[ "$output" == *"written, but reads back"* ]]
    [[ "$output" != *changed:* ]]
}

# ---- ensure ----
# The check|apply functions are in tests/fakes/ensure-cases.sh.

run_ensure() { # run_ensure ENSURE_ARGS...
    STATE="$BATS_TEST_TMPDIR/state" sh -c '. "$0"; . "$1"; shift; ensure "$@"' \
        "$ROOT/scripts/lib.sh" "$ROOT/tests/fakes/ensure-cases.sh" "$@"
}

@test "ensure is silent when the check already passes" {
    touch "$BATS_TEST_TMPDIR/state"
    run run_ensure "the state" already_set
    [ "$status" -eq 0 ]
    [ "$output" = "" ]
}

@test "ensure applies, re-checks and reports a change" {
    run run_ensure "the state" fixable
    [ "$status" -eq 0 ]
    [ "$output" = "changed: the state" ]
    [ -f "$BATS_TEST_TMPDIR/state" ]
}

@test "ensure passes extra arguments to both check and apply" {
    run run_ensure "state x" fixable x
    [ "$output" = "changed: state x" ]
    [ -f "$BATS_TEST_TMPDIR/state.x" ]
}

@test "ensure fails when applying fails" {
    run run_ensure "the state" apply_fails
    [ "$status" -eq 1 ]
    [ "$output" = "error: the state: applying it failed" ]
}

@test "ensure fails when an early command in apply fails, though a later one would fix it" {
    run run_ensure "the state" first_step_fails
    [ "$status" -eq 1 ]
    [ "$output" = "error: the state: applying it failed" ]
    [ ! -e "$BATS_TEST_TMPDIR/state" ]
}

@test "ensure fails when the check still fails after applying" {
    run run_ensure "the state" no_effect
    [ "$status" -eq 1 ]
    [ "$output" = "error: the state: applied, but the check still fails" ]
}

@test "ensure --or-warn warns and carries on instead of failing" {
    run run_ensure --or-warn "do it by hand" "the state" apply_fails
    [ "$status" -eq 0 ]
    [ "$output" = "warning: do it by hand" ]
}

@test "ensure --wait re-checks until a delayed change lands" {
    run run_ensure --wait 5 "the state" lands_later
    [ "$status" -eq 0 ]
    [ "$output" = "changed: the state" ]
}

@test "ensure without --wait doesn't wait for a delayed change" {
    run run_ensure "the state" lands_later
    [ "$status" -eq 1 ]
}
