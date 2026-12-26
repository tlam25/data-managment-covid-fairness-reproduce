# =============================================================================
# Stage 8 — Bảng so sánh kết quả: Paper  vs  Tái lập  vs  Chạy lại pipeline
#
# Ba cột kết quả trong mọi bảng:
#   paper       : số liệu in trong bài báo (paper_values/*.csv; một số chi tiết lấy
#                 từ file phân tích gốc covid_fairness_analysis.pdf trên OSF)
#   reproduced  : chạy lại CODE PHÂN TÍCH trên DỮ LIỆU GỐC của tác giả
#                 (computational reproducibility) — outputs/original/
#   rerun       : chạy lại các BƯỚC THU THẬP DỮ LIỆU với cùng cấu hình vào 12/2026
#                 (EPMC/LitCovid, rtransparent, F-UJI 2.2.7) — outputs/stage*/,
#                 outputs/fuji_rerun/
# Đầu ra: outputs/comparison/*.csv và outputs/comparison/COMPARISON.md
# =============================================================================
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "utils.R"))
cmp_dir <- file.path(OUT_DIR, "comparison"); dir.create(cmp_dir, showWarnings = FALSE)

rd <- function(...) { f <- file.path(...); if (file.exists(f)) read.csv(f, stringsAsFactors = FALSE, check.names = FALSE) else NULL }
pv <- function(name) rd(PAPER_DIR, name)
oc <- function(tag, name) rd(OUT_DIR, tag, name)
has_rerun <- !is.null(oc("fuji_rerun", "table1_fair_metrics.csv"))
num_eq <- function(a, b, tol) !is.na(a) & !is.na(b) & abs(a - b) <= tol + 1e-9
verdict <- function(ok) ifelse(is.na(ok), "", ifelse(ok, "✔ khớp", "✘ lệch"))
r1 <- function(x) sprintf("%.1f", x)
r2 <- function(x) formatC(sign(x) * trunc(abs(x) * 100 + 0.5 + sqrt(.Machine$double.eps)) / 100,
                          format = "f", digits = 2)
md <- character()
add <- function(...) md <<- c(md, ...)
kable_md <- function(df) c(knitr::kable(df, format = "pipe", align = "l"), "")

# ---------------------------------------------------------------------------------
# 1. Luồng chọn mẫu & đặc điểm chung
# ---------------------------------------------------------------------------------
flow <- pv("flow_and_characteristics.csv")
gen  <- oc("original", "general_characteristics.csv")
genR <- oc("fuji_rerun", "general_characteristics.csv")
s1   <- rd(OUT_DIR, "stage1", "stage1_counts.csv")
s3   <- rd(OUT_DIR, "stage3", "stage3_summary.csv")
gv <- function(g, k) { if (is.null(g)) return(NA); v <- g$value[g$key == k]; if (length(v)) v[1] else NA }
s1v <- function(pattern) { if (is.null(s1)) return(NA); v <- s1$reproduced[grepl(pattern, s1$metric, fixed = TRUE)]; if (length(v)) v[1] else NA }
s3row <- function(set) if (!is.null(s3) && set %in% s3$set) s3[s3$set == set, ] else NULL
smp <- s3row("sample"); inc <- s3row("included")

