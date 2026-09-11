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

    mkdir -p "$case_root/bin" "$case_root/deb" "$case_root/run" "$case_root/unit" \
        "$case_root/systemd/multi-user.target.wants"
    : > "$case_root/events"
    printf 'boot-a\n' > "$case_root/boot_id"
    printf '[Unit]\nDescription=test installer\n[Service]\nExecStart=%s\n' \
        "$case_root/install_wlan.sh" > "$case_root/unit/wifi_install.service"

    cp "$INSTALLER" "$case_root/install_wlan.sh"
    ln -s "$case_root/unit/wifi_install.service" \
        "$case_root/systemd/multi-user.target.wants/wifi_install.service"

    # shellcheck disable=SC2016
    printf '%s\n' \
        '#!/bin/sh' \
        'printf "dpkg %s\n" "$*" >> "$WLAN_TEST_EVENTS"' \
        'printf "dpkg stdout marker\n"' \
        'printf "dpkg stderr marker\n" >&2' \
        'if [ "${WLAN_TEST_PRUNE_BOOTSTRAP:-0}" -eq 1 ]; then' \
        '    rm -f -- "$WLAN_TEST_UNIT" "$WLAN_TEST_INSTALLER"' \
        '    for old_link in "$(dirname "$WLAN_TEST_WANTS_LINK")"/wifi_*.service; do' \
        '        [ -L "$old_link" ] && rm -f -- "$old_link"' \
        '    done' \
        'fi' \
        'exit "${WLAN_TEST_DPKG_RC:-0}"' \
        > "$case_root/bin/dpkg"

    # shellcheck disable=SC2016
    printf '%s\n' \
        '#!/bin/sh' \
        'if [ "$*" = "--no-block reboot" ]; then' \
        '    if [ -f "$WLAN_TEST_FLAG" ]; then flag_state=present; else flag_state=missing; fi' \
        '    printf "systemctl %s flag=%s\n" "$*" "$flag_state" >> "$WLAN_TEST_EVENTS"' \
        '    if [ "${WLAN_TEST_REBOOT_RC:-0}" -ne 0 ]; then' \
        '        printf "systemctl reboot failure marker\n" >&2' \
        '        exit "$WLAN_TEST_REBOOT_RC"' \
        '    fi' \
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

    # shellcheck disable=SC2016
    printf '%s\n' \
        '#!/bin/sh' \
        'if [ "${WLAN_TEST_STAGE_RC:-0}" -ne 0 ] && [ "${3:-}" = "$WLAN_TEST_BOOTSTRAP_SCRIPT.tmp" ]; then' \
        '    printf "cp bootstrap stage failure marker\n" >&2' \
        '    exit "$WLAN_TEST_STAGE_RC"' \
        'fi' \
        'exec /bin/cp "$@"' \
        > "$case_root/bin/cp"

    chmod 0755 "$case_root/bin/dpkg" \
        "$case_root/bin/systemctl" \
        "$case_root/bin/sync" \
        "$case_root/bin/tee" \
        "$case_root/bin/print.py" \
        "$case_root/bin/cp"
}

