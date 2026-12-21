# =============================================================================
# Stage 2 — Tải full-text XML từ PMC (OAI-PMH), như metareadr::mt_read_pmcoa
#
# fairness_covid.R dòng 147–169:
#   skipping_errors <- function(x) tryCatch(mt_read_pmcoa(x), error = function(e) e)
#   sapply(covid_fair_XXXX$pmcid_, skipping_errors)
# mt_read_pmcoa (metareadr, serghiou/metareadr): GET
#   https://www.ncbi.nlm.nih.gov/pmc/oai/oai.cgi?verb=GetRecord
#     &identifier=oai:pubmedcentral.nih.gov:<pmcid>&metadataPrefix=pmc
#   -> nếu có <error> thì stop(); xml_ns_strip() phần metadata (tại chỗ);
#   -> ghi TOÀN BỘ bản ghi ra "PMC <pmcid>.xml".
# Ở đây tải bằng curl (bất đồng bộ, tối đa ~3 request/giây theo hướng dẫn NCBI)
# rồi xử lý NGUYÊN VĂN như mt_read_pmcoa -> file XML giống hệt.
#
# Tập bài (tham số dòng lệnh, mặc định cả hai):
#   included : 6.180 bài của paper (covid_fairness_results_final.csv)
#   sample   : mẫu ngẫu nhiên XML_SAMPLE_N bài từ tập OA COVID của Stage 1
# Đầu ra: cache/xml/<set>/PMC <id>.xml, cache/xml/<set>_download_log.csv
# =============================================================================
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "utils.R"))
suppressPackageStartupMessages({ library(curl); library(xml2) })

sets <- commandArgs(trailingOnly = TRUE)
if (!length(sets)) sets <- c("included", "sample")
n_con <- as.integer(Sys.getenv("PMC_WORKERS", "3"))

# --- xử lý giống hệt mt_read_pmcoa sau khi đã có nội dung trả về -----------------
write_like_mt_read_pmcoa <- function(raw_xml, pmcid, file_name) {
  pmc_record <- xml2::read_xml(raw_xml)
  pmc_error <- pmc_record %>% xml2::xml_find_all(xpath = "d1:error") %>%
    xml2::xml_contents() %>% xml2::xml_text()
  if (!!length(pmc_error)) stop(paste("Error in", pmcid, "-", pmc_error))
  pmc_record %>% xml2::xml_find_all(xpath = "//d1:metadata") %>%
    xml2::xml_contents() %>% xml2::xml_ns_strip()
  invisible(xml2::write_xml(pmc_record, file_name))
}

pmc_ids_for <- function(set) {
  if (set == "included") {
    ids <- read_final()$pmcid
  } else {
    f <- file.path(CACHE_DIR, "epmc", "oa_covid_records.csv.gz")
    if (!file.exists(f)) stop("Chưa có ", f, " — chạy Stage 1 trước.")
    oa <- read.csv(f, stringsAsFactors = FALSE, colClasses = "character")
    # loại 6.180 bài đã có ở tập 'included' khỏi khung chọn mẫu? KHÔNG — mẫu phải
    # đại diện cho toàn bộ tập OA nên giữ nguyên khung chọn mẫu.
    ids <- oa$pmcid[!is.na(oa$pmcid) & nzchar(oa$pmcid)]
    ids <- sort(unique(ids))
    if (is.finite(XML_SAMPLE_N) && XML_SAMPLE_N < length(ids)) {
      set.seed(XML_SAMPLE_SEED)
      ids <- sample(ids, XML_SAMPLE_N)
    }
    write.csv(data.frame(pmcid = ids), file.path(CACHE_DIR, "xml", "sample_frame.csv"),
              row.names = FALSE)
  }
  unique(gsub("PMC", "", as.character(ids)))           # dòng 128–134 gốc
}

