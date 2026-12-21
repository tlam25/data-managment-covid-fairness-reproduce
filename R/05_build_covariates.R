# =============================================================================
# Stage 5 — Dựng lại các biến phân loại bài báo / tạp chí của dataset cuối
#
# Nguồn: fairness_covid.R dòng 769–894 (giữ nguyên logic, kể cả cách merge
# SCImago 3 lần + coalesce và cách đọc file RIS của L·OVE bằng read.delim).
#   - is_rct / is_observational : PMID trong export L·OVE "Reporting data"
#                                 (love-rct-/love-nonrct-reportingdata-20230705.ris)
#   - is_review / is_reseach / is_letter : grepl trên pubType của EPMC
#   - sjr2020, scimago_*        : SCImago Journal Rank 2022 (scimagojr_2022.csv)
#   - is_<lĩnh vực>             : grepl trên scimago_category
# Đầu vào khoá: pmid, pubType, issn1, issn2 trong covid_fairness_results_final.csv
# (journalIssn gốc đã được tác giả tách thành issn1/issn2 và lưu trong file này).
# Đầu ra: outputs/stage5/rebuilt_covariates.csv, outputs/stage5/agreement.csv
# =============================================================================
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "utils.R"))

final <- read_final()

# ---- L·OVE: đúng như code gốc (dòng 822–876) --------------------------------------
love_pmids <- function(ris_path) {
  ris <- read.delim(ris_path, quote = "", fill = F)
  pm <- ris %>% filter(str_detect(TY....JOUR, "pmid"))
  pm[] <- sapply(pm, function(x) gsub("U1  - ", "", as.character(x)))
  pm[] <- sapply(pm, function(x) gsub("[pmid]", "", as.character(x), fixed = T))
  pm[] <- sapply(pm, function(x) gsub("NLM", "", as.character(x)))
  pm[, 1] <- suppressWarnings(as.numeric(pm[, 1]))
  names(pm) <- "pmid"
  pm
}
rct_pmids <- love_pmids(LOVE_RCT_RIS)
obs_pmids <- love_pmids(LOVE_NONRCT_RIS)
say("L·OVE: ", fmt_n(nrow(rct_pmids)), " PMID RCT; ", fmt_n(nrow(obs_pmids)),
    " PMID non-RCT (observational)")

fr <- final %>% select(pmid, pubType, issn1, issn2)
fr$is_rct <- fr$pmid %in% rct_pmids$pmid               # tương đương vòng for gốc
fr$is_observational <- fr$pmid %in% obs_pmids$pmid

# ---- SCImago 2022: đúng như code gốc (dòng 770–814) --------------------------------
scimago <- read.csv(SCIMAGO_CSV, sep = ";")
scimago <- suppressWarnings(scimago %>% separate(Issn, c("issn1", "issn2")))
scimago$issn1 <- gsub("(\\d{4})(\\d{4})$", "\\1-\\2", scimago$issn1)
scimago$issn2 <- gsub("(\\d{4})(\\d{4})$", "\\1-\\2", scimago$issn2)
sc <- scimago[, c("issn1", "issn2", "SJR", "H.index", "Publisher", "Categories", "Areas")]

fr$issn1 <- toupper(fr$issn1); fr$issn2 <- toupper(fr$issn2)
m <- merge(x = fr, y = sc, by.x = "issn1", by.y = "issn1", all.x = TRUE)
m <- merge(x = m, y = sc, by.x = "issn2.x", by.y = "issn1", all.x = TRUE)
m <- merge(x = m, y = sc, by.x = "issn1", by.y = "issn2", all.x = TRUE)
m <- m %>% distinct(pmid, .keep_all = TRUE)
m <- m %>% mutate(
  sjr2020 = coalesce(SJR, SJR.x, SJR.y),
  scimago_publisher = coalesce(Publisher.x, Publisher.y, Publisher),
  scimago_hindex = coalesce(H.index.x, H.index.y, H.index),
  scimago_area = coalesce(Areas.x, Areas.y, Areas),
  scimago_category = coalesce(Categories.x, Categories.y, Categories))
m$sjr2020 <- as.numeric(gsub(",", ".", as.character(m$sjr2020)))

# ---- Cờ loại bài & lĩnh vực (dòng 880–894) ------------------------------------------
reb <- m %>% transmute(
  pmid, is_rct, is_observational,
  is_review  = grepl(PUBTYPE_REGEX$is_review, pubType, ignore.case = TRUE),
  is_reseach = grepl(PUBTYPE_REGEX$is_reseach, pubType, ignore.case = TRUE),
  is_letter  = grepl(PUBTYPE_REGEX$is_letter, pubType, ignore.case = TRUE),
  sjr2020, scimago_publisher, scimago_hindex, scimago_area, scimago_category)
for (nm in names(JOURNAL_CATEGORY_REGEX)) {
  reb[[nm]] <- grepl(JOURNAL_CATEGORY_REGEX[[nm]], reb$scimago_category, ignore.case = TRUE)
}
reb <- reb %>% arrange(match(pmid, final$pmid))
write_out(reb, "stage5", "rebuilt_covariates.csv")

# ---- So khớp với dataset cuối của tác giả ------------------------------------------
cmp_cols <- c("is_rct", "is_observational", "is_review", "is_reseach", "is_letter",
              names(JOURNAL_CATEGORY_REGEX), "sjr2020", "scimago_hindex",
              "scimago_publisher", "scimago_area", "scimago_category")
j <- final %>% select(pmid, all_of(cmp_cols)) %>%
  inner_join(reb %>% select(pmid, all_of(cmp_cols)), by = "pmid", suffix = c("_orig", "_rebuilt"))
same <- function(a, b) (is.na(a) & is.na(b)) | (!is.na(a) & !is.na(b) &
                                                  (if (is.numeric(a)) abs(a - b) < 1e-9 else a == b))
agree <- bind_rows(lapply(cmp_cols, function(cc) {
  a <- j[[paste0(cc, "_orig")]]; b <- j[[paste0(cc, "_rebuilt")]]
  if (is.logical(a) || is.logical(b)) { a <- as.logical(a); b <- as.logical(b) }
  if (is.character(a) && !is.character(b)) b <- as.character(b)
  s <- same(a, b)
  tibble::tibble(variable = cc, n = length(s), n_match = sum(s),
                 pct_match = 100 * mean(s),
                 n_true_orig = if (is.logical(a)) sum(a, na.rm = TRUE) else NA_integer_,
                 n_true_rebuilt = if (is.logical(b)) sum(b, na.rm = TRUE) else NA_integer_)
}))
write_out(agree, "stage5", "agreement.csv")
print(as.data.frame(agree), digits = 4)
