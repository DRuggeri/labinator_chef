package 'systemd-container'
package 'zstd'
directory '/var/tmp/kvm-alpine-live'
directory '/var/tmp/kvm-alpine-live/apk-cache'

remote_directory '/var/tmp/kvm-alpine-live/chroot-files' do
  source 'boss/vm/chroot'
  files_mode '0644'
  mode '0755'
  notifies :run, 'execute[build alpine KVM live ISO]', :delayed
end

alpine_major = node['labinator']['versions']['alpine'].split('.').first(2).join('.')
checking_remote_file '/var/tmp/kvm-alpine-live/alpine-minirootfs-x86_64.tar.gz' do
  source "https://dl-cdn.alpinelinux.org/alpine/v#{alpine_major}/releases/x86_64/alpine-minirootfs-#{node['labinator']['versions']['alpine']}-x86_64.tar.gz"
  check_interval 60 * 60 * 24 * 90
  mode '0755'
  notifies :run, 'execute[build alpine KVM live ISO]', :delayed
end

cookbook_file '/var/tmp/kvm-alpine-live/init' do
  source 'boss/vm/alpine-init'
  notifies :run, 'execute[build alpine KVM live ISO]', :delayed
end

cookbook_file '/usr/local/bin/mkalpinekvm.sh' do
  source 'boss/vm/mkalpinekvm.sh'
  mode '0755'
  notifies :run, 'execute[build alpine KVM live ISO]', :delayed
end

execute 'build alpine KVM live ISO' do
  command '/usr/local/bin/mkalpinekvm.sh'
  live_stream true

  action ::File.exist?('/var/tmp/kvm-alpine-live/alpine-initramfs.img') ? :nothing : :run
  notifies :run, 'bash[place live alpine kvm assets]', :immediately
end

bash 'place live alpine kvm assets' do
  code <<-EOF
    set -e
    mkdir -p /var/www/html/assets
    cp /var/tmp/kvm-alpine-live/alpine-vmlinuz-lts /var/www/html/assets/alpine-vmlinuz-lts
    cp /var/tmp/kvm-alpine-live/alpine-initramfs.img /var/www/html/assets/alpine-initramfs.img
    chmod 644 /var/www/html/assets/alpine-vmlinuz-lts /var/www/html/assets/alpine-initramfs.img
  EOF
  action ::File.exist?('/var/www/html/assets/alpine-initramfs.img') ? :nothing : :run
end