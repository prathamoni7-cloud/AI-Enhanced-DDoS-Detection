#!/bin/bash
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'; NC='\033[0m'
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo -e "${BLUE}"
echo "╔══════════════════════════════════════════════════════════╗"
echo "║        DDoS Detection & Mitigation System                ║"
echo "╚══════════════════════════════════════════════════════════╝${NC}"

pkill -f "python3 backend/app.py" 2>/dev/null; pkill -f "node frontend/server.js" 2>/dev/null; sleep 1

if [ ! -f ml_model/ddos_model.pkl ]; then
  echo -e "${YELLOW}[!] Model not found — running setup.sh first...${NC}"
  bash setup.sh
fi

echo -e "${GREEN}[✓] Starting backend (port 5000)...${NC}"
# To use a REAL ONOS controller + Mininet instead of the simulation,
# run `export USE_REAL_ONOS=1` before this script (see mininet/topology.py).
(cd backend && python3 app.py) &
BACKEND_PID=$!
sleep 2

echo -e "${GREEN}[✓] Starting frontend (port 3000)...${NC}"
(cd frontend && node server.js) &
FRONTEND_PID=$!

echo -e "${BLUE}"
echo "╔══════════════════════════════════════════════════════════╗"
echo "║  Open browser: http://localhost:3000                     ║"
echo "║  Press Ctrl+C to stop                                    ║"
echo "╚══════════════════════════════════════════════════════════╝${NC}"

trap "kill $BACKEND_PID $FRONTEND_PID 2>/dev/null; echo 'Stopped.'" EXIT
wait
