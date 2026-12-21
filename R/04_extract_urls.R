# =============================================================================
# Stage 4 — Trích xuất URL ứng viên tới repository từ full-text XML
#
# fairness_covid.R dòng 293–337 (vòng lặp thứ 3, cho ra general_purpose_urls_initial.csv):
#   xml_text_data <- tolower(xml_text(read_xml(i)))
#   output <- unlist(str_extract_all(xml_text_data, filter_terms2))
#   output <- output[grepl(filter_words, output)]
# Sau đó 3 tác giả sàng lọc THỦ CÔNG (S2 Text): chọn 1 URL/bài, sửa ký tự thừa,
# ưu tiên repo khác GitHub... -> 6.180 URL. Bảng sàng lọc thủ công không được
# chia sẻ, nên ở đây chỉ tái lập bước tự động và đo:
#   recall = % bài mà URL cuối cùng (data_url) có trong danh sách ứng viên tự động,
#   theo 2 cách so khớp:
#   (a) chặt   : DOI hoặc URL chuẩn hoá trùng nhau (hoặc là tiền tố của nhau);
#   (b) mã bản ghi: cùng repository + cùng mã bản ghi (Zenodo record, figshare ID,
#       OSF ID, Mendeley dataset ID, Dryad/Dataverse DOI suffix, GitHub owner/repo).
#       Cần vì người sàng lọc thường đổi DOI thành URL trang landing, và xml_text()
#       nối liền các node nên ứng viên hay dính ký tự rác ở cuối.
# Đầu vào: cache/xml/included/*.xml, cache/rtransparent/included.csv
# Đầu ra : cache/urls/included_candidates.csv, outputs/stage4/stage4_url_recall.csv
# =============================================================================
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "utils.R"))
suppressPackageStartupMessages({ library(xml2) })

set <- "included"
xml_dir <- file.path(CACHE_DIR, "xml", set)
url_dir <- file.path(CACHE_DIR, "urls"); dir.create(url_dir, showWarnings = FALSE)
filepath <- dir(xml_dir, pattern = glob2rx("PMC*.xml"))
say("Trích URL từ ", fmt_n(length(filepath)), " XML")

cand <- bind_rows(lapply(filepath, function(i) {
  xml_text_data <- tolower(xml_text(read_xml(file.path(xml_dir, i))))
  output <- unlist(str_extract_all(xml_text_data, URL_FILTER_TERMS2))
  output <- output[grepl(URL_FILTER_WORDS, output)]
  if (!length(output)) return(NULL)
  tibble::tibble(filename = i, candidate = output)
}))
cand <- cand %>% mutate(pmcid = paste0("PMC", gsub("\\D", "", filename)))
write.csv(cand, file.path(url_dir, paste0(set, "_candidates.csv")), row.names = FALSE)

# Khoá so khớp: DOI nếu có, ngược lại URL đã chuẩn hoá
url_key <- function(u) {
  u <- tolower(u)
  doi <- str_extract(u, "10\\.\\d{4,9}/[^\\s\"<>]+")
  key <- ifelse(!is.na(doi), doi, norm_url(u))
  key <- sub("^doi:", "", key)
  sub("[/.,;:)\\]]+$", "", key)
}
final <- read_final() %>% select(pmid, pmcid, data_url)
rt_file <- file.path(CACHE_DIR, "rtransparent", paste0(set, ".csv"))
rt <- if (file.exists(rt_file)) read.csv(rt_file, stringsAsFactors = FALSE) %>%
  transmute(pmcid = paste0("PMC", gsub("\\D", "", filename)),
            is_general = grepl(GENERAL_PURPOSE_LABEL, open_data_category)) else NULL

ck <- cand %>% mutate(key = url_key(candidate)) %>% select(pmcid, key) %>% distinct()
fk <- final %>% mutate(fkey = url_key(data_url))
hit <- fk %>% inner_join(ck, by = "pmcid", relationship = "many-to-many") %>%
  mutate(match = key == fkey | (nchar(fkey) >= 8 & startsWith(key, fkey)) |
           (nchar(key) >= 8 & startsWith(fkey, key))) %>%
  group_by(pmcid) %>% summarise(found = any(match), .groups = "drop")
