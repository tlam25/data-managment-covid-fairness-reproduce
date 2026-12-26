# =============================================================================
# Stage 9 — Phân tích mới (không có trong bài báo), dựa trên:
#   - dữ liệu gốc của tác giả (điểm F-UJI 2023, 6.180 URL)
#   - điểm F-UJI chấm lại 12/2026 (outputs/fuji_rerun/fuji_rerun_scores.csv)
#   - điểm từng metric F-UJI 2026 (cache/fuji/fuji_metrics.csv)
# Phân loại repository / lĩnh vực / loại bài dùng đúng hàm của analysis_lib.R.
#   N1  Hồ sơ chỉ số con (% điểm tối đa) theo repository, 2023 vs 2026
#   N2  Xu hướng theo năm: do chất lượng giảm hay do thay đổi cơ cấu repository?
#   N3  Khác biệt theo lĩnh vực tạp chí có phải do lựa chọn repository?
#   N4  Dạng liên kết: DOI hay URL trang landing
#   N5  Độ ổn định của điểm từng URL 2023 -> 2026
#   N6  Khoảng cách tới điểm tối đa; metric nào không URL nào đạt (2026)
# Đầu ra: outputs/new_insights/*.csv, outputs/new_insights/figures/*.png
# =============================================================================
source(file.path(dirname(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])), "utils.R"))
source(file.path(REPRO_DIR, "R", "analysis_lib.R"))

OUT <- file.path(OUT_DIR, "new_insights")
dir.create(file.path(OUT, "figures"), recursive = TRUE, showWarnings = FALSE)
wr <- function(df, name) write_out(df, "new_insights", name)

# ---- Bảng màu (palette mặc định đã kiểm định của skill dataviz, nền sáng) ----
COL <- c("#257de0", "#f47230", "#00b894", "#f2a600", "#ee7fac", "#008a17", "#6a4ce2", "#ec4647")
INK <- "#191919"; INK2 <- "#666666"; GRID <- "#e6e6e6"
theme_n <- function() theme_minimal(base_size = 11) + theme(
  panel.grid.minor = element_blank(), panel.grid.major = element_line(colour = GRID, linewidth = 0.3),
  text = element_text(colour = INK), axis.text = element_text(colour = INK2),
  plot.title = element_text(face = "bold", size = 12), plot.subtitle = element_text(colour = INK2, size = 9.5),
  plot.caption = element_text(colour = INK2, size = 8, hjust = 0), legend.position = "top")
save_fig <- function(p, name, w = 8, h = 5) ggsave(file.path(OUT, "figures", name), p, width = w, height = h, dpi = 150, bg = "white")

REPO_LBL <- c(zenodo = "Zenodo", mendeley = "Mendeley Data", dryad = "Dryad", figshare = "figshare",
              dataverse = "Harvard Dataverse", osf = "OSF", github = "GitHub", gigadb = "GigaDB",
              dataversenl = "DataverseNL", openneuro = "OpenNeuro", other = "Không phân loại")
SUB <- c("F1", "F2", "F3", "F4", "A1", "I1", "I2", "I3", "R1", "R1.1", "R1.2", "R1.3")
# Điểm tối đa của F-UJI 2.2.7 + metric v0.5 (cột total_* trong cache/fuji/fuji_results.csv)
SUB_MAX <- c(F1 = 2, F2 = 2, F3 = 1, F4 = 2, A1 = 3, I1 = 2, I2 = 1, I3 = 1,
             R1 = 4, R1.1 = 2, R1.2 = 2, R1.3 = 2)
SUB_DESC <- c(F1 = "định danh duy nhất & bền vững", F2 = "metadata mô tả", F3 = "metadata chứa định danh dữ liệu",
              F4 = "metadata tìm được bởi máy", A1 = "giao thức truy cập / mức truy cập",
              I1 = "metadata theo chuẩn hình thức", I2 = "từ vựng có ngữ nghĩa", I3 = "liên kết tới thực thể khác",
              R1 = "nội dung dữ liệu được mô tả", R1.1 = "giấy phép", R1.2 = "nguồn gốc (provenance)",
              R1.3 = "chuẩn metadata cộng đồng")
