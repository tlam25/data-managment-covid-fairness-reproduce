# =============================================================================
# Stage 6 — Đánh giá lại FAIRness của các URL dữ liệu bằng F-UJI v2.2.7
#
# Paper (mục "FAIRness assessment") + fairness_covid.R dòng 584–609:
#   for each URL:
#     repo <- if (startsWith(url, "http")) url else paste0("https://", url)
#     var.body <- Body$new(repo)                       # rfuji
#     result <- FAIRObjectApi$new()$AssessById(body)    # POST /fuji/api/v1/evaluate
#     scores <- result$summary$score_earned             # 17 điểm: A, A1, F, ... R1.3
# rfuji::Body$toJSON() chỉ đưa các trường khác NULL -> body = {"object_identifier": repo}.
# Ở đây gửi ĐÚNG request đó bằng gói curl (rfuji chỉ là client sinh tự động
# cho cùng endpoint), song song qua nhiều instance F-UJI để rút ngắn thời gian.
#
# Đầu vào : FINAL_CSV (cột data_url — URL đã được tác giả sàng lọc thủ công)
# Đầu ra  : cache/fuji/fuji_results.csv     (1 dòng/URL; resume được)
#           cache/fuji/fuji_metrics.csv     (điểm từng metric FsF-*, dạng dài)
#           outputs/fuji_rerun/fuji_rerun_scores.csv
# Cách chạy: bash setup/start_fuji.sh 4 && Rscript R/06_fuji_assess.R
#   Biến môi trường: FUJI_TARGET=all|<số URL mẫu phân tầng>, FUJI_PORTS=4,
#                    FUJI_PER_PORT=4, FUJI_PER_REPO=2, FUJI_REPO_CAPS="zenodo=4",
#                    FUJI_RETRY_ERRORS=1,
#                    FUJI_REDO_WINDOW="<ISO từ>/<ISO đến>" (xoá & chấm lại các URL
#                    đã chấm trong khoảng thời gian bị ảnh hưởng, vd. bị rate-limit)
# Tải lên mỗi repository được giới hạn FUJI_PER_REPO request đồng thời và hàng đợi
# được xen kẽ giữa các repository: tác giả chạy TUẦN TỰ (1 URL/lần), nên chạy dồn
# nhiều request vào cùng một host (GitHub, OSF...) sẽ bị rate-limit và làm sai điểm.
# =============================================================================
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "utils.R"))
suppressPackageStartupMessages({ library(curl); library(jsonlite) })

n_ports   <- as.integer(Sys.getenv("FUJI_PORTS", "4"))
per_port  <- as.integer(Sys.getenv("FUJI_PER_PORT", "4"))   # = số luồng waitress
retry_err <- Sys.getenv("FUJI_RETRY_ERRORS", "1") == "1"
per_repo  <- as.integer(Sys.getenv("FUJI_PER_REPO", "2"))
# Ghi đè giới hạn cho từng repository, vd. FUJI_REPO_CAPS="zenodo=4,dryad=3".
# URL dạng DOI chủ yếu chờ doi.org/DataCite (~9 s/lần) nên có thể nới hơn GitHub/OSF.
repo_caps <- local({
  x <- Sys.getenv("FUJI_REPO_CAPS", "")
  if (!nzchar(x)) return(integer(0))
  kv <- strsplit(strsplit(x, ",")[[1]], "=")
  setNames(as.integer(vapply(kv, `[`, "", 2)), trimws(vapply(kv, `[`, "", 1)))
})
cap_of <- function(r) if (!is.na(r) && r %in% names(repo_caps)) repo_caps[[r]] else per_repo
redo_win  <- Sys.getenv("FUJI_REDO_WINDOW", "")
ports     <- FUJI_PORT + seq_len(n_ports) - 1L

fuji_dir <- file.path(CACHE_DIR, "fuji")
dir.create(fuji_dir, showWarnings = FALSE, recursive = TRUE)
res_file    <- file.path(fuji_dir, "fuji_results.csv")
metric_file <- file.path(fuji_dir, "fuji_metrics.csv")

# ---- Danh sách URL --------------------------------------------------------------
final <- read_final()
targets <- final %>% select(pmid, data_url) %>% distinct(pmid, .keep_all = TRUE)

