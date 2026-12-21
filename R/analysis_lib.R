# =============================================================================
# R/analysis_lib.R — Các phân tích thống kê của paper, dịch sát nghĩa từ
# covid_fairness_analysis.qmd (OSF) + phần Results của bài báo.
#   run_analysis(df, tag) ghi toàn bộ bảng/hình vào outputs/<tag>/
# Ghi chú tương đương:
#   - gtsummary::add_p() với biến liên tục và >2 nhóm dùng stats::kruskal.test
#     -> gọi trực tiếp kruskal.test (cùng kết quả, bớt phụ thuộc gói).
#   - R2 lấy "Multiple R-squared" từ summary(lm(...)) như tác giả ghi trong qmd.
# =============================================================================
suppressPackageStartupMessages({ library(ggplot2) })

fair_level <- function(x, max_score) {
  ifelse(x == 0, "incomplete", ifelse(x == 1, "initial",
         ifelse(x == max_score, "advanced", "moderate")))
}

case_first_true <- function(df, rules, other) {
  out <- rep(NA_character_, nrow(df))
  for (nm in names(rules)) {
    hit <- is.na(out) & as.logical(df[[nm]])
    out[hit %in% TRUE] <- rules[[nm]]
  }
  ifelse(is.na(out), other, out)
}

classify_repository <- function(url) {
  out <- rep(NA_character_, length(url))
  for (nm in names(REPOSITORY_RULES)) {
    hit <- is.na(out) & grepl(REPOSITORY_RULES[[nm]], url)
    out[hit] <- nm
  }
  out    # NA nếu không khớp (35 URL trong paper) — giống case_when không có TRUE ~
}

# gtsummary::style_number làm tròn "half away from zero" kèm epsilon (khác round()
# của R vốn cho 13.725 -> 13.72); dùng cho các bảng 2–4 vốn do gtsummary tạo ra.
round_half_up <- function(x, d) sign(x) * trunc(abs(x) * 10^d + 0.5 + sqrt(.Machine$double.eps)) / 10^d
fmt2 <- function(x) formatC(round_half_up(x, 2), format = "f", digits = 2)

format_p <- function(p) ifelse(is.na(p), NA_character_,
                               ifelse(p < 0.001, "<0.001", sprintf("%.2g", p)))

group_table <- function(df, group) {
  d <- df[!is.na(df[[group]]), ]
  tab <- d %>% group_by(group = .data[[group]]) %>%
    summarise(n = n(), mean = mean(FAIR), sd = sd(FAIR), .groups = "drop") %>%
    arrange(desc(mean))
  kw <- kruskal.test(d$FAIR ~ factor(d[[group]]))
  list(table = tab, kw = kw, n_missing = sum(is.na(df[[group]])))
}

