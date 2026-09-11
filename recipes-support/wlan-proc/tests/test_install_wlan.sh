#!/bin/bash
set -euo pipefail
# Stub bodies use single quotes so their variables expand when each stub runs.

REPO_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)
INSTALLER="$REPO_ROOT/recipes-support/wlan-proc/files/install_wlan.sh"
TEST_ROOT=$(mktemp -d)
trap 'rm -rf -- "$TEST_ROOT"' EXIT

fail() {
    echo "FAIL: $*" >&2
    exit 1
}

prepare_case() {
    local case_root=$1

    mkdir -p "$case_root/bin" "$case_root/deb" "$case_root/run" "$case_root/unit"
    : > "$case_root/events"

    sed \
        -e "s|DEB_DIR=/opt/wlan/deb|DEB_DIR=$case_root/deb|" \
        -e "s|STATE_DIR=/opt/wlan/log|STATE_DIR=$case_root/state|" \
        -e "s|UNIT=/lib/systemd/system/wifi_install.service|UNIT=$case_root/unit/wifi_install.service|" \
        -e "s|/run/wifi_install.service.keep|$case_root/run/wifi_install.service.keep|g" \
        -e "s|/usr/local/logger/print.py|$case_root/bin/print.py|g" \
        "$INSTALLER" > "$case_root/install_wlan.sh"

    # shellcheck disable=SC2016
    printf '%s\n' \
        '#!/bin/sh' \
        'printf "dpkg %s\n" "$*" >> "$WLAN_TEST_EVENTS"' \
        'printf "dpkg stdout marker\n"' \
        'printf "dpkg stderr marker\n" >&2' \
        'exit "${WLAN_TEST_DPKG_RC:-0}"' \
        > "$case_root/bin/dpkg"

    # shellcheck disable=SC2016
    printf '%s\n' \
        '#!/bin/sh' \
        'if [ "$*" = "--no-block reboot" ]; then' \
        '    if [ -f "$WLAN_TEST_FLAG" ]; then flag_state=present; else flag_state=missing; fi' \
        '    printf "systemctl %s flag=%s\n" "$*" "$flag_state" >> "$WLAN_TEST_EVENTS"' \
        'else' \
        '    printf "systemctl %s\n" "$*" >> "$WLAN_TEST_EVENTS"' \
        'fi' \
        'exit 0' \
        > "$case_root/bin/systemctl"

    # shellcheck disable=SC2016
    printf '%s\n' \
        '#!/bin/sh' \
        'printf "sync\n" >> "$WLAN_TEST_EVENTS"' \
        'exit 0' \
        > "$case_root/bin/sync"

    # shellcheck disable=SC2016
    printf '%s\n' \
        '#!/bin/sh' \
        'tee_status=0' \
        '/usr/bin/tee "$@" || tee_status=$?' \
        '/bin/sleep 0.1' \
        'printf "tee_done\n" >> "$WLAN_TEST_EVENTS"' \
        'if [ "${WLAN_TEST_TEE_RC:-0}" -ne 0 ]; then exit "$WLAN_TEST_TEE_RC"; fi' \
        'exit "$tee_status"' \
        > "$case_root/bin/tee"

    # shellcheck disable=SC2016
    printf '%s\n' \
        '#!/bin/sh' \
        'printf "print %s\n" "$*" >> "$WLAN_TEST_EVENTS"' \
        'exit 0' \
        > "$case_root/bin/print.py"

    chmod 0755 "$case_root/bin/dpkg" \
        "$case_root/bin/systemctl" \
        "$case_root/bin/sync" \
        "$case_root/bin/tee" \
        "$case_root/bin/print.py"
}

run_installer() {
    local case_root=$1
    local dpkg_rc=$2
    local tee_rc=${3:-0}

    WLAN_TEST_EVENTS="$case_root/events" \
    WLAN_TEST_DPKG_RC="$dpkg_rc" \
    WLAN_TEST_TEE_RC="$tee_rc" \
    WLAN_TEST_FLAG="$case_root/state/wlan_installed" \
    PATH="$case_root/bin:/usr/bin:/bin" \
        /bin/bash "$case_root/install_wlan.sh" \
        > "$case_root/stdout" 2>&1
}

