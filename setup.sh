#!/bin/bash
GREEN='\033[0;32m'; BLUE='\033[0;34m'; RED='\033[0;31m'; NC='\033[0m'
set -e
echo -e "${BLUE}[*] Setting up DDoS Detection System...${NC}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

sudo apt-get update -qq 2>/dev/null || true
sudo apt-get install -y python3 python3-pip nodejs 2>/dev/null || true

pip3 install -r requirements.txt --break-system-packages -q \
  || pip3 install -r requirements.txt -q

echo -e "${BLUE}[*] Training XGBoost model...${NC}"
python3 ml_model/train_model.py

if [ -f ml_model/ddos_model.pkl ]; then
  echo -e "${GREEN}[✓] Setup complete! Run: bash run.sh${NC}"
else
  echo -e "${RED}[!] Model training did not produce ml_model/ddos_model.pkl — check errors above.${NC}"
  exit 1
fi