flow$reproduced <- NA_real_; flow$rerun <- NA_character_; flow$note <- ""
for (i in seq_len(nrow(flow))) {
  k <- flow$key[i]
  flow$reproduced[i] <- switch(k,
    litcovid_total = s1v("LitCovid"), urls_included = gv(gen, "n_total"),
    oa_fulltext_pct = NA, oa_fulltext = NA, not_downloadable = NA, fulltext_sample = NA,
    shared_data = NA, shared_data_pct = NA, general_repo = NA, general_repo_pct = NA,
    gv(gen, k))
}
if (!is.null(s1)) {
  n_oa <- s1v("OA, PubMed-indexed"); n_oa_cut <- s1v("firstPublicationDate")
  flow$rerun[flow$key == "litcovid_total"] <- fmt_n(s1v("LitCovid"))
  flow$rerun[flow$key == "oa_fulltext"] <- paste0(fmt_n(n_oa), " (firstPublicationDate ≤ 2023-04-15: ",
                                                  fmt_n(n_oa_cut), ")")
  flow$rerun[flow$key == "oa_fulltext_pct"] <- sprintf("%.1f", 100 * n_oa / s1v("LitCovid"))
}
if (!is.null(smp)) {
  n_frame <- nrow(read.csv(file.path(CACHE_DIR, "xml", "sample_frame.csv")))
  flow$rerun[flow$key == "not_downloadable"] <- sprintf(
    "%s/%s trong mẫu (%.1f%%)%s", fmt_n(n_frame - smp$n_xml), fmt_n(n_frame),
    100 * (n_frame - smp$n_xml) / n_frame,
    if (!is.null(inc)) sprintf("; %s/6.180 bài của paper không còn trong PMC OA subset", fmt_n(6180 - inc$n_xml)) else "")
  flow$rerun[flow$key == "fulltext_sample"] <- paste0(fmt_n(smp$n_parsed), " (mẫu ngẫu nhiên)")
  if (!is.null(s1)) {
    n_pmc <- s1v("có PMCID")
    flow$rerun[flow$key == "shared_data"] <- paste0("≈ ", fmt_n(round(n_pmc * smp$pct_open_data / 100, -2)),
                                                   " (ngoại suy: tỉ lệ mẫu × ", fmt_n(n_pmc), " bài có PMCID)")
    flow$rerun[flow$key == "general_repo"] <- paste0("≈ ", fmt_n(round(n_pmc * smp$pct_general_of_all / 100, -2)),
                                                    " (ngoại suy)")
  }
  flow$rerun[flow$key == "shared_data_pct"] <- sprintf("%.1f (95%% CI %.1f–%.1f; mẫu n = %s)",
    smp$pct_open_data, smp$pct_open_lo, smp$pct_open_hi, fmt_n(smp$n_parsed))
  flow$rerun[flow$key == "general_repo_pct"] <- sprintf("%.1f (95%% CI %.1f–%.1f; n sharers = %s)",
    smp$pct_general_of_open, smp$pct_general_lo, smp$pct_general_hi, fmt_n(smp$n_open_data))
}
if (!is.null(genR)) {
  flow$rerun[flow$key == "fair_eq_1"] <- fmt_n(gv(genR, "fair_eq_1"))
  flow$rerun[flow$key == "n_analysed"] <- fmt_n(gv(genR, "n_analysed"))
}
flow$match <- verdict(ifelse(is.na(flow$reproduced), NA, num_eq(flow$paper_value, flow$reproduced, 0)))
flow$note[flow$key == "n_journals"] <- "số tạp chí trên 6.180 bài (trên 5.700 bài là 1.011)"
flow$note[flow$key %in% c("shared_data", "general_repo", "shared_data_pct", "general_repo_pct")] <-
  "tái lập = không thể (tác giả không chia sẻ output rtransparent của 257 nghìn bài); chạy lại = ước lượng trên mẫu ngẫu nhiên"
flow$note[flow$key == "oa_fulltext"] <- paste0(
  "chạy lại (EPMC 12/2026) ít hơn: nhiều bài COVID-19 nay không còn cờ OA/license mở ",
  "(nhiều khả năng do nhà xuất bản chỉ mở tạm thời trong đại dịch); 5.907/6.180 bài của paper còn trong tập OA")
write.csv(flow, file.path(cmp_dir, "comparison_flow.csv"), row.names = FALSE)

# ---------------------------------------------------------------------------------
# 2. Table 1
# ---------------------------------------------------------------------------------
t1p <- pv("table1_fair_metrics.csv"); t1o <- oc("original", "table1_fair_metrics.csv")
t1r <- oc("fuji_rerun", "table1_fair_metrics.csv")
t1 <- t1p %>% left_join(t1o %>% select(metric, o_mean = mean, o_sd = sd, o_min = min, o_max = max), by = "metric")
t1 <- t1 %>% mutate(
  paper = sprintf("%.1f (%.2f) [%s–%s]", paper_mean, paper_sd, paper_min, paper_max),
  reproduced = sprintf("%s (%s) [%s–%s]", r1(o_mean), r2(o_sd), o_min, o_max),
  match = verdict(num_eq(round(o_mean, 1), paper_mean, 0.05) & num_eq(o_sd, paper_sd, 0.005 + 1e-6) &
                    num_eq(o_min, paper_min, 0) & num_eq(o_max, paper_max, 0)))
