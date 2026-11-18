#!/bin/bash

# Installs Yocto to NAND/eMMC
set -e

. /usr/sbin/echos.sh

readonly TARBALL_BASENAME="rootfs"
readonly TARBALL_FMT="tar.zst"

# Read-only root: the recovery image carries a raw EROFS image instead of the tarball.
readonly RAW_FMT="erofs-lz4hc"

ROOTFS_RAW=0
IMGS_PATH=/opt/images/Yocto
KERNEL_IMAGE=zImage
KERNEL_DTB=""
STORAGE_DEV=""

if [[ $EUID != 0 ]] ; then
	red_bold_echo "This script must be run with super-user privileges"
	exit 1
fi

check_images()
{
	if [[ ! -f $IMGS_PATH/$SPL_IMAGE ]] ; then
		red_bold_echo "ERROR: \"$IMGS_PATH/$SPL_IMAGE\" does not exist"
		exit 1
	fi

	if [[ ! -f $IMGS_PATH/$UBOOT_IMAGE ]] ; then
		red_bold_echo "ERROR: \"$IMGS_PATH/$UBOOT_IMAGE\" does not exist"
		exit 1
	fi

	if [[ ! -f $IMGS_PATH/$KERNEL_IMAGE ]] ; then
		red_bold_echo "ERROR: \"$IMGS_PATH/$KERNEL_IMAGE\" does not exist"
		exit 1
	fi

	if [[ $STORAGE_DEV == "nand" && ! -f $IMGS_PATH/$KERNEL_DTB ]] ; then
		red_bold_echo "ERROR: \"$IMGS_PATH/$KERNEL_DTB\" does not exist"
		exit 1
	fi

	if [[ ! -f $IMGS_PATH/$ROOTFS_IMAGE ]] ; then
		red_bold_echo "ERROR: \"$IMGS_PATH/$ROOTFS_IMAGE\" does not exist"
		exit 1
	fi
}

# Detect if the SOM has a codec
detect_codec_is_available()
{
	# A codec chip is expected at i2c address 0x1a
	return $(i2cdetect -y 1 0x1a 0x1a | grep -iq -e 'uu' -e '1a')
}

# Detect the codec chip
detect_codec_chip()
{
	if detect_codec_is_available; then
		# Read codec chip ID
		id=$(i2cget -f -y 1 0x1a 0x0 w 2>/dev/null)

		if [ $? -eq 2 ]; then
			echo "wm8731" # expected error (write-only device)
		else
			# Check codec chip ID
			if [ "$id" == "0x0489" ]; then
				echo "wm8904"
			else
				echo "n/a"
			fi
		fi
	else
		echo "n/a"
	fi
}

# Detect if the SOM has a WiFi/BT module
detect_wifi_is_available()
{
	# Read SOM EEPROM info field
	info=$(i2cget -f -y 0x1 0x51 0xfd)

	# Check WIFI bit in SOM info
	if [ $((info & 0x4)) -eq 4 ]; then
		return 0
	else
		return 1
	fi
}

# Detect the WiFi/BT module type
detect_wifi_module()
{
	if detect_wifi_is_available; then
		# Read SOM EEPROM info field
		info=$(i2cget -f -y 0x1 0x51 0xfd)

		# Check WIFI module type
		if [ $(( (info & 0x18) >> 3 )) -le 1 ]; then
			echo "brcm"
		else
			echo "iw61x"
		fi
	else
		echo "n/a"
	fi
}

# $1 is the full path of the config file
set_fw_env_config_to_emmc()
{
	sed -i "/mtd/ s/^#*/#/" $1
	sed -i "s/#*\/dev\/mmcblk./\/dev\/${block}/" $1
}

# $1 is the full path of the config file
set_fw_env_config_to_sd()
{
	sed -i "/mtd/ s/^#*/#/" $1
	sed -i "s/#*\/dev\/mmcblk./\/dev\/mmcblk0/" $1
}

set_fw_utils_to_sd_on_sd_card()
{
	# Adjust u-boot-fw-utils for eMMC on the SD card
	if [[ `readlink /etc/u-boot-initial-env` != "u-boot-initial-env-sd" ]]; then
		ln -sf u-boot-initial-env-sd /etc/u-boot-initial-env
	fi

	if [[ -f /etc/fw_env.config ]]; then
		set_fw_env_config_to_sd /etc/fw_env.config
	fi
}