for (set in sets) {
  out_dir <- file.path(CACHE_DIR, "xml", set)
  dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
  log_file <- file.path(CACHE_DIR, "xml", paste0(set, "_download_log.csv"))
  ids <- pmc_ids_for(set)
  fname <- function(id) file.path(out_dir, paste0("PMC ", id, ".xml"))
  prev <- if (file.exists(log_file)) read.csv(log_file, stringsAsFactors = FALSE) else
    data.frame(pmcid = character(), status = character(), message = character())
  final_fail <- prev$pmcid[prev$status == "oai_error"]     # lỗi "không hỗ trợ" -> không thử lại
  todo <- ids[!file.exists(fname(ids)) & !ids %in% final_fail]
  say("[", set, "] ", fmt_n(length(ids)), " PMCID; cần tải ", fmt_n(length(todo)))
  if (!file.exists(log_file)) write.csv(prev, log_file, row.names = FALSE)

  log_row <- function(id, status, msg) {
    write.table(data.frame(pmcid = id, status = status, message = substr(msg, 1, 200)),
                log_file, sep = ",", append = TRUE, row.names = FALSE, col.names = FALSE)
  }
  queue <- todo; tries <- setNames(integer(length(todo)), todo); n_done <- 0L
  t0 <- Sys.time(); last_submit <- Sys.time() - 1
  pool <- new_pool(total_con = n_con, host_con = n_con)
  submit <- function() {
    if (!length(queue)) return(invisible())
    id <- queue[1]; queue <<- queue[-1]; tries[id] <<- tries[id] + 1L
    wait <- PMC_OAI_DELAY_SEC - as.numeric(difftime(Sys.time(), last_submit, units = "secs"))
    if (wait > 0) Sys.sleep(wait)
    last_submit <<- Sys.time()
    uri <- paste0(PMC_OAI_BASE, "&identifier=oai:pubmedcentral.nih.gov:", id,
                  "&metadataPrefix=pmc")
    h <- new_handle(url = uri, followlocation = TRUE, timeout = 120)
    again <- function(msg) {
      if (tries[id] < 5) queue <<- c(queue, id) else log_row(id, "http_error", msg)
      submit()
    }
    multi_add(h, pool = pool,
      done = function(r) {
        if (r$status_code != 200) {
          # Endpoint OAI mới của PMC (pmc.ncbi.nlm.nih.gov/api/oai/v1/mh/) trả HTTP 400
          # kèm <error code="cannotDisseminateFormat"> cho bài không (còn) thuộc OA subset;
          # đây là lỗi OAI (như d1:error ở endpoint cũ), không phải lỗi mạng -> không thử lại.
          body <- tryCatch(rawToChar(r$content), error = function(e) "")
          code <- regmatches(body, regexpr('(?<=<error code=")[^"]+', body, perl = TRUE))
          if (length(code)) {
            log_row(id, "oai_error", paste("HTTP", r$status_code, code))
            n_done <<- n_done + 1L
            return(submit())
          }
          return(again(paste("HTTP", r$status_code)))
        }
        res <- tryCatch({ write_like_mt_read_pmcoa(r$content, id, fname(id)); "ok" },
                        error = function(e) conditionMessage(e))
        if (identical(res, "ok")) log_row(id, "ok", "") else log_row(id, "oai_error", res)
        n_done <<- n_done + 1L
        if (n_done %% 500 == 0) {
          el <- as.numeric(difftime(Sys.time(), t0, units = "mins"))
          say(sprintf("[%s] %d/%d, %.1f phút, ước còn %.0f phút", set, n_done,
                      length(todo), el, el / n_done * (length(todo) - n_done)))
        }
        submit()
      },
      fail = function(msg) again(msg))
  }
  if (length(todo)) {
    for (k in seq_len(n_con)) submit()
    invisible(multi_run(pool = pool))
  }
  lg <- read.csv(log_file, stringsAsFactors = FALSE) %>% filter(pmcid %in% ids) %>%
    group_by(pmcid) %>% slice_tail(n = 1) %>% ungroup()          # trạng thái cuối cùng
  say("[", set, "] có XML: ", sum(file.exists(fname(ids))), "/", length(ids),
      " | lỗi OAI (không thuộc OA subset/không hỗ trợ): ", sum(lg$status == "oai_error"),
      " | lỗi HTTP: ", sum(lg$status == "http_error"))
}
