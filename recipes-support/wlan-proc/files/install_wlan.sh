#!/bin/sh
set -eu

DEB_DIR=/opt/wlan/deb
FLAG=/var/log/wlan_installed
#FLAG=/root/wlan_installed
#LOG=/var/log/wlan_install.log

if [ ! -f $FLAG ]; then
    #echo -e "\r\n\e[32m[installer] systemctl preset-all\e[0m"
    /usr/local/logger/print.py green "\r\n[installer] systemctl preset-all"
    systemctl preset-all

    #echo -e "\r\n\e[32m[installer] installing wlan package\e[0m" > /dev/ttymxc1
    /usr/local/logger/print.py green "\r\n[installer] installing wlan package"
    dpkg -i $DEB_DIR/wlan.deb

    #echo -e "\r\n\e[32m[installer] installing webmin\e[0m" > /dev/ttymxc1
    #tar -xvf $DEB_DIR/mfgtool.tar -C /usr/local
    tar -xvf $DEB_DIR/webmin_etc.tar -C /etc
    tar -xvf $DEB_DIR/webmin_usr.tar -C /usr/libexec
    /usr/local/logger/print.py green "\r\n[installer] installed webmin"
    #dpkg -i $DEB_DIR/wifi-manager_1.0.4_all.deb

    #echo -e "\r\n\e[32m[installer] installing emmc\e[0m" > /dev/ttymxc1
    /usr/local/scripts/auto_fs_sizeup.sh 2 3
    /usr/local/scripts/add_line.sh "/dev/mmcblk2p3      /var/log/cantops  ext4  noatime,nodiratime,lazytime,commit=60,data=ordered  0  2" /etc/fstab
    /usr/local/logger/print.py green "\r\n[installer] installed emmc"

    touch $FLAG
    #echo -e "\r\n\e[1m[installer] installed wlan package : finish\e[0m\r\n" > /dev/ttymxc1
    /usr/local/logger/print.py cyan "\r\n[installer] installed wlan-package : finish\r\n"
    sync
fi
