# DDoS Detection & Mitigation System
## ONOS SDN Controller + XGBoost ML Model

---

## WHAT WAS BROKEN BEFORE

The "Simulate DDoS Attack" button did nothing because **`frontend/server.js`
was missing** from the project. `run.sh` tried to launch it, failed
silently, and port 3000 either didn't come up correctly or was serving
something inconsistent — so clicks against the backend never got anywhere
useful. That file has been added back, along with a few path fixes
(`setup.sh`/`run.sh` now use absolute paths instead of assuming
`~/ddos-project`, so they work no matter where you unzip this).

---

## TWO MODES

### 1. Simulated mode (default — works immediately, no ONOS/Mininet needed)
Everything (topology, traffic, flow blocking) is simulated in Python, with
a real XGBoost model doing real classification on synthetic flow features.
Good for demoing the ML detection logic and UI without needing a VM/ONOS
setup running.

### 2. Real mode — actual ONOS controller + Mininet 15-node network
For your VMware Ubuntu + ONOS setup, use the new `mininet/topology.py` and
`backend/onos_client.py` to have the backend push **real OpenFlow flow
rules** to a **real ONOS controller** controlling a **real 15-node Mininet
network**, instead of just simulating it.

```bash
# Terminal 1: start ONOS (adjust path to your ONOS install)
onos-karaf clean

# Terminal 2: bring up the 15-node Mininet topology, pointed at ONOS
sudo python3 mininet/topology.py --onos-ip 127.0.0.1

# Terminal 3: run the backend in real-ONOS mode
export USE_REAL_ONOS=1
bash run.sh
```

In real mode, when the ML model flags an attacker IP, the backend calls
`onos_client.block_src_ip()`, which installs an actual drop flow rule on
the relevant ONOS device via the ONOS REST API
(`POST /onos/v1/flows/{deviceId}`). You can verify the rule landed by
checking the ONOS GUI (`http://<onos-ip>:8181/onos/ui`) or:
```bash
curl -u onos:rocks http://127.0.0.1:8181/onos/v1/flows
```

If ONOS isn't reachable, the backend logs a warning and falls back to the
simulated rule list so the dashboard doesn't break.

> Note: `SWITCH_DPID` in `backend/onos_client.py` assumes Mininet assigns
> switches DPIDs 1–8 in the order they're created in `topology.py`. If your
> ONOS device IDs differ (check `curl -u onos:rocks
> http://127.0.0.1:8181/onos/v1/devices`), update that mapping.

---

## ONE-TIME SETUP
```bash
cd ddos-project
bash setup.sh
```

## START THE SYSTEM (simulated mode, every time)
```bash
bash run.sh
```
Then open: **http://localhost:3000** (or `http://<vm-ip>:3000` if accessing
from outside the VM — the dashboard auto-detects the right backend address).

---

## HOW TO USE
1. Open the dashboard in your browser
2. Watch the live traffic graphs and flow table
3. Click **"⚡ Simulate DDoS Attack"**
4. Watch for 10 seconds:
   - Red traffic spike in the graph
   - XGBoost classifies attack flows
   - Flow rules get applied (simulated, or real ONOS rules in real mode)
   - Alerts appear in the security panel
5. Click **"↺ Reset"** to clear and start again

---

## PROJECT STRUCTURE
```
ddos-project/
├── setup.sh
├── run.sh
├── requirements.txt
├── backend/
│   ├── app.py            # Flask backend, ML classification, SSE stream
│   └── onos_client.py     # Real ONOS REST API integration (optional)
├── ml_model/
│   └── train_model.py     # XGBoost training script
├── mininet/
│   └── topology.py        # 15-node Mininet topology for real ONOS mode
└── frontend/
    ├── server.js           # Static file server (port 3000) — was missing!
    └── public/
        └── index.html      # Dashboard UI
```

---

## SDN BASICS (for beginners)
- **SDN** = You control the network with software, not physical routers
- **ONOS** = A real SDN controller
- **Mininet** = Creates a virtual network of switches/hosts for testing
- **Flow** = A stream of packets from one IP to another
- **DDoS** = Attacker floods your server with fake traffic
- **XGBoost** = Machine learning model that spots attack patterns

---

## ML MODEL FEATURES (12 features)
1. packets_per_second   — DDoS: 8000+, Normal: 50
2. avg_packet_size      — DDoS: 64 bytes, Normal: 512 bytes
3. flow_duration        — DDoS: very short bursts
4. bytes_per_second     — DDoS: 512,000+, Normal: 25,000
5. syn_ratio            — DDoS: 0.9 (SYN flood), Normal: 0.1
6. fin_ratio            — DDoS: near 0 (no handshake completion)
7. unique_src_ips       — DDoS: 1-4 (spoofed), Normal: 50+
8. icmp_ratio           — DDoS: high (ICMP flood)
9. entropy_dst_port     — DDoS: high (same port attacked)
10. inter_arrival_time  — DDoS: 0.1ms, Normal: 100ms
11. rst_ratio           — RST packet percentage
12. urg_ratio           — URG flag percentage

---

## STOP THE SYSTEM
Press Ctrl+C in the terminal running `run.sh`.

## TROUBLESHOOTING
- **Button does nothing**: open browser dev tools (F12) → Console/Network
  tab, click the button, and check for errors. Most common cause is the
  backend not running — check the terminal for `[Backend] Starting...`.
- **"Backend not running!" alert**: confirm `curl http://localhost:5000/api/health`
  returns JSON. If not, check the backend terminal output for a Python error.
- **CORS errors in console**: make sure you're accessing the dashboard via
  `http://localhost:3000` (served by `frontend/server.js`), not by opening
  `index.html` directly as a `file://` URL.
