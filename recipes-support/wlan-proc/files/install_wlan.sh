#!/bin/bash
set -euo pipefail

DEB_DIR=/opt/wlan/deb
STATE_DIR=/opt/wlan/log
FLAG=$STATE_DIR/wlan_installed
LOG=$STATE_DIR/wlan_install.log

install -d -m 0755 "$STATE_DIR"

if [ ! -f "$FLAG" ]; then
    # 설치 전체 출력을 영속 파일 + journald(서비스 stdout)에 동시 기록.
    # 동기 파이프라인으로 tee 종료까지 기다린 뒤에만 sync/reboot를 진행한다.
    {
        echo "[installer] ===== wlan install start: $(date '+%F %T') ====="

        # dpkg가 wlan-proc 0.1→0.3.0 업그레이드로 이 설치 유닛 파일을 prune한다
        # (deb·레시피가 동일 패키지명 wlan-proc, deb엔 이 유닛 없음). 설치 직전 백업 후
        # dpkg 뒤 복원 → 완료 메시지가 "Finished"로 정상 표기되고 유닛도 사라지지 않는다.
        UNIT=/lib/systemd/system/wifi_install.service
        [ -f "$UNIT" ] && cp -a "$UNIT" /run/wifi_install.service.keep 2>/dev/null || true

        # systemctl preset-all 제거: 이미지 빌드 시 offline preset-all이 적용되며
        # (imx-image-core.bbappend: apply_systemd_presets), 런타임 preset-all은
        # 빌드에서 의도적으로 disable한 서비스를 다시 enable 해버리는 부작용이 있다.
        # wlan.deb가 추가하는 유닛은 postinst가 명시적으로 enable/disable/mask 한다.

        #echo -e "\r\n\e[32m[installer] installing wlan package\e[0m" > /dev/ttymxc1
        echo "[installer] installing wlan package"
        /usr/local/logger/print.py green "\r\n[installer] installing wlan package"
        dpkg -i "$DEB_DIR/wlan.deb"

        # 업그레이드로 prune된 설치 유닛 복원 + reload (완료 메시지 정상화 / 유닛 유지)
        if [ ! -f "$UNIT" ] && [ -f /run/wifi_install.service.keep ]; then
            cp -a /run/wifi_install.service.keep "$UNIT" 2>/dev/null || true
            systemctl daemon-reload 2>/dev/null || true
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
        /usr/local/logger/print.py cyan "\r\n[installer] installed wlan-package : finish\r\n"
        echo "[installer] ===== wlan install done: $(date '+%F %T') ====="
        echo "[installer] ===== reboot requested after successful install ====="
    } 2>&1 | tee -a "$LOG"

    touch "$FLAG"
    sync
    systemctl --no-block reboot
fi
