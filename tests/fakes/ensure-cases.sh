# shellcheck shell=sh
# check|apply functions for the ensure tests in tests/lib.bats, over the file
# $STATE, the way the provisioning scripts use ensure over real settings.

already_set() {
    case "$1" in
        check) [ -f "$STATE" ] ;;
        apply) echo applied ;;
    esac
}

fixable() { # fixable check|apply [SUFFIX]
    case "$1" in
        check) [ -f "$STATE${2:+.$2}" ] ;;
        apply) touch "$STATE${2:+.$2}" ;;
    esac
}

apply_fails() {
    case "$1" in
        check) false ;;
        apply) false ;;
    esac
}

first_step_fails() {
    case "$1" in
        check) [ -f "$STATE" ] ;;
        apply)
            false
            touch "$STATE"
            ;;
    esac
}

no_effect() {
    case "$1" in
        check) false ;;
        apply) true ;;
    esac
}

lands_later() {
    case "$1" in
        check) [ -f "$STATE" ] ;;
        apply) (sleep 1 && touch "$STATE") & ;;
    esac
}
