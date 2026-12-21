# =============================================================================
# Stage 3 — Phát hiện chia sẻ dữ liệu bằng rtransparent (dùng oddpub)
#
# fairness_covid.R dòng 172–231:
#   filepath <- dir(pattern = glob2rx("PMC*.xml"))
#   results  <- rt_data_code_pmc_list(filepath, remove_ns = F, specificity = "low")
#   is_open_general <- filter(results, grepl("general-purpose repository", open_data_category))
# rtransparent @307ee83 + oddpub @58c46bc (xem setup/install_r_packages.R).
# rt_data_code_pmc_list xử lý từng bài độc lập -> chia lô + chạy song song
# (PSOCK) không làm thay đổi kết quả.
#
# Đầu ra: cache/rtransparent/<set>.csv ; outputs/stage3/stage3_summary.csv
# =============================================================================
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "utils.R"))
suppressPackageStartupMessages({ library(parallel) })

sets <- commandArgs(trailingOnly = TRUE)
if (!length(sets)) sets <- c("included", "sample")
n_cores <- as.integer(Sys.getenv("RT_WORKERS", max(1, detectCores() - 2)))
rt_dir <- file.path(CACHE_DIR, "rtransparent"); dir.create(rt_dir, showWarnings = FALSE)

run_batch <- function(files, rlib, remove_ns, specificity) {
  .libPaths(c(rlib, .libPaths()))
  suppressPackageStartupMessages(library(rtransparent))
  res <- tryCatch(rt_data_code_pmc_list(files, remove_ns = remove_ns, specificity = specificity),
                  error = function(e) NULL)
  if (is.null(res)) {   # lô lỗi -> chạy từng file để cô lập file hỏng
    res <- do.call(rbind, lapply(files, function(f) tryCatch(
      rt_data_code_pmc_list(f, remove_ns = remove_ns, specificity = specificity),
      error = function(e) data.frame(filename = f, is_success = FALSE))))
  }
  res <- as.data.frame(res)
  for (cc in names(res)) if (is.list(res[[cc]])) res[[cc]] <- vapply(res[[cc]],
    function(v) paste(unlist(v), collapse = "; "), character(1))
  res
}

summ <- list()
for (set in sets) {
  xml_dir <- file.path(CACHE_DIR, "xml", set)
  files <- dir(xml_dir, pattern = glob2rx("PMC*.xml"))   # như code gốc
  if (!length(files)) { say("[", set, "] chưa có XML — bỏ qua"); next }
  out_file <- file.path(rt_dir, paste0(set, ".csv"))
  say("[", set, "] rtransparent trên ", fmt_n(length(files)), " file, ", n_cores, " tiến trình")
  batches <- split(files, ceiling(seq_along(files) / RT_BATCH_SIZE))
  old_wd <- setwd(xml_dir)
  cl <- makePSOCKcluster(n_cores)
  t0 <- Sys.time()
  res <- parLapplyLB(cl, batches, run_batch, rlib = RLIB_DIR, remove_ns = RT_REMOVE_NS,
                     specificity = RT_SPECIFICITY)
  stopCluster(cl); setwd(old_wd)
  res <- bind_rows(lapply(res, function(d) mutate(d, across(everything(), as.character))))
  write.csv(res, out_file, row.names = FALSE)
  say("[", set, "] xong sau ", round(as.numeric(difftime(Sys.time(), t0, units = "mins")), 1), " phút")

  res <- res %>% mutate(is_success = as.logical(is_success),
                        is_open_data = as.logical(is_open_data),
                        is_general = grepl(GENERAL_PURPOSE_LABEL, open_data_category))
  n_ok <- sum(res$is_success %in% TRUE)
  n_open <- sum(res$is_open_data %in% TRUE)
  n_gen <- sum(res$is_general & res$is_open_data %in% TRUE)
  ci_open <- wilson_ci(n_open, n_ok); ci_gen <- wilson_ci(n_gen, n_open)
  ci_gen_all <- wilson_ci(n_gen, n_ok)
  summ[[set]] <- tibble::tibble(
    set = set, n_xml = length(files), n_parsed = n_ok,
    n_open_data = n_open, pct_open_data = 100 * n_open / n_ok,
    pct_open_lo = 100 * ci_open[1], pct_open_hi = 100 * ci_open[2],
    n_general = n_gen, pct_general_of_open = 100 * n_gen / n_open,
    pct_general_lo = 100 * ci_gen[1], pct_general_hi = 100 * ci_gen[2],
    pct_general_of_all = 100 * n_gen / n_ok,
    pct_general_all_lo = 100 * ci_gen_all[1], pct_general_all_hi = 100 * ci_gen_all[2])
}
if (length(summ)) {
  prev_f <- file.path(OUT_DIR, "stage3", "stage3_summary.csv")
  prev <- if (file.exists(prev_f)) read.csv(prev_f, stringsAsFactors = FALSE) else NULL
  s <- bind_rows(summ)
  if (!is.null(prev)) s <- bind_rows(prev %>% filter(!set %in% s$set), s)
  write_out(s, "stage3", "stage3_summary.csv")
  print(as.data.frame(s), digits = 4)
}
