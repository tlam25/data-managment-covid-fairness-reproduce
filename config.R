# =============================================================================
# config.R — Cấu hình tái lập (reproduction) cho bài báo:
#   Sofi-Mahmudi A. et al. (2024) "COVID-19-related research data availability
#   and quality according to the FAIR principles: A meta-research study".
#   PLoS ONE 19(11): e0313991. https://doi.org/10.1371/journal.pone.0313991
#
# MỌI tham số ở đây được lấy từ (1) phần Methods của bài báo và (2) code gốc
# của tác giả trên OSF (https://osf.io/ymd6w, thư mục `codes/`, đã sao chép
# nguyên văn vào reproduce/original_code/). Mỗi tham số ghi rõ nguồn.
# =============================================================================

# ---- Đường dẫn ---------------------------------------------------------------
.this_dir <- function() {
  # thư mục chứa file config.R (reproduce/)
  d <- Sys.getenv("REPRO_DIR", unset = NA)
  if (!is.na(d)) return(normalizePath(d))
  normalizePath(".")
}
REPRO_DIR   <- .this_dir()
PROJECT_DIR <- normalizePath(file.path(REPRO_DIR, ".."))
# Dữ liệu OSF: ưu tiên <reproduce>/data/osf (bản độc lập), sau đó ../data/ymd6w-osfstorage-data
OSF_DATA    <- Filter(dir.exists, c(Sys.getenv("OSF_DATA", unset = NA),
                                    file.path(REPRO_DIR, "data", "osf"),
                                    file.path(PROJECT_DIR, "data", "ymd6w-osfstorage-data")))[1]
if (is.na(OSF_DATA)) stop("Không tìm thấy dữ liệu OSF: đặt vào ", file.path(REPRO_DIR, "data", "osf"),
                          " hoặc chỉ đường dẫn bằng biến môi trường OSF_DATA")

# Dữ liệu tác giả chia sẻ trên OSF (thư mục `data/`)
FINAL_CSV       <- file.path(OSF_DATA, "covid_fairness_results_final.csv")
LITCOVID_TSV    <- file.path(OSF_DATA, "litcovid.export.all_20230415.tsv")
LOVE_RCT_RIS    <- file.path(OSF_DATA, "love-rct-reportingdata-20230705.ris")
LOVE_NONRCT_RIS <- file.path(OSF_DATA, "love-nonrct-reportingdata-20230705.ris")
SCIMAGO_CSV     <- file.path(OSF_DATA, "scimagojr_2022.csv")
REGEX_CSV       <- file.path(OSF_DATA, "regex.csv")

CACHE_DIR  <- file.path(REPRO_DIR, "cache")      # dữ liệu trung gian lớn (gitignored)
OUT_DIR    <- file.path(REPRO_DIR, "outputs")    # bảng/hình kết quả
PAPER_DIR  <- file.path(REPRO_DIR, "paper_values")
LOG_DIR    <- file.path(REPRO_DIR, "logs")
RLIB_DIR   <- file.path(REPRO_DIR, ".Rlib")      # thư viện R cục bộ (gói đã pin version)

# ---- Stage 1: Tìm kiếm Europe PMC + giao với LitCovid --------------------------
# Nguồn: fairness_covid.R dòng 28–88 (7 cửa sổ nửa năm, cùng một query),
#        bài báo mục "Data sources and study selection".
EPMC_QUERY_TEMPLATE <- paste(
  "(FIRST_PDATE:[%s TO %s])",
  "AND (OPEN_ACCESS:y)",
  "AND (SRC:\"MED\")",
  "AND (LANG:\"eng\" OR LANG:\"en\" OR LANG:\"us\")"
)
EPMC_WINDOWS <- list(
  "2020_1" = c("2020-01-01", "2020-06-30"),
  "2020_2" = c("2020-07-01", "2020-12-31"),
  "2021_1" = c("2021-01-01", "2021-06-30"),
  "2021_2" = c("2021-07-01", "2021-12-31"),
  "2022_1" = c("2022-01-01", "2022-06-30"),
  "2022_2" = c("2022-07-01", "2022-12-31"),
  "2023"   = c("2023-01-01", "2023-06-30")
)
# europepmc::epmc_search(limit = 1e6, output = "parsed", verbose = F) (v0.4.1)
# gửi: query=<query>&synonym=TRUE, format=json, resulttype=lite,
# pageSize=100, cursorMark=* (phân trang). Ta gửi đúng query/synonym/resulttype;
# chỉ tăng pageSize lên 1000 (tối đa của API) để nhanh hơn — kích thước trang
# không làm thay đổi tập kết quả trả về của cursorMark.
EPMC_REST       <- "https://www.ebi.ac.uk/europepmc/webservices/rest/search"
EPMC_LIMIT      <- 1e6
EPMC_PAGE_SIZE  <- 1000
EPMC_SYNONYM    <- TRUE
EPMC_RESULTTYPE <- "lite"
# Ngày export LitCovid mà tác giả dùng (tên file) — mốc cắt thực tế của mẫu.
LITCOVID_EXPORT_DATE <- "2023-04-15"

