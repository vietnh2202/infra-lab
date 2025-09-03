#!/bin/bash
set -e

# Install dependencies
apt-get update
apt-get install -y python3 python3-pip

# Create app directory
mkdir -p /opt/latency-monitor
cd /opt/latency-monitor

# Create the latency monitoring app
cat > monitor.py << 'EOF'
from flask import Flask, jsonify
import subprocess
import time
import threading
import os
from datetime import datetime

app = Flask(__name__)
latest_latency = {"latency_ms": None, "timestamp": None, "status": "initializing"}

def ping_target(target_ip):
    global latest_latency
    while True:
        try:
            result = subprocess.run(
                ['ping', '-c', '1', '-W', '2', target_ip],
                capture_output=True, text=True, timeout=5
            )
            
            if result.returncode == 0:
                for line in result.stdout.split('\n'):
                    if 'time=' in line:
                        latency_ms = float(line.split('time=')[1].split(' ')[0])
                        latest_latency = {
                            "latency_ms": latency_ms,
                            "timestamp": datetime.utcnow().isoformat(),
                            "status": "ok"
                        }
                        break
            else:
                latest_latency = {
                    "latency_ms": None,
                    "timestamp": datetime.utcnow().isoformat(),
                    "status": "unreachable"
                }
        except Exception as e:
            latest_latency = {
                "latency_ms": None,
                "timestamp": datetime.utcnow().isoformat(),
                "status": f"error: {str(e)}"
            }
        time.sleep(5)

@app.route('/metrics')
def metrics():
    return jsonify(latest_latency)

@app.route('/health')
def health():
    return jsonify({"status": "healthy"})

if __name__ == '__main__':
    target_ip = os.environ.get('TARGET_IP', '127.0.0.1')
    threading.Thread(target=ping_target, args=(target_ip,), daemon=True).start()
    app.run(host='0.0.0.0', port=5000)
EOF

# Install Flask
pip3 install flask

# Create systemd service
cat > /etc/systemd/system/latency-monitor.service << EOF
[Unit]
Description=Latency Monitor Service
After=network.target

[Service]
Type=simple
User=root
WorkingDirectory=/opt/latency-monitor
Environment=TARGET_IP=${target_ip}
ExecStart=/usr/bin/python3 /opt/latency-monitor/monitor.py
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

# Enable and start service
systemctl daemon-reload
systemctl enable latency-monitor
systemctl start latency-monitor