run_installer() {
    local case_root=$1
    local dpkg_rc=$2
    local tee_rc=${3:-0}
    local reboot_rc=${4:-0}
    local prune_bootstrap=${5:-1}
    local stage_rc=${6:-0}
    local installer_path="$case_root/install_wlan.sh"

    if [ ! -x "$installer_path" ] && [ -x "$case_root/bootstrap/install_wlan.sh" ]; then
        installer_path="$case_root/bootstrap/install_wlan.sh"
    fi

    WLAN_TEST_EVENTS="$case_root/events" \
    WLAN_TEST_DPKG_RC="$dpkg_rc" \
    WLAN_TEST_TEE_RC="$tee_rc" \
    WLAN_TEST_REBOOT_RC="$reboot_rc" \
    WLAN_TEST_PRUNE_BOOTSTRAP="$prune_bootstrap" \
    WLAN_TEST_STAGE_RC="$stage_rc" \
    WLAN_TEST_UNIT="$case_root/unit/wifi_install.service" \
    WLAN_TEST_INSTALLER="$case_root/install_wlan.sh" \
    WLAN_TEST_BOOTSTRAP_SCRIPT="$case_root/bootstrap/install_wlan.sh" \
    WLAN_TEST_WANTS_LINK="$case_root/systemd/multi-user.target.wants/wlan-bootstrap-install.service" \
    WLAN_TEST_FLAG="$case_root/state/wlan_installed" \
    WLAN_DEB_DIR="$case_root/deb" \
    WLAN_STATE_DIR="$case_root/state" \
    WLAN_INSTALL_UNIT="$case_root/unit/wifi_install.service" \
    WLAN_BOOT_ID_FILE="$case_root/boot_id" \
    WLAN_PRINT_HELPER="$case_root/bin/print.py" \
    WLAN_INSTALLER_PATH="$installer_path" \
    WLAN_BOOTSTRAP_DIR="$case_root/bootstrap" \
    WLAN_BOOTSTRAP_UNIT="$case_root/systemd/wlan-bootstrap-install.service" \
    WLAN_INSTALL_WANTS_LINK="$case_root/systemd/multi-user.target.wants/wlan-bootstrap-install.service" \
    WLAN_LEGACY_INSTALL_WANTS_LINK="$case_root/systemd/multi-user.target.wants/wifi_install.service" \
    WLAN_REBOOT_RETRY_DELAY=0 \
    PATH="$case_root/bin:/usr/bin:/bin" \
        /bin/bash "$installer_path" \
        > "$case_root/stdout" 2>&1
}

test_failed_log_write_does_not_mark_complete_or_reboot() {
    local case_root="$TEST_ROOT/failed-log-write"

    prepare_case "$case_root"
    mkdir -p "$case_root/state/wlan_install.log"
    if run_installer "$case_root" 0; then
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
    tee_line=$(grep -n '^tee_done$' "$case_root/events" | head -n 1 | cut -d: -f1 || true)
    [ -n "$tee_line" ] || fail "tee did not finish writing the log"
    sync_line=$(grep -n '^sync$' "$case_root/events" | tail -n 1 | cut -d: -f1)
    reboot_line=$(grep -n '^systemctl --no-block reboot flag=present$' "$case_root/events" | cut -d: -f1)
    [ "$tee_line" -lt "$sync_line" ] || fail "sync ran before tee finished writing the log"
    [ "$sync_line" -lt "$reboot_line" ] || fail "reboot was queued before sync completed"
}

test_failed_install_does_not_mark_complete_or_reboot() {
    local case_root="$TEST_ROOT/failed-install"

    prepare_case "$case_root"
    if run_installer "$case_root" 1 0 0 0; then
        fail "failed package installation returned success"
    fi

    [ ! -e "$case_root/state/wlan_installed" ] || fail "failed installation wrote the completion flag"
    [ -L "$case_root/systemd/multi-user.target.wants/wlan-bootstrap-install.service" ] \
        || fail "early package failure lost the persistent bootstrap enable link"
    [ ! -e "$case_root/systemd/multi-user.target.wants/wifi_install.service" ] \
        || fail "early package failure left the legacy installer enabled"
    if grep -q 'systemctl .*reboot' "$case_root/events"; then
        fail "failed installation queued a reboot"
    fi
}

test_failed_install_preserves_persistent_bootstrap() {
    local case_root="$TEST_ROOT/failed-install-pruned-unit"
    local dpkg_count

    prepare_case "$case_root"
    if run_installer "$case_root" 42 0 0 1; then
        fail "failed package installation returned success after pruning the installer unit"
    fi

    [ -x "$case_root/bootstrap/install_wlan.sh" ] \
        || fail "failed installation did not preserve the persistent installer"
    [ -f "$case_root/systemd/wlan-bootstrap-install.service" ] \
        || fail "failed installation did not preserve the persistent installer unit"
    grep -Fqx "ExecStart=$case_root/bootstrap/install_wlan.sh" \
        "$case_root/systemd/wlan-bootstrap-install.service" \
        || fail "persistent unit does not execute the persistent installer"
    [ -L "$case_root/systemd/multi-user.target.wants/wlan-bootstrap-install.service" ] \
        || fail "persistent installer unit is not enabled"
    grep -qx 'systemctl daemon-reload' "$case_root/events" \
        || fail "restored installer unit was not reloaded"
    [ ! -e "$case_root/state/wlan_installed" ] \
        || fail "failed installation wrote the completion flag"

    if ! run_installer "$case_root" 0; then
        cat "$case_root/stdout" >&2
        fail "persistent bootstrap could not retry package installation"
    fi
    dpkg_count=$(grep -c '^dpkg ' "$case_root/events")
    [ "$dpkg_count" -eq 2 ] || fail "persistent bootstrap did not retry dpkg exactly once"
    [ -f "$case_root/state/wlan_installed" ] \
        || fail "successful retry did not write the completion flag"
}