# ---- Stage 2: Tải full-text XML (metareadr::mt_read_pmcoa) ---------------------
# Nguồn: fairness_covid.R dòng 147–169; metareadr @ GitHub serghiou/metareadr.
PMC_OAI_BASE <- "https://www.ncbi.nlm.nih.gov/pmc/oai/oai.cgi?verb=GetRecord"
PMC_OAI_DELAY_SEC <- 0.34   # lịch sự với NCBI (~3 request/giây)
# Tập bài cần tải XML:
#  - "included": 6.180 bài trong covid_fairness_results_final.csv (kiểm định
#    lại rtransparent + trích xuất URL trên đúng tập bài của paper)
#  - "sample":   mẫu ngẫu nhiên từ toàn bộ tập OA COVID (Stage 1) để ước lượng
#    tỉ lệ chia sẻ dữ liệu (8,1%) và tỉ lệ general-purpose repository (38,4%).
# Đặt XML_SAMPLE_N <- Inf để chạy TOÀN BỘ ~257 nghìn bài như paper
# (cần ~20–50 GB đĩa và ~1–2 ngày tải).
XML_SAMPLE_N    <- 3000
XML_SAMPLE_SEED <- 20231114   # ngày preprint bioRxiv của bài báo

# ---- Stage 3: rtransparent -----------------------------------------------------
# Nguồn: fairness_covid.R dòng 172–219:
#   rt_data_code_pmc_list(filepath, remove_ns = F, specificity = "low")
RT_REMOVE_NS   <- FALSE
RT_SPECIFICITY <- "low"
RT_BATCH_SIZE  <- 200       # chia lô để tiết kiệm RAM (không ảnh hưởng kết quả)
# Phiên bản gói được pin theo thời điểm tác giả chạy (tháng 4–5/2023):
PKG_PINS <- list(
  rtransparent = list(repo = "https://github.com/serghiou/rtransparent.git",
                      commit = "307ee83"),   # master 2021-01-18 (v0.2.5)
  oddpub       = list(repo = "https://github.com/quest-bih/oddpub.git",
                      commit = "58c46bc")    # master 2022-10-20 (trước refactor 2023-05-10)
)
GENERAL_PURPOSE_LABEL <- "general-purpose repository"   # fairness_covid.R dòng 231

# ---- Stage 4: Trích xuất URL repository từ XML -------------------------------
# Nguồn: fairness_covid.R dòng 298 (filter_terms2) và 322 (filter_words).
URL_FILTER_TERMS2 <- paste0(
  "(http[^ ]*)|(ftp[^ ]*)|(www\\.[^ ]*)|(((https?|ftps?)://)|(www\\.))(-\\.)?",
  "([^\\s/?\\.#-]+\\.?)+(/[^\\s]*)?|(https?|ftps?)://(-\\.)?([^\\s/?\\.#-]+\\.?)+",
  "(/[^\\s]*)?|(figshare[^ ]*)|(10\\.6084[^ ]*)|(datadryad[^ ]*)|(10\\.5061[^ ]*)|",
  "(zenodo[^ ]*)|(10\\.5281[^ ]*)|(dataverse[^ ]*)|(10\\.7910[^ ]*)|(10\\.34894[^ ]*)|",
  "(osf[^ ]*)|(10\\.17605[^ ]*)|(data\\.mendeley[^ ]*)|(10\\.17632[^ ]*)|(gigadb[^ ]*)|",
  "(10\\.5524[^ ]*)|(openneuro[^ ]*)|(10\\.18112[^ ]*)|(github[^ ]*)"
)
URL_FILTER_WORDS <- "figshare|dryad|zenodo|dataverse|dvn|osf|dataversenl|34894|mendeley|17632|gigadb|5524|openneuro|github"

# ---- Stage 5: Biến phân loại bài báo / tạp chí ---------------------------------
# Nguồn: fairness_covid.R dòng 769–894.
PUBTYPE_REGEX <- list(
  is_review   = "review|systematic review|meta-analysis|review-article",
  is_reseach  = "research-article",   # (sic) tên cột gốc viết sai "reseach"
  is_letter   = "letter"
)
JOURNAL_CATEGORY_REGEX <- c(
  is_biochem = "Biochemistry", is_dentistry = "Dentistry", is_health = "Health",
  is_immunology = "Immunology", is_medicine = "Medicine",
  is_multidisciplinary = "Multidisciplinary", is_neuroscience = "Neuroscience",
  is_nursing = "Nursing", is_pharmacology = "Pharmacology",
  is_psychology = "Psychology"
)

