# Read-only root filesystem
# Inherited by the image only when DISTRO_FEATURES has "hach-rofs" (conf/distro/include/hach-rofs.inc).
# read-only-rootfs mounts / ro (fstab), points sshd at sshd_config_readonly and fails the build on first-boot scripts.
IMAGE_FEATURES:append = " read-only-rootfs"

# Shipped raw into the A/B bank; U-Boot and the kernel must support this type.
IMAGE_FSTYPES:append = " ${HACH_ROFS_FSTYPE}"