SCORE <- c("FAIR", "F", "A", "I", "R", SUB)

# ---- Dữ liệu ----
final <- read_final()
names(final)[names(final) == "R1.1"] <- "R1.1"   # read.csv giữ nguyên tên
base <- final %>% mutate(
  article_type = case_first_true(final, ARTICLE_TYPE_RULES, ARTICLE_TYPE_OTHER),
  journal_area = case_first_true(final, JOURNAL_AREA_RULES, JOURNAL_AREA_OTHER),
  repository   = classify_repository(data_url),
  repo         = ifelse(is.na(repository), "other", repository),
  link_type    = ifelse(grepl("doi\\.org/|^doi:|^10\\.", data_url, ignore.case = TRUE), "DOI", "URL landing"))

rr <- read.csv(file.path(OUT_DIR, "fuji_rerun", "fuji_rerun_scores.csv"), stringsAsFactors = FALSE, check.names = FALSE)
names(rr) <- make.names(names(rr))
rr <- rr %>% filter(status == "ok") %>% select(pmid, all_of(make.names(SCORE)))
names(rr) <- c("pmid", SCORE)

meta <- base %>% select(pmid, data_url, pubYear, firstPublicationDate, sjr2020, citedByCount,
                        article_type, journal_area, repository, repo, link_type)
s23 <- base %>% select(pmid, all_of(SCORE))
long <- bind_rows(
  meta %>% inner_join(s23, by = "pmid") %>% mutate(round = "2023"),
  meta %>% inner_join(rr,  by = "pmid") %>% mutate(round = "2026"))
ana <- long %>% filter(FAIR > 1)                      # tập phân tích như bài báo
say("2023: ", sum(long$round == "2023"), " URL (", sum(ana$round == "2023"), " phân tích); 2026: ",
    sum(long$round == "2026"), " URL (", sum(ana$round == "2026"), " phân tích)")

# =============================================================================
# N1 — Hồ sơ chỉ số con theo repository (% điểm tối đa), trên tập phân tích
# =============================================================================
keep_repo <- ana %>% count(round, repo) %>% group_by(repo) %>% filter(all(n >= 5), n() == 2) %>% pull(repo) %>% unique()
keep_repo <- setdiff(keep_repo, "other")
n1 <- ana %>% filter(repo %in% keep_repo) %>%
  select(round, repo, all_of(SUB)) %>%
  pivot_longer(all_of(SUB), names_to = "sub", values_to = "score") %>%
  group_by(round, repo, sub) %>%
  summarise(n = n(), mean = mean(score), pct_max = 100 * mean(score) / SUB_MAX[sub[1]], .groups = "drop")
n1_all <- ana %>% select(round, all_of(SUB)) %>%
  pivot_longer(all_of(SUB), names_to = "sub", values_to = "score") %>%
  group_by(round, sub) %>%
  summarise(n = n(), mean = mean(score), pct_max = 100 * mean(score) / SUB_MAX[sub[1]], .groups = "drop") %>%
  mutate(repo = "all")
n1 <- bind_rows(n1, n1_all) %>% mutate(description = SUB_DESC[sub], max = SUB_MAX[sub])
wr(n1 %>% mutate(across(c(mean, pct_max), ~ round(.x, 1))), "n1_subscore_profile_by_repository.csv")

repo_order <- ana %>% filter(round == "2023", repo %in% keep_repo) %>% group_by(repo) %>%
  summarise(m = mean(FAIR)) %>% arrange(m) %>% pull(repo)