set_fw_utils_to_emmc_on_sd_card()
{
	# Adjust u-boot-fw-utils for eMMC on the SD card
	if [[ `readlink /etc/u-boot-initial-env` != "u-boot-initial-env-sd" ]]; then
		ln -sf u-boot-initial-env-sd /etc/u-boot-initial-env
	fi

	if [[ -f /etc/fw_env.config ]]; then
		set_fw_env_config_to_emmc /etc/fw_env.config
	fi
}

set_fw_utils_to_emmc_on_emmc()
{
	# Adjust u-boot-fw-utils for eMMC on the installed rootfs
	rm -f ${mountdir_prefix}${rootfspart}/etc/u-boot-initial-env-*nand*
	if [[ -f ${mountdir_prefix}${rootfspart}/etc/u-boot-initial-env-sd ]]; then
		ln -sf u-boot-initial-env-sd ${mountdir_prefix}${rootfspart}/etc/u-boot-initial-env
	fi

	if [[ -f ${mountdir_prefix}${rootfspart}/etc/fw_env.config ]]; then
		set_fw_env_config_to_emmc ${mountdir_prefix}${rootfspart}/etc/fw_env.config
	fi
}

# $1 is the full path of the config file
set_fw_env_config_to_nand()
{
	sed -i "/mmcblk/ s/^#*/#/" $1
	sed -i "s/#*\/dev\/mtd/\/dev\/mtd/" $1

	MTD_DEV=`grep /dev/mtd $1 | cut -f1 | cut -d " " -f1 | sed "s/\/dev\/*//"`
	MTD_ERASESIZE=$(printf 0x%x $(cat /sys/class/mtd/${MTD_DEV}/erasesize))
	awk -i inplace -v n=4 -v ERASESIZE="${MTD_ERASESIZE}" '/\/dev\/mtd/{$(n)=ERASESIZE}1' $1
}

set_fw_utils_to_nand_on_sd_card()
{
	# Adjust u-boot-fw-utils for NAND flash on the SD card
	if [[ `readlink /etc/u-boot-initial-env` != "u-boot-initial-env-nand" ]]; then
		ln -sf u-boot-initial-env-nand /etc/u-boot-initial-env
	fi

	if [[ -f /etc/fw_env.config ]]; then
		set_fw_env_config_to_nand /etc/fw_env.config
	fi
}

install_bootloader_to_nand()
{
	echo
	blue_underlined_bold_echo "Installing bootloader"

	flash_erase /dev/mtd0 0 0 2> /dev/null
	kobs-ng init -x $IMGS_PATH/$SPL_IMAGE --search_exponent=1 -v > /dev/null

	flash_erase /dev/mtd1 0 0 2> /dev/null
	nandwrite -p /dev/mtd1 $IMGS_PATH/$UBOOT_IMAGE

	flash_erase /dev/mtd2 0 0 2> /dev/null
	sync
}

install_kernel_to_nand()
{
	echo
	blue_underlined_bold_echo "Installing kernel"

	flash_erase /dev/mtd3 0 0 2> /dev/null
	nandwrite -p /dev/mtd3 $IMGS_PATH/$KERNEL_IMAGE > /dev/null
	nandwrite -p /dev/mtd3 -s 0xbe0000 $IMGS_PATH/$KERNEL_DTB > /dev/null
	sync
}

install_rootfs_to_nand()
{
	echo
	blue_underlined_bold_echo "Installing UBI rootfs"

	ubiformat /dev/mtd4 -f $IMGS_PATH/$ROOTFS_IMAGE -y || true
	sync
}

delete_emmc()
{
	echo
	blue_underlined_bold_echo "Deleting current partitions"

	umount ${node}${part}* 2>/dev/null || true

	for ((i=0; i<=16; i++))
	do
		if [[ -e ${node}${part}${i} ]] ; then
			dd if=/dev/zero of=${node}${part}${i} bs=1M count=1 2> /dev/null || true
		fi
	done
	sync

	dd if=/dev/zero of=$node bs=1M count=4
	sync; sleep 1
}

