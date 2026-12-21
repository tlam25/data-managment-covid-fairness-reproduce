#!/usr/bin/env bash
# =============================================================================
# setup/setup_fuji.sh — Cài F-UJI v2.2.7 (commit 2c04b79, 2023-05-23) cục bộ.
#   - Môi trường conda riêng: reproduce/.envs/fuji (Python 3.9; các dependency
#     được pin theo pyproject.toml của chính commit đó).
#   - Mã nguồn: reproduce/.tools/fuji @2c04b79, chạy bằng PYTHONPATH giống
#     Dockerfile của F-UJI ("python -m fuji_server -c .../server.ini").
#   - Cấu hình: GIỮ NGUYÊN fuji_server/config/server.ini mặc định của 2.2.7
#     (metrics_v0.5.yaml, port 1071, debug_mode = true, data_files_limit = 5,
#     rate_limit = 100 per minute) — đúng như S3/S5 Text của paper chỉ yêu cầu
#     sửa users.py. Tài khoản mặc định trong users.py: marvel / wonderwoman.
# Chạy từ thư mục reproduce/:  bash setup/setup_fuji.sh
# =============================================================================
set -euo pipefail
cd "$(dirname "$0")/.."
CONDA="${CONDA_EXE:-$(command -v conda || echo /opt/miniconda3/bin/conda)}"
ENV_DIR=".envs/fuji"
FUJI_DIR=".tools/fuji"
FUJI_COMMIT="2c04b79"

if [ ! -x "$ENV_DIR/bin/python" ]; then
  "$CONDA" create -y -q -p "$ENV_DIR" -c conda-forge --override-channels \
    python=3.9 pip "pyyaml=5.4.1"
fi
# pandas 1.3.5 không có wheel arm64/py3.9 trên PyPI -> lấy từ conda-forge
"$CONDA" install -y -q -p "$ENV_DIR" -c conda-forge --override-channels \
  "pandas=1.3.5" "numpy<1.23"

if [ ! -d "$FUJI_DIR/.git" ]; then
  git clone -q https://github.com/pangaea-data-publisher/fuji.git "$FUJI_DIR"
fi
git -C "$FUJI_DIR" fetch -q --all || true
git -C "$FUJI_DIR" checkout -q -f "$FUJI_COMMIT"
# Commit 2c04b79 (upstream) đổi import sang *_metadata nhưng quên thêm file
# tương ứng -> server không khởi động được. Patch 2 dòng trỏ về module có sẵn
# trong chính commit đó (fair_evaluator_persistent_identifier.py,
# fair_evaluator_unique_identifier.py); KHÔNG thay đổi logic chấm điểm.
git -C "$FUJI_DIR" apply "$(pwd)/setup/patches/fuji-2.2.7-fix-imports.patch"

"$ENV_DIR/bin/pip" install -q -r setup/fuji-2.2.7-requirements.txt

echo "F-UJI $(grep -m1 '^version' $FUJI_DIR/pyproject.toml) @ $(git -C $FUJI_DIR rev-parse --short HEAD)"
"$ENV_DIR/bin/pip" freeze > logs/fuji_pip_freeze.txt
echo "Đã ghi logs/fuji_pip_freeze.txt"