p1 <- n1 %>% filter(repo != "all") %>%
  mutate(repo = factor(REPO_LBL[repo], levels = REPO_LBL[repo_order]),
         sub = factor(sub, levels = SUB)) %>%
  ggplot(aes(sub, repo, fill = pct_max)) +
  geom_tile(colour = "white", linewidth = 1) +
  geom_text(aes(label = round(pct_max), colour = pct_max > 55), size = 2.9) +
  scale_colour_manual(values = c(`TRUE` = "white", `FALSE` = INK), guide = "none") +
  scale_fill_gradient(low = "#f2f7fd", high = "#0b4a91", limits = c(0, 100), name = "% điểm tối đa") +
  facet_wrap(~ round, ncol = 1, labeller = labeller(round = c(`2023` = "F-UJI 2023 (dữ liệu của tác giả, n = 5.700)",
                                                              `2026` = "F-UJI 2.2.7 chấm lại 12/2026 (n = 4.135)"))) +
  labs(x = NULL, y = NULL, title = "N1. Mỗi repository thiếu gì? Điểm từng chỉ số con FAIR (% điểm tối đa)",
       subtitle = "Trung bình trên các URL có FAIR > 1; repository có ≥ 5 URL ở cả hai lần; sắp theo điểm FAIR 2023",
       caption = "Điểm tối đa theo F-UJI 2.2.7 / metric v0.5: F1 2, F2 2, F3 1, F4 2, A1 3, I1 2, I2 1, I3 1, R1 4, R1.1 2, R1.2 2, R1.3 2.") +
  theme_n() + theme(panel.grid.major = element_blank(), legend.position = "right")
save_fig(p1, "n1_subscore_heatmap.png", 9, 7)

# Metric-level 2026: tỉ lệ URL đạt (earned > 0) và % điểm đạt, theo repository
mt <- read.csv(file.path(CACHE_DIR, "fuji", "fuji_metrics.csv"), stringsAsFactors = FALSE) %>%
  semi_join(rr, by = "pmid") %>% left_join(meta %>% select(pmid, repo), by = "pmid")
n6m <- bind_rows(mt, mt %>% mutate(repo = "all")) %>%
  group_by(metric_identifier, repo) %>%
  summarise(n = n(), pct_any = 100 * mean(earned > 0), pct_points = 100 * sum(earned) / sum(total), .groups = "drop") %>%
  mutate(across(c(pct_any, pct_points), ~ round(.x, 1)))
wr(n6m, "n6_metric_pass_rate_2026.csv")

# =============================================================================
# N2 — Xu hướng theo năm: chuẩn hoá trực tiếp theo cơ cấu repository
# (trên toàn bộ URL như Fig 3 của bài báo, và trên tập phân tích FAIR > 1)
# =============================================================================
std_trend <- function(d, comp) {
  w <- d %>% count(repo) %>% mutate(w = n / sum(n)) %>% select(repo, w)       # cơ cấu chung
  cell <- d %>% group_by(pubYear, repo) %>% summarise(m = mean(.data[[comp]]), k = n(), .groups = "drop")
  crude <- d %>% group_by(pubYear) %>% summarise(n = n(), crude = mean(.data[[comp]]), .groups = "drop")
  # chuẩn hoá: chỉ dùng repository có mặt ở mọi năm (repository hiếm bị bỏ khỏi trọng số)
  full <- cell %>% group_by(repo) %>% filter(n_distinct(pubYear) == n_distinct(d$pubYear)) %>% ungroup()
  std <- full %>% inner_join(w, by = "repo") %>% group_by(pubYear) %>%
    summarise(standardized = sum(m * w) / sum(w), .groups = "drop")
  crude %>% left_join(std, by = "pubYear") %>% mutate(component = comp)
}
n2 <- bind_rows(lapply(c("all_rows", "analysed"), function(v) {
  bind_rows(lapply(c("FAIR", "F", "A", "I", "R"), function(cp) {
    bind_rows(lapply(c("2023", "2026"), function(r) {
      d <- if (v == "all_rows") long else ana
      std_trend(d %>% filter(round == r), cp) %>% mutate(round = r, set = v)
    }))
  }))
}))
wr(n2 %>% mutate(across(c(crude, standardized), ~ round(.x, 3))), "n2_year_trend_standardized.csv")

# Hệ số năm (năm dạng số, 2020 = 0) trước/sau khi điều chỉnh repository
n2_lm <- bind_rows(lapply(c("2023", "2026"), function(r) {
  bind_rows(lapply(c("all_rows", "analysed"), function(v) {
    d <- (if (v == "all_rows") long else ana) %>% filter(round == r) %>% mutate(yr = pubYear - 2020)
    m0 <- lm(FAIR ~ yr, data = d); m1 <- lm(FAIR ~ yr + factor(repo), data = d)
    tibble(round = r, set = v, n = nrow(d),
           slope_crude = coef(m0)[["yr"]], p_crude = summary(m0)$coefficients["yr", 4],
           slope_adj_repo = coef(m1)[["yr"]], p_adj_repo = summary(m1)$coefficients["yr", 4])
  }))
}))
wr(n2_lm %>% mutate(across(c(slope_crude, slope_adj_repo), ~ round(.x, 3)),
                    across(c(p_crude, p_adj_repo), ~ signif(.x, 2))), "n2_year_slope.csv")

