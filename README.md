# Edimax WiFi Dongle Drivers for NVIDIA Jetson Thor

在 NVIDIA Jetson Thor（Ubuntu 24.04 / Kernel 6.8.12-tegra / aarch64）上編譯和修復 Edimax USB WiFi 網卡驅動。

## 支援的網卡

| 網卡 | 晶片 | USB ID | WiFi 標準 | 模組名稱 |
|------|------|--------|-----------|----------|
| **Edimax EW-7811Un V2** | Realtek RTL8188EU | `7392:b811` | 802.11n (N150) | `8188eu` |
| **Edimax EW-7611UXB** | Realtek RTL8851BU | `7392:e611` | 802.11ax (Wi-Fi 6) | `8851bu` |

## 系統環境

- **平台**：NVIDIA Jetson Thor
- **OS**：Ubuntu 24.04
- **Kernel**：6.8.12-tegra
- **架構**：aarch64 (ARM64)

## 前置需求

```bash
# 確認 kernel headers 已安裝
ls /usr/src/linux-headers-$(uname -r)-ubuntu24.04_aarch64/3rdparty/canonical/linux-noble

# 確認基本編譯工具
sudo apt install build-essential
```

---

## EW-7811Un V2（RTL8188EU / N150）

### 驅動來源

Edimax 官方驅動：[EW-7811Un_V2_Linux_Driver_1.0.1.3.zip](https://download.edimax.com/mw/cufiles/files/download/Driver_Utility/EW-7811Un_V2/EW-7811Un_V2_Linux_Driver_1.0.1.3.zip)

### 修復的編譯問題

原始驅動針對較舊的 kernel 開發，在 kernel 6.8 上需要修復以下 API 變更：

| 檔案 | 問題 | 修復方式 | Kernel 版本門檻 |
|------|------|----------|-----------------|
| `Makefile` | 無 ARM64/Jetson 平台設定 | 新增 `CONFIG_PLATFORM_ARM64_JETSON` 區塊，設定 `ARCH=arm64` 與正確的 `KSRC` 路徑 | — |
| `core/rtw_br_ext.c` | `net/ipx.h` 不存在（IPX 協定已移除） | 以 `#if LINUX_VERSION_CODE < 5.15.0` 包裹 IPX/AppleTalk 相關代碼 | 5.15 |
| `os_dep/osdep_service.c` | `complete_and_exit` 已重新命名 | 改用 `kthread_complete_and_exit` | ≥ 5.17 |
| `os_dep/osdep_service.c` | `mm_segment_t` / `get_fs` / `set_fs` / `KERNEL_DS` 已移除 | 條件排除相關檔案操作代碼 | ≥ 5.18 |
| `os_dep/osdep_service.c` | `prandom_u32` 已棄用 | 改用 `get_random_u32` | ≥ 6.1 |
| `os_dep/linux/os_intfs.c` | `strlcpy` 隱式宣告 | 替換為 `strscpy` | — |
| `os_dep/linux/os_intfs.c` | `netif_napi_add` 參數變更（移除 weight） | 條件移除第四個參數 | ≥ 6.1 |
| `os_dep/linux/usb_intf.c` | `struct usb_driver` 無 `drvwrap` 成員 | 直接使用 `.driver.shutdown` | ≥ 5.19 |
| `os_dep/linux/recv_linux.c` | `GRO_DROP` 巨集已移除 | 條件移除 `!= GRO_DROP` 比較 | ≥ 5.12 |
| `os_dep/linux/ioctl_cfg80211.c` | cfg80211 key 函數缺少 `link_id` 參數 | 新增 `int link_id` 參數 | ≥ 6.1 |
| `os_dep/linux/ioctl_cfg80211.c` | `cfg80211_ch_switch_*_notify` 參數變更 | 依版本加入額外參數 | ≥ 5.11 / 5.19 / 6.1 / 6.3 |
| `os_dep/linux/ioctl_cfg80211.c` | `cfg80211_roam_info.bssid` → `links[0].bssid` | 條件修改結構存取 | ≥ 6.0 |
| `os_dep/linux/ioctl_cfg80211.c` | `change_beacon` 簽名改用 `cfg80211_ap_update` | 從 `params->beacon` 取得 beacon data | ≥ 6.7 |
| `os_dep/linux/ioctl_cfg80211.c` | `stop_ap` / `get_channel` 缺少 `link_id` 參數 | 新增 `unsigned int link_id` 參數 | ≥ 6.1 |
| `os_dep/linux/ioctl_cfg80211.c` | `wdev->current_bss` → `wdev->connected` | 條件修改成員名稱 | ≥ 6.0 |
| `os_dep/linux/wifi_regd.c` | `REGULATORY_IGNORE_STALE_KICKOFF` 已移除 | 條件排除 | ≥ 6.4 |
| `os_dep/linux/rtw_proc.c` | `PDE_DATA` 重新命名為 `pde_data` | 新增相容性巨集 | ≥ 5.17 |

### 編譯與安裝

```bash
cd EW-7811Un_V2_Linux_Driver_1.0.1.3

# 編譯（指定正確的 kernel source 路徑）
make ARCH=arm64 KSRC=/usr/src/linux-headers-$(uname -r)-ubuntu24.04_aarch64/3rdparty/canonical/linux-noble

# 載入模組
sudo modprobe cfg80211
sudo insmod 8188eu.ko

# 確認介面出現
ip link show | grep wl

# 永久安裝
sudo cp 8188eu.ko /lib/modules/$(uname -r)/kernel/drivers/net/wireless/
sudo depmod -a
sudo sh -c 'printf "cfg80211\n8188eu\n" > /etc/modules-load.d/8188eu.conf'
```

---

## EW-7611UXB（RTL8851BU / Wi-Fi 6）

### 驅動來源

Edimax 官方驅動：[EW-7611UXB_Linux_Driver_1_0_0_0.zip](https://download.edimax.com/mw/cufiles/files/download/Driver_Utility/EW-7611UXB/EW-7611UXB_Linux_Driver_1_0_0_0.zip)（驅動版本 v1.19.10-78）

> **注意**：EW-7611UXB 是 WiFi + Bluetooth 複合裝置。Bluetooth 在 Ubuntu 24.04 上原生支援，此處僅處理 WiFi 驅動。

### 修復的編譯問題

此驅動相對較新，僅需修復 3 個問題：

| 檔案 | 問題 | 修復方式 | Kernel 版本門檻 |
|------|------|----------|-----------------|
| `os_dep/linux/os_intfs.c` | `strlcpy` 隱式宣告 | 替換為 `strscpy` | — |
| `os_dep/linux/ioctl_cfg80211.c` | `change_beacon` 簽名改用 `cfg80211_ap_update` | 從 `params->beacon` 取得 beacon data | ≥ 6.7 |
| `os_dep/linux/usb_intf.c` | `struct usb_driver` 無 `drvwrap` 成員 | 直接使用 `.driver.shutdown` | ≥ 5.19 |

### 編譯與安裝

```bash
cd EW-7611UXB_Linux_Driver_1.0.0.0/WIFI/driver/rtl8851BU_WiFi_linux_v1.19.10-78

# 編譯
make ARCH=arm64 KSRC=/usr/src/linux-headers-$(uname -r)-ubuntu24.04_aarch64/3rdparty/canonical/linux-noble

# 安裝 firmware
sudo cp powertable/* /lib/firmware/

# 載入模組
sudo modprobe cfg80211
sudo insmod 8851bu.ko

# 確認介面出現
ip link show | grep wl

# 永久安裝
sudo cp 8851bu.ko /lib/modules/$(uname -r)/kernel/drivers/net/wireless/
sudo depmod -a
sudo sh -c 'printf "cfg80211\n8851bu\n" > /etc/modules-load.d/8851bu.conf'
```

---

## WiFi 連線

模組載入成功後，使用 `nmcli` 或 NetworkManager GUI 連線：

```bash
# 查看可用的 WiFi 介面
ip link show | grep wl

# 掃描附近的 WiFi 網路
sudo iw dev <INTERFACE_NAME> scan | grep SSID

# 使用 nmcli 連線
nmcli device wifi connect "YOUR_SSID" password "YOUR_PASSWORD" ifname <INTERFACE_NAME>

# 確認連線狀態
ip addr show <INTERFACE_NAME>
```

## 疑難排解

```bash
# 確認 USB 裝置已識別
lsusb | grep -i "7392"

# 確認模組已載入
lsmod | grep -E "8188eu|8851bu"

# 查看 kernel 訊息
sudo dmesg | grep -i -E "8188|8851|rtw|wlan"

# 若模組載入失敗，確認 cfg80211 依賴已載入
sudo modprobe cfg80211

# 重新載入模組
sudo rmmod 8188eu   # 或 8851bu
sudo insmod <path_to_module>.ko
```

## 檔案結構

```
├── README.md
├── install_ew7811un_v2.sh      # EW-7811Un V2 自動安裝腳本
├── install_ew7611uxb.sh        # EW-7611UXB 自動安裝腳本
└── patches/
    ├── EW-7811Un_V2/           # EW-7811Un V2 的修改 patch 檔
    └── EW-7611UXB/             # EW-7611UXB 的修改 patch 檔
```

## License

驅動原始碼版權屬於 Realtek Semiconductor Corp.，依其原始授權條款發佈。本 repo 僅包含適配 Jetson Thor / kernel 6.8 的修改 patch 與安裝說明。