if (!is.null(t1r)) {
  tot <- rd(CACHE_DIR, "fuji", "fuji_results.csv")
  totals <- if (!is.null(tot)) sapply(t1p$metric, function(m) { v <- tot[[paste0("total_", m)]]; v <- v[!is.na(v)]; if (length(v)) max(v) else NA }) else NA
  t1 <- t1 %>% left_join(t1r %>% select(metric, r_n = n, r_mean = mean, r_sd = sd, r_min = min, r_max = max), by = "metric") %>%
    mutate(rerun = sprintf("%s (%s) [%s–%s]", r1(r_mean), r2(r_sd), r_min, r_max),
           fuji_max_score = paste0("0–", totals[metric]))
}
t1_out <- t1 %>% select(metric, paper, paper_possible, reproduced, match, any_of(c("rerun", "fuji_max_score")))
write.csv(t1_out, file.path(cmp_dir, "comparison_table1.csv"), row.names = FALSE)

# ---------------------------------------------------------------------------------
# 3. FAIR levels (Fig 2)
# ---------------------------------------------------------------------------------
lp <- pv("fair_levels.csv"); lo <- oc("original", "fair_levels.csv"); lr <- oc("fuji_rerun", "fair_levels.csv")
lv <- lp %>% left_join(lo %>% select(component, level, o_pct = pct), by = c("component", "level")) %>%
  mutate(o_pct = coalesce(o_pct, 0), reproduced = r1(o_pct),
         match = verdict(num_eq(round(o_pct, 1), paper_pct, 0.05)))
if (!is.null(lr)) lv <- lv %>% left_join(lr %>% select(component, level, r_pct = pct), by = c("component", "level")) %>%
  mutate(rerun = r1(coalesce(r_pct, 0)))
lv_out <- lv %>% transmute(component, level, paper = r1(paper_pct), reproduced, match,
                           rerun = if (!is.null(lr)) rerun else NULL, source)
write.csv(lv_out, file.path(cmp_dir, "comparison_fair_levels.csv"), row.names = FALSE)

# ---------------------------------------------------------------------------------
# 4. Table 2–4
# ---------------------------------------------------------------------------------
grp_cmp <- function(pfile, ofile) {
  p <- pv(pfile); o <- oc("original", ofile); r <- oc("fuji_rerun", ofile)
  x <- p %>% left_join(o %>% select(group, o_n = n, o_mean = mean, o_sd = sd, o_fmt = formatted), by = "group")
  x <- x %>% mutate(
    paper = ifelse(group == "p_value", as.character(paper_mean), paste0(r2(as.numeric(paper_mean)), " (", r2(paper_sd), ")")),
    reproduced = ifelse(group == "p_value", o_fmt, o_fmt),
    n_paper = paper_n, n_reproduced = o_n,
    match = ifelse(group == "p_value", verdict(paper == reproduced),
                   verdict(num_eq(n_paper, n_reproduced, 0) & paper == reproduced)))
  if (!is.null(r)) x <- x %>% left_join(r %>% select(group, n_rerun = n, rerun = formatted), by = "group")
  x %>% select(group, n_paper, paper, n_reproduced, reproduced, match, any_of(c("n_rerun", "rerun")),
               any_of("note"))
}
t2 <- grp_cmp("table2_article_type.csv", "table2_article_type.csv")
t3 <- grp_cmp("table3_journal_area.csv", "table3_journal_area.csv")
t4 <- grp_cmp("table4_repository.csv", "table4_repository.csv")
write.csv(t2, file.path(cmp_dir, "comparison_table2_article_type.csv"), row.names = FALSE)
write.csv(t3, file.path(cmp_dir, "comparison_table3_journal_area.csv"), row.names = FALSE)
write.csv(t4, file.path(cmp_dir, "comparison_table4_repository.csv"), row.names = FALSE)