# Cơ cấu repository theo năm (dữ liệu 2023, toàn bộ 6.180 URL)
TOP <- c("github", "osf", "zenodo", "figshare", "mendeley", "dataverse", "dryad")
n2_mix <- long %>% filter(round == "2023") %>%
  mutate(grp = ifelse(repo %in% TOP, repo, "other")) %>%
  count(pubYear, grp) %>% group_by(pubYear) %>% mutate(pct = 100 * n / sum(n)) %>% ungroup()
wr(n2_mix %>% mutate(pct = round(pct, 1)), "n2_repository_mix_by_year.csv")

mix_lv <- c(TOP, "other")
p2a <- n2_mix %>% mutate(grp = factor(grp, levels = rev(mix_lv), labels = rev(REPO_LBL[mix_lv]))) %>%
  ggplot(aes(factor(pubYear), pct, fill = grp)) +
  geom_col(width = 0.7, colour = "white", linewidth = 0.5) +
  scale_fill_manual(values = setNames(rev(c(COL[1:7], "#b3b3b3")), rev(REPO_LBL[mix_lv])), name = NULL,
                    guide = guide_legend(reverse = TRUE, nrow = 2)) +
  labs(x = "Năm xuất bản", y = "% số URL", title = "N2a. Cơ cấu repository theo năm xuất bản (dữ liệu 2023, 6.180 URL)",
       subtitle = "OSF (điểm thấp) tăng từ 20% lên 32%; figshare và Harvard Dataverse (điểm cao) giảm") + theme_n()
save_fig(p2a, "n2a_repository_mix_by_year.png", 8, 5)

p2b <- n2 %>% filter(set == "all_rows", component == "FAIR") %>%
  pivot_longer(c(crude, standardized), names_to = "kind", values_to = "v") %>%
  mutate(kind = factor(kind, c("crude", "standardized"), c("Trung bình thô (như Fig 3)", "Chuẩn hoá theo cơ cấu repository")),
         round = paste("F-UJI", round)) %>%
  ggplot(aes(pubYear, v, colour = kind)) +
  geom_line(linewidth = 0.8) + geom_point(size = 2.6) +
  facet_wrap(~ round) +
  scale_colour_manual(values = COL[1:2], name = NULL) +
  labs(x = "Năm xuất bản", y = "Điểm FAIR trung bình",
       title = "N2b. Một phần đáng kể của xu hướng giảm đến từ thay đổi cơ cấu repository",
       subtitle = "Toàn bộ URL (kể cả FAIR = 1, như Fig 3). Chuẩn hoá trực tiếp: giữ cơ cấu repository cố định ở mức chung các năm") +
  theme_n()
save_fig(p2b, "n2b_standardized_trend.png", 9, 4.8)

# =============================================================================
# N3 — Lĩnh vực tạp chí: kỳ vọng theo cơ cấu repository vs thực tế
# =============================================================================
n3 <- bind_rows(lapply(c("2023", "2026"), function(r) {
  d <- ana %>% filter(round == r)
  rm <- d %>% group_by(repo) %>% summarise(repo_mean = mean(FAIR), .groups = "drop")
  d %>% left_join(rm, by = "repo") %>% group_by(journal_area) %>%
    summarise(n = n(), observed = mean(FAIR), expected_from_repo = mean(repo_mean),
              pct_github = 100 * mean(repo == "github"), pct_osf = 100 * mean(repo == "osf"),
              pct_zenodo = 100 * mean(repo == "zenodo"), pct_figshare = 100 * mean(repo == "figshare"),
              .groups = "drop") %>%
    mutate(residual = observed - expected_from_repo, round = r)
}))
wr(n3 %>% mutate(across(where(is.double), ~ round(.x, 2))), "n3_journal_area_vs_repository_mix.csv")

