#!/bin/sh

PKG=/home/root/wlan.deb
FLAG=/root/wlan_installed
#LOG=/var/log/wlan_install.log

if [ ! -f $FLAG ]; then
	echo "[installer] installing $PKG"
	dpkg -i $PKG
	touch $FLAG
fi