# ---------------------------------------------------------------------------------
# 5. Table 5
# ---------------------------------------------------------------------------------
t5p <- pv("table5_r2.csv"); t5o <- oc("original", "table5_r2.csv"); t5r <- oc("fuji_rerun", "table5_r2.csv")
t5 <- t5p %>% left_join(t5o %>% select(model, n_obs, r2, adj_r2, p_sjr2020, p_citedByCount), by = "model") %>%
  mutate(reproduced_r2 = sprintf("%.4f", r2), reproduced_adj_r2 = sprintf("%.4f", adj_r2),
         match_paper = verdict(num_eq(r2, paper_r2, 0.00005)),
         match_analysis_pdf = verdict(num_eq(r2, analysis_pdf_r2, 0.000005) & n_obs == analysis_pdf_n),
         p_sjr2020 = sprintf("%.3f", p_sjr2020), p_citedByCount = sprintf("%.3f", p_citedByCount))
if (!is.null(t5r)) t5 <- t5 %>% left_join(t5r %>% transmute(model, rerun_r2 = sprintf("%.4f", r2), rerun_n = n_obs), by = "model")
t5_out <- t5 %>% select(model, paper_r2, analysis_pdf_r2, n_obs, reproduced_r2, reproduced_adj_r2,
                        match_paper, match_analysis_pdf, p_sjr2020, p_citedByCount, any_of(c("rerun_r2", "rerun_n")))
write.csv(t5_out, file.path(cmp_dir, "comparison_table5_r2.csv"), row.names = FALSE)

# ---------------------------------------------------------------------------------
# 6. Fig 3
# ---------------------------------------------------------------------------------
f3p <- pv("fig3_yearly_means.csv"); f3o <- oc("original", "fig3_yearly_means.csv"); f3r <- oc("fuji_rerun", "fig3_yearly_means.csv")
v_all <- unique(f3o$variant)[1]; v_ex <- unique(f3o$variant)[2]
f3 <- f3p %>%
  left_join(f3o %>% filter(variant == v_all) %>% select(component, year, all_rows = mean), by = c("component", "year")) %>%
  left_join(f3o %>% filter(variant == v_ex) %>% select(component, year, excl_fair1 = mean), by = c("component", "year")) %>%
  mutate(match_all_rows = verdict(num_eq(all_rows, paper_mean_approx, 0.025)),
         match_excl_fair1 = verdict(num_eq(excl_fair1, paper_mean_approx, 0.025)))
if (!is.null(f3r)) f3 <- f3 %>% left_join(f3r %>% filter(variant == v_all) %>% select(component, year, rerun_all_rows = mean), by = c("component", "year"))
f3 <- f3 %>% mutate(across(any_of(c("all_rows", "excl_fair1", "rerun_all_rows")), ~ sprintf("%.2f", .x)))
write.csv(f3 %>% select(-source), file.path(cmp_dir, "comparison_fig3.csv"), row.names = FALSE)

# ---------------------------------------------------------------------------------
# 7. Độ khớp từng URL: điểm gốc vs điểm F-UJI chấm lại
# ---------------------------------------------------------------------------------
agree_tab <- NULL; agree_comp <- NULL
rr <- rd(OUT_DIR, "fuji_rerun", "fuji_rerun_scores.csv")
if (!is.null(rr)) {
  source(file.path(REPRO_DIR, "R", "analysis_lib.R"))
  orig <- read_final() %>% select(pmid, data_url, FAIR, F, A, I, R)
  j <- orig %>% inner_join(rr %>% filter(status == "ok") %>%
                             select(pmid, FAIR_new = FAIR, F_new = F, A_new = A, I_new = I, R_new = R), by = "pmid") %>%
    mutate(repository = coalesce(classify_repository(data_url), "other"))
  ag <- function(d) tibble::tibble(
    n = nrow(d), mean_orig = mean(d$FAIR), mean_rerun = mean(d$FAIR_new),
    mean_diff = mean(d$FAIR_new - d$FAIR), pct_identical = 100 * mean(d$FAIR_new == d$FAIR),
    pct_within_1 = 100 * mean(abs(d$FAIR_new - d$FAIR) <= 1),
    spearman = suppressWarnings(cor(d$FAIR, d$FAIR_new, method = "spearman")),
    pct_orig_eq1 = 100 * mean(d$FAIR == 1), pct_rerun_eq1 = 100 * mean(d$FAIR_new == 1))
  agree_tab <- bind_rows(ag(j) %>% mutate(repository = "TẤT CẢ"),
                         j %>% group_by(repository) %>% group_modify(~ ag(.x)) %>% ungroup()) %>%
    select(repository, everything()) %>% arrange(desc(n))
  write.csv(agree_tab, file.path(cmp_dir, "comparison_url_level_agreement.csv"), row.names = FALSE)
  agree_comp <- bind_rows(lapply(c("FAIR", "F", "A", "I", "R"), function(m) tibble::tibble(
    component = m, mean_orig = mean(j[[m]]), mean_rerun = mean(j[[paste0(m, "_new")]]),
    pct_identical = 100 * mean(j[[m]] == j[[paste0(m, "_new")]]),
    spearman = suppressWarnings(cor(j[[m]], j[[paste0(m, "_new")]], method = "spearman")))))
  write.csv(agree_comp, file.path(cmp_dir, "comparison_url_level_by_component.csv"), row.names = FALSE)
}