run_analysis <- function(df, tag, title = tag) {
  out <- file.path(OUT_DIR, tag)
  dir.create(file.path(out, "figures"), showWarnings = FALSE, recursive = TRUE)
  res <- list()

  # ---------------- General characteristics (trên toàn bộ N, như qmd) -------------
  n_all <- nrow(df)
  yrs <- df %>% count(pubYear) %>% mutate(pct = 100 * n / n_all)
  types <- tibble::tibble(
    flag = c("is_reseach", "is_review", "is_observational", "is_rct", "is_letter"),
    n = sapply(flag, function(f) sum(as.logical(df[[f]]), na.rm = TRUE))) %>%
    mutate(pct = 100 * n / n_all)
  journals <- df %>% count(journalTitle, sort = TRUE)
  top5 <- head(journals, 5) %>% mutate(pct = 100 * n / n_all)
  n_fair1 <- sum(df$FAIR == EXCLUDE_FAIR_EQUAL_TO, na.rm = TRUE)
  gen <- bind_rows(
    tibble::tibble(key = "n_total", value = n_all),
    tibble::tibble(key = paste0("year_", yrs$pubYear), value = yrs$n),
    tibble::tibble(key = c("type_research", "type_review", "type_observational",
                           "type_rct", "type_letter"), value = types$n),
    tibble::tibble(key = "n_journals", value = nrow(journals)),
    tibble::tibble(key = paste0("top_journal_", 1:5), value = top5$n,
                   label = top5$journalTitle),
    tibble::tibble(key = "fair_eq_1", value = n_fair1),
    tibble::tibble(key = "n_analysed", value = n_all - n_fair1)
  )
  write_out(gen, tag, "general_characteristics.csv")
  res$general <- gen

  # ---------------- Loại FAIR == 1 (qmd: filter(FAIR != 1)) ----------------------
  all_rows <- df
  df <- df %>% filter(FAIR != EXCLUDE_FAIR_EQUAL_TO)

  # ---------------- Table 1 -------------------------------------------------------
  metrics <- c("FAIR", "F", "F1", "F2", "F3", "F4", "A", "A1", "I", "I1", "I2", "I3",
               "R", "R1", "R1.1", "R1.2", "R1.3")
  t1 <- tibble::tibble(
    metric = metrics,
    n = nrow(df),
    mean = sapply(metrics, function(m) mean(df[[m]])),
    sd = sapply(metrics, function(m) sd(df[[m]])),
    min = sapply(metrics, function(m) min(df[[m]])),
    max = sapply(metrics, function(m) max(df[[m]])))
  t1$formatted <- sprintf("%.1f (%.2f)", t1$mean, t1$sd)
  write_out(t1, tag, "table1_fair_metrics.csv")
  res$table1 <- t1

  # ---------------- FAIR levels (Fig 2) -------------------------------------------
  df <- df %>% mutate(
    Findability = fair_level(F, LEVEL_MAX[["F"]]),
    Accessibility = fair_level(A, LEVEL_MAX[["A"]]),
    Interoperability = fair_level(I, LEVEL_MAX[["I"]]),
    Reusability = fair_level(R, LEVEL_MAX[["R"]]))
  lv <- df %>% select(Findability:Reusability) %>%
    pivot_longer(everything(), names_to = "component", values_to = "level") %>%
    count(component, level) %>% complete(component, level, fill = list(n = 0)) %>%
    group_by(component) %>% mutate(pct = 100 * n / sum(n)) %>% ungroup()
  lv_ma <- lv %>% filter(level %in% c("moderate", "advanced")) %>%
    group_by(component) %>% summarise(n = sum(n), pct = sum(pct), .groups = "drop") %>%
    mutate(level = "moderate_or_advanced")
  levels_tab <- bind_rows(lv, lv_ma)
  write_out(levels_tab, tag, "fair_levels.csv")
  res$levels <- levels_tab

  plot_lv <- lv %>% mutate(
    level = factor(level, levels = c("advanced", "moderate", "initial", "incomplete")),
    component = factor(component, levels = c("Findability", "Accessibility",
                                             "Interoperability", "Reusability")))
  p2 <- ggplot(plot_lv, aes(x = component, y = pct, fill = level)) +
    geom_bar(position = "stack", stat = "identity") +
    scale_y_continuous(labels = scales::percent_format(scale = 1)) +
    scale_fill_manual(values = c(advanced = "green", moderate = "lightgreen",
                                 initial = "yellow", incomplete = "red"), drop = FALSE) +
    labs(x = "FAIR Metric", y = "Percent", fill = "FAIR Level",
         title = paste0("Fig 2 — FAIR level by metric (", title, ", n = ",
                        fmt_n(nrow(df)), ")")) +
    theme_minimal()
  ggsave(file.path(out, "figures", "fig2_fair_levels.png"), p2, width = 7, height = 5, dpi = 300)

  # ---------------- Table 2–4 -----------------------------------------------------
  df <- df %>% mutate(
    article_type = case_first_true(df, ARTICLE_TYPE_RULES, ARTICLE_TYPE_OTHER),
    journal_area = case_first_true(df, JOURNAL_AREA_RULES, JOURNAL_AREA_OTHER),
    repository = classify_repository(data_url))
  for (g in c("article_type", "journal_area", "repository")) {
    gt <- group_table(df, g)
    tab <- gt$table %>% mutate(formatted = paste0(fmt2(mean), " (", fmt2(sd), ")"))
    tab <- bind_rows(tab, tibble::tibble(group = "p_value", n = NA,
                                         mean = gt$kw$p.value, sd = NA,
                                         formatted = format_p(gt$kw$p.value)))
    attr(tab, "n_missing") <- gt$n_missing
    fname <- c(article_type = "table2_article_type.csv", journal_area = "table3_journal_area.csv",
               repository = "table4_repository.csv")[[g]]
    write_out(tab, tag, fname)
    res[[g]] <- tab
    res[[paste0(g, "_n_missing")]] <- gt$n_missing
  }

  # ---------------- Table 5: hồi quy tuyến tính -----------------------------------
  cov <- paste(LM_COVARIATES, collapse = " + ")
  forms <- list(
    repository   = paste("FAIR ~ repository +", cov),
    journal_area = paste("FAIR ~ journal_area +", cov),
    article_type = paste("FAIR ~ article_type +", cov),
    full         = paste("FAIR ~ article_type + journal_area + repository +", cov))
  t5 <- list(); coefs <- list()
  for (nm in names(forms)) {
    fit <- lm(as.formula(forms[[nm]]), data = df)
    s <- summary(fit); cf <- as.data.frame(s$coefficients)
    cf$term <- rownames(cf); cf$model <- nm
    coefs[[nm]] <- cf
    t5[[nm]] <- tibble::tibble(
      model = nm, formula = forms[[nm]], n_obs = length(fit$residuals),
      r2 = s$r.squared, adj_r2 = s$adj.r.squared,
      p_sjr2020 = cf["sjr2020", "Pr(>|t|)"], p_citedByCount = cf["citedByCount", "Pr(>|t|)"])
  }
  t5 <- bind_rows(t5)
  write_out(t5, tag, "table5_r2.csv")
  write_out(bind_rows(coefs) %>% select(model, term, everything()), tag,
            "table5_lm_coefficients.csv")
  res$table5 <- t5

  # ---------------- Fig 3: trung bình theo năm (95% CI) ---------------------------
  # Paper vẽ trên TOÀN BỘ 6.180 bài (kể cả FAIR = 1) theo pubYear — đã kiểm chứng
  # bằng cách so khớp giá trị; ta xuất cả hai biến thể.
  yearly <- function(d, variant) {
    d %>% select(pubYear, F, A, I, R) %>%
      pivot_longer(-pubYear, names_to = "component", values_to = "value") %>%
      group_by(component, year = pubYear) %>%
      summarise(n = n(), mean = mean(value), sd = sd(value), .groups = "drop") %>%
      mutate(se = sd / sqrt(n), lo = mean - qt(0.975, n - 1) * se,
             hi = mean + qt(0.975, n - 1) * se, variant = variant)
  }
  fig3 <- bind_rows(yearly(all_rows, "all_rows (như Fig 3 của paper)"),
                    yearly(df, "excluding FAIR = 1"))
  write_out(fig3, tag, "fig3_yearly_means.csv")
  res$fig3 <- fig3
  p3 <- ggplot(fig3 %>% filter(variant == fig3$variant[1]) %>%
                 mutate(component = factor(component, levels = c("F", "A", "I", "R"))),
               aes(x = year, y = mean, colour = component)) +
    geom_line() + geom_errorbar(aes(ymin = lo, ymax = hi), width = 0.25) +
    facet_grid(. ~ component) + scale_colour_viridis_d() +
    labs(x = "Year", y = "Mean FAIR Value", colour = "FAIR_item",
         title = paste0("Fig 3 — Mean FAIR Value per Year with 95% CI (", title, ")")) +
    theme_minimal()
  ggsave(file.path(out, "figures", "fig3_yearly_trend.png"), p3, width = 9, height = 5, dpi = 300)

  # ---------------- S1 Fig: xu hướng theo tháng (qmd Figure 4) --------------------
  monthly <- df %>% mutate(YearMonth = format(as.Date(firstPublicationDate), "%Y-%m")) %>%
    group_by(YearMonth) %>% summarise(across(c(FAIR, F, A, I, R), mean), n = n(),
                                      .groups = "drop")
  write_out(monthly, tag, "s1_monthly_trend.csv")
  ps1 <- monthly %>% pivot_longer(c(FAIR, F, A, I, R), names_to = "indicator") %>%
    mutate(YearMonth = as.Date(paste0(YearMonth, "-01")),
           indicator = factor(indicator, levels = c("FAIR", "F", "A", "I", "R"))) %>%
    ggplot(aes(YearMonth, value, colour = indicator)) + geom_line(linewidth = 0.75) +
    labs(x = "Month", y = "Score", colour = NULL,
         title = paste0("S1 Fig — Monthly trend (", title, ")")) + theme_minimal()
  ggsave(file.path(out, "figures", "s1_monthly_trend.png"), ps1, width = 9, height = 4.5, dpi = 300)

  # lưu dữ liệu phân tích đã gán nhóm
  write_out(df %>% select(pmid, data_url, article_type, journal_area, repository,
                          all_of(metrics)), tag, "analysis_dataset.csv")
  invisible(res)
}