repo_of <- function(u) {
  out <- rep(NA_character_, length(u))
  for (nm in names(REPOSITORY_RULES)) {
    hit <- is.na(out) & grepl(REPOSITORY_RULES[[nm]], u)
    out[hit] <- nm
  }
  ifelse(is.na(out), "other", out)
}
if (FUJI_TARGET != "all") {
  # mẫu phân tầng theo repository (tỉ lệ thuận, mỗi tầng >= 1)
  n_target <- as.integer(FUJI_TARGET)
  set.seed(FUJI_SAMPLE_SEED)
  targets <- targets %>% mutate(stratum = repo_of(data_url)) %>%
    group_by(stratum) %>%
    group_modify(~ slice_sample(.x, n = max(1, round(nrow(.x) * n_target / nrow(targets))))) %>%
    ungroup() %>% select(pmid, data_url)
}

done <- if (file.exists(res_file)) read.csv(res_file, stringsAsFactors = FALSE, check.names = FALSE) else NULL
if (!is.null(done) && nzchar(redo_win)) {
  w <- strsplit(redo_win, "/", fixed = TRUE)[[1]]
  drop <- done$timestamp >= w[1] & done$timestamp <= w[2]
  say("FUJI_REDO_WINDOW: xoá ", sum(drop), " kết quả chấm trong ", redo_win, " để chấm lại")
  done <- done[!drop, ]
  write.csv(done, res_file, row.names = FALSE, na = "")
}
if (!is.null(done) && nrow(done)) {
  keep_status <- if (retry_err) "ok" else c("ok", "error")
  finished <- done$pmid[done$status %in% keep_status]
  todo <- targets %>% filter(!pmid %in% finished)
  if (retry_err) {
    # bỏ các dòng lỗi cũ, sẽ chạy lại
    done <- done %>% filter(status == "ok")
    write.csv(done, res_file, row.names = FALSE, na = "")
  }
} else {
  todo <- targets
}
# xoá điểm-từng-metric của các URL sẽ chấm (lại) để không bị trùng
if (file.exists(metric_file) && nrow(todo)) {
  mf <- read.csv(metric_file, stringsAsFactors = FALSE)
  mf <- mf[!mf$pmid %in% todo$pmid, ]
  write.csv(mf, metric_file, row.names = FALSE, na = "")
}
# hàng đợi xen kẽ giữa các repository (round-robin)
todo <- todo %>% mutate(repo = repo_of(data_url)) %>% group_by(repo) %>%
  mutate(k = row_number()) %>% ungroup() %>% arrange(k, repo) %>% select(-k)
say("Tổng URL: ", nrow(targets), " | đã xong: ", nrow(targets) - nrow(todo),
    " | cần chạy: ", nrow(todo), " | song song: ", n_ports, " cổng x ", per_port, ", tối đa ", per_repo, "/repository",
    if (length(repo_caps)) paste0(" (riêng: ", paste(names(repo_caps), repo_caps, sep = "=", collapse = ", "), ")") else "")

res_cols <- c("pmid", "data_url", "request_url", "port", "status", "http_status",
              "elapsed_s", "timestamp", "software_version", "metric_version",
              FAIR_COLS, paste0("total_", FAIR_COLS), "error")
if (!file.exists(res_file)) {
  write.table(t(res_cols), res_file, sep = ",", row.names = FALSE, col.names = FALSE)
}
if (!file.exists(metric_file)) {
  write.table(t(c("pmid", "metric_identifier", "earned", "total", "test_status")),
              metric_file, sep = ",", row.names = FALSE, col.names = FALSE)
}

append_row <- function(row) {
  row <- row[res_cols]
  row[vapply(row, is.null, logical(1))] <- NA
  df <- as.data.frame(lapply(row, function(x) if (length(x)) x[1] else NA),
                      stringsAsFactors = FALSE, check.names = FALSE)
  write.table(df, res_file, sep = ",", append = TRUE, row.names = FALSE,
              col.names = FALSE, qmethod = "double", na = "")
}

# ---- Lập lịch: slot trống trên mỗi cổng + giới hạn đồng thời theo repository ----
queue <- seq_len(nrow(todo))
n_done <- 0L
n_total <- length(queue)
t0 <- Sys.time()
pool <- new_pool(total_con = n_ports * per_port, host_con = n_ports * per_port,
                 multiplex = FALSE)
