#!/usr/bin/env bash
# =============================================================================
# setup/start_fuji.sh [N]  — Khởi động N instance F-UJI v2.2.7 (mặc định N=1)
# trên các cổng 1071, 1072, ... (chạy nền). Mỗi instance dùng một bản sao
# server.ini MẶC ĐỊNH của F-UJI 2.2.7, chỉ khác `service_port`. Waitress của
# mỗi instance phục vụ 4 luồng -> N instance = 4N request song song.
# Log: logs/fuji_server_<port>.log ; PID: logs/fuji_server_<port>.pid
# Dừng tất cả: bash setup/stop_fuji.sh
# =============================================================================
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT="$(pwd)"
N="${1:-1}"
FUJI_DIR="$ROOT/.tools/fuji"
PY="$ROOT/.envs/fuji/bin/python"
CONF_DIR="$ROOT/.tools/fuji_configs"
mkdir -p "$CONF_DIR" "$ROOT/logs"

for i in $(seq 0 $((N - 1))); do
  PORT=$((1071 + i))
  if curl -s -o /dev/null --max-time 3 "http://localhost:$PORT/fuji/api/v1/ui/"; then
    echo "Cổng $PORT: F-UJI đã chạy sẵn."; continue
  fi
  INI="$CONF_DIR/server_$PORT.ini"
  sed "s/^service_port = .*/service_port = $PORT/" \
    "$FUJI_DIR/fuji_server/config/server.ini" > "$INI"
  ( cd "$FUJI_DIR" && PYTHONPATH="$FUJI_DIR" nohup "$PY" -m fuji_server -c "$INI" \
      > "$ROOT/logs/fuji_server_$PORT.log" 2>&1 & echo $! > "$ROOT/logs/fuji_server_$PORT.pid" )
  sleep 3   # tránh các instance cùng ghi cache re3data một lúc
done

for i in $(seq 0 $((N - 1))); do
  PORT=$((1071 + i)); ok=0
  for _ in $(seq 1 120); do
    if curl -s -o /dev/null --max-time 3 "http://localhost:$PORT/fuji/api/v1/ui/"; then ok=1; break; fi
    sleep 2
  done
  if [ "$ok" = 1 ]; then echo "Cổng $PORT: sẵn sàng.";
  else echo "Cổng $PORT: KHÔNG khởi động được (xem logs/fuji_server_$PORT.log)" >&2; exit 1; fi
done