# ---------------------------------------------------------------------------------
# 8. Các bước pipeline
# ---------------------------------------------------------------------------------
s4 <- rd(OUT_DIR, "stage4", "stage4_url_recall.csv")
s4r <- rd(OUT_DIR, "stage4", "stage4_url_recall_by_repository.csv")
s5 <- rd(OUT_DIR, "stage5", "agreement.csv")
s6b <- rd(OUT_DIR, "stage6b", "url_status_by_repository.csv")
s6m <- rd(OUT_DIR, "stage6b", "url_metadata_by_repository.csv")
cov_txt <- if (file.exists(file.path(OUT_DIR, "fuji_rerun", "coverage.txt")))
  readLines(file.path(OUT_DIR, "fuji_rerun", "coverage.txt")) else character()


# ---------------------------------------------------------------------------------
# 0. Các nhận định chính của bài báo (Abstract/Results/Discussion): còn đúng không?
# ---------------------------------------------------------------------------------
LBL <- c(review = "Review", other_research = "Research article", observational = "Observational",
         rct = "RCT", letters = "Letter", dentistry = "Dentistry", neuroscience = "Neuroscience",
         dataverse = "Harvard Dataverse", github = "GitHub", zenodo = "Zenodo", figshare = "figshare",
         mendeley = "Mendeley Data", dryad = "Dryad", osf = "OSF", gigadb = "GigaDB",
         dataversenl = "DataverseNL", immunology = "Immunology", biochemistry = "Biochemistry",
         nursing = "Nursing", multidisciplinary = "Multidisciplinary", pharmacology = "Pharmacology",
         health = "Health", medicine = "Medicine", psychology = "Psychology", repository = "repository", journal_area = "lĩnh vực tạp chí",
         article_type = "loại bài báo")
