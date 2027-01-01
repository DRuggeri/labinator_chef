node.default['labinator']['network']['talos_netdev'] = 'enp1s0'
node.default['labinator']['network']['kvm_netdev'] = 'enp1s0'

node.default['labinator']['statusinator_port'] = '/dev/serial/by-id/usb-Espressif_USB_JTAG_serial_debug_unit_98:3D:AE:E9:29:08-if00'
node.default['labinator']['relayinator_port'] = '/dev/serial/by-id/usb-FTDI_FT232R_USB_UART_A50285BI-if00-port0'
node.default['labinator']['wled_port'] = '/dev/serial/by-id/usb-1a86_USB_Serial-if00-port0'
node.default['labinator']['router_port'] = '/dev/serial/by-id/usb-FTDI_FT232R_USB_UART_A5069RR4-if00-port0'

node.default['labinator']['boss_interface'] = 'enx00e04c683a40'

node.default['labinator']['versions'] = {
  'alpine' => '3.25.1',
  
  'prometheus' => '3.16.0',
  'prometheus-node-exporter' => '1.13.1',
  'loki' => '3.7.11',
  'talos' => '1.14.7',
  'kubectl' => '1.31.4',
  'metal-installer-schematic' => '376567988ad370138ad8b2698212367b8edcb69b5fd68c80be1f2ec7d603b4ba',
  'matchbox' => '0.11.0',
  'helm' => '4.3.2',
  'otelcol' => '0.166.0',
  'otelcolchart' => '0.183.2',
  'kyverno' => '1.20.0',
  'kyvernochart' => '3.10.0',

  #kube-prometheus-stack
  'kube-prometheus-stackchart' => '93.9.0',
  'kube-state-metricsimage' => '2.20.0',
  'prometheus-operatorimage' => '0.95.2',
  'prometheusimage' => '3.16.0',
  'node-exporterimage' => '1.13.1',
  'kube-webhook-certgenimage' => '1.11.1',
  'prometheus-config-reloaderimage' => '0.95.2',

  # Site tools
  'protoc' => '29.3',
  'go' => '1.27.5',

  # WLED firmware version
  'wled' => '16.0.1',
}

node.default['labinator']['nodes'] = {
#  'swtich' => {
#    'ip' => '192.168.122.2',
#    'mac' => '00:28:72:00:07:02',
#  },
#  'boss' => {
#    'ip' => '192.168.122.3',
#    'mac' => '16:09:01:1a:f1:a1',
#    'installdisk' => '/dev/sda',
#    'vnc' => 5900,
#  },
  'c1' => {
    'role' => 'controlplane',
    'ip' => '192.168.122.20',
    'mac' => 'de:ad:be:ef:00:20',
    'installdisk' => '/dev/vda',
    'vnc' => 5910,
  },
  'c2' => {
    'role' => 'controlplane',
    'ip' => '192.168.122.21',
    'mac' => 'de:ad:be:ef:00:21',
    'installdisk' => '/dev/vda',
    'vnc' => 5911,
  },
  'c3' => {
    'role' => 'controlplane',
    'ip' => '192.168.122.22',
    'mac' => 'de:ad:be:ef:00:22',
    'installdisk' => '/dev/vda',
    'vnc' => 5912,
  },
  'w1' => {
    'role' => 'worker',
    'ip' => '192.168.122.30',
    'mac' => 'de:ad:be:ef:00:30',
    'installdisk' => '/dev/vda',
    'vnc' => 5915,
  },
  'w2' => {
    'role' => 'worker',
    'ip' => '192.168.122.31',
    'mac' => 'de:ad:be:ef:00:31',
    'installdisk' => '/dev/vda',
    'vnc' => 5916,
  },
  'w3' => {
    'role' => 'worker',
    'ip' => '192.168.122.32',
    'mac' => 'de:ad:be:ef:00:32',
    'installdisk' => '/dev/vda',
    'vnc' => 5917,
  },
}

# Apply some defaults for all node VMs
node['labinator']['nodes'].each do |nodename, n|
  if nodename.start_with?('c')
    node.default['labinator']['nodes'][nodename]['cpus'] = 2
    node.default['labinator']['nodes'][nodename]['mem'] = 2048
    node.default['labinator']['nodes'][nodename]['disk'] = 10
  else
    node.default['labinator']['nodes'][nodename]['cpus'] = 1
    node.default['labinator']['nodes'][nodename]['mem'] = 1536
    node.default['labinator']['nodes'][nodename]['disk'] = 10
  end
end