# ---- Stage 6: Đánh giá FAIR bằng F-UJI ----------------------------------------
# Paper: F-UJI chạy localhost, gọi qua gói R rfuji (S3 Text / appendix_5).
# Pin F-UJI v2.2.7 (commit 2c04b79, 2023-05-23): bản phát hành cuối trước 2.3.0.
# Bằng chứng: commit 79c3087 của F-UJI ghi rằng ở các bản <= 2.2.x test
# FsF-R1-01MD-3 luôn chấm 0 -> R1 tối đa thực tế = 3, khớp range R1 0–3
# trong Table 1 của paper (từ 2.3.0, R1 có thể đạt 4). URL trong dữ liệu có
# hash Zenodo "#.ZGYDWn…" ~ 18/05/2023 -> thời điểm sàng lọc URL.
FUJI_REPO     <- "https://github.com/pangaea-data-publisher/fuji.git"
FUJI_VERSION  <- "2.2.7"
FUJI_COMMIT   <- "2c04b79"
FUJI_METRICS  <- "metrics_v0.5.yaml"     # mặc định trong server.ini của 2.2.7
FUJI_HOST     <- "localhost"
FUJI_PORT     <- 1071                    # mặc định server.ini
FUJI_ENDPOINT <- sprintf("http://%s:%d/fuji/api/v1/evaluate", FUJI_HOST, FUJI_PORT)
# F-UJI chạy cục bộ; tài khoản lấy từ fuji_server/config/users.py (mặc định
# của F-UJI). Có thể ghi đè bằng biến môi trường.
FUJI_USER     <- Sys.getenv("FUJI_USER", "marvel")
FUJI_PASS     <- Sys.getenv("FUJI_PASS", "wonderwoman")
# rfuji: Body$new(repo) -> JSON body chỉ có {"object_identifier": repo}
# Tiền xử lý URL như code gốc (dòng 586–590): thêm "https://" nếu thiếu.
FUJI_WORKERS  <- as.integer(Sys.getenv("FUJI_WORKERS", "4"))
FUJI_TIMEOUT  <- 600
# Tập URL đánh giá lại: "all" (6.180) hoặc một số nguyên (mẫu phân tầng theo repository)
FUJI_TARGET   <- Sys.getenv("FUJI_TARGET", "all")
FUJI_SAMPLE_SEED <- 20231114
FAIR_COLS <- c("A", "A1", "F", "F1", "F2", "F3", "F4", "FAIR", "I", "I1", "I2",
               "I3", "R", "R1", "R1.1", "R1.2", "R1.3")

# ---- Stage 7: Phân tích thống kê ------------------------------------------------
# Nguồn: covid_fairness_analysis.qmd (OSF) + mục "Analysis" của paper.
EXCLUDE_FAIR_EQUAL_TO <- 1                 # qmd: filter(FAIR != 1)
# Mức tuân thủ: 0 incomplete; 1 initial; = max advanced; còn lại moderate
LEVEL_MAX <- c(F = 7, A = 3, I = 4, R = 8)  # qmd dòng 131–142 (giữ nguyên R == 8)
# Thứ tự case_when phải giữ nguyên vì một bài có thể thoả nhiều điều kiện.
ARTICLE_TYPE_RULES <- c(is_rct = "rct", is_observational = "observational",
                        is_review = "review", is_letter = "letters")
ARTICLE_TYPE_OTHER <- "other_research"
JOURNAL_AREA_RULES <- c(
  is_biochem = "biochemistry", is_dentistry = "dentistry",
  is_immunology = "immunology", is_neuroscience = "neuroscience",
  is_nursing = "nursing", is_pharmacology = "pharmacology",
  is_psychology = "psychology", is_medicine = "medicine",
  is_health = "health", is_multidisciplinary = "multidisciplinary"
)
JOURNAL_AREA_OTHER <- "other"
REPOSITORY_RULES <- c(                     # qmd dòng 214–226 (grepl theo thứ tự)
  figshare = "figshare|6084", dryad = "datadryad|5061", zenodo = "zenodo|5281",
  dataverse = "dataverse|7910", dataversenl = "dataversenl|34894",
  osf = "osf|17605", mendeley = "mendeley|17632", gigadb = "gigadb|5524",
  openneuro = "openneuro|18112", github = "github"
)
# Hồi quy tuyến tính: FAIR ~ <yếu tố> + sjr2020 + citedByCount (qmd dòng 244–268)
LM_COVARIATES <- c("sjr2020", "citedByCount")
