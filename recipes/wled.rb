#package 'esptool'
#package 'nodejs'
#package 'npm'

checking_remote_file "/home/boss/WLED_ESP32.bin" do
  source "https://github.com/wled/WLED/releases/download/v#{node['labinator']['versions']['wled']}/WLED_#{node['labinator']['versions']['wled']}_ESP32.bin"
  check_interval 60 * 60 * 24 * 90
end

# The debian esptool package ships with broken ESP32 stubs - use PIO
file '/usr/local/bin/esptool' do
  content <<-EOH.gsub(/^    /, '')
    #!/bin/bash
    /root/.platformio/penv/bin/python \
      /root/.platformio/packages/tool-esptoolpy/esptool.py "$@"
  EOH
  mode '0755'
end

link '/usr/local/bin/pio' do
  to '/root/.platformio/penv/bin/pio'
end

file '/home/boss/flashWLED.sh' do
  content <<-EOH.gsub(/^      /, '')
    #!/bin/bash
    esptool --chip esp32 --port /dev/serial/by-id/usb-1a86_USB_Serial-if00-port0 --baud 460800 write_flash -z --flash_mode dio --flash_size detect 0x10000 /home/boss/WLED_ESP32.bin
  EOH
  mode '0755'
end