# =============================================================================
# Stage 6b — Chẩn đoán khả năng truy cập các URL dữ liệu (thời điểm chạy lại)
#
# Không phải bước của paper. Mục đích: giải thích vì sao điểm F-UJI chấm lại
# khác điểm gốc (repository đổi giao diện sang trang render phía client, chặn bot,
# link hỏng...).
#
# Thiết kế (nhẹ nhàng, để chính bước chẩn đoán không gây rate-limit):
#  - mẫu phân tầng theo repository: tối đa DIAG_PER_REPO (mặc định 40) URL/repository,
#    seed cố định;
#  - gửi TUẦN TỰ, nghỉ DIAG_DELAY_SEC (mặc định 1,5 s) giữa hai request;
#  - mỗi URL: 1 request GET với User-Agent "F-UJI" (như request_helper.py của
#    F-UJI 2.2.7), Accept text/html, theo redirect, timeout 60 s.
# Ghi nhận: mã HTTP, trang chặn bot (dấu hiệu cụ thể của Cloudflare / AWS WAF /
# Anubis / DataDome / PerimeterX, hoặc HTTP 202 với thân rỗng), và trang có metadata
# nhúng mà F-UJI đọc được (Schema.org JSON-LD, Dublin Core/Highwire <meta>, RDFa).
# Đầu ra: outputs/stage6b/url_status.csv, url_status_by_repository.csv,
#         url_metadata_by_repository.csv
# =============================================================================
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "utils.R"))
source(file.path(REPRO_DIR, "R", "analysis_lib.R"))
suppressPackageStartupMessages(library(curl))

per_repo <- as.integer(Sys.getenv("DIAG_PER_REPO", "40"))
delay    <- as.numeric(Sys.getenv("DIAG_DELAY_SEC", "1.5"))

final <- read_final() %>% distinct(pmid, .keep_all = TRUE) %>%
  select(pmid, data_url, FAIR_orig = FAIR) %>%
  mutate(repository = coalesce(classify_repository(data_url), "other"),
         req = ifelse(startsWith(data_url, "http"), data_url, paste0("https://", data_url)))
set.seed(20231114)
urls <- final %>% group_by(repository) %>%
  group_modify(~ slice_sample(.x, n = min(nrow(.x), per_repo))) %>% ungroup() %>%
  slice_sample(prop = 1)                         # trộn thứ tự giữa các repository

challenge_re <- paste(c("cf-chl", "challenge-platform", "just a moment\\.\\.\\.",
                        "awswaf", "aws-waf-token", "anubis", "making sure you('|&#39;)?re not a bot",
                        "verify you are human", "captcha-delivery", "datadome", "perimeterx",
                        "px-captcha"), collapse = "|")
meta_re <- "application/ld\\+json|<meta[^>]+name=\"(dc|dcterms|citation)[._:]|typeof=\""

say("Chẩn đoán ", nrow(urls), " URL (tối đa ", per_repo, "/repository, tuần tự, nghỉ ", delay, " s)")
rows <- vector("list", nrow(urls))
for (i in seq_len(nrow(urls))) {
  h <- new_handle(followlocation = TRUE, timeout = 60, connecttimeout = 30,
                  useragent = "F-UJI", ssl_verifypeer = FALSE)
  handle_setheaders(h, "Accept" = "text/html, */*")
  t0 <- Sys.time()
  r <- tryCatch(curl_fetch_memory(urls$req[i], handle = h), error = function(e) e)
  el <- round(as.numeric(difftime(Sys.time(), t0, units = "secs")), 1)
  if (inherits(r, "error")) {
    rows[[i]] <- tibble::tibble(pmid = urls$pmid[i], http_status = NA_integer_, final_url = NA_character_,
      content_type = NA_character_, bytes = NA_integer_, elapsed_s = el, challenge_page = NA,
      embedded_metadata = NA, error = substr(conditionMessage(r), 1, 200))
  } else {
    body <- tryCatch(rawToChar(r$content[seq_len(min(length(r$content), 300000))]), error = function(e) "")
    body <- iconv(body, "UTF-8", "UTF-8", sub = ""); if (is.na(body)) body <- ""
    ct <- parse_headers_list(r$headers)[["content-type"]]
    rows[[i]] <- tibble::tibble(pmid = urls$pmid[i], http_status = r$status_code, final_url = r$url,
      content_type = if (is.null(ct)) NA_character_ else ct, bytes = length(r$content), elapsed_s = el,
      challenge_page = grepl(challenge_re, body, ignore.case = TRUE) |
                       (r$status_code == 202 & length(r$content) < 5000),
      embedded_metadata = grepl(meta_re, body, ignore.case = TRUE), error = NA_character_)
  }
  if (i %% 50 == 0) say(i, "/", nrow(urls))
  Sys.sleep(delay)
}

st <- bind_rows(rows) %>% left_join(urls %>% select(pmid, data_url, repository, FAIR_orig), by = "pmid") %>%
  mutate(outcome = case_when(
    !is.na(error) ~ "lỗi kết nối/timeout",
    challenge_page ~ "trang chặn bot (challenge)",
    http_status >= 200 & http_status < 300 & embedded_metadata ~ "2xx, có metadata nhúng",
    http_status >= 200 & http_status < 300 ~ "2xx, KHÔNG có metadata nhúng",
    http_status %in% c(401, 403, 429) ~ "bị từ chối (401/403/429)",
    http_status %in% c(404, 410) ~ "không còn tồn tại (404/410)",
    TRUE ~ paste0("HTTP ", http_status)))
# điểm F-UJI chấm lại cho cùng URL (nếu có)
rr_path <- file.path(OUT_DIR, "fuji_rerun", "fuji_rerun_scores.csv")
if (file.exists(rr_path)) {
  rr <- read.csv(rr_path, stringsAsFactors = FALSE) %>% filter(status == "ok") %>%
    select(pmid, FAIR_rerun = FAIR)
  st <- st %>% left_join(rr, by = "pmid")
}
write_out(st, "stage6b", "url_status.csv")

by_repo <- st %>% count(repository, outcome) %>% group_by(repository) %>%
  mutate(pct = round(100 * n / sum(n), 1)) %>% ungroup() %>% arrange(repository, desc(n))
write_out(by_repo, "stage6b", "url_status_by_repository.csv")

meta_by_repo <- st %>% group_by(repository) %>%
  summarise(n_checked = n(),
            pct_bot_challenge = round(100 * mean(outcome == "trang chặn bot (challenge)"), 1),
            pct_2xx = round(100 * mean(grepl("^2xx", outcome)), 1),
            pct_embedded_metadata = round(100 * mean(outcome == "2xx, có metadata nhúng"), 1),
            pct_gone = round(100 * mean(outcome == "không còn tồn tại (404/410)"), 1),
            mean_FAIR_orig = round(mean(FAIR_orig), 2),
            mean_FAIR_rerun = if ("FAIR_rerun" %in% names(st)) round(mean(FAIR_rerun, na.rm = TRUE), 2) else NA,
            .groups = "drop") %>% arrange(desc(n_checked))
write_out(meta_by_repo, "stage6b", "url_metadata_by_repository.csv")
print(as.data.frame(st %>% count(outcome, sort = TRUE)))
print(as.data.frame(meta_by_repo))