lbl <- function(x) ifelse(x %in% names(LBL), LBL[x], x)
grp_ext <- function(tag, file, which, exclude = c("p_value", "other")) {
  d <- oc(tag, file); if (is.null(d)) return(NA_character_)
  d <- d[!d$group %in% exclude, ]
  pick <- function(d) { i <- if (which == "max") which.max(d$mean) else which.min(d$mean)
                        sprintf("%s (%.2f; n = %s)", lbl(d$group[i]), d$mean[i], fmt_n(d$n[i])) }
  out <- pick(d)
  # nhóm cực trị chỉ có vài bài -> ghi thêm kết quả khi bỏ nhóm n < 5
  i <- if (which == "max") which.max(d$mean) else which.min(d$mean)
  if (d$n[i] < 5 && any(d$n >= 5)) out <- paste0(out, "; bỏ nhóm n < 5: ", pick(d[d$n >= 5, ]))
  out
}
grp_p <- function(tag, file) {
  d <- oc(tag, file); if (is.null(d)) return(NA_character_)
  p <- d$mean[d$group == "p_value"]; if (p < 0.001) "p < 0.001" else sprintf("p = %.2f", p)
}
r2_top <- function(tag) {
  d <- oc(tag, "table5_r2.csv"); if (is.null(d)) return(NA_character_)
  d <- d[d$model != "full", ]; i <- which.max(d$r2)
  sprintf("%s (R² = %.3f)", lbl(d$model[i]), d$r2[i])
}
cov_p <- function(tag) {
  d <- oc(tag, "table5_r2.csv"); if (is.null(d)) return(NA_character_)
  sprintf("p nhỏ nhất: SJR %.3f, trích dẫn %.3f", min(d$p_sjr2020), min(d$p_citedByCount))
}
comp_rel <- function(tag) {   # mean / điểm tối đa theo bài báo (F 7, A 3, I 4, R 8)
  d <- oc(tag, "table1_fair_metrics.csv"); if (is.null(d)) return(NA_character_)
  mx <- c(F = 7, A = 3, I = 4, R = 8); d <- d[d$metric %in% names(mx), ]
  rel <- setNames(d$mean / mx[d$metric], d$metric)
  sprintf("cao nhất %s (%.0f%%), thấp nhất %s (%.0f%%)", names(which.max(rel)), 100 * max(rel),
          names(which.min(rel)), 100 * min(rel))
}
trend <- function(tag) {
  d <- oc(tag, "fig3_yearly_means.csv"); if (is.null(d)) return(NA_character_)
  d <- d[grepl("^all_rows", d$variant), ]
  ch <- sapply(c("F", "A", "I", "R"), function(m) d$mean[d$component == m & d$year == 2023] -
                                                  d$mean[d$component == m & d$year == 2020])
  paste0("2020→2023: ", paste(sprintf("%s %+.2f", names(ch), ch), collapse = ", "))
}
claims <- tibble::tribble(
  ~id, ~claim, ~paper, ~fun,
  "C1", "Loại bài có điểm FAIR cao nhất", "Review (9.80; n = 160)", function(t) grp_ext(t, "table2_article_type.csv", "max"),
  "C2", "Loại bài có điểm FAIR thấp nhất", "Letter (7.83; n = 55)", function(t) grp_ext(t, "table2_article_type.csv", "min"),
  "C3", "Khác biệt theo loại bài không có ý nghĩa thống kê (Kruskal–Wallis)", "p = 0.15", function(t) grp_p(t, "table2_article_type.csv"),
  "C4", "Lĩnh vực tạp chí có điểm cao nhất (không tính nhóm 'other')", "Dentistry (13.67; n = 3)", function(t) grp_ext(t, "table3_journal_area.csv", "max"),
  "C5", "Lĩnh vực tạp chí có điểm thấp nhất", "Neuroscience (8.16; n = 63)", function(t) grp_ext(t, "table3_journal_area.csv", "min"),
  "C6", "Khác biệt theo lĩnh vực tạp chí có ý nghĩa thống kê", "p < 0.001", function(t) grp_p(t, "table3_journal_area.csv"),
  "C7", "Repository có điểm cao nhất", "Harvard Dataverse (15.79; n = 244)", function(t) grp_ext(t, "table4_repository.csv", "max"),
  "C8", "Repository có điểm thấp nhất", "GitHub (4.50; n = 2,152)", function(t) grp_ext(t, "table4_repository.csv", "min"),
  "C9", "Khác biệt theo repository có ý nghĩa thống kê", "p < 0.001", function(t) grp_p(t, "table4_repository.csv"),
  "C10", "Yếu tố ảnh hưởng nhất đến điểm FAIR (R² cao nhất)", "repository (R² = 0.809)", function(t) r2_top(t),
  "C11", "Số trích dẫn và SJR không có ý nghĩa trong mọi mô hình", "mọi p > 0.29", function(t) cov_p(t),
  "C12", "Thành phần đạt tốt nhất / thiếu hụt nhất (so với điểm tối đa)", "cao nhất F, thấp nhất R", function(t) comp_rel(t),
  "C13", "Xu hướng theo năm (Fig 3)", "giảm nhẹ ở cả 4 thành phần", function(t) trend(t))
