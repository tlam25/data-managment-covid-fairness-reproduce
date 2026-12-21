# =============================================================================
# setup/install_r_packages.R
# Cài các gói R cần cho pipeline vào thư viện cục bộ reproduce/.Rlib
# (không đụng tới thư viện R hệ thống). Các gói GitHub được pin đúng commit
# tương ứng thời điểm tác giả chạy (xem PKG_PINS trong config.R).
#
# Chạy:  Rscript setup/install_r_packages.R      (từ thư mục reproduce/)
# =============================================================================
Sys.setenv(REPRO_DIR = normalizePath("."))
source("config.R")

dir.create(RLIB_DIR, showWarnings = FALSE, recursive = TRUE)
.libPaths(c(RLIB_DIR, .libPaths()))
options(repos = c(CRAN = "https://cloud.r-project.org"))

# Gói CRAN: phụ thuộc của rtransparent/oddpub + phân tích/hình
cran_pkgs <- c(
  # phụ thuộc rtransparent @307ee83 & oddpub @58c46bc
  "dplyr", "magrittr", "purrr", "readr", "rlang", "stringr", "tibble",
  "tidyselect", "tokenizers", "utf8", "xml2", "foreach", "doParallel",
  "pdftools",
  # pipeline & phân tích
  "httr", "jsonlite", "tidyr", "ggplot2", "patchwork", "data.table", "curl"
)
need <- cran_pkgs[!vapply(cran_pkgs, requireNamespace, logical(1), quietly = TRUE)]
if (length(need)) {
  message("Cài từ CRAN: ", paste(need, collapse = ", "))
  install.packages(need, lib = RLIB_DIR, type = "binary")
}

# Gói GitHub — git clone đúng commit rồi R CMD INSTALL (tránh GitHub API)
tools_dir <- file.path(REPRO_DIR, ".tools")
dir.create(tools_dir, showWarnings = FALSE)
install_pinned <- function(name, repo, commit) {
  dest <- file.path(tools_dir, name)
  if (!dir.exists(dest)) {
    system2("git", c("clone", "-q", repo, shQuote(dest)))
  }
  system2("git", c("-C", shQuote(dest), "fetch", "-q", "--all"))
  system2("git", c("-C", shQuote(dest), "checkout", "-q", commit))
  installed_commit <- tryCatch(
    utils::packageDescription(name, lib.loc = RLIB_DIR)$PinnedCommit,
    error = function(e) NULL
  )
  if (identical(installed_commit, commit)) {
    message(name, " @", commit, " đã được cài.")
    return(invisible())
  }
  # ghi commit vào DESCRIPTION để kiểm tra lại về sau
  desc_file <- file.path(dest, "DESCRIPTION")
  desc <- readLines(desc_file)
  desc <- desc[!grepl("^PinnedCommit:", desc) & nzchar(trimws(desc))]
  writeLines(c(desc, paste0("PinnedCommit: ", commit)), desc_file)
  message("Cài ", name, " @", commit)
  # oddpub có .Rprofile kích hoạt renv -> bỏ qua profile khi build
  old <- Sys.getenv("R_PROFILE_USER", unset = NA)
  Sys.setenv(R_PROFILE_USER = file.path(tempdir(), "no_profile.R"))
  on.exit(if (is.na(old)) Sys.unsetenv("R_PROFILE_USER") else
    Sys.setenv(R_PROFILE_USER = old), add = TRUE)
  install.packages(dest, repos = NULL, type = "source", lib = RLIB_DIR,
                   INSTALL_opts = "--no-test-load")
  system2("git", c("-C", shQuote(dest), "checkout", "-q", "--", "DESCRIPTION"))
}
# oddpub phải cài trước rtransparent
install_pinned("oddpub", PKG_PINS$oddpub$repo, PKG_PINS$oddpub$commit)
install_pinned("rtransparent", PKG_PINS$rtransparent$repo, PKG_PINS$rtransparent$commit)

# Ghi lại môi trường
suppressMessages({library(rtransparent); library(oddpub)})
sink(file.path(LOG_DIR, "sessionInfo_setup.txt"))
cat("oddpub commit:", PKG_PINS$oddpub$commit, " version:",
    as.character(packageVersion("oddpub")), "\n")
cat("rtransparent commit:", PKG_PINS$rtransparent$commit, " version:",
    as.character(packageVersion("rtransparent")), "\n\n")
print(sessionInfo())
sink()
message("Xong. Xem logs/sessionInfo_setup.txt")