r2 <- function(m) summary(m)$r.squared
n3_r2 <- bind_rows(lapply(c("2023", "2026"), function(r) {
  d <- ana %>% filter(round == r, !is.na(sjr2020), !is.na(citedByCount), !is.na(repository))
  m_cov <- lm(FAIR ~ sjr2020 + citedByCount, data = d)
  m_j   <- lm(FAIR ~ journal_area + sjr2020 + citedByCount, data = d)
  m_r   <- lm(FAIR ~ repository + sjr2020 + citedByCount, data = d)
  m_rj  <- lm(FAIR ~ repository + journal_area + sjr2020 + citedByCount, data = d)
  m_rt  <- lm(FAIR ~ repository + article_type + sjr2020 + citedByCount, data = d)
  a_j <- anova(m_r, m_rj); a_t <- anova(m_r, m_rt)
  tibble(round = r, n = nrow(d),
         r2_journal_alone = r2(m_j) - r2(m_cov),
         r2_journal_after_repo = r2(m_rj) - r2(m_r), p_journal_after_repo = a_j$`Pr(>F)`[2],
         r2_type_after_repo = r2(m_rt) - r2(m_r), p_type_after_repo = a_t$`Pr(>F)`[2],
         share_journal_effect_explained_by_repo = 1 - (r2(m_rj) - r2(m_r)) / (r2(m_j) - r2(m_cov)))
}))
wr(n3_r2 %>% mutate(across(starts_with("r2"), ~ round(.x, 4)), across(starts_with("p_"), ~ signif(.x, 2)),
                    share_journal_effect_explained_by_repo = round(share_journal_effect_explained_by_repo, 2)),
   "n3_journal_area_partial_r2.csv")

JLBL <- c(biochemistry = "Biochemistry", dentistry = "Dentistry", health = "Health professions",
          immunology = "Immunology", medicine = "Medicine", multidisciplinary = "Multidisciplinary",
          neuroscience = "Neuroscience", nursing = "Nursing", pharmacology = "Pharmacology",
          psychology = "Psychology", other = "Khác")
p3d <- n3 %>% filter(round == "2023", n >= 10) %>%
  mutate(lab = sprintf("%s (n = %s)", JLBL[journal_area], fmt_n(n)), lab = reorder(lab, observed))
p3 <- ggplot(p3d, aes(y = lab)) +
  geom_segment(aes(x = expected_from_repo, xend = observed, yend = lab), colour = "#b3b3b3", linewidth = 0.8) +
  geom_point(aes(x = expected_from_repo, colour = "Kỳ vọng từ cơ cấu repository"), size = 3) +
  geom_point(aes(x = observed, colour = "Thực tế"), size = 3) +
  scale_colour_manual(values = c(`Kỳ vọng từ cơ cấu repository` = COL[2], `Thực tế` = COL[1]), name = NULL) +
  labs(x = "Điểm FAIR trung bình", y = NULL,
       title = "N3. Khác biệt giữa các lĩnh vực tạp chí gần như chỉ phản ánh repository được chọn",
       subtitle = "Dữ liệu 2023 (FAIR > 1). Kỳ vọng = trung bình điểm repository của từng bài trong lĩnh vực; lĩnh vực có n ≥ 10") +
  theme_n()
save_fig(p3, "n3_journal_area_expected_vs_observed.png", 8.5, 5)

# =============================================================================
# N4 — DOI hay URL trang landing (trong cùng repository)
# =============================================================================
n4 <- long %>% filter(repo %in% c("zenodo", "figshare", "dryad", "mendeley", "dataverse", "osf")) %>%
  group_by(round, repo, link_type) %>%
  summarise(n = n(), pct_fair1 = 100 * mean(FAIR <= 1), mean_FAIR_all = mean(FAIR),
            mean_FAIR_analysed = ifelse(any(FAIR > 1), mean(FAIR[FAIR > 1]), NA_real_),
            mean_F1 = mean(F1), .groups = "drop")
