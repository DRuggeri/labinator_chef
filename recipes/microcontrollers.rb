[
  'pipx',
  'python3-venv',
].each do |pkg|
  package pkg do
    action :install
  end
end

file '/root/.bashrc' do
  content <<-EOF
    export PATH="$HOME/.local/bin:$PATH"
  EOF
  action :create
end

execute 'Install platformio' do
  command 'pipx install platformio'
  action :run
  not_if { ::File.exist?('/root/.local/bin/platformio') }
end

execute 'Install esptool' do
  command 'pipx install esptool'
  action :run
  not_if { ::File.exist?('/root/.local/bin/esptool') }
end

### WLED
checking_remote_file "/root/WLED_ESP32.bin" do
  source "https://github.com/wled/WLED/releases/download/v#{node['labinator']['versions']['wled']}/WLED_#{node['labinator']['versions']['wled']}_ESP32.bin"
  check_interval 60 * 60 * 24 * 90
end

file '/root/flashWLED.sh' do
  content <<-EOH.gsub(/^      /, '')
    #!/bin/bash
    /root/.local/bin/esptool --chip esp32 --port #{node['labinator']['wled_port']} --baud 460800 write_flash -z --flash_mode dio --flash_size detect 0x10000 /home/boss/WLED_ESP32.bin
  EOH
  mode '0755'
end

### statusinator
statusinator_repo_dir = '/root/go/src/github.com/DRuggeri/labinator_statusinator'
git statusinator_repo_dir do
  repository 'https://github.com/DRuggeri/labinator_statusinator.git'
  not_if do
    ::Dir.exist?("#{statusinator_repo_dir}/.git") &&
      !shell_out('git status --porcelain', cwd: statusinator_repo_dir).stdout.strip.empty?
  end
  notifies :run, 'execute[build statusinator]', :immediately
end

execute 'build statusinator' do
  command '/root/.local/bin/pio run -e statusinator && cp .pio/build/statusinator/firmware.bin /root/statusinator.bin'
  cwd statusinator_repo_dir
  live_stream true
  action :nothing
end

file '/root/flashStatusinator.sh' do
  content <<-EOH.gsub(/^      /, '')
    #!/bin/bash
    cd /root/go/src/github.com/DRuggeri/labinator_statusinator
    /root/.local/bin/esptool --chip esp32 --port #{node['labinator']['statusinator_port']} --baud 460800 write_flash -z --flash_mode dio --flash_size detect 0x10000 /root/statusinator.bin
  EOH
  mode '0755'
end

### relayinator
relayinator_repo_dir = '/root/go/src/github.com/DRuggeri/labinator_relayinator'
git relayinator_repo_dir do
  repository 'https://github.com/DRuggeri/labinator_relayinator.git'
  not_if do
    ::Dir.exist?("#{relayinator_repo_dir}/.git") &&
      !shell_out('git status --porcelain', cwd: relayinator_repo_dir).stdout.strip.empty?
  end
  notifies :run, 'execute[build relayinator]', :immediately
end

execute 'build relayinator' do
  command '/root/.local/bin/pio run -e relayinator && cp .pio/build/relayinator/firmware.bin /root/relayinator.bin'
  cwd relayinator_repo_dir
  live_stream true
  action :nothing
end

file '/root/flashRelayinator.sh' do
  content <<-EOH.gsub(/^      /, '')
    #!/bin/bash
    cd /root/go/src/github.com/DRuggeri/labinator_relayinator
    /root/.local/bin/esptool --chip esp32 --port #{node['labinator']['relayinator_port']} --baud 460800 write_flash -z --flash_mode dio --flash_size detect 0x10000 /root/relayinator.bin
  EOH
  mode '0755'
end