claims$reproduced <- vapply(claims$fun, function(f) f("original"), "")
claims$rerun <- if (has_rerun) vapply(claims$fun, function(f) f("fuji_rerun"), "") else NA_character_
holds <- function(id, v) {
  if (is.na(v)) return(NA)
  switch(id,
    C1 = startsWith(v, "Review"), C2 = startsWith(v, "Letter"),
    C3 = !grepl("<", v) && as.numeric(sub(",", ".", sub("p = ", "", v))) >= 0.05,
    C4 = startsWith(v, "Dentistry"), C5 = startsWith(v, "Neuroscience"),
    C6 = grepl("<", v) || as.numeric(sub("p = ", "", v)) < 0.05,
    C7 = startsWith(v, "Harvard Dataverse"), C8 = grepl("GitHub", v),
    C9 = grepl("<", v) || as.numeric(sub("p = ", "", v)) < 0.05,
    C10 = startsWith(v, "repository"),
    C11 = all(as.numeric(regmatches(v, gregexpr("[0-9]+\\.[0-9]+", v))[[1]]) > 0.29),
    C12 = grepl("cao nhất F", v) && grepl("thấp nhất R", v),
    C13 = { x <- as.numeric(regmatches(v, gregexpr("[-+][0-9.]+", v))[[1]]); all(x < 0) },
    NA)
}
verdict2 <- function(x) ifelse(is.na(x), "", ifelse(x, "✔ giữ nguyên", "✘ thay đổi"))
claims$match_reproduced <- verdict2(mapply(holds, claims$id, claims$reproduced))
claims$match_rerun <- verdict2(mapply(holds, claims$id, claims$rerun))
claims$note <- ""
claims$note[claims$id == "C4"] <- "Dentistry chỉ có n = 3"
claims$note[claims$id == "C8"] <- "Chạy lại: tính cả nhóm n = 1 thì DataverseNL thấp nhất; trong các nhóm n ≥ 5, GitHub vẫn thấp nhất"
claims$note[claims$id == "C11"] <- paste0("Bài báo viết sai: p(SJR) ở mô hình lĩnh vực tạp chí là 0.276 < 0.29, nhưng kết luận 'không có ý nghĩa' (p ≥ 0.05) vẫn đúng ở bản tái lập. ",
                                          "Chạy lại: SJR có ý nghĩa ở mô hình loại bài (p = 0.012) và mô hình đầy đủ")
claims$note[claims$id == "C12"] <- "Điểm tối đa dùng theo bài báo (F 7, A 3, I 4, R 8)"
claims$note[claims$id == "C13"] <- "Chạy lại: mức giảm nhỏ hơn nhiều (≤ 0.1 điểm)"
claims_out <- claims %>% select(id, claim, paper, reproduced, match_reproduced, rerun, match_rerun, note)
write.csv(claims_out, file.path(cmp_dir, "comparison_key_findings.csv"), row.names = FALSE)

# ---------------------------------------------------------------------------------
# COMPARISON.md
# ---------------------------------------------------------------------------------
fmt_df <- function(df) df %>% mutate(across(where(is.numeric), ~ ifelse(is.na(.x), "", format(round(.x, 3), big.mark = ",", trim = TRUE))))
add("# So sánh kết quả: bài báo vs tái lập vs chạy lại", "",
    "Bài báo: Sofi-Mahmudi A. et al. (2024), *COVID-19-related research data availability and quality according to the FAIR principles: A meta-research study*, PLoS ONE 19(11): e0313991.", "",
    paste0("Sinh tự động bởi `R/08_compare.R` ngày ", Sys.Date(), "."), "",
    "Ý nghĩa các cột:", "",
    "- **paper**: số liệu in trong bài báo (một số chi tiết lấy từ file phân tích gốc `covid_fairness_analysis.pdf` trên OSF).",
    "- **reproduced**: chạy lại code phân tích (dịch từ `covid_fairness_analysis.qmd`) trên dữ liệu gốc `covid_fairness_results_final.csv` của tác giả. Đây là kiểm tra *tái lập tính toán* (computational reproducibility).",
    "- **rerun**: chạy lại các bước thu thập dữ liệu với cùng cấu hình vào 12/2026 (Europe PMC + LitCovid, rtransparent, F-UJI 2.2.7). Đây là kiểm tra *tái lập toàn bộ pipeline*; kết quả chịu ảnh hưởng của việc dữ liệu/website thay đổi sau năm 2023.",
    "- **✔ khớp / ✘ lệch**: so ở đúng độ chính xác mà bài báo in ra.", "")

