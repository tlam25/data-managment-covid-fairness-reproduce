# =============================================================================
# Stage 1 — Xác định các bài COVID-19 open-access, PubMed-indexed trên Europe PMC
#
# Paper: "From January 1, 2020, until April 15, 2023, there were 345,332
#   COVID-19-related articles ... Of those, 257,348 (74.5%) had available full
#   text from the EPMC."  — fairness_covid.R dòng 28–123.
#
# Thủ tục gốc: (1) epmc_search() 7 cửa sổ nửa năm (2020-01-01 .. 2023-06-30) với
#   query OA + SRC:MED + tiếng Anh; (2) distinct(pmid) trong mỗi cửa sổ;
#   (3) inner-join theo PMID với danh sách PMID của LitCovid (export 2023-04-15).
#
# Hai chế độ (biến môi trường EPMC_MODE):
#   "windows"      : y hệt code gốc (cursorMark trên 7 cửa sổ). Ở thời điểm chạy
#                    lại (12/2026) mỗi cửa sổ có 260–410 nghìn bản ghi, dịch vụ
#                    search của EPMC trả 503 hoặc ~60 giây/trang -> ~40–70 giờ.
#   "pmid_batches" : (mặc định) cùng bộ lọc, nhưng giới hạn theo lô PMID của
#                    LitCovid:  (EXT_ID:p1 OR ... OR EXT_ID:pk) AND (SRC:"MED")
#                    AND (FIRST_PDATE:[2020-01-01 TO 2023-06-30]) AND (OPEN_ACCESS:y)
#                    AND (LANG:"eng" OR LANG:"en" OR LANG:"us").
#                    Vì 7 cửa sổ liền nhau phủ đúng [2020-01-01, 2023-06-30], tập
#                    kết quả = {OA records} ∩ {LitCovid PMIDs} — đúng phép inner-join
#                    của code gốc, chỉ khác thứ tự thực hiện.
# Đầu ra: outputs/stage1/stage1_counts.csv, cache/epmc/oa_covid_records.csv.gz
# =============================================================================
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "utils.R"))
suppressPackageStartupMessages({ library(httr); library(jsonlite); library(curl) })

mode      <- Sys.getenv("EPMC_MODE", "pmid_batches")
n_cores   <- as.integer(Sys.getenv("EPMC_WORKERS", "4"))
batch_n   <- as.integer(Sys.getenv("EPMC_BATCH", "100"))
epmc_dir  <- file.path(CACHE_DIR, "epmc"); dir.create(epmc_dir, showWarnings = FALSE, recursive = TRUE)

# ---- 1a. LitCovid: đọc đúng như code gốc (dòng 105–112) ------------------------
ris_covid_all <- read.delim(LITCOVID_TSV, quote = "", fill = F)
names(ris_covid_all) <- "pmid"
pmids <- suppressWarnings(as.data.frame(ris_covid_all[!is.na(as.numeric(ris_covid_all$pmid)), ]))
names(pmids) <- "pmid"
pmids$pmid <- as.numeric(pmids$pmid)
n_litcovid <- nrow(pmids)
say("LitCovid PMIDs (export ", LITCOVID_EXPORT_DATE, "): ", fmt_n(n_litcovid))

lite_cols <- c("pmid", "pmcid", "doi", "title", "journalTitle", "pubYear", "journalIssn",
               "pubType", "isOpenAccess", "inEPMC", "inPMC", "hasPDF", "citedByCount",
               "firstPublicationDate")

epmc_get <- function(params, post = FALSE, tries = 8) {
  for (k in seq_len(tries)) {
    r <- tryCatch(
      if (post) POST(paste0(EPMC_REST, "POST"), body = params, encode = "form", timeout(180))
      else GET(EPMC_REST, query = params, timeout(180)),
      error = function(e) NULL)
    if (!is.null(r) && status_code(r) == 200) {
      out <- tryCatch(fromJSON(content(r, "text", encoding = "UTF-8"), simplifyVector = TRUE),
                      error = function(e) NULL)
      if (!is.null(out$resultList)) return(out)
    }
    Sys.sleep(min(60, 2^k))
  }
  NULL
}
as_lite_df <- function(res) {
  df <- res$resultList$result
  if (is.null(df) || !length(df) || !nrow(df)) return(NULL)
  for (cc in lite_cols) if (!cc %in% names(df)) df[[cc]] <- NA
  df[, lite_cols]
}

