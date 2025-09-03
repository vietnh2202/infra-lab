#!/bin/bash
set -e

TARGET_IP=$1

# Install dependencies
apt-get update
apt-get install -y python3 python3-pip git

# Clone app files
cd /opt
git clone https://github.com/YOUR_USERNAME/infra-lab.git
cd infra-lab/app

# Install Python dependencies
pip3 install -r requirements.txt

# Create systemd service
cat > /etc/systemd/system/latency-monitor.service << EOF
[Unit]
Description=Latency Monitor Service
After=network.target

[Service]
Type=simple
User=root
WorkingDirectory=/opt/infra-lab/app
Environment=TARGET_IP=$TARGET_IP
ExecStart=/usr/bin/python3 /opt/infra-lab/app/monitor.py
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

# Enable and start service
systemctl daemon-reload
systemctl enable latency-monitor
systemctl start latency-monitor