# (b) so khớp theo mã bản ghi của repository
REC_PATTERNS <- c(
  zenodo    = "(?:zenodo\\.org/records?/|10\\.5281/zenodo\\.)(\\d{4,})",
  figshare  = "(?:figshare\\.[a-z0-9.]*?(?:c\\.)?|figshare\\.com/.*?/)(\\d{5,})",
  osf       = "(?:osf\\.io/|10\\.17605/osf\\.io/)([a-z0-9]{5})",
  mendeley  = "(?:data\\.mendeley\\.com/datasets/|10\\.17632/)([a-z0-9]{10})",
  dryad     = "10\\.5061/dryad\\.([a-z0-9]{5,})",
  dataverse = "10\\.7910/dvn/([a-z0-9]{6})",
  dvnl      = "10\\.34894/([a-z0-9]{6})",
  gigadb    = "(?:10\\.5524/|gigadb\\.org/dataset/)(?:100)?(\\d{3,})",
  openneuro = "(?:openneuro\\.org/datasets/|10\\.18112/openneuro\\.)(ds\\d{6})",
  github    = "github\\.com/([a-z0-9_.-]+/[a-z0-9_-]+)")
rec_ids <- function(u) {
  u <- URLdecode(tolower(u))
  out <- character(0)
  for (nm in names(REC_PATTERNS)) {
    m <- str_match_all(u, REC_PATTERNS[[nm]])[[1]]
    if (nrow(m)) out <- c(out, paste0(nm, ":", m[, 2]))
  }
  unique(out)
}
ck_id <- cand %>% distinct(pmcid, candidate) %>%
  mutate(ids = lapply(candidate, rec_ids)) %>% tidyr::unnest(ids) %>%
  distinct(pmcid, cid = ids)
fk_id <- final %>% mutate(ids = lapply(data_url, rec_ids)) %>% tidyr::unnest(ids) %>%
  distinct(pmcid, fid = ids)
hit_id <- fk_id %>% inner_join(ck_id, by = "pmcid", relationship = "many-to-many") %>%
  # github: ứng viên có thể dính chữ ở cuối tên repo -> chấp nhận tiền tố
  mutate(match = cid == fid | (startsWith(fid, "github:") & startsWith(cid, fid))) %>%
  group_by(pmcid) %>% summarise(found_id = any(match), .groups = "drop")

per <- fk %>% left_join(hit, by = "pmcid") %>% left_join(hit_id, by = "pmcid") %>%
  mutate(has_xml = pmcid %in% cand$pmcid | file.exists(file.path(xml_dir, paste0("PMC ", gsub("PMC", "", pmcid), ".xml"))),
         found = coalesce(found, FALSE),
         found_id = coalesce(found_id, FALSE) | found,
         repository = vapply(data_url, function(u) { x <- rec_ids(u); if (length(x)) sub(":.*", "", x[1]) else "other" }, ""))
if (!is.null(rt)) per <- per %>% left_join(rt, by = "pmcid")
write.csv(per, file.path(url_dir, paste0(set, "_recall_per_article.csv")), row.names = FALSE)

n_cand <- cand %>% count(pmcid)
summ <- tibble::tibble(
  set = set,
  n_articles = nrow(final),
  n_with_xml = sum(per$has_xml),
  n_with_candidates = n_distinct(cand$pmcid),
  median_candidates = median(n_cand$n),
  n_found_strict = sum(per$found & per$has_xml),
  recall_strict_pct = round(100 * sum(per$found & per$has_xml) / sum(per$has_xml), 1),
  n_found_record_id = sum(per$found_id & per$has_xml),
  recall_record_id_pct = round(100 * sum(per$found_id & per$has_xml) / sum(per$has_xml), 1))
write_out(summ, "stage4", "stage4_url_recall.csv")
print(as.data.frame(summ))
by_repo <- per %>% filter(has_xml) %>% group_by(repository) %>%
  summarise(n = n(), recall_strict_pct = round(100 * mean(found), 1),
            recall_record_id_pct = round(100 * mean(found_id), 1), .groups = "drop") %>%
  arrange(desc(n))
write_out(by_repo, "stage4", "stage4_url_recall_by_repository.csv")
print(as.data.frame(by_repo))