# ---- 1b. Truy vấn EPMC --------------------------------------------------------------
if (mode == "windows") {
  # Bản sao trung thực của epmc_search(query, limit = 1e6, output = "parsed")
  run_window <- function(w) {
    f <- file.path(epmc_dir, paste0("window_", w, ".csv.gz"))
    if (file.exists(f)) return(f)
    q <- sprintf(EPMC_QUERY_TEMPLATE, EPMC_WINDOWS[[w]][1], EPMC_WINDOWS[[w]][2])
    cursor <- "*"; chunks <- list(); got <- 0
    repeat {
      res <- epmc_get(list(query = q, synonym = toupper(EPMC_SYNONYM), format = "json",
                           resultType = EPMC_RESULTTYPE, pageSize = EPMC_PAGE_SIZE,
                           cursorMark = cursor))
      if (is.null(res)) stop("EPMC lỗi ở cửa sổ ", w)
      df <- as_lite_df(res); if (is.null(df)) break
      chunks[[length(chunks) + 1]] <- df; got <- got + nrow(df)
      if (got >= min(EPMC_LIMIT, res$hitCount) || identical(res$nextCursorMark, cursor)) break
      cursor <- res$nextCursorMark
    }
    out <- do.call(rbind, chunks) %>% distinct(pmid, .keep_all = TRUE)   # dòng 94–100
    write.csv(out, gzfile(f), row.names = FALSE)
    f
  }
  files <- lapply(names(EPMC_WINDOWS), run_window)   # tuần tự, như code gốc
  db <- bind_rows(lapply(unlist(files), function(f) read.csv(f, stringsAsFactors = FALSE)))
  db$pmid <- as.numeric(db$pmid)
  oa_covid <- merge(db, pmids, by = "pmid")                               # dòng 117–123
} else {
  bdir <- file.path(epmc_dir, "batches"); dir.create(bdir, showWarnings = FALSE)
  ids <- sort(unique(pmids$pmid))
  batches <- split(ids, ceiling(seq_along(ids) / batch_n))
  filt <- paste("(SRC:\"MED\")",
                sprintf("AND (FIRST_PDATE:[%s TO %s])", EPMC_WINDOWS[[1]][1],
                        EPMC_WINDOWS[[length(EPMC_WINDOWS)]][2]),
                "AND (OPEN_ACCESS:y)",
                "AND (LANG:\"eng\" OR LANG:\"en\" OR LANG:\"us\")")
  bfile <- function(b) file.path(bdir, sprintf("b%05d.csv", b))
  batch_params <- function(b) {
    q <- paste0("(", paste0("EXT_ID:", format(batches[[b]], scientific = FALSE),
                            collapse = " OR "), ") AND ", filt)
    paste0("query=", curl_escape(q), "&synonym=", toupper(EPMC_SYNONYM),
           "&format=json&resultType=", EPMC_RESULTTYPE, "&pageSize=", EPMC_PAGE_SIZE,
           "&cursorMark=*")
  }
  save_batch <- function(b, txt) {
    res <- tryCatch(fromJSON(txt, simplifyVector = TRUE), error = function(e) NULL)
    if (is.null(res$resultList)) return(FALSE)
    df <- as_lite_df(res)
    if (is.null(df)) df <- as.data.frame(setNames(replicate(length(lite_cols), character(0),
                                                           simplify = FALSE), lite_cols))
    if (!is.null(res$hitCount) && res$hitCount > nrow(df)) return(FALSE)  # không xảy ra (<=100 PMID/lô)
    write.csv(df, bfile(b), row.names = FALSE)
    TRUE
  }
  # curl multi bất đồng bộ (fork + libcurl không an toàn trên macOS)
  todo <- which(!file.exists(bfile(seq_along(batches))))
  say("Chế độ pmid_batches: ", length(batches), " lô x ", batch_n, " PMID; còn ",
      length(todo), "; song song ", n_cores)
  attempts <- integer(length(batches)); queue <- todo; n_ok <- 0L; t0 <- Sys.time()
  consec_fail <- 0L   # số lỗi liên tiếp (EPMC 503 theo đợt) -> backoff toàn cục
  pool <- new_pool(total_con = n_cores, host_con = n_cores)
  submit <- function() {
    if (!length(queue)) return(invisible())
    b <- queue[1]; queue <<- queue[-1]; attempts[b] <<- attempts[b] + 1L
    h <- new_handle(url = paste0(EPMC_REST, "POST"), post = TRUE,
                    postfields = batch_params(b), timeout = 180)
    handle_setheaders(h, "Content-Type" = "application/x-www-form-urlencoded")
    retry <- function() {
      # Đưa lô về cuối hàng đợi. Europe PMC thỉnh thoảng trả 503 hàng loạt trong nhiều
      # phút: nghỉ tăng dần theo số lỗi LIÊN TIẾP (2, 4, ... tối đa 30 s), reset khi có
      # lô thành công; mỗi lô được thử tối đa 40 lần.
      consec_fail <<- consec_fail + 1L
      if (attempts[b] < 40) queue <<- c(queue, b)
      Sys.sleep(min(30, 2^min(consec_fail, 5)))
      submit()
    }
    multi_add(h, pool = pool,
      done = function(r) {
        if (r$status_code == 200 && save_batch(b, rawToChar(r$content))) {
          n_ok <<- n_ok + 1L; consec_fail <<- 0L
          if (n_ok %% 100 == 0) {
            el <- as.numeric(difftime(Sys.time(), t0, units = "mins"))
            say(sprintf("%d/%d lô xong, %.1f phút, ước còn %.0f phút", n_ok, length(todo),
                        el, el / n_ok * (length(todo) - n_ok)))
          }
          submit()
        } else retry()
      },
      fail = function(msg) retry())
  }
  if (length(todo)) {
    for (k in seq_len(n_cores)) submit()
    invisible(multi_run(pool = pool))
  }
  todo <- which(!file.exists(bfile(seq_along(batches))))
  if (length(todo)) stop(length(todo), " lô chưa tải được — chạy lại script để resume.")
  db <- bind_rows(lapply(list.files(bdir, full.names = TRUE), function(f)
    read.csv(f, stringsAsFactors = FALSE, colClasses = "character")))
  db$pmid <- as.numeric(db$pmid)
  oa_covid <- db %>% filter(!is.na(pmid)) %>% distinct(pmid, .keep_all = TRUE) %>%
    semi_join(pmids, by = "pmid")
}

