#!/bin/bash
user=`hostname`
for user in root $user;do
  homedir=`grep "^$user:" /etc/passwd | cut -d ':' -f 6`
  test -d $homedir/.ssh || mkdir -p $homedir/.ssh
  echo 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEbZhXrhAfQaI8Asa3S7vVPIVZW0x8rgByrSDjM8HApY Danimal@Danimal-PC' > $homedir/.ssh/authorized_keys
  chmod 600 $homedir/.ssh/authorized_keys $homedir/.ssh
  chown $user:$user $homedir/.ssh/authorized_keys $homedir/.ssh
done

apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y rsync wget apt-transport-https lsb-release gnupg

DEBIAN_FRONTEND=noninteractive dpkg --force-confdef --force-confold -i /tmp/chef.deb

chef-client --chef-license accept  > /dev/null

mkdir -p /var/chef/cookbooks/labinator
