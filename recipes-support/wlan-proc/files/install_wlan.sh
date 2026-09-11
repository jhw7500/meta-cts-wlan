#!/bin/bash
set -euo pipefail

DEB_DIR=${WLAN_DEB_DIR:-/opt/wlan/deb}
STATE_DIR=${WLAN_STATE_DIR:-/opt/wlan/log}
UNIT=${WLAN_INSTALL_UNIT:-/lib/systemd/system/wifi_install.service}
BOOT_ID_FILE=${WLAN_BOOT_ID_FILE:-/proc/sys/kernel/random/boot_id}
PRINT_HELPER=${WLAN_PRINT_HELPER:-/usr/local/logger/print.py}
INSTALLER=${WLAN_INSTALLER_PATH:-${BASH_SOURCE[0]}}
BOOTSTRAP_DIR=${WLAN_BOOTSTRAP_DIR:-/opt/wlan/bootstrap}
BOOTSTRAP_SCRIPT=$BOOTSTRAP_DIR/install_wlan.sh
BOOTSTRAP_UNIT=${WLAN_BOOTSTRAP_UNIT:-/etc/systemd/system/wlan-bootstrap-install.service}
WANTS_LINK=${WLAN_INSTALL_WANTS_LINK:-/etc/systemd/system/multi-user.target.wants/wlan-bootstrap-install.service}
LEGACY_WANTS_LINK=${WLAN_LEGACY_INSTALL_WANTS_LINK:-/etc/systemd/system/multi-user.target.wants/wifi_install.service}
REBOOT_RETRY_DELAY=${WLAN_REBOOT_RETRY_DELAY:-2}
FLAG=$STATE_DIR/wlan_installed
REBOOT_PENDING=$STATE_DIR/reboot_pending
LOG=$STATE_DIR/wlan_install.log

log_message() {
    printf '%s\n' "$*" | tee -a "$LOG"
}

request_reboot() {
    local -a command_status
    local reboot_rc
    local tee_rc
    local attempt

    for attempt in 1 2 3; do
        log_message "[installer] ===== requesting reboot after successful install (attempt $attempt/3) ====="

        set +e
        systemctl --no-block reboot 2>&1 | tee -a "$LOG"
        command_status=("${PIPESTATUS[@]}")
        set -e
        reboot_rc=${command_status[0]}
        tee_rc=${command_status[1]}

        if [ "$tee_rc" -ne 0 ]; then
            return "$tee_rc"
        fi
        if [ "$reboot_rc" -eq 0 ]; then
            log_message "[installer] ===== reboot request accepted ====="
            return 0
        fi

        log_message "[installer] ERROR: reboot request failed (rc=$reboot_rc); retry remains pending"
        if [ "$attempt" -lt 3 ]; then
            sleep "$REBOOT_RETRY_DELAY"
        fi
    done

    return "$reboot_rc"
}

install -d -m 0755 "$STATE_DIR"

# 설치는 끝났지만 같은 부팅에서 reboot 요청이 실패했다면 dpkg 없이 요청만 재시도한다.
# boot ID가 달라졌다면 수동/자동 재부팅이 이미 끝난 것이므로 pending 상태를 정리한다.
if [ -f "$FLAG" ]; then
    if [ -f "$REBOOT_PENDING" ]; then
        current_boot_id=$(< "$BOOT_ID_FILE")
        pending_boot_id=$(< "$REBOOT_PENDING")

        if [ "$current_boot_id" = "$pending_boot_id" ]; then
            log_message "[installer] retrying pending reboot request"
            request_reboot
        else
            {
                rm -f -- "$REBOOT_PENDING"
                rm -f -- "$WANTS_LINK"
                systemctl daemon-reload
                sync
                echo "[installer] reboot completion confirmed on boot $current_boot_id"
            } 2>&1 | tee -a "$LOG"
        fi
    elif [ -L "$WANTS_LINK" ]; then
        {
            rm -f -- "$WANTS_LINK"
            systemctl daemon-reload
            sync
            echo "[installer] completed bootstrap enable link removed"
        } 2>&1 | tee -a "$LOG"
    fi
    exit 0
fi

current_boot_id=$(< "$BOOT_ID_FILE")

