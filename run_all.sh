#!/usr/bin/env bash
# =============================================================================
# run_all.sh — chạy toàn bộ pipeline tái lập theo đúng thứ tự.
#
#   bash run_all.sh            # chạy tất cả (cài đặt + 8 stage)
#   bash run_all.sh analysis   # chỉ tái lập tính toán (Stage 5, 7, 8) — vài phút,
#                              #   chỉ cần dữ liệu OSF, không cần Internet
#
# Thời gian ước tính (máy 8 nhân, mạng ổn định, 12/2026):
#   setup ~10 phút | Stage 1 ~75 phút | Stage 2 ~50 + 25 phút | Stage 3 ~20 phút
#   Stage 4 ~1 phút | Stage 6 (F-UJI, 6.180 URL) ~4–6 giờ | Stage 7–8 ~1 phút
# Mọi stage đều resume được: chạy lại lệnh sẽ bỏ qua phần đã có trong cache/.
# =============================================================================
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p logs

run() {  # run <log-name> <Rscript args...>
  local log="logs/$1.log"; shift
  echo "[$(date +%H:%M:%S)] Rscript $*  (log: $log)"
  Rscript "$@" 2>&1 | tee "$log"
}

if [[ "${1:-all}" == "analysis" ]]; then
  [[ -d .Rlib ]] || Rscript setup/install_r_packages.R 2>&1 | tee logs/setup_r.log
  run 05_build_covariates R/05_build_covariates.R
  run 07_analysis         R/07_analysis.R
  run 08_compare          R/08_compare.R
  run 09_new_insights     R/09_new_insights.R
  exit 0
fi

# ---- 0. Cài đặt môi trường (gói R pin version + F-UJI 2.2.7) ------------------
[[ -d .Rlib ]]       || Rscript setup/install_r_packages.R 2>&1 | tee logs/setup_r.log
[[ -d .envs/fuji ]]  || bash setup/setup_fuji.sh

# ---- 1. Europe PMC ∩ LitCovid --------------------------------------------------
run 01_epmc_litcovid R/01_epmc_litcovid.R

# ---- 2. Tải full-text XML qua PMC OAI-PMH --------------------------------------
run 02_download_included R/02_download_xml.R included
run 02_download_sample   R/02_download_xml.R sample

# ---- 3. rtransparent (oddpub) — phát hiện chia sẻ dữ liệu ----------------------
run 03_rtransparent R/03_rtransparent.R included sample

# ---- 4. Trích xuất URL repository ---------------------------------------------
run 04_extract_urls R/04_extract_urls.R

# ---- 5. Dựng lại biến phân loại (L·OVE, pubType, SCImago) -----------------------
run 05_build_covariates R/05_build_covariates.R

# ---- 6. F-UJI 2.2.7 chấm lại 6.180 URL -----------------------------------------
bash setup/start_fuji.sh 4
trap 'bash setup/stop_fuji.sh' EXIT
FUJI_TARGET=${FUJI_TARGET:-all} FUJI_PER_REPO=${FUJI_PER_REPO:-2} \
FUJI_REPO_CAPS=${FUJI_REPO_CAPS:-zenodo=6,dryad=3} \
  run 06_fuji_assess R/06_fuji_assess.R
# Chẩn đoán HTTP nhẹ nhàng (chạy SAU F-UJI để không gây rate-limit lẫn nhau)
run 06b_url_diagnostics R/06b_url_diagnostics.R   # mẫu 40 URL/repository, tuần tự

# ---- 7–8. Phân tích + bảng so sánh ---------------------------------------------
run 07_analysis R/07_analysis.R
run 08_compare  R/08_compare.R
run 09_new_insights R/09_new_insights.R
echo "Xong. Xem outputs/comparison/COMPARISON.md"