create_emmc_parts()
{
	echo
	blue_underlined_bold_echo "Creating new partitions"

	SECT_SIZE_BYTES=`cat /sys/block/${block}/queue/hw_sector_size`
	PART1_FIRST_SECT=`expr 4 \* 1024 \* 1024 \/ $SECT_SIZE_BYTES`

	# Hach: Create /boot partition of 32MB, and use the rest of the space for the rootfs partition. Original was 16MBm
	#       but not enough for SWUpdate on MX6UL with all DTB and zImage size.
	PART2_FIRST_SECT=`expr $((4 + 32)) \* 1024 \* 1024 \/ $SECT_SIZE_BYTES`
	PART1_LAST_SECT=`expr $PART2_FIRST_SECT - 1`

	(echo n; echo p; echo $bootpart; echo $PART1_FIRST_SECT; echo $PART1_LAST_SECT; echo t; echo c; \
	 echo n; echo p; echo $rootfspart; echo $PART2_FIRST_SECT; echo; \
	 echo p; echo w) | fdisk -u $node > /dev/null

	sync; sleep 1
	fdisk -u -l $node
}

# create_emmc_swupdate_parts()
# {
# 	echo
# 	blue_underlined_bold_echo "Creating new partitions"

# 	TOTAL_SECTORS=`cat /sys/class/block/${block}/size`
# 	SECT_SIZE_BYTES=`cat /sys/block/${block}/queue/hw_sector_size`

# 	BOOTLOAD_RESERVE_SIZE=4

# 	BOOTLOAD_RESERVE_SIZE_BYTES=$((BOOTLOAD_RESERVE_SIZE * 1024 * 1024))
# 	ROOTFS1_PART_START=$((BOOTLOAD_RESERVE_SIZE_BYTES / SECT_SIZE_BYTES))

# 	DATA_SIZE_BYTES=$((DATA_SIZE * 1024 * 1024))
# 	DATA_PART_SIZE=$((DATA_SIZE_BYTES / SECT_SIZE_BYTES))

# 	ROOTFS1_PART_SIZE=$((( TOTAL_SECTORS - ROOTFS1_PART_START - DATA_PART_SIZE ) / 2))
# 	ROOTFS2_PART_SIZE=$ROOTFS1_PART_SIZE

# 	ROOTFS2_PART_START=$((ROOTFS1_PART_START + ROOTFS1_PART_SIZE))
# 	DATA_PART_START=$((ROOTFS2_PART_START + ROOTFS2_PART_SIZE))

# 	ROOTFS1_PART_END=$((ROOTFS2_PART_START - 1))
# 	ROOTFS2_PART_END=$((DATA_PART_START - 1))

# 	(echo n; echo p; echo $rootfspart;  echo $ROOTFS1_PART_START; echo $ROOTFS1_PART_END; \
# 	 echo n; echo p; echo $rootfs2part; echo $ROOTFS2_PART_START; echo $ROOTFS2_PART_END; \
# 	 echo n; echo p; echo $datapart;    echo $DATA_PART_START; echo; \
# 	 echo p; echo w) | fdisk -u $node > /dev/null

# 	sync; sleep 1
# 	fdisk -u -l $node
# }