test_failed_bootstrap_stage_does_not_start_package_install() {
    local case_root="$TEST_ROOT/failed-bootstrap-stage"

    prepare_case "$case_root"
    if run_installer "$case_root" 0 0 0 1 24; then
        fail "failed bootstrap stage returned success"
    fi

    [ ! -e "$case_root/state/wlan_installed" ] \
        || fail "failed bootstrap stage wrote the completion flag"
    grep -Fq 'cp bootstrap stage failure marker' "$case_root/state/wlan_install.log" \
        || fail "bootstrap stage failure was not written to the persistent log"
    if grep -q '^dpkg ' "$case_root/events"; then
        fail "failed bootstrap stage started package installation"
    fi
    if grep -q 'systemctl .*reboot' "$case_root/events"; then
        fail "failed bootstrap stage queued a reboot"
    fi
}

test_failed_reboot_keeps_install_complete_and_retry_pending() {
    local case_root="$TEST_ROOT/failed-reboot"
    local dpkg_count
    local reboot_count

    prepare_case "$case_root"
    if run_installer "$case_root" 0 0 23; then
        fail "failed reboot request returned success"
    fi

    [ -f "$case_root/state/wlan_installed" ] \
        || fail "failed reboot request lost the completed installation state"
    [ -f "$case_root/state/reboot_pending" ] \
        || fail "failed reboot request did not preserve retry state"
    grep -Fq 'reboot request failed' "$case_root/state/wlan_install.log" \
        || fail "failed reboot request was not written to the persistent log"

    if ! run_installer "$case_root" 0 0 0; then
        cat "$case_root/stdout" >&2
        fail "same-boot reboot retry failed"
    fi
    dpkg_count=$(grep -c '^dpkg ' "$case_root/events")
    reboot_count=$(grep -c '^systemctl --no-block reboot ' "$case_root/events")
    [ "$dpkg_count" -eq 1 ] || fail "reboot retry reran package installation"
    [ "$reboot_count" -eq 4 ] || fail "reboot request was not retried with the bounded policy"
}

test_new_boot_clears_completed_reboot_without_reinstalling() {
    local case_root="$TEST_ROOT/completed-reboot"
    local dpkg_count
    local reboot_count

    prepare_case "$case_root"
    if ! run_installer "$case_root" 0; then
        cat "$case_root/stdout" >&2
        fail "successful installation exited non-zero"
    fi
    [ -f "$case_root/state/reboot_pending" ] \
        || fail "successful reboot request did not leave boot transition state"

    printf 'boot-b\n' > "$case_root/boot_id"
    if ! run_installer "$case_root" 0; then
        cat "$case_root/stdout" >&2
        fail "post-reboot cleanup exited non-zero"
    fi

    [ ! -e "$case_root/state/reboot_pending" ] \
        || fail "new boot did not clear completed reboot state"
    [ ! -e "$case_root/systemd/multi-user.target.wants/wlan-bootstrap-install.service" ] \
        || fail "new boot left the completed bootstrap enabled"
    dpkg_count=$(grep -c '^dpkg ' "$case_root/events")
    reboot_count=$(grep -c '^systemctl --no-block reboot ' "$case_root/events")
    [ "$dpkg_count" -eq 1 ] || fail "new boot reran package installation"
    [ "$reboot_count" -eq 1 ] || fail "new boot queued an unnecessary second reboot"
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
test_failed_install_preserves_persistent_bootstrap
test_failed_bootstrap_stage_does_not_start_package_install
test_failed_log_write_does_not_mark_complete_or_reboot
test_failed_reboot_keeps_install_complete_and_retry_pending
test_new_boot_clears_completed_reboot_without_reinstalling
test_captures_installer_stdout_and_stderr
echo "PASS: install_wlan persistent state and reboot policy"