add("## 0. Các nhận định chính của bài báo", "",
    "Mỗi dòng là một nhận định trong Abstract/Results/Discussion. `reproduced` = tính lại từ dữ liệu gốc của tác giả; `rerun` = tính từ điểm F-UJI chấm lại năm 2026. Bài báo không phân tích theo trường/đơn vị của tác giả.", "",
    kable_md(claims_out))
add("## 1. Luồng chọn mẫu và đặc điểm chung", "")
fmt_flow <- function(x) ifelse(is.na(x), "—",
  ifelse(x == round(x), formatC(x, format = "d", big.mark = ","), formatC(x, format = "f", digits = 1)))
add(kable_md(flow %>% transmute(`chỉ số` = label, paper = fmt_flow(paper_value),
                                reproduced = fmt_flow(reproduced),
                                match, rerun = coalesce(rerun, "—"), `ghi chú` = note)))
add("## 2. Table 1 — Điểm FAIR (mean (SD) [min–max]), n = 5.700", "")
add(kable_md(t1_out))
add("## 3. Fig 2 — Mức tuân thủ FAIR (%)", "")
add(kable_md(lv_out %>% select(-source)))
add("## 4. Table 2 — Điểm FAIR theo loại bài báo (mean (SD))", "", kable_md(fmt_df(t2)))
add("## 5. Table 3 — Điểm FAIR theo lĩnh vực tạp chí (mean (SD))", "", kable_md(fmt_df(t3)))
add("## 6. Table 4 — Điểm FAIR theo repository (mean (SD))", "", kable_md(fmt_df(t4)))
add("## 7. Table 5 — R² của các mô hình hồi quy tuyến tính (hiệu chỉnh theo số trích dẫn và SJR)", "",
    kable_md(fmt_df(t5_out)))
add("## 8. Fig 3 — Trung bình theo năm của F, A, I, R", "",
    "Giá trị paper đọc xấp xỉ từ hình (sai số khoảng ±0,02). `all_rows` = tính trên toàn bộ 6.180 bài (kể cả FAIR = 1); `excl_fair1` = trên 5.700 bài.", "",
    kable_md(f3 %>% select(-paper_mean_approx, everything()) %>% select(component, year, paper = paper_mean_approx, everything())))
if (!is.null(agree_tab)) {
  add("## 9. Độ khớp từng URL: điểm FAIR gốc (2023) vs F-UJI 2.2.7 chấm lại (12/2026)", "",
      if (length(cov_txt)) paste0("Độ phủ: ", paste(cov_txt, collapse = "; "), ".") else "", "",
      kable_md(fmt_df(agree_tab)), kable_md(fmt_df(agree_comp)))
}
add("## 10. Các bước pipeline khác", "")
if (!is.null(s5)) add("**Stage 5 — dựng lại biến phân loại (L·OVE, pubType, SCImago 2022)**", "", kable_md(fmt_df(s5)))
if (!is.null(s3)) add("**Stage 3 — rtransparent (oddpub)**", "", kable_md(fmt_df(s3)))
if (!is.null(s4)) add("**Stage 4 — trích xuất URL tự động (recall của URL cuối cùng sau sàng lọc thủ công)**", "",
                     "`strict` = DOI/URL chuẩn hoá trùng nhau; `record_id` = cùng repository và cùng mã bản ghi (người sàng lọc thường đổi DOI thành URL trang landing; `xml_text()` nối liền các node nên ứng viên hay dính ký tự rác ở cuối).", "",
                     kable_md(fmt_df(s4)), if (!is.null(s4r)) kable_md(fmt_df(s4r)) else "")
if (!is.null(s6b)) add("**Stage 6b — khả năng truy cập URL dữ liệu (User-Agent F-UJI)**", "", kable_md(fmt_df(s6b)))
if (!is.null(s6m)) add("**Stage 6b — trang landing có metadata nhúng (JSON-LD / Dublin Core / citation / RDFa) mà F-UJI đọc được**", "",
                       kable_md(fmt_df(s6m)))

writeLines(md, file.path(cmp_dir, "COMPARISON.md"))
say("Đã ghi ", file.path(cmp_dir, "COMPARISON.md"))