create_emmc_swupdate_parts()
{
    echo
    blue_underlined_bold_echo "Creating new partitions"

    # Enable verbose debug by setting DEBUG_PARTITION=1 (default: 1 for recovery script)
    # Helper: only print debug when enabled
    : "${DEBUG_PARTITION:=1}"
    dbg() {
        [[ "${DEBUG_PARTITION}" == "1" ]] && blue_bold_echo "DEBUG: $*"
        return 0
    }

    TOTAL_SECTORS=$(cat /sys/class/block/${block}/size)
    SECT_SIZE_BYTES=$(cat /sys/block/${block}/queue/hw_sector_size)
    if [[ -z "${TOTAL_SECTORS}" || -z "${SECT_SIZE_BYTES}" || "${SECT_SIZE_BYTES}" -le 0 ]]; then
        red_bold_echo "ERROR: Failed to read block geometry for ${block}"
        red_bold_echo "TOTAL_SECTORS='${TOTAL_SECTORS}' SECT_SIZE_BYTES='${SECT_SIZE_BYTES}'"
        exit 1
    fi

    # Print geometry
    local total_mib total_gib
    total_mib=$(( TOTAL_SECTORS * SECT_SIZE_BYTES / 1024 / 1024 ))
    total_gib=$(( total_mib / 1024 ))

    dbg "Device: node=${node}, block=${block}"
    dbg "Geometry: TOTAL_SECTORS=${TOTAL_SECTORS}, SECT_SIZE_BYTES=${SECT_SIZE_BYTES} bytes/sector"
    dbg "Capacity: ~${total_mib} MiB (~${total_gib} GiB)"

    # Reserve for SPL/U-Boot, etc., in MiB
    BOOTLOAD_RESERVE_SIZE=4
    BOOTLOAD_RESERVE_SIZE_BYTES=$((BOOTLOAD_RESERVE_SIZE * 1024 * 1024))
    FIRST_USABLE_SECT=$((BOOTLOAD_RESERVE_SIZE_BYTES / SECT_SIZE_BYTES))
    dbg "BOOTLOAD_RESERVE_SIZE=${BOOTLOAD_RESERVE_SIZE} MiB => FIRST_USABLE_SECT=${FIRST_USABLE_SECT}"

    # Required size variables must exist (you set these when swupdate==1)
    : "${ROOTFS_SIZE:?ROOTFS_SIZE (MiB) must be set}"
    : "${DATA_SIZE:?DATA_SIZE (MiB) must be set}"
    : "${USER_SIZE:=0}"	# optional; 0 means consume remainder
    dbg "Requested sizes (MiB): ROOTFS_SIZE=${ROOTFS_SIZE}, DATA_SIZE=${DATA_SIZE}, USER_SIZE=${USER_SIZE} (0=remainder)"

    # Helper: MiB <-> sectors conversions
    mib_to_sectors() {
        echo $(( $1 * 1024 * 1024 / SECT_SIZE_BYTES ))
    }
    sectors_to_mib() {
        echo $(( $1 * SECT_SIZE_BYTES / 1024 / 1024 ));
    }

    ROOTFS_PART_SECT=$(mib_to_sectors ${ROOTFS_SIZE})
    DATA_PART_SECT=$(mib_to_sectors ${DATA_SIZE})

    if [[ ${USER_SIZE} -gt 0 ]]; then
        USER_PART_SECT=$(mib_to_sectors ${USER_SIZE})
    else
        USER_PART_SECT=0
    fi

    dbg "Computed sizes (sectors): ROOTFS_PART_SECT=${ROOTFS_PART_SECT} (~$(sectors_to_mib ${ROOTFS_PART_SECT}) MiB)"
    dbg "Computed sizes (sectors): DATA_PART_SECT=${DATA_PART_SECT} (~$(sectors_to_mib ${DATA_PART_SECT}) MiB)"
    if [[ ${USER_PART_SECT} -gt 0 ]]; then
        dbg "Computed sizes (sectors): USER_PART_SECT=${USER_PART_SECT} (~$(sectors_to_mib ${USER_PART_SECT}) MiB)"
    else
        dbg "Computed sizes (sectors): USER_PART_SECT=0 (use remainder)"
    fi

    # Partition starts/ends
    ROOTFS1_PART_START=${FIRST_USABLE_SECT}
    ROOTFS1_PART_END=$((ROOTFS1_PART_START + ROOTFS_PART_SECT - 1))

    ROOTFS2_PART_START=$((ROOTFS1_PART_END + 1))
    ROOTFS2_PART_END=$((ROOTFS2_PART_START + ROOTFS_PART_SECT - 1))

    DATA_PART_START=$((ROOTFS2_PART_END + 1))
    DATA_PART_END=$((DATA_PART_START + DATA_PART_SECT - 1))

    USER_PART_START=$((DATA_PART_END + 1))
    if [[ ${USER_PART_SECT} -gt 0 ]]; then
        USER_PART_END=$((USER_PART_START + USER_PART_SECT - 1))
    else
        USER_PART_END=""   # blank => fdisk extends to end of disk
    fi

    dbg "Layout (sector ranges):"
    dbg "    p${rootfspart} rootfs1: ${ROOTFS1_PART_START} .. ${ROOTFS1_PART_END}  (~$(( (ROOTFS1_PART_END-ROOTFS1_PART_START+1)*SECT_SIZE_BYTES/1024/1024 )) MiB)"
    dbg "    p${rootfs2part} rootfs2: ${ROOTFS2_PART_START} .. ${ROOTFS2_PART_END}  (~$(( (ROOTFS2_PART_END-ROOTFS2_PART_START+1)*SECT_SIZE_BYTES/1024/1024 )) MiB)"
    dbg "    p${datapart} data:   ${DATA_PART_START} .. ${DATA_PART_END}  (~$(( (DATA_PART_END-DATA_PART_START+1)*SECT_SIZE_BYTES/1024/1024 )) MiB)"
    if [[ -n "${USER_PART_END}" ]]; then
        dbg "    p${userpart} user:   ${USER_PART_START} .. ${USER_PART_END}  (~$(( (USER_PART_END-USER_PART_START+1)*SECT_SIZE_BYTES/1024/1024 )) MiB)"
    else
        dbg "    p${userpart} user:   ${USER_PART_START} .. <end-of-disk>"
    fi

    # Sanity checks (avoid exceeding disk)
    # Note: TOTAL_SECTORS is total sectors, last valid sector index is TOTAL_SECTORS-1
    if [[ -n "${USER_PART_END}" ]]; then
        if [[ ${USER_PART_END} -ge $((TOTAL_SECTORS - 1)) ]]; then
            red_bold_echo "ERROR: Partition layout exceeds disk size."
            red_bold_echo "TOTAL_SECTORS=${TOTAL_SECTORS} USER_PART_END=${USER_PART_END}"
            exit 1
        fi
    else
        if [[ ${USER_PART_START} -ge $((TOTAL_SECTORS - 1)) ]]; then
            red_bold_echo "ERROR: No space left for USER partition."
            exit 1
        fi
    fi

    # Create partitions:
    #  p1=rootfs1, p2=rootfs2, p3=data, p4=user
    (
        echo n; echo p; echo ${rootfspart};  echo ${ROOTFS1_PART_START}; echo ${ROOTFS1_PART_END};
        echo n; echo p; echo ${rootfs2part}; echo ${ROOTFS2_PART_START}; echo ${ROOTFS2_PART_END};
        echo n; echo p; echo ${datapart};    echo ${DATA_PART_START};    echo ${DATA_PART_END};
        echo n; echo p; echo ${userpart};    echo ${USER_PART_START};    echo ${USER_PART_END};
        echo p; echo w
    ) | fdisk -u ${node} > /dev/null

    sync; sleep 1

    # Encourage the kernel to re-read the table (often helps on busy systems)
    #partprobe ${node} 2>/dev/null || true

    # Print final partition table
    blue_underlined_bold_echo "Partition table after creation:"
    fdisk -u -l ${node}

    # lsblk snapshot (more user-friendly)
    if command -v lsblk >/dev/null 2>&1; then
        blue_underlined_bold_echo "lsblk view:"
        lsblk -o NAME,SIZE,TYPE,FSTYPE,LABEL,PARTLABEL,PARTUUID "${node}" 2>/dev/null || lsblk "${node}"
    fi
}

