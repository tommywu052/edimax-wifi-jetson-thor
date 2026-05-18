#!/bin/bash
# Install script for Edimax EW-7811Un V2 (RTL8188EU) on NVIDIA Jetson Thor
# Kernel: 6.8.12-tegra / Ubuntu 24.04

set -e

DRIVER_SRC="EW-7811Un_V2_Linux_Driver_1.0.1.3"
MODULE_NAME="8188eu"
KVER=$(uname -r)
KSRC="/usr/src/linux-headers-${KVER}-ubuntu24.04_aarch64/3rdparty/canonical/linux-noble"

if [ ! -d "$DRIVER_SRC" ]; then
    echo "Error: Driver source directory '$DRIVER_SRC' not found."
    echo "Please place the driver source in the same directory as this script."
    exit 1
fi

if [ ! -d "$KSRC" ]; then
    echo "Error: Kernel headers not found at $KSRC"
    echo "Install with: sudo apt install linux-headers-${KVER}"
    exit 1
fi

echo "=== Building EW-7811Un V2 (RTL8188EU) driver ==="
echo "Kernel: $KVER"
echo "KSRC:   $KSRC"

cd "$DRIVER_SRC"
make clean 2>/dev/null || true
make ARCH=arm64 KSRC="$KSRC"

echo "=== Installing module ==="
sudo modprobe cfg80211
sudo insmod ${MODULE_NAME}.ko
sudo cp ${MODULE_NAME}.ko /lib/modules/${KVER}/kernel/drivers/net/wireless/
sudo depmod -a

if ! grep -q "$MODULE_NAME" /etc/modules-load.d/${MODULE_NAME}.conf 2>/dev/null; then
    sudo sh -c "printf 'cfg80211\n${MODULE_NAME}\n' > /etc/modules-load.d/${MODULE_NAME}.conf"
fi

echo "=== Done! ==="
echo "WiFi interface should appear. Check with: ip link show"
