# shellcheck shell=sh
# Shared helpers, sourced by the other scripts.
#
# Every step must be idempotent and print a line starting with "changed:"
# only when it actually changed something: tests/vm.sh fails a second
# provision run that prints any. pref, write_file and ensure do the
# check -> apply -> verify -> report for the caller.

set -eu

CHANGED=""

changed() {
    echo "changed: $*"
    CHANGED=1
}

# has_changed: true once anything in this script reported a change.
has_changed() {
    [ -n "$CHANGED" ]
}

warn() {
    echo "warning: $*" >&2
}

# ensure [--wait SECONDS] [--or-warn MESSAGE] NAME FN [ARGS...]
# Makes a state true. FN is a function called as `FN check ARGS...` (succeeds
# when the state already holds) and `FN apply ARGS...` (makes it hold). If the
# check passes, nothing happens. Otherwise FN applies it and the check must
# then pass, retried once a second for up to --wait SECONDS (for changes macOS
# applies later, e.g. after a confirmation dialog); then NAME is reported as
# changed. If applying fails or the check still fails, ensure fails, or with
# --or-warn prints MESSAGE as a warning and carries on.
ensure() {
    _ensure_wait=0
    _ensure_warn=""
    while :; do
        case "$1" in
            --wait)
                _ensure_wait=$2; shift 2
                ;;
            --or-warn)
                _ensure_warn=$2; shift 2
                ;;
            *) break ;;
        esac
    done
    _ensure_name=$1 _ensure_fn=$2
    shift 2
    if "$_ensure_fn" check "$@" >/dev/null 2>&1; then
        return 0
    fi
    # Not `if FN apply`: the shell ignores set -e inside a condition, so an
    # apply whose first command failed would carry on and could "succeed".
    set +e
    (
        set -e
        "$_ensure_fn" apply "$@"
    )
    _ensure_status=$?
    set -e
    if [ "$_ensure_status" -eq 0 ]; then
        _ensure_try=0
        while :; do
            if "$_ensure_fn" check "$@" >/dev/null 2>&1; then
                changed "$_ensure_name"
                return 0
            fi
            [ "$_ensure_try" -lt "$_ensure_wait" ] || break
            _ensure_try=$((_ensure_try + 1))
            sleep 1
        done
        _ensure_problem="applied, but the check still fails"
    else
        _ensure_problem="applying it failed"
    fi
    if [ -n "$_ensure_warn" ]; then
        warn "$_ensure_warn"
        return 0
    fi
    echo "error: $_ensure_name: $_ensure_problem" >&2
    return 1
}

# pref [--sudo] [--current-host] DOMAIN KEY TYPE VALUE
# pref --app APP KEY TYPE VALUE
# Sets a `defaults` key. TYPE is the defaults type name: boolean, integer,
# float or string. `defaults write` replaces a key whatever its stored type,
# so it only counts as changed when the stored type or value differs, and the
# write is read back: a write that didn't stick fails.
# --app targets a sandboxed app's container (`defaults -app`), where apps
# like Safari actually read their settings; writing it needs Full Disk Access.
pref() {
    run=""
    host=""
    app=""
    while :; do
        case "$1" in
            --sudo)
                run=sudo; shift
                ;;
            --current-host)
                host=-currentHost; shift
                ;;
            --app)
                app=$2; shift 2
                ;;
            *) break ;;
        esac
    done
    if [ -n "$app" ]; then
        d1=-app d2=$app
    else
        d1=$1 d2=""
        shift
    fi
    key=$1 type=$2 value=$3
    want=$value
    case "$type:$value" in
        boolean:true) want=1 ;;
        boolean:false) want=0 ;;
    esac
    if pref_is; then
        return 0
    fi
    ${run:+"$run"} defaults ${host:+"$host"} write "$d1" ${d2:+"$d2"} "$key" "-$type" "$value" || return 1
    if ! pref_is; then
        echo "error: $d1${d2:+ $d2} $key: written, but reads back as $have_type: $have" >&2
        return 1
    fi
    changed "$d1${d2:+ $d2} $key${host:+ (current host)}"
}

# pref_is: pref's check, on the variables pref set.
pref_is() {
    have_type=$(${run:+"$run"} defaults ${host:+"$host"} read-type "$d1" ${d2:+"$d2"} "$key" 2>/dev/null) || true
    have=$(${run:+"$run"} defaults ${host:+"$host"} read "$d1" ${d2:+"$d2"} "$key" 2>/dev/null) || true
    [ "$have_type" = "Type is $type" ] && [ "$have" = "$want" ]
}

# write_file [--sudo] PATH MODE  (content on stdin)
# Replaces PATH with stdin when the content or mode differs.
write_file() {
    run=""
    if [ "$1" = "--sudo" ]; then
        run=sudo; shift
    fi
    path=$1 mode=$2
    tmp=$(mktemp "${TMPDIR:-/tmp}/whothis.XXXXXX")
    cat >"$tmp"
    if ! cmp -s "$tmp" "$path" 2>/dev/null \
        || [ "$(stat -f %Lp "$path" 2>/dev/null)" != "${mode#0}" ]; then
        ${run:+"$run"} install -m "$mode" "$tmp" "$path"
        changed "$path"
    fi
    rm -f "$tmp"
}