format_emmc_parts()
{
	echo
	blue_underlined_bold_echo "Formatting partitions"

	if [[ $swupdate == 0 ]] ; then
		mkfs.vfat ${node}${part}${bootpart} -n ${FAT_VOLNAME}
		mkfs.ext4 ${node}${part}${rootfspart} -L rootfs
	elif [[ $swupdate == 1 ]] ; then
		# Original layout from variscite was: Only 2 rootfs partitions and data.
		# mkfs.ext4 ${node}${part}${rootfspart}  -L rootfs1
		# mkfs.ext4 ${node}${part}${rootfs2part} -L rootfs2
		# mkfs.ext4 ${node}${part}${datapart}    -L data

		# Updated layout for Hach i.MX6ULL platform with 8GB eMMC part from Variscite is:
		#   - 2 rootfs partitions (Bank A/B SWupdate Double-Copy), Data, and user (rest of disk)
		# Read-only root: neither rootfs partition is formatted, the image is written raw, now by dd & later by swupdate
		if [[ $ROOTFS_RAW == 0 ]] ; then
			mkfs.ext4 ${node}${part}${rootfspart}  -L rootfs1
			mkfs.ext4 ${node}${part}${rootfs2part} -L rootfs2
		fi
		mkfs.ext4 ${node}${part}${datapart}    -L data
		mkfs.ext4 ${node}${part}${userpart}    -L user
	fi
	sync; sleep 1
}