# 설치 전체 stdout/stderr를 영속 파일 + journald(서비스 stdout)에 동시 기록한다.
# postinst가 syslog logger로 직접 보낸 메시지는 journald/syslog의 보존 정책을 따른다.
{
    echo "[installer] ===== wlan install start: $(date '+%F %T') ====="

    # deb·레시피가 같은 wlan-proc 패키지명이고 deb에는 이 unit/script가 없으므로
    # dpkg 업그레이드가 둘 다 제거한다. 파괴적 작업 전에 비소유 영속 경로에 실행기와
    # /etc unit을 준비하고 enable 링크를 그 unit으로 전환해 실패 후에도 재시도 가능하게 한다.
    # wlan- 이름은 새 deb postinst의 wifi_*.service 구 링크 정리 대상과 겹치지 않는다.
    unit_source=$UNIT
    if [ ! -f "$unit_source" ] && [ -f "$BOOTSTRAP_UNIT" ]; then
        unit_source=$BOOTSTRAP_UNIT
    fi
    [ -f "$unit_source" ]
    [ -f "$INSTALLER" ]

    install -d -m 0755 "$BOOTSTRAP_DIR" "$(dirname "$BOOTSTRAP_UNIT")" "$(dirname "$WANTS_LINK")"
    cp -a "$INSTALLER" "$BOOTSTRAP_SCRIPT.tmp"
    chmod 0755 "$BOOTSTRAP_SCRIPT.tmp"
    mv -f "$BOOTSTRAP_SCRIPT.tmp" "$BOOTSTRAP_SCRIPT"

    exec_start_seen=0
    while IFS= read -r unit_line || [ -n "$unit_line" ]; do
        case "$unit_line" in
            ExecStart=*)
                printf 'ExecStart=%s\n' "$BOOTSTRAP_SCRIPT"
                exec_start_seen=1
                ;;
            *)
                printf '%s\n' "$unit_line"
                ;;
        esac
    done < "$unit_source" > "$BOOTSTRAP_UNIT.tmp"
    if [ "$exec_start_seen" -ne 1 ]; then
        echo "[installer] ERROR: bootstrap unit has no ExecStart entry"
        exit 1
    fi
    chmod 0644 "$BOOTSTRAP_UNIT.tmp"
    mv -f "$BOOTSTRAP_UNIT.tmp" "$BOOTSTRAP_UNIT"
    ln -sfn "$BOOTSTRAP_UNIT" "$WANTS_LINK"
    if [ "$LEGACY_WANTS_LINK" != "$WANTS_LINK" ]; then
        rm -f -- "$LEGACY_WANTS_LINK"
    fi
    systemctl daemon-reload
    sync
    echo "[installer] persistent bootstrap staged at $BOOTSTRAP_DIR"

    # systemctl preset-all 제거: 이미지 빌드 시 offline preset-all이 적용되며
    # (imx-image-core.bbappend: apply_systemd_presets), 런타임 preset-all은
    # 빌드에서 의도적으로 disable한 서비스를 다시 enable 해버리는 부작용이 있다.
    # wlan.deb가 추가하는 유닛은 postinst가 명시적으로 enable/disable/mask 한다.

    #echo -e "\r\n\e[32m[installer] installing wlan package\e[0m" > /dev/ttymxc1
    echo "[installer] installing wlan package"
    "$PRINT_HELPER" green "\r\n[installer] installing wlan package"
    dpkg_rc=0
    dpkg -i "$DEB_DIR/wlan.deb" || dpkg_rc=$?

    if [ ! -x "$BOOTSTRAP_SCRIPT" ] || [ ! -f "$BOOTSTRAP_UNIT" ] || [ ! -L "$WANTS_LINK" ]; then
        echo "[installer] ERROR: persistent bootstrap was lost during package transaction"
        exit 1
    fi

    if [ "$dpkg_rc" -ne 0 ]; then
        echo "[installer] ERROR: wlan package installation failed (rc=$dpkg_rc)"
        exit "$dpkg_rc"
    fi

    #echo -e "\r\n\e[32m[installer] installing webmin\e[0m" > /dev/ttymxc1
    #tar -xvf $DEB_DIR/mfgtool.tar -C /usr/local
    #tar -xvf $DEB_DIR/webmin_etc.tar -C /etc
    #tar -xvf $DEB_DIR/webmin_usr.tar -C /usr/libexec
    #/usr/local/logger/print.py green "\r\n[installer] installed webmin"
    #dpkg -i $DEB_DIR/wifi-manager_1.0.4_all.deb

    # emmc(p3 resize + /var/log/cantops fstab)는 postinst가 보드 감지(EMMC_NUM)로
    # 전담한다. 여기서 하던 mmcblk2p3 하드코딩은 i.MX93(mmcblk0)에서 잘못된
    # fstab 줄을 추가해 다음 부팅 마운트 실패를 유발하므로 제거.

    #echo -e "\r\n\e[1m[installer] installed wlan package : finish\e[0m\r\n" > /dev/ttymxc1
    echo "[installer] installed wlan-package : finish"
    "$PRINT_HELPER" cyan "\r\n[installer] installed wlan-package : finish\r\n"
    echo "[installer] ===== wlan install done: $(date '+%F %T') ====="
} 2>&1 | tee -a "$LOG"

# 완료와 재부팅 대기 상태를 먼저 영속화한다. systemctl 즉시 실패 시 같은 부팅에서
# 서비스 재실행으로 reboot만 재시도하며, 실제 다음 부팅에서는 boot ID로 완료를 확인한다.
{
    printf '%s\n' "$current_boot_id" > "$REBOOT_PENDING"
    touch "$FLAG"
    sync
    echo "[installer] installation state persisted; reboot pending"
} 2>&1 | tee -a "$LOG"

request_reboot
