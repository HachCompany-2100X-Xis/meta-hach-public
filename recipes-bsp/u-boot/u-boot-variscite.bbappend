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