write.csv(oa_covid, gzfile(file.path(epmc_dir, "oa_covid_records.csv.gz")), row.names = FALSE)

# ---- 1c. Đối chiếu ------------------------------------------------------------------
final <- read_final()
first_date <- as.Date(substr(oa_covid$firstPublicationDate, 1, 10))
n_oa      <- nrow(oa_covid)
n_oa_cut  <- sum(first_date <= as.Date(LITCOVID_EXPORT_DATE), na.rm = TRUE)
n_has_pmc <- sum(!is.na(oa_covid$pmcid) & nzchar(oa_covid$pmcid))
stage1 <- tibble::tribble(
  ~metric, ~reproduced, ~note,
  "LitCovid COVID-19 PMIDs (export 2023-04-15)", n_litcovid, "đọc file gốc như code tác giả",
  "OA, PubMed-indexed COVID-19 records on EPMC (EPMC hôm nay)", n_oa,
    paste0("chế độ ", mode, "; truy vấn ngày ", Sys.Date()),
  "  ... trong đó firstPublicationDate <= 2023-04-15", n_oa_cut, "",
  "  ... trong đó có PMCID (tải được full-text XML)", n_has_pmc, "",
  "6.180 bài của paper vẫn nằm trong tập OA hôm nay", sum(final$pmid %in% oa_covid$pmid),
    "kiểm tra độ ổn định của tập mẫu"
)
write_out(stage1, "stage1", "stage1_counts.csv")
print(as.data.frame(stage1))