wr(n4 %>% mutate(across(where(is.double), ~ round(.x, 2))), "n4_doi_vs_landing.csv")
n4_lm <- bind_rows(lapply(c("2023", "2026"), function(r) {
  d <- long %>% filter(round == r, repo %in% c("zenodo", "figshare", "dryad", "mendeley", "dataverse", "osf"))
  m <- lm(FAIR ~ link_type + factor(repo), data = d)
  cf <- summary(m)$coefficients["link_typeURL landing", ]
  tibble(round = r, n = nrow(d), pct_doi = 100 * mean(d$link_type == "DOI"),
         landing_minus_doi_adj_repo = cf[["Estimate"]], p = cf[["Pr(>|t|)"]])
}))
wr(n4_lm %>% mutate(across(c(pct_doi, landing_minus_doi_adj_repo), ~ round(.x, 2)), p = signif(p, 2)), "n4_doi_effect_lm.csv")

# Mất điểm 2023 -> 2026 theo dạng liên kết và năm xuất bản (repository có DOI, bỏ GitHub)
p23 <- s23 %>% select(pmid, FAIR23 = FAIR) %>% inner_join(rr %>% select(pmid, FAIR26 = FAIR), by = "pmid") %>%
  inner_join(meta, by = "pmid") %>% filter(repo %in% c("zenodo", "figshare", "dryad", "mendeley", "dataverse", "osf"))
n4_lost <- bind_rows(p23 %>% group_by(link_type, pubYear) %>%
                       summarise(n = n(), pct_lost = 100 * mean(FAIR23 > 1 & FAIR26 <= 1), .groups = "drop"),
                     p23 %>% group_by(link_type) %>%
                       summarise(n = n(), pct_lost = 100 * mean(FAIR23 > 1 & FAIR26 <= 1), .groups = "drop") %>%
                       mutate(pubYear = NA_integer_))
wr(n4_lost %>% mutate(pct_lost = round(pct_lost, 1)), "n4_lost_by_link_type_year.csv")

p4d <- n4 %>% mutate(lab = sprintf("%s", REPO_LBL[repo]),
                     round = paste("F-UJI", round))
lab_ord <- p4d %>% filter(round == "F-UJI 2023", link_type == "DOI") %>% arrange(mean_FAIR_all) %>% pull(lab)
p4 <- p4d %>% mutate(lab = factor(lab, levels = lab_ord)) %>%
  ggplot(aes(mean_FAIR_all, lab, colour = link_type)) +
  geom_line(aes(group = lab), colour = "#b3b3b3", linewidth = 0.8) +
  geom_point(size = 3) +
  facet_wrap(~ round) +
  scale_colour_manual(values = c(DOI = COL[1], `URL landing` = COL[2]), name = "Dạng liên kết trong bài báo") +
  labs(x = "Điểm FAIR trung bình (tất cả URL, kể cả FAIR = 1)", y = NULL,
       title = "N4. Cùng repository, trích dẫn bằng DOI hay bằng URL trang landing?",
       subtitle = "2026: mọi URL landing của figshare, Harvard Dataverse, OSF chỉ còn FAIR = 1; URL DOI vẫn được chấm") +
  theme_n()
save_fig(p4, "n4_doi_vs_landing.png", 9, 4.5)

# =============================================================================
# N5 — Độ ổn định từng URL 2023 -> 2026
# =============================================================================
pair <- meta %>% inner_join(s23 %>% select(pmid, FAIR23 = FAIR), by = "pmid") %>%
  inner_join(rr %>% select(pmid, FAIR26 = FAIR), by = "pmid") %>% mutate(delta = FAIR26 - FAIR23)
stab <- function(d) d %>% summarise(
  n = n(), mean23 = mean(FAIR23), mean26 = mean(FAIR26), mean_delta = mean(delta),
  pct_identical = 100 * mean(delta == 0), pct_within1 = 100 * mean(abs(delta) <= 1),
  pct_up = 100 * mean(delta > 1), pct_down = 100 * mean(delta < -1),
  pct_lost = 100 * mean(FAIR23 > 1 & FAIR26 <= 1),
  spearman = suppressWarnings(cor(FAIR23, FAIR26, method = "spearman")), .groups = "drop")