install_bootloader_to_emmc()
{
	echo
	blue_underlined_bold_echo "Installing bootloader"

	dd if=${IMGS_PATH}/${SPL_IMAGE} of=${node} bs=1K seek=1; sync
	dd if=${IMGS_PATH}/${UBOOT_IMAGE} of=${node} bs=1K seek=69; sync

	if [[ $VARSOMMX7_VARIANT == "-m4" || $swupdate == 1 ]] ; then
		echo
		echo "Setting U-Boot enviroment variables"
		set_fw_utils_to_emmc_on_sd_card

		if [[ $VARSOMMX7_VARIANT == "-m4" ]] ; then
			fw_setenv use_m4 yes  2> /dev/null
		fi

		if [[ $swupdate == 1 ]] ; then
			fw_setenv mmcrootpart 1  2> /dev/null
			fw_setenv bootdir /boot
		fi

		set_fw_utils_to_sd_on_sd_card
	fi
}

install_kernel_to_emmc()
{
	echo
	blue_underlined_bold_echo "Installing kernel to BOOT partition"

	mkdir -p ${mountdir_prefix}${bootpart}
	mount -t vfat ${node}${part}${bootpart}		${mountdir_prefix}${bootpart}
	cd ${IMGS_PATH}
	cp -v ${KERNEL_DTBS}	${mountdir_prefix}${bootpart}
	cp -v ${KERNEL_IMAGE}	${mountdir_prefix}${bootpart}
	cd - >/dev/null
	sync
	umount ${node}${part}${bootpart}
}

install_rootfs_to_emmc()
{
	echo
	blue_underlined_bold_echo "Installing rootfs"

	# Read-only root: written raw to the partition instead of extracted; any fixups are part of the image itself.
	if [[ $ROOTFS_RAW == 1 ]] ; then
		dd if=${IMGS_PATH}/${ROOTFS_IMAGE} of=${node}${part}${rootfspart} bs=4M conv=fsync status=progress
		sync
		return
	fi

	mkdir -p ${mountdir_prefix}${rootfspart}
	mount ${node}${part}${rootfspart} ${mountdir_prefix}${rootfspart}
	printf "Extracting files"
	tar --warning=no-timestamp -xpf ${IMGS_PATH}/${ROOTFS_IMAGE} -C ${mountdir_prefix}${rootfspart} --checkpoint=.1200
	echo

	set_fw_utils_to_emmc_on_emmc

	echo
	sync
	umount ${node}${part}${rootfspart}
}

stop_udev()
{
	if [ -f /lib/systemd/system/systemd-udevd.service ]; then
		systemctl -q stop \
			systemd-udevd-kernel.socket \
			systemd-udevd-control.socket \
			systemd-udevd
	else
		/etc/init.d/udev stop
	fi
}

start_udev()
{
	if [ -f /lib/systemd/system/systemd-udevd.service ]; then
		systemctl -q start \
			systemd-udevd-kernel.socket \
			systemd-udevd-control.socket \
			systemd-udevd
	else
		/etc/init.d/udev start
	fi
}

usage()
{
	echo
	echo "This script installs Yocto on the SOM's internal storage device for Hach i.MX6UL/MX6ULL/MX6ULZ/MX7 platforms."
	echo
	echo " Usage: $0 OPTIONS"
	echo
	echo " OPTIONS:"
	echo " -b <dart6ul|som6ul|som6ul_symphony|mx7>  Board model (DART-6UL/VAR-SOM-6UL on Concerto-Board/VAR-SOM-6UL on Symphony-Board/VAR-SOM-MX7) - optional, autodetected if not provided."
	echo " -r <nand|emmc>		storage device (NAND flash/eMMC) - optional, autodetected if not provided."
	echo " -v <wifi|sd>		DART-6UL/VAR-SOM-6UL mmc0 device (WiFi/SD card) - mandatory in case of 6UL with NAND flash; ignored otherwise."
	echo " -m			VAR-SOM-MX7 optional Cortex-M4 support; ignored in case of 6UL."
	echo " -u			create two rootfs partitions (for swUpdate double-copy) - ignored in case of NAND storage device."
	echo
}

finish()
{
	echo
	blue_bold_echo "Yocto installed successfully"
	exit 0
}


blue_underlined_bold_echo "*** Hach MX6UL/MX6ULL Yocto eMMC/NAND Recovery using Variscite Dart SOM ***"
echo

VARSOMMX7_VARIANT=""

# Hach: Set to 1 for 2 rootfs partitions for swupdate double-copy method. For All Hach i.MX6UL/MX6ULL/MX6ULZ platforms.
swupdate=1

