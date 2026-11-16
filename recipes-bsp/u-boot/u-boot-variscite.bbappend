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