n5_repo <- bind_rows(pair %>% group_by(repo) %>% stab(), pair %>% stab() %>% mutate(repo = "all")) %>% arrange(desc(n))
n5_year <- bind_rows(pair %>% group_by(pubYear) %>% stab(),
                     pair %>% filter(repo != "github") %>% group_by(pubYear) %>% stab() %>% mutate(subset = "không GitHub")) %>%
  mutate(subset = ifelse(is.na(subset), "tất cả", subset))
wr(n5_repo %>% mutate(across(where(is.double), ~ round(.x, 2))), "n5_stability_by_repository.csv")
wr(n5_year %>% mutate(across(where(is.double), ~ round(.x, 2))), "n5_stability_by_pubyear.csv")

lvl <- function(x) cut(x, c(-Inf, 1, 6, 12, Inf), labels = c("FAIR ≤ 1 (bị loại)", "1,5–6", "6,5–12", "> 12"))
n5_tr <- pair %>% count(l23 = lvl(FAIR23), l26 = lvl(FAIR26)) %>% group_by(l23) %>% mutate(pct_row = round(100 * n / sum(n), 1)) %>% ungroup()
wr(n5_tr, "n5_transition_matrix.csv")

# Thứ hạng repository giữa hai lần (n >= 5 trong tập phân tích ở cả hai lần)
rank_tab <- ana %>% filter(repo %in% keep_repo) %>% group_by(round, repo) %>%
  summarise(n = n(), mean = mean(FAIR), .groups = "drop") %>% group_by(round) %>%
  mutate(rank = rank(-mean)) %>% ungroup()
wr(rank_tab %>% mutate(mean = round(mean, 2)), "n5_repository_rank.csv")
rk <- rank_tab %>% select(round, repo, rank) %>% pivot_wider(names_from = round, values_from = rank)
kt <- cor.test(rk$`2023`, rk$`2026`, method = "kendall", exact = TRUE)
writeLines(c(sprintf("kendall_tau %.3f", kt$estimate), sprintf("p %.3f", kt$p.value), paste("k", nrow(rk))),
           file.path(OUT, "n5_rank_kendall.txt"))

p5d <- n5_repo %>% filter(repo %in% keep_repo) %>%
  mutate(lab = sprintf("%s (n = %s)", REPO_LBL[repo], fmt_n(n)), lab = reorder(lab, mean23))
p5 <- ggplot(p5d, aes(y = lab)) +
  geom_segment(aes(x = mean23, xend = mean26, yend = lab), colour = "#b3b3b3", linewidth = 0.8) +
  geom_point(aes(x = mean23, colour = "2023 (bài báo)"), size = 3) +
  geom_point(aes(x = mean26, colour = "12/2026 (chạy lại)"), size = 3) +
  geom_text(aes(x = pmax(mean23, mean26) + 0.5, label = sprintf("%.0f%% mất điểm", pct_lost)),
            hjust = 0, size = 3, colour = INK2) +
  scale_colour_manual(values = c(`2023 (bài báo)` = COL[1], `12/2026 (chạy lại)` = COL[2]), name = NULL,
                      breaks = c("2023 (bài báo)", "12/2026 (chạy lại)")) +
  scale_x_continuous(limits = c(0, 19.5)) +
  labs(x = "Điểm FAIR trung bình (tất cả URL chấm được, kể cả FAIR = 1)", y = NULL,
       title = "N5. Cùng một URL, sau 3,5 năm: điểm FAIR theo repository",
       subtitle = "\"mất điểm\" = % URL có FAIR > 1 năm 2023 nhưng chỉ còn FAIR ≤ 1 năm 2026 (F-UJI không đọc được metadata)") +
  theme_n()
save_fig(p5, "n5_repository_2023_vs_2026.png", 9, 4.8)

# =============================================================================
# N6 — Khoảng cách tới điểm tối đa
# =============================================================================
n6 <- long %>% filter(FAIR > 1) %>% group_by(round) %>% summarise(
  n = n(), max_obs = max(FAIR), pct_ge_50 = 100 * mean(FAIR >= 12), pct_ge_67 = 100 * mean(FAIR >= 16),
  median = median(FAIR), .groups = "drop")
wr(n6 %>% mutate(across(where(is.double), ~ round(.x, 1))), "n6_ceiling.csv")
say("Xong: ", OUT)
