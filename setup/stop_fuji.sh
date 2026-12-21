#!/usr/bin/env bash
# Dừng các instance F-UJI do setup/start_fuji.sh khởi động (theo file PID).
cd "$(dirname "$0")/.."
for f in logs/fuji_server*.pid; do
  [ -f "$f" ] || continue
  pid="$(cat "$f")"
  pkill -P "$pid" 2>/dev/null || true          # tiến trình python con của nohup
  if kill "$pid" 2>/dev/null; then echo "Đã dừng PID $pid ($f)"; fi
  rm -f "$f"
done
# dự phòng: các fuji_server chạy từ cấu hình của thư mục này
pkill -f "fuji_server -c $(pwd)/.tools/fuji_configs/" 2>/dev/null || true
