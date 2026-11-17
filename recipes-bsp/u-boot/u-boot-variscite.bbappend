# Copyright (C) 2013-2016 Freescale Semiconductor
# Copyright 2017-2018 NXP
# Copyright 2018-2023 Variscite Ltd.
# Copyrights 2026 Hach Company
# SPDX-License-Identifier: GPL-2.0-or-later

FILESEXTRAPATHS:prepend := "${THISDIR}/u-boot-fw-utils:"

FILESEXTRAPATHS:prepend := "${THISDIR}/${PN}:"

SUMMARY = "U-Boot for HACH products based on Variscite's i.MX6ULL System-On-Module."

SRC_URI:append = "\
    file://0001-hach-device-support-with-custom-dts-and-config.patch \
"

# Read-only root (hach-rofs): read EROFS banks, and boot the root ro.
SRC_URI:append:hach-rofs = " \
    file://erofs.cfg \
    file://0002-imx6ul_var_dart-boot-the-root-filesystem-read-only.patch \
    file://0003-fs-erofs-read-through-a-cache-aligned-bounce-buffer.patch \
"

# Variscite sets "nand" for this machine in the recipe include, which beats the machine conf; we only build sd.
UBOOT_INITIAL_ENV_DEVICE:imx6ul-var-dart = "sd"

do_install:append() {
    sed -i 's#@HACH_SYSTEM_DISK@#${HACH_SYSTEM_DISK}#' ${D}${sysconfdir}/fw_env.config
}

# U-Boot env for the read-only (eMMC layout) WIC, as install_yocto.sh sets it; the default env stays the SD layout.
do_deploy:append:hach-rofs() {
    # Single pass for r2503: imx6ul_var_dart_mmc_defconfig + sd → ${B}/imx6ul_var_dart_mmc_defconfig-sd.
    # u-boot-initial-env there is the default env as text (name=value per line), the same env the recovery SD boots.
    for config in ${UBOOT_MACHINE}; do
        for type in ${UBOOT_CONFIG}; do
            bdir=${B}/${config}-${type}

            # Root bank 1 instead of 2 (eMMC vs SD layout), and kernel from /boot of the root bank.
            sed -e 's/^mmcrootpart=.*/mmcrootpart=1/' -e '/^bootdir=/d' ${bdir}/u-boot-initial-env > ${WORKDIR}/emmc-env.txt
            echo "bootdir=/boot" >> ${WORKDIR}/emmc-env.txt

            # Binary env with CRC, as U-Boot reads it at 0xE0000 (mkenvimage from this U-Boot build). In DEPLOYDIR so
            # the WIC's "part u-boot-env ... file=u-boot-env-emmc.bin" picks it up.
            ${bdir}/tools/mkenvimage -s ${HACH_UBOOT_ENV_SIZE} -o ${DEPLOYDIR}/u-boot-env-emmc.bin ${WORKDIR}/emmc-env.txt
        done
    done
}

# Must equal CONFIG_ENV_SIZE (and fw_env.config).
HACH_UBOOT_ENV_SIZE = "0x2000"
