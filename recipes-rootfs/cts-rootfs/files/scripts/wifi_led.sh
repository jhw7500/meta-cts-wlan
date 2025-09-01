#!/bin/sh
# Initialize LAN/WLAN LEDs

# LAN LED
LED_PATH="/sys/class/leds/lan"
if [ -d "$LED_PATH" ]; then
    echo eth0 > "$LED_PATH/device_name"
    echo 1 > "$LED_PATH/link"
    echo 1 > "$LED_PATH/tx"
    echo 1 > "$LED_PATH/rx"
fi

# WLAN LED
LED_PATH="/sys/class/leds/wlan"
if [ -d "$LED_PATH" ]; then
    echo mlan0 > "$LED_PATH/device_name"
    echo 1 > "$LED_PATH/link"
    echo 1 > "$LED_PATH/tx"
    echo 1 > "$LED_PATH/rx"
fi

exit 0
