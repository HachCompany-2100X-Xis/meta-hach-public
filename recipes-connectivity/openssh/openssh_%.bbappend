# Host keys on the data partition: stable across A/B updates and usable on a read-only root.
# Uses HACH_DATA_DIR, so build per machine.
PACKAGE_ARCH = "${MACHINE_ARCH}"
OPENSSH_HOST_KEY_DIR = "${HACH_DATA_DIR}/misc/ssh"
OPENSSH_HOST_KEY_DIR_READONLY_CONFIG = "${HACH_DATA_DIR}/misc/ssh"

# ed25519 host key instead of the upstream default ECDSA P-256.
PACKAGECONFIG:remove = "hostkey-ecdsa"
PACKAGECONFIG:append = " hostkey-ed25519"

# Generate keys only once the data partition is mounted; keep keys an older image (or update.sh) left in /etc/ssh.
do_install:append() {
    install -d ${D}${systemd_system_unitdir}/sshdgenkeys.service.d
    cat > ${D}${systemd_system_unitdir}/sshdgenkeys.service.d/hach-data.conf <<EOT
[Unit]
RequiresMountsFor=${HACH_DATA_DIR}

[Service]
ExecStartPre=-/bin/sh -c 'mkdir -p ${HACH_DATA_DIR}/misc/ssh && cp -np /etc/ssh/ssh_host_* ${HACH_DATA_DIR}/misc/ssh/'
EOT

    # No PAM in sshd, even if a distro enables the pam feature (it slows down logins).
    sed -i -e 's:^UsePAM yes:UsePAM no:' ${D}${sysconfdir}/ssh/sshd_config ${D}${sysconfdir}/ssh/sshd_config_readonly
}

FILES:${PN}-sshd += "${systemd_system_unitdir}/sshdgenkeys.service.d/hach-data.conf"