free_slots <- rep(ports, each = per_port)
inflight <- list()
fill <- function() {
  while (length(free_slots) && length(queue)) {
    busy <- unlist(inflight)
    ok <- vapply(todo$repo[queue], function(r) sum(busy == r) < cap_of(r), logical(1))
    if (!any(ok)) break
    j <- which(ok)[1]; i <- queue[j]; queue <<- queue[-j]
    port <- free_slots[1]; free_slots <<- free_slots[-1]
    submit(i, port)
  }
}
submit <- function(i, port) {
  key <- as.character(todo$pmid[i])
  inflight[[key]] <<- todo$repo[i]
  url <- todo$data_url[i]
  req_url <- if (startsWith(url, "http")) url else paste0("https://", url)
  started <- Sys.time()
  h <- new_handle(url = sprintf("http://%s:%d/fuji/api/v1/evaluate", FUJI_HOST, port),
                  post = TRUE,
                  postfields = as.character(toJSON(list(object_identifier = req_url),
                                                   auto_unbox = TRUE)),
                  httpauth = 1L, userpwd = paste0(FUJI_USER, ":", FUJI_PASS),
                  timeout = FUJI_TIMEOUT)
  handle_setheaders(h, "Content-Type" = "application/json",
                    "Accept" = "application/json")
  base <- list(pmid = todo$pmid[i], data_url = url, request_url = req_url,
               port = port, timestamp = format(Sys.time(), "%Y-%m-%dT%H:%M:%S"))
  finish <- function(row) {
    row$elapsed_s <- round(as.numeric(difftime(Sys.time(), started, units = "secs")), 1)
    append_row(row)
    n_done <<- n_done + 1L
    if (n_done %% 25 == 0 || n_done == n_total) {
      el <- as.numeric(difftime(Sys.time(), t0, units = "mins"))
      say(sprintf("%d/%d xong (%.1f%%), %.1f phút, ước còn %.0f phút",
                  n_done, n_total, 100 * n_done / n_total, el,
                  el / n_done * (n_total - n_done)))
    }
    inflight[[key]] <<- NULL
    free_slots <<- c(free_slots, port)
    fill()
  }
  multi_add(h, pool = pool,
    done = function(res) {
      row <- base; row$http_status <- res$status_code
      parsed <- tryCatch(fromJSON(rawToChar(res$content), simplifyVector = FALSE),
                         error = function(e) NULL)
      if (res$status_code == 200 && !is.null(parsed$summary)) {
        row$status <- "ok"
        row$software_version <- parsed$software_version
        row$metric_version <- parsed$metric_version
        for (k in FAIR_COLS) {
          row[[k]] <- parsed$summary$score_earned[[k]]
          row[[paste0("total_", k)]] <- parsed$summary$score_total[[k]]
        }
        mets <- lapply(parsed$results, function(m) data.frame(
          pmid = base$pmid, metric_identifier = m$metric_identifier,
          earned = m$score$earned %||% NA, total = m$score$total %||% NA,
          test_status = m$test_status %||% NA, stringsAsFactors = FALSE))
        write.table(do.call(rbind, mets), metric_file, sep = ",", append = TRUE,
                    row.names = FALSE, col.names = FALSE, qmethod = "double")
      } else {
        row$status <- "error"
        row$error <- substr(gsub("[\r\n]+", " ", rawToChar(res$content)), 1, 300)
      }
      finish(row)
    },
    fail = function(msg) {
      row <- base; row$status <- "error"; row$error <- substr(msg, 1, 300)
      finish(row)
    })
}
`%||%` <- function(a, b) if (is.null(a)) b else a

if (length(queue)) {
  fill()
  invisible(multi_run(pool = pool))
}

# ---- Tổng hợp -------------------------------------------------------------------
res <- read.csv(res_file, stringsAsFactors = FALSE, check.names = FALSE) %>%
  filter(pmid %in% targets$pmid) %>%
  arrange(pmid, desc(status == "ok")) %>% distinct(pmid, .keep_all = TRUE)
say("Kết quả: ", sum(res$status == "ok"), " ok, ", sum(res$status != "ok"), " lỗi")
write_out(res %>% select(pmid, data_url, status, all_of(FAIR_COLS), software_version,
                         metric_version, elapsed_s, timestamp),
          "fuji_rerun", "fuji_rerun_scores.csv")
