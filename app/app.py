from flask import Flask, jsonify
import subprocess
import time
import threading
import os
from datetime import datetime

app = Flask(__name__)

# Global variable to store latest latency
latest_latency = {"latency_ms": None, "timestamp": None, "status": "initializing"}

def ping_target(target_ip):
    """Measure latency using ping"""
    global latest_latency
    while True:
        try:
            result = subprocess.run(
                ['ping', '-c', '1', '-W', '2', target_ip],
                capture_output=True, text=True, timeout=5
            )
            
            if result.returncode == 0:
                # Extract latency from ping output
                for line in result.stdout.split('\n'):
                    if 'time=' in line:
                        latency_str = line.split('time=')[1].split(' ')[0]
                        latency_ms = float(latency_str)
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
        
        time.sleep(5)  # Measure every 5 seconds

@app.route('/metrics')
def metrics():
    return jsonify(latest_latency)

@app.route('/health')
def health():
    return jsonify({"status": "healthy"})

if __name__ == '__main__':
    # Get target IP from environment or use default
    target_ip = os.environ.get('TARGET_IP', '8.8.8.8')
    
    # Start background ping thread
    ping_thread = threading.Thread(target=ping_target, args=(target_ip,), daemon=True)
    ping_thread.start()
    
    print(f"Starting latency monitor for target: {target_ip}")
    print("Access metrics at: http://localhost:5000/metrics")
    
    # Start Flask app
    app.run(host='0.0.0.0', port=5000, debug=True)