test_failed_log_write_does_not_mark_complete_or_reboot() {
    local case_root="$TEST_ROOT/failed-log-write"

    prepare_case "$case_root"
    if run_installer "$case_root" 0 1; then
        fail "failed log write returned success"
    fi

    [ ! -e "$case_root/state/wlan_installed" ] || fail "failed log write wrote the completion flag"
    if grep -q 'systemctl .*reboot' "$case_root/events"; then
        fail "failed log write queued a reboot"
    fi
}

test_initializes_persistent_installation_state() {
    local case_root="$TEST_ROOT/persistent-state"

    prepare_case "$case_root"
    if ! run_installer "$case_root" 0; then
        cat "$case_root/stdout" >&2
        fail "successful installation exited non-zero"
    fi

    [ -d "$case_root/state" ] || fail "state directory was not created"
    [ "$(stat -c '%a' "$case_root/state")" = 755 ] || fail "state directory mode is not 0755"
    [ -s "$case_root/state/wlan_install.log" ] || fail "persistent installation log was not written"
    [ -f "$case_root/state/wlan_installed" ] || fail "persistent completion flag was not written"
}

test_queues_reboot_after_durable_success() {
    local case_root="$TEST_ROOT/success-reboot"
    local tee_line
    local sync_line
    local reboot_line

    prepare_case "$case_root"
    if ! run_installer "$case_root" 0; then
        cat "$case_root/stdout" >&2
        fail "successful installation exited non-zero"
    fi

    grep -qx 'systemctl --no-block reboot flag=present' "$case_root/events" \
        || fail "reboot was not queued after writing the completion flag"
    /bin/sleep 0.2
    tee_line=$(grep -n '^tee_done$' "$case_root/events" | cut -d: -f1 || true)
    [ -n "$tee_line" ] || fail "tee did not finish writing the log"
    sync_line=$(grep -n '^sync$' "$case_root/events" | tail -n 1 | cut -d: -f1)
    reboot_line=$(grep -n '^systemctl --no-block reboot flag=present$' "$case_root/events" | cut -d: -f1)
    [ "$tee_line" -lt "$sync_line" ] || fail "sync ran before tee finished writing the log"
    [ "$sync_line" -lt "$reboot_line" ] || fail "reboot was queued before sync completed"
}

test_failed_install_does_not_mark_complete_or_reboot() {
    local case_root="$TEST_ROOT/failed-install"

    prepare_case "$case_root"
    if run_installer "$case_root" 1; then
        fail "failed package installation returned success"
    fi

    [ ! -e "$case_root/state/wlan_installed" ] || fail "failed installation wrote the completion flag"
    if grep -q 'systemctl .*reboot' "$case_root/events"; then
        fail "failed installation queued a reboot"
    fi
}

test_captures_installer_stdout_and_stderr() {
    local case_root="$TEST_ROOT/captured-output"
    local log

    prepare_case "$case_root"
    if ! run_installer "$case_root" 0; then
        cat "$case_root/stdout" >&2
        fail "successful installation exited non-zero"
    fi
    log="$case_root/state/wlan_install.log"

    grep -Fq '[installer] installing wlan package' "$log" \
        || fail "console installation milestone was not copied to the persistent log"
    grep -Fq 'dpkg stdout marker' "$log" \
        || fail "dpkg stdout was not captured"
    grep -Fq 'dpkg stderr marker' "$log" \
        || fail "dpkg stderr was not captured"
    grep -Fq '[installer] installed wlan-package : finish' "$log" \
        || fail "console completion milestone was not copied to the persistent log"
}

test_initializes_persistent_installation_state
test_queues_reboot_after_durable_success
test_failed_install_does_not_mark_complete_or_reboot
test_failed_log_write_does_not_mark_complete_or_reboot
test_captures_installer_stdout_and_stderr
echo "PASS: install_wlan persistent state and reboot policy"
