#!/bin/bash
set -e

# Update system
apt-get update

# Enable ICMP responses (ping)
echo 'net.ipv4.icmp_echo_ignore_all = 0' >> /etc/sysctl.conf
sysctl -p

# Target server is ready - no additional services needed for basic ping latency measurement