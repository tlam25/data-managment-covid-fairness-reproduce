# =============================================================================
# R/utils.R — hàm dùng chung cho mọi stage. Mỗi script source file này trước.
# =============================================================================
local({
  # Xác định thư mục reproduce/ dù script được gọi từ đâu
  args <- commandArgs(trailingOnly = FALSE)
  f <- sub("^--file=", "", args[grepl("^--file=", args)])
  repro <- if (length(f)) normalizePath(file.path(dirname(f[1]), "..")) else normalizePath(".")
  if (!file.exists(file.path(repro, "config.R"))) repro <- normalizePath(".")
  Sys.setenv(REPRO_DIR = repro)
})
source(file.path(Sys.getenv("REPRO_DIR"), "config.R"))
if (dir.exists(RLIB_DIR)) .libPaths(c(RLIB_DIR, .libPaths()))

suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(stringr)
})
for (d in c(CACHE_DIR, OUT_DIR, LOG_DIR)) dir.create(d, showWarnings = FALSE, recursive = TRUE)

say <- function(...) message(format(Sys.time(), "[%H:%M:%S] "), ...)

# Đọc dataset cuối của tác giả đúng như qmd gốc: read.csv() mặc định
# (check.names = TRUE -> cột đầu tên "X", "R1.1" giữ nguyên).
read_final <- function(path = FINAL_CSV) {
  read.csv(path, stringsAsFactors = FALSE)
}

# Khoảng tin cậy Wilson 95% cho tỉ lệ
wilson_ci <- function(x, n, conf = 0.95) {
  if (n == 0) return(c(NA_real_, NA_real_))
  z <- qnorm(1 - (1 - conf) / 2); p <- x / n
  den <- 1 + z^2 / n
  ctr <- (p + z^2 / (2 * n)) / den
  half <- z * sqrt(p * (1 - p) / n + z^2 / (4 * n^2)) / den
  c(ctr - half, ctr + half)
}

fmt_n   <- function(x) formatC(x, format = "d", big.mark = ",")
fmt_pct <- function(x, d = 1) sprintf(paste0("%.", d, "f%%"), 100 * x)
fmt_msd <- function(m, s, d = 2) sprintf(paste0("%.", d, "f (%.", d, "f)"), m, s)

write_out <- function(df, ..., dir = OUT_DIR) {
  path <- file.path(dir, ...)
  dir.create(dirname(path), showWarnings = FALSE, recursive = TRUE)
  write.csv(df, path, row.names = FALSE, na = "")
  invisible(path)
}

# Chuẩn hoá URL để so khớp (bỏ scheme, www., dấu / cuối, fragment, chữ thường)
norm_url <- function(u) {
  u <- tolower(trimws(u))
  u <- sub("#.*$", "", u)
  u <- sub("^(https?|ftps?)://", "", u)
  u <- sub("^(dx\\.)?doi\\.org/", "doi:", u)
  u <- sub("^www\\.", "", u)
  u <- sub("[/.,;)]+$", "", u)
  u
}
