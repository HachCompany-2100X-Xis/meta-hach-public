#!/bin/bash
#
# mtp-setup.sh - build the USB MTP (disk-mount) gadget used for the customer PC connection (import/export data). Runs as
# umtprd.service ExecStartPre.
#
# The gadget is MTP-only (single FunctionFS function). NCM/USB-Ethernet was deliberately dropped: the MTP+NCM composite
# made strict USB 3.0 / xHCI (and Windows) hosts repeatedly re-enumerate, so the MTP disk never mounted. MTP-only
# enumerates reliably across USB 2.0/3.0 ports and hubs on Windows/Mac/Linux. If USB networking is ever needed
# (service/diagnostics), add it as a separate, explicitly-selected gadget config - not always-on alongside MTP.
#
# The script is idempotent: umtprd.service restarts re-run it, so it tears down any existing gadget first and rebuilds
# from a clean state.

set -euo pipefail

UMTPRD_MOUNT_DIR=/tmp/cfg
UMTPRD_FUNCTIONFS_MOUNT_DIR=/dev/ffs-mtp
UMTPRD_CONF_PATH=/etc/umtprd/umtprd.conf
GADGET="${UMTPRD_MOUNT_DIR}/usb_gadget/g1"

# Fallback model name if the U-Boot env is unreadable (production provisioning always sets MODEL_NAME).
DEFAULT_MODEL_NAME="2100X"

# Per-boot setup log on tmpfs (no flash wear, cleared each boot) - always readable with `cat /run/mtp-setup.log`. This
# is the reliable sink: on the current image journald only captures libc syslog() (e.g. umtprd itself), not shell
# stdout / logger / systemd-cat, so `echo` and `logger` below are best-effort for hosts where journald captures them.
LOG_FILE=/run/mtp-setup.log

log() {
    local msg="[mtp-setup] $*"
    echo "${msg}"
    echo "$(date '+%Y-%m-%d %H:%M:%S') ${msg}" >> "${LOG_FILE}" 2>/dev/null || true
    logger -t mtp-setup -- "$*" 2>/dev/null || true
}

# Reverse the setup so a re-run acts on a clean state. Without this a restart hits the stale gadget (mkdir/ln/mount on
# existing objects) and aborts under `set -e`, leaving the USB gadget unbound until a reboot. Order matters: unbind the
# UDC and remove config links before unmounting functionfs / removing the function and directories.
teardown_gadget() {
    [[ -d ${GADGET} ]] || return 0
    log "Tearing down existing gadget"
    echo "" > "${GADGET}/UDC" 2>/dev/null || true
    rm -f "${GADGET}/configs/c.1/ffs.mtp" "${GADGET}/configs/c.1/ncm.usb0" 2>/dev/null || true
    umount "${UMTPRD_FUNCTIONFS_MOUNT_DIR}" 2>/dev/null || true
    rmdir "${GADGET}/functions/ffs.mtp" "${GADGET}/functions/ncm.usb0" 2>/dev/null || true
    rmdir "${GADGET}/configs/c.1/strings/0x409" "${GADGET}/configs/c.1" 2>/dev/null || true
    rmdir "${GADGET}/strings/0x409" 2>/dev/null || true
    rmdir "${GADGET}" 2>/dev/null || true
}

# Truncate the log at the start of each run: this is a setup script, only the latest run matters, and this bounds the
# tmpfs (/run) file to one run's output (~0.5 KB) instead of growing unbounded across service restarts.
: > "${LOG_FILE}" 2>/dev/null || true
log "Setting up the MTP gadget"

# --- Names -----------------------------------------------------------------------------------------------------------
# Model name from the U-Boot environment so the MTP name tracks the provisioned product/variant (2100X, 2100Xis, ...).
# The same name is used for both the USB product string (the "This PC" device name) and the MTP storage label (shown
# inside the device), so the two match.
modelName="$(fw_printenv -n MODEL_NAME 2>/dev/null || true)"
if [[ -z ${modelName} ]]; then
    modelName="${DEFAULT_MODEL_NAME}"
    log "MODEL_NAME not set in U-Boot env; using default '${modelName}'"
fi
deviceName="${modelName} Portable Turbidimeter"

# Serial number from the U-Boot environment (SERIAL_NUM); fall back to the hostname (primary MAC) so the USB serial
# string is never left blank on an unprovisioned unit.
serialNumber="$(fw_printenv -n SERIAL_NUM 2>/dev/null || true)"
if [[ -z ${serialNumber} ]]; then
    serialNumber="$(cat /etc/hostname)"
    log "SERIAL_NUM not set in U-Boot env; using hostname '${serialNumber}'"