SOC=`cat /sys/bus/soc/devices/soc0/soc_id`
if [[ $SOC == i.MX6UL* ]] ; then
	if grep -iq DART /sys/devices/soc0/machine ; then
		BOARD=dart6ul
	elif grep -iq Symphony /sys/devices/soc0/machine ; then
		BOARD=som6ul_symphony
	else
		BOARD=som6ul
	fi

	if [[ -d /sys/bus/platform/devices/1806000.nand-controller ]] ; then
		STORAGE_DEV=nand
	else
		STORAGE_DEV=emmc
	fi
elif [[ $SOC == i.MX7D ]] ; then
	BOARD=mx7

	if [[ -d /sys/bus/platform/devices/33002000.nand-controller ]] ; then
		STORAGE_DEV=nand
	else
		STORAGE_DEV=emmc
	fi
fi

# Hach: Do we need to check for CODEC & WIFI_MOD? Our custom Variscite SOM part is non-wireless and may not have CODEC.
CODEC=`detect_codec_chip`
WIFI_MOD=""
if [[ $BOARD == *6ul* ]] ; then
	WIFI_MOD=`detect_wifi_module`
fi

while getopts :b:r:v:mu OPTION;
do
	case $OPTION in
	b)
		BOARD=$OPTARG
		;;
	r)
		STORAGE_DEV=$OPTARG
		;;
	v)
		MX6UL_MMC0_DEV=$OPTARG
		;;
	m)
		VARSOMMX7_VARIANT=-m4
		;;
	u)
		swupdate=1
		;;
	*)
		usage
		exit 1
		;;
	esac
done

STR=""

if [[ $BOARD == "dart6ul" ]] ; then
	STR="DART-6UL ($SOC)"
elif [[ $BOARD == "som6ul" || $BOARD == "som6ul_symphony" ]] ; then
	STR="VAR-SOM-6UL ($SOC)"
elif [[ $BOARD == "mx7" ]] ; then
	STR="VAR-SOM-MX7"
else
	usage
	exit 1
fi

printf "Board: "
blue_bold_echo $STR

if [[ $STORAGE_DEV == "nand" ]] ; then
	STR="NAND"
	MTD_ERASESIZE=`cat /sys/class/mtd/mtd4/erasesize`
	if [[ $MTD_ERASESIZE == 131072 ]] ; then
		ROOTFS_IMAGE=rootfs_128kbpeb.ubi
	else
		ROOTFS_IMAGE=rootfs_256kbpeb.ubi
	fi
elif [[ $STORAGE_DEV == "emmc" ]] ; then
	STR="eMMC"
	ROOTFS_IMAGE=${TARBALL_BASENAME}.${TARBALL_FMT}
	if [[ -f ${IMGS_PATH}/${TARBALL_BASENAME}.${RAW_FMT} ]] ; then
		ROOTFS_IMAGE=${TARBALL_BASENAME}.${RAW_FMT}
		ROOTFS_RAW=1
	fi
else
	usage
	exit 1
fi

printf "Installing to internal storage device: "
blue_bold_echo $STR

if [[ $BOARD == *6ul* ]] ; then
	if [[ $STORAGE_DEV == "nand" ]] ; then
		if [[ $MX6UL_MMC0_DEV == "wifi" ]] ; then
			STR="WiFi (no SD card)"
		elif [[ $MX6UL_MMC0_DEV == "sd" ]] ; then
			STR="SD card (no WiFi)"
		else
			usage
			exit 1
		fi
		printf "With support for:  "
		blue_bold_echo "$STR"
	fi

	if [[ $SOC == i.MX6UL ]] ; then
		soc="imx6ul"
	elif [[ $SOC == i.MX6ULL ]] ; then
		soc="imx6ull"
	elif [[ $SOC == i.MX6ULZ ]] ; then
		soc="imx6ulz"
	fi
	if [[ $BOARD == "dart6ul" ]] ; then
		som="var-dart"
		carrier="6ulcustomboard"
	elif [[ $BOARD == "som6ul" ]] ; then
		som="var-som"
		carrier="concerto-board"
	elif [[ $BOARD == "som6ul_symphony" ]] ; then
		som="var-som"
		carrier="symphony-board"
	fi
	if [[ $MX6UL_MMC0_DEV == "sd" ]] ; then
		mx6ul_mmc0_dev="sd-card"
	elif [[ $MX6UL_MMC0_DEV == "wifi" ]] ; then
		if [[ $WIFI_MOD == "n/a" ]]; then
			echo "Error: SOM does not have wifi assembled, but the argument '-v wifi' was passed"
			usage
			exit 1
		else
			mx6ul_mmc0_dev="wifi-$WIFI_MOD"
		fi
	fi
