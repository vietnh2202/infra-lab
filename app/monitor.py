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