fi
log "model='${modelName}' deviceName='${deviceName}' serial='${serialNumber}'"

# --- Sync umtprd.conf to the current names ---------------------------------------------------------------------------
storageNow="$(grep '^storage' "${UMTPRD_CONF_PATH}" | awk -F '"' '{print $4}' || true)"
productNow="$(grep '^product' "${UMTPRD_CONF_PATH}" | awk -F '"' '{print $2}' || true)"
serialNow="$(grep '^serial'  "${UMTPRD_CONF_PATH}" | awk -F '"' '{print $2}' || true)"
if [[ ${storageNow} != "${deviceName}" || ${productNow} != "${deviceName}" || ${serialNow} != "${serialNumber}" ]]; then
    log "Updating umtprd.conf (storage/product/serial)"
    sed -i "s/\(^storage.*\"\)[^\"]*\"$/\1${deviceName}\"/" "${UMTPRD_CONF_PATH}"
    sed -i "s/^product.*/product \"${deviceName}\"/"        "${UMTPRD_CONF_PATH}"
    sed -i "s/^serial.*/serial \"${serialNumber}\"/"        "${UMTPRD_CONF_PATH}"
    sync
else
    log "umtprd.conf already up to date"
fi

# --- Composite base --------------------------------------------------------------------------------------------------
# Drop any stale gadget-networking modules; firmware owns the USB connection.
modprobe -r g_ether usb_f_rndis usb_f_ecm libcomposite u_ether 2>/dev/null || true
modprobe libcomposite

mkdir -p "${UMTPRD_MOUNT_DIR}"
if ! grep -qs " ${UMTPRD_MOUNT_DIR} configfs " /proc/mounts; then
    mount none "${UMTPRD_MOUNT_DIR}" -t configfs
fi

teardown_gadget

# --- Build the MTP-only gadget ---------------------------------------------------------------------------------------
log "Building MTP-only gadget"
mkdir -p "${GADGET}"
cd "${GADGET}"
mkdir -p configs/c.1/strings/0x409 functions/ffs.mtp strings/0x409

# Hach: 0x1670, MTP: 0x025D (per-product PID is substituted in umtprd.conf at build time)
echo 0x1670 > idVendor
echo 0x025D > idProduct

# USB 2.0 device descriptor. bcdUSB must be set explicitly: an unset value reads back as 0x0000, a malformed descriptor
# that strict hosts (Windows/xHCI on USB 3.x ports) reject during enumeration, leaving the port stuck at "powered".
echo 0x0200 > bcdUSB

# Single-function MTP: the device class is defined at the interface level (the MTP FunctionFS interface), so the
# device-descriptor class stays 0x00. (A composite would need the 0xEF/0x02/0x01 IAD class, but NCM was dropped.)
echo 0x00 > bDeviceClass
echo 0x00 > bDeviceSubClass
echo 0x00 > bDeviceProtocol

echo "${serialNumber}" > strings/0x409/serialnumber
echo "Hach"            > strings/0x409/manufacturer
echo "${modelName}"    > strings/0x409/product
echo "Conf 1"          > configs/c.1/strings/0x409/configuration

# Self-powered (0xc0 = reserved bit7 + self-powered bit6): the meter runs off its battery, so the host does not budget
# or police its bus draw (avoids "draws too much power" on strict hosts and refusal on power-limited hubs). Battery
# charging is negotiated separately by the BQ25890 via BC1.2, not by this descriptor. 
echo 0xc0              > configs/c.1/bmAttributes

# MaxPower (mA) is only the modest operating draw of the USB interface; leave it low for hub compatibility.
echo 120               > configs/c.1/MaxPower

ln -sf functions/ffs.mtp configs/c.1

mkdir -p "${UMTPRD_FUNCTIONFS_MOUNT_DIR}"

# functionfs is torn down above on a re-run, but guard the mount regardless so a stale mount never aborts the script.
if ! grep -qs " ${UMTPRD_FUNCTIONFS_MOUNT_DIR} functionfs " /proc/mounts; then
    mount -t functionfs mtp "${UMTPRD_FUNCTIONFS_MOUNT_DIR}"
fi

log "Gadget prepared: product='${deviceName}' idProduct=0x025D bcdUSB=0x0200; umtprd binds the UDC next"