fi

if [[ $STORAGE_DEV == "nand" ]] ; then
	SPL_IMAGE=SPL-nand
	UBOOT_IMAGE=u-boot.img-nand

	if [[ $BOARD == *6ul* ]] ; then
		if [[ -n $CODEC && $CODEC == "wm8731" ]]; then
			KERNEL_DTB="${soc}-${som}-${carrier}-${STORAGE_DEV}-${mx6ul_mmc0_dev}-${CODEC}.dtb"
		else
			KERNEL_DTB="${soc}-${som}-${carrier}-${STORAGE_DEV}-${mx6ul_mmc0_dev}.dtb"
		fi
	elif [[ $BOARD == "mx7" ]] ; then
		if [[ -n $CODEC && $CODEC == "wm8731" ]]; then
			KERNEL_DTB="imx7d-var-som-nand${VARSOMMX7_VARIANT}-${CODEC}.dtb"
		else
			KERNEL_DTB="imx7d-var-som-nand${VARSOMMX7_VARIANT}.dtb"
		fi
	fi

	printf "Installing Device Tree file: "
	blue_bold_echo $KERNEL_DTB

	printf "Installing rootfs image: "
	blue_bold_echo $ROOTFS_IMAGE

	if [[ ! -e /dev/mtd0 ]] ; then
		red_bold_echo "ERROR: Can't find NAND flash device."
		red_bold_echo "Please verify you are using the correct options for your SOM."
		exit 1
	fi

	check_images
	install_bootloader_to_nand
	install_kernel_to_nand
	install_rootfs_to_nand
elif [[ $STORAGE_DEV == "emmc" ]] ; then
	if [[ $swupdate == 1 ]] ; then
		blue_bold_echo "Creating two rootfs partitions"
	fi

	SPL_IMAGE=SPL-sd
	UBOOT_IMAGE=u-boot.img-sd

	if [[ $BOARD == *6ul* ]] ; then
		block=mmcblk1
		KERNEL_DTBS="${soc}-${som}-${carrier}-${STORAGE_DEV}-*.dtb"

		# HACH: Do we need to set hach.dtb instead?
		#KERNEL_DTBS="hach.dtb"

		FAT_VOLNAME=BOOT-VAR6UL
	elif [[ $BOARD == "mx7" ]] ; then
		block=mmcblk2
		KERNEL_DTBS="imx7d-var-som-emmc*.dtb"
		FAT_VOLNAME=BOOT-VARMX7
	fi
	node=/dev/${block}
	if [[ ! -b $node ]] ; then
		red_bold_echo "ERROR: Can't find eMMC device ($node)."
		red_bold_echo "Please verify you are using the correct options for your SOM."
		exit 1
	fi
	part=p
	mountdir_prefix=/run/media/${block}${part}

	if [[ $swupdate == 0 ]] ; then
		bootpart=1
		rootfspart=2
	elif [[ $swupdate == 1 ]] ; then
		# Original partition layout from variscite was:
		# bootpart=none
		# rootfspart=1
		# rootfs2part=2
		# datapart=3

		# DATA_SIZE=200

		# Updated partition layout for Hach i.MX6ULL platform with 8GB eMMC part from Variscite is:
		bootpart=none
		rootfspart=1
		rootfs2part=2
		datapart=3
		userpart=4

		# All in MiB
		ROOTFS_SIZE=2560	# ~2.5GiB
		DATA_SIZE=1536		# 1.5GiB
		USER_SIZE=0			# Set to 0 to use "rest of disk" or 1GiB, whichever is smaller
	fi

	check_images
	umount ${node}${part}*  2> /dev/null || true
	stop_udev
	delete_emmc
	if [[ $swupdate == 0 ]] ; then
		create_emmc_parts
	elif [[ $swupdate == 1 ]] ; then
		create_emmc_swupdate_parts
	fi
	format_emmc_parts
	install_bootloader_to_emmc
	install_rootfs_to_emmc

	if [[ $swupdate == 0 ]] ; then
		install_kernel_to_emmc
	fi
	start_udev
fi

finish
