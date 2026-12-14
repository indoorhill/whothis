# shellcheck shell=sh
# Shared helpers, sourced by the other scripts.
#
# Every step must be idempotent and print a line starting with "changed:"
# only when it actually changed something: tests/vm.sh fails a second
# provision run that prints any.

set -eu

CHANGED=""

changed() {
    echo "changed: $*"
    CHANGED=1
}

# has_changed: true if changed() was called since CHANGED was last reset.
has_changed() {
    [ -n "$CHANGED" ]
}

warn() {
    echo "warning: $*" >&2
}

# pref [--sudo] [--current-host] DOMAIN KEY TYPE VALUE
# pref --app APP KEY TYPE VALUE
# Sets a `defaults` key. TYPE is the defaults type name: boolean, integer,
# float or string. `defaults write` replaces a key whatever its stored type,
# so it only counts as changed when the stored type or value differs.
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
    have_type=$(${run:+"$run"} defaults ${host:+"$host"} read-type "$d1" ${d2:+"$d2"} "$key" 2>/dev/null) || true
    have=$(${run:+"$run"} defaults ${host:+"$host"} read "$d1" ${d2:+"$d2"} "$key" 2>/dev/null) || true
    if [ "$have_type" != "Type is $type" ] || [ "$have" != "$want" ]; then
        ${run:+"$run"} defaults ${host:+"$host"} write "$d1" ${d2:+"$d2"} "$key" "-$type" "$value" || return 1
        changed "$d1${d2:+ $d2} $key"
    fi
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
