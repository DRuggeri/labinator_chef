#!/usr/bin/bash
set -e
cd /var/tmp/kvm-alpine-live
rm -rf rootfs
mkdir rootfs

# Start with a minimal Alpine root filesystem
tar -C rootfs -xzf alpine-minirootfs-x86_64.tar.gz

# Ensure root can log in via SSHkey
sed -i 's/^root:!:/root:*:/' rootfs/etc/shadow
mkdir -p rootfs/root/.ssh
chmod 700 rootfs/root/.ssh
cp /home/boss/.ssh/id_rsa.pub rootfs/root/.ssh/authorized_keys
chmod 600 rootfs/root/.ssh/authorized_keys

# Add our custom init script
cp /var/tmp/kvm-alpine-live/init rootfs/init
chmod 755 rootfs/init

# Install necessary packages inside the rootfs
mkdir -p rootfs/var/cache/apk
systemd-nspawn --pipe -D rootfs \
    --bind=/var/tmp/kvm-alpine-live/apk-cache:/var/cache/apk \
    /sbin/apk add --no-progress \
    linux-lts \
    iproute2 \
    ethtool \
    bridge-utils \
    sfdisk \
    parted \
    e2fsprogs \
    util-linux-misc \
    wget \
    curl \
    bash \
    htop \
    screen \
    procps-ng \
    openssh-server \
    qemu-system-x86_64 \
    seabios \
    ovmf \
    libvirt-daemon \
    qemu-img \
    libvirt-client \
    virt-install \

# Copy the contents of the chroot root into the rootfs root directory
cp -ra /var/tmp/kvm-alpine-live/chroot-files/* rootfs/
chmod 755 rootfs/usr/local/bin/*

# Extract matching vmlinuz-lts for iPXE and remove /boot from initramfs to save RAM
cp rootfs/boot/vmlinuz-lts /var/tmp/kvm-alpine-live/alpine-vmlinuz-lts
KVER=$(basename rootfs/lib/modules/*)

# Strip heavy desktop/wireless/SAN drivers while keeping all Ethernet, storage & KVM
rm -rf \
    "rootfs/lib/modules/$KVER/kernel/drivers/gpu" \
    "rootfs/lib/modules/$KVER/kernel/sound" \
    "rootfs/lib/modules/$KVER/kernel/drivers/media" \
    "rootfs/lib/modules/$KVER/kernel/drivers/net/wireless" \
    "rootfs/lib/modules/$KVER/kernel/drivers/bluetooth" \
    "rootfs/lib/modules/$KVER/kernel/drivers/infiniband"
rm -rf rootfs/boot/*

# Firmware cleanup
rm -rf firmware_keep
mkdir -p firmware_keep

for fw in rtl_nic; do
    if [ -e "rootfs/lib/firmware/$fw" ]; then
    mv "rootfs/lib/firmware/$fw" firmware_keep/
    fi
done
rm -rf rootfs/lib/firmware/*

if [ -n "$(ls -A firmware_keep 2>/dev/null)" ]; then
    mv firmware_keep/* rootfs/lib/firmware/
fi
rm -rf firmware_keep


# Strip docs/manpages
rm -rf rootfs/usr/share/doc rootfs/usr/share/man rootfs/usr/share/info

# Rebuild module dependency map inside rootfs
systemd-nspawn --pipe -D rootfs /sbin/depmod -a "$KVER"

# Pack rootfs into compressed initramfs
(cd rootfs && find . -print0 | cpio --null -ov --format=newc | zstd -15 -T0 > /var/tmp/kvm-alpine-live/alpine-initramfs.img)
