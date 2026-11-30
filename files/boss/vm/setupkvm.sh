#!/bin/sh

set -e

for svc in libvirtd setupkvm;do
  test -f /etc/systemd/system/multi-user.target.wants/${svc}.service || ln -s /lib/systemd/system/${svc}.service /etc/systemd/system/multi-user.target.wants/${svc}.service
done

# Don't wait for shutdown of guests when powering off - not that it matters much!
rm -f /etc/systemd/system/multi-user.target.wants/libvirt-guests.service

test -f /etc/libvirt/qemu/networks/default.xml && cat /etc/libvirt/qemu/networks/default.xml
echo '
<network>
    <name>default</name>
    <forward mode="bridge" />
    <bridge name="br0" />
</network>
' > /etc/libvirt/qemu/networks/default.xml

test -d /etc/libvirt/qemu/networks/autostart || mkdir /etc/libvirt/qemu/networks/autostart
test -f /etc/libvirt/qemu/networks/autostart/default.xml || ln -s /etc/libvirt/qemu/networks/default.xml /etc/libvirt/qemu/networks/autostart/default.xml

echo 'security_driver = "none"' > /etc/libvirt/qemu.conf

### Enable Kernel Same-page Merging
echo "w /sys/kernel/mm/ksm/run - - - - 1" > /etc/tmpfiles.d/ksm.conf

### Add some swap
echo '[Unit]
Description=Create and enable local 2GB swapfile
After=local-fs.target
ConditionPathExists=!/var/lib/libvirt/swapfile

[Service]
Type=oneshot
ExecStart=/bin/sh -c "dd if=/dev/zero of=/var/lib/libvirt/swapfile bs=1M count=2048 status=none && chmod 600 /var/lib/libvirt/swapfile && mkswap /var/lib/libvirt/swapfile && swapon /var/lib/libvirt/swapfile"
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
' > /etc/systemd/system/create-swapfile.service

mkdir -p /etc/systemd/system/multi-user.target.wants
ln -sf /etc/systemd/system/create-swapfile.service \
  /etc/systemd/system/multi-user.target.wants/create-swapfile.service


echo '
driftfile /var/lib/ntpsec/ntp.drift
leapfile /usr/share/zoneinfo/leap-seconds.list

tos maxclock 11
tos minclock 4 minsane 3

pool boss.local iburst

restrict default kod nomodify nopeer noquery limited
restrict 127.0.0.1
restrict ::1
' > /etc/ntpsec/ntp.conf