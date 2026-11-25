# Keep the serial login when udev is slow at boot; the default 90 s device timeout kills the getty for good.
do_install:append() {
	consoles="${SERIAL_CONSOLES}"
	for entry in $consoles; do
		ttydev=$(echo $entry | sed -e 's/^[0-9]*;//' -e 's/;.*//')
		install -d ${D}${sysconfdir}/systemd/system/dev-$ttydev.device.d
		printf '[Unit]\nJobRunningTimeoutSec=infinity\n' > \
            ${D}${sysconfdir}/systemd/system/dev-$ttydev.device.d/10-no-timeout.conf
	done
}
