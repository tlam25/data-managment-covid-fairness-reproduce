# =============================================================================
# Stage 7 — Chạy toàn bộ phân tích thống kê của paper trên 3 bộ dữ liệu:
#   (A) "original"            : covid_fairness_results_final.csv của tác giả
#                               -> tái lập tính toán (computational reproducibility)
#   (B) "rebuilt_covariates"  : điểm FAIR gốc + biến phân loại dựng lại ở Stage 5
#   (C) "fuji_rerun"          : metadata gốc + điểm FAIR chấm lại bằng F-UJI 2.2.7
#                               ở Stage 6 (chỉ các URL chấm thành công)
# Đầu ra: outputs/<tag>/*.csv và outputs/<tag>/figures/*.png
# =============================================================================
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "utils.R"))
source(file.path(REPRO_DIR, "R", "analysis_lib.R"))

final <- read_final()

# (A)
say("Phân tích (A) original — N = ", nrow(final))
run_analysis(final, "original", "dữ liệu gốc của tác giả")

# (B)
reb_path <- file.path(OUT_DIR, "stage5", "rebuilt_covariates.csv")
if (file.exists(reb_path)) {
  reb <- read.csv(reb_path, stringsAsFactors = FALSE)
  cov_cols <- setdiff(intersect(names(reb), names(final)), "pmid")
  dfB <- final %>% select(-all_of(cov_cols)) %>% left_join(reb, by = "pmid")
  say("Phân tích (B) rebuilt_covariates")
  run_analysis(dfB, "rebuilt_covariates", "biến phân loại dựng lại")
} else say("Bỏ qua (B): chưa có outputs/stage5/rebuilt_covariates.csv")

# (C)
rr_path <- file.path(OUT_DIR, "fuji_rerun", "fuji_rerun_scores.csv")
if (file.exists(rr_path)) {
  rr <- read.csv(rr_path, stringsAsFactors = FALSE, check.names = FALSE)
  names(rr) <- make.names(names(rr))   # "R1.1" giữ nguyên, khớp read.csv mặc định
  ok <- rr %>% filter(status == "ok") %>% select(pmid, all_of(make.names(FAIR_COLS)))
  dfC <- final %>% select(-all_of(make.names(FAIR_COLS))) %>% inner_join(ok, by = "pmid")
  say("Phân tích (C) fuji_rerun — ", nrow(dfC), "/", nrow(final), " URL chấm thành công")
  if (nrow(dfC) > 0) run_analysis(dfC, "fuji_rerun", "F-UJI 2.2.7 chấm lại (12/2026)")
  writeLines(c(paste("n_target", nrow(final)), paste("n_ok", nrow(dfC)),
               paste("n_error", sum(rr$status != "ok")),
               paste("n_not_run", nrow(final) - nrow(rr))),
             file.path(OUT_DIR, "fuji_rerun", "coverage.txt"))
} else say("Bỏ qua (C): chưa có outputs/fuji_rerun/fuji_rerun_scores.csv (chạy R/06_fuji_assess.R)")
