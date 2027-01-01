#!/bin/sh

set -e

# Enable Kernel Same-page Merging
[ -w /sys/kernel/mm/ksm/run ] && echo 1 > /sys/kernel/mm/ksm/run

mkdir -p /tmp/netbridge /var/lib/libvirt/images

# Wait for the single physical NIC to finish initializing
while [ ! -d /sys/class/net/eth0 ]; do
    sleep 0.2
done

ip a > /tmp/netbridge/ipa
cat /sys/class/net/eth0/address > /tmp/netbridge/eth0address

# Read permanent MAC (strip whitespace)
MAC=$(ethtool -P eth0 | awk '{print $3}')

# Generate a locally administered random MAC for the physical NIC
RAND_MAC=$(printf '02:%02x:%02x:%02x:%02x:%02x\n' \
  $((RANDOM%256)) $((RANDOM%256)) $((RANDOM%256)) $((RANDOM%256)) $((RANDOM%256)))

# Tear down any existing IP on eth0 and build br0 directly
ip addr flush dev eth0
ip link set eth0 down
ip link set eth0 address "$RAND_MAC"

ip link add name br0 type bridge
ip link set br0 address "$MAC"
ip link set eth0 master br0

ip link set eth0 up
ip link set br0 up

# Obtain DHCP lease on br0 (blocks until initial lease is applied, then backgrounds)
udhcpc -i br0 -t 10 -T 2 -b -p /var/run/udhcpc.br0.pid

# Partition first available disk
for DEV in /dev/vda /dev/sda; do
    if [ -b "$DEV" ]; then
        sfdisk "$DEV" -W always -w always << EOF
label: gpt
start=, size= 100M, type=C12A7328-F81F-11D2-BA4B-00A0C93EC93B, name="EFI system partition"
type=0FC63DAF-8483-4772-8E79-3D69D8477DE4, name="images"
EOF
        partprobe "$DEV"
        mdev -s
        while [ ! -b "${DEV}2" ]; do
            sleep 0.5
            mdev -s
        done

        mkfs.ext4 -F "${DEV}2"
        mount "${DEV}2" /var/lib/libvirt/images

        fallocate -l 4G /var/lib/libvirt/images/swapfile
        chmod 600 /var/lib/libvirt/images/swapfile
        mkswap /var/lib/libvirt/images/swapfile
        swapon /var/lib/libvirt/images/swapfile
        break
    fi
done

# Make sure our default network autostarts (default.xml placed by chroot files)
mkdir -p /etc/libvirt/qemu/networks/autostart
ln -sf /etc/libvirt/qemu/networks/default.xml /etc/libvirt/qemu/networks/autostart/default.xml

# Inform boss that this node has been wiped
while ! wget -O - "http://boss.local:8080/callbacks?key=wipe&val=`hostname`" | grep received;do
    sleep 2
done

curl -k -o /var/lib/libvirt/images/metal-amd64.iso https://boss.local/assets/metal-amd64.iso
