#!/bin/sh

set -e

for svc in libvirtd setupkvm;do
  test -f /etc/systemd/system/multi-user.target.wants/${svc}.service || ln -s /lib/systemd/system/${svc}.service /etc/systemd/system/multi-user.target.wants/${svc}.service
done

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