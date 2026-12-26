# Tái lập: *COVID-19-related research data availability and quality according to the FAIR principles*

Sofi-Mahmudi A., Raittio E., Khazaei Y., Ashraf J., Schwendicke F., Uribe S.E., Moher D. (2024).
PLoS ONE 19(11): e0313991. https://doi.org/10.1371/journal.pone.0313991
Code và dữ liệu gốc của tác giả: https://osf.io/ymd6w

Thư mục này chứa toàn bộ code để **chạy lại mọi thực nghiệm của bài báo** với cùng cấu hình,
cùng phiên bản công cụ, và các **bảng so sánh với số liệu in trong bài báo**.

> **Báo cáo kết quả (Table 1–5, Fig 2–3, phân tích mới N1–N6): [`REPORT.md`](REPORT.md)**
> Bảng so sánh sinh tự động: [`outputs/comparison/COMPARISON.md`](outputs/comparison/COMPARISON.md)

---

## 1. Hai mức tái lập

| Mức | Câu hỏi | Đầu vào | Kết quả |
|---|---|---|---|
| **Tái lập tính toán** (*computational reproducibility*), cột `reproduced` | Code phân tích của tác giả, chạy trên dữ liệu của tác giả, có cho ra đúng các bảng/hình của bài báo không? | `covid_fairness_results_final.csv` (OSF) | **Khớp 100%** mọi số liệu tái lập được (Table 1–5, Fig 2–3, đặc điểm chung), trừ các lỗi in trong bài báo (mục 5) |
| **Tái lập toàn bộ pipeline** (*replication*), cột `rerun` | Chạy lại từ đầu (tìm kiếm → tải full text → rtransparent → trích URL → F-UJI) với cùng cấu hình vào 12/2026 thì kết quả ra sao? | Europe PMC, PMC OAI, các repository (trực tuyến) | Xem `REPORT.md` |

## 2. Ánh xạ stage ↔ bài báo ↔ code gốc

| Stage | Script | Bước trong bài báo (Methods) | Code gốc (`original_code/fairness_covid.R`) | Cấu hình giữ nguyên |
|---|---|---|---|---|
| 1 | `R/01_epmc_litcovid.R` | *Data sources and study selection*: Europe PMC, OA, PubMed, tiếng Anh, 2020-01-01 → 2023-06-30, giao với LitCovid | dòng 28–125 | Cùng query (`FIRST_PDATE`, `OPEN_ACCESS:y`, `SRC:"MED"`, `LANG`), `synonym=TRUE`, `resultType=lite`, cùng file LitCovid export 2023-04-15, cách đọc file giống hệt |
| 2 | `R/02_download_xml.R` | Tải full text XML | dòng 128–169 (`metareadr::mt_read_pmcoa`) | Cùng endpoint PMC OAI-PMH `GetRecord`, `metadataPrefix=pmc`, cùng xử lý XML (`xml_ns_strip`, bỏ bản ghi `error`) |
| 3 | `R/03_rtransparent.R` | *Data extraction*: rtransparent phát hiện chia sẻ dữ liệu, lọc *general-purpose repository* | dòng 172–288 | `rt_data_code_pmc_list(remove_ns = F, specificity = "low")`; **rtransparent @307ee83 (v0.2.5), oddpub @58c46bc (v5.1.0)**: phiên bản hiện hành lúc tác giả chạy (4–5/2023) |
| 4 | `R/04_extract_urls.R` | Trích URL repository từ full text (sau đó 3 tác giả sàng lọc thủ công) | dòng 290–337 | Cùng regex `filter_terms2` và danh sách từ khoá `filter_words` |
| 5 | `R/05_build_covariates.R` | Phân loại bài báo (RCT/observational từ L·OVE, review/letter/research từ pubType) và lĩnh vực tạp chí (SCImago 2022) | dòng 770–902 | Cùng file L·OVE 2023-07-05, SCImago 2022, cùng regex, cùng thứ tự merge |
| 6 | `R/06_fuji_assess.R` | *FAIR assessment*: F-UJI chấm 16 metric | dòng 569–720 (`rfuji`, chạy tuần tự, chia cho 3 tác giả) | **F-UJI 2.2.7** (commit `2c04b79`, 2023-05-23), metric v0.5, `server.ini` mặc định, cùng payload `{"object_identifier": <url>}` |
| 6b | `R/06b_url_diagnostics.R` | (không có trong bài báo) | — | Chẩn đoán vì sao điểm chấm lại khác điểm gốc |
| 7 | `R/07_analysis.R`, `R/analysis_lib.R` | *Statistical analysis*: Table 1–5, Fig 2–3, S1 | `original_code/covid_fairness_analysis.qmd` | Loại FAIR = 1; ngưỡng mức (0 = incomplete, 1 = initial, tối đa = advanced: F 7, A 3, I 4, R 8); Kruskal–Wallis; `lm(FAIR ~ nhóm + sjr2020 + citedByCount)`; làm tròn kiểu gtsummary |
| 8 | `R/08_compare.R` | — | — | Sinh bảng so sánh `outputs/comparison/` |
| 9 | `R/09_new_insights.R` | (không có trong bài báo) | — | Phân tích mới N1–N6 → `outputs/new_insights/` (xem `REPORT.md`, Phần B) |

Mọi tham số nằm trong [`config.R`](config.R), mỗi tham số ghi rõ nguồn (dòng code gốc / mục trong bài báo).
Số liệu của bài báo được chép tay vào [`paper_values/`](paper_values/) (mỗi file ghi nguồn: Table/Figure/đoạn văn).

## 3. Cách chạy

Yêu cầu: R ≥ 4.2, conda/miniforge (cho F-UJI, Python 3.9), git, ~2 GB đĩa (chế độ mặc định), Internet.

```bash
cd reproduce
# (a) Chỉ tái lập tính toán: vài phút, không cần Internet (sau khi cài gói R)
bash run_all.sh analysis

# (b) Toàn bộ pipeline (khoảng 6–8 giờ, resume được)
bash run_all.sh
```

Chạy từng bước:

```bash
Rscript setup/install_r_packages.R          # gói R vào .Rlib/ (pin rtransparent/oddpub)
bash   setup/setup_fuji.sh                  # F-UJI 2.2.7 vào .tools/fuji + conda env .envs/fuji
Rscript R/01_epmc_litcovid.R
Rscript R/02_download_xml.R included sample
Rscript R/03_rtransparent.R included sample
Rscript R/04_extract_urls.R
Rscript R/05_build_covariates.R
bash   setup/start_fuji.sh 4                # 4 instance F-UJI, cổng 1071–1074
FUJI_TARGET=all Rscript R/06_fuji_assess.R
bash   setup/stop_fuji.sh
Rscript R/06b_url_diagnostics.R
Rscript R/07_analysis.R
Rscript R/08_compare.R
Rscript R/09_new_insights.R
```

Dữ liệu đầu vào lấy từ OSF (thư mục `data/` của https://osf.io/ymd6w):
`covid_fairness_results_final.csv`, `litcovid.export.all_20230415.tsv`, `love-rct-reportingdata-20230705.ris`,
`love-nonrct-reportingdata-20230705.ris`, `scimagojr_2022.csv`, `regex.csv`.
`config.R` tìm dữ liệu theo thứ tự: biến môi trường `OSF_DATA` → `data/osf/` (trong thư mục này) →
`../data/ymd6w-osfstorage-data/`.

**Dữ liệu trung gian đã tải năm 2026** (để chạy lại mà không cần tải lại, và để kiểm tra kết quả):

| File | Nội dung |
|---|---|
| `cache/epmc/oa_covid_records.csv.gz` | Kết quả Stage 1: 237.009 bản ghi OA COVID-19 trên Europe PMC |
| `cache/epmc/batches.tar.gz` | Kết quả thô từng lô truy vấn Stage 1 (giải nén để resume) |
| `cache/xml/included.tar.gz`, `cache/xml/sample.tar.gz` | Full-text XML: 5.908 bài của paper + 2.951 bài mẫu |
| `cache/xml/*_download_log.csv`, `cache/xml/sample_frame.csv` | Trạng thái tải từng bài; khung mẫu ngẫu nhiên 3.000 PMCID |
| `cache/rtransparent/{included,sample}.csv` | Output rtransparent từng bài |
| `cache/urls/*.csv` | URL ứng viên trích tự động; kết quả so khớp từng bài |
| `cache/fuji/fuji_results.csv`, `cache/fuji/fuji_metrics.csv` | Điểm F-UJI 2026 từng URL (17 điểm thành phần) và từng metric/test |

Để chạy lại Stage 3–4 từ XML đã có: `cd cache/xml && tar -xzf included.tar.gz && tar -xzf sample.tar.gz`.

### Cấu trúc thư mục

```
reproduce/
├── config.R               # mọi tham số + nguồn
├── run_all.sh
├── REPORT.md              # BÁO CÁO KẾT QUẢ (Table 1–5, Fig 2–3, phân tích mới)
├── R/                     # 01–09: các stage; analysis_lib.R: hàm phân tích; utils.R
├── setup/                 # cài đặt gói R pin version, F-UJI 2.2.7 (+ patch), start/stop F-UJI
├── original_code/         # code gốc của tác giả tải từ OSF (không sửa), kèm PDF phân tích gốc
├── paper_values/          # số liệu chép từ bài báo (để so sánh)
├── outputs/
│   ├── original/          # Stage 7 trên dữ liệu gốc (tái lập tính toán)
│   ├── rebuilt_covariates/# Stage 7 với biến phân loại tự dựng lại (Stage 5)
│   ├── fuji_rerun/        # Stage 7 với điểm F-UJI chấm lại năm 2026
│   ├── stage1 … stage6b/  # kết quả từng stage của pipeline
│   ├── comparison/        # BẢNG SO SÁNH: COMPARISON.md + các file CSV
│   └── new_insights/      # phân tích mới N1–N6 (CSV + figures/)
├── cache/                 # dữ liệu trung gian lớn (XML, kết quả EPMC, F-UJI thô)
└── logs/
```

## 4. Những điểm buộc phải khác (và lý do)

| # | Khác biệt | Lý do | Ảnh hưởng đến kết quả |
|---|---|---|---|
| D1 | Stage 1 truy vấn Europe PMC theo lô 100 PMID của LitCovid (`EXT_ID:… AND <query gốc>`, `searchPOST`) thay vì tải toàn bộ ~2,5 triệu bản ghi OA theo 7 cửa sổ rồi `inner_join` (`EPMC_MODE=windows` vẫn có sẵn) | Năm 2026 tập OA của Europe PMC đã lớn gần gấp đôi; truy vấn theo cửa sổ trả lỗi 503 / ~60 s mỗi trang | Không: phép giao hai tập cho cùng kết quả (cùng điều kiện lọc) |
| D2 | Stage 2–3 chạy trên **6.180 bài được đưa vào** + **mẫu ngẫu nhiên 3.000 bài** (seed 20231114) thay vì toàn bộ ~257 nghìn bài | ~257 nghìn XML cần 20–50 GB đĩa và 1–2 ngày tải; tỉ lệ chia sẻ dữ liệu được ước lượng kèm KTC 95% (Wilson). `XML_SAMPLE_N <- Inf` trong `config.R` để chạy toàn bộ | Tỉ lệ có sai số mẫu (±~1 điểm %) |
| D3 | Không tái lập được bước **sàng lọc URL thủ công** của 3 tác giả | Quyết định thủ công, chỉ có kết quả cuối (6.180 URL) | Stage 4 được đánh giá bằng *recall*: URL cuối cùng có nằm trong danh sách ứng viên tự động không |
| D4 | F-UJI 2.2.7 được vá **2 dòng import** (`setup/patches/fuji-2.2.7-fix-imports.patch`) | Commit `2c04b79` đổi tên module nhưng quên commit file, nên server không khởi động được. Patch chỉ trỏ import về module có sẵn, **không đổi logic chấm điểm** | Không |
| D5 | Gọi F-UJI REST API trực tiếp bằng `curl` (4 instance song song, giới hạn số request đồng thời theo repository) thay vì gói `rfuji` tuần tự | Gói `rfuji` chỉ là wrapper gửi cùng payload; chạy tuần tự 6.180 URL mất > 2 ngày | Không (cùng request). Giới hạn đồng thời theo repository để tránh rate-limit |
| D6 | Tài khoản F-UJI: `marvel/wonderwoman` (mặc định của F-UJI) | Code gốc dùng tài khoản cục bộ riêng của tác giả | Không |
| D7 | Dữ liệu trực tuyến thay đổi sau 2023 (bài COVID-19 mất cờ OA; endpoint PMC OAI đổi địa chỉ; repository đổi giao diện, chặn bot) | Không kiểm soát được | Cột `rerun` khác `paper`: xem `REPORT.md` |
| D8 | Stage 4 đo recall theo 2 cách: so khớp chặt (DOI/URL chuẩn hoá) và so khớp theo **mã bản ghi** của repository | Người sàng lọc thường đổi DOI thành URL trang landing; `xml_text()` nối liền các node nên ứng viên hay dính ký tự rác | Chỉ là cách đo; không ảnh hưởng dữ liệu |
| D9 | Stage 6b (không có trong bài báo) chẩn đoán trên **mẫu phân tầng 40 URL/repository**, gửi tuần tự | Để giải thích sự khác biệt của F-UJI mà không tự gây rate-limit | — |
| D10 | Trong lần chạy F-UJI, các URL chấm trong khoảng 14:46–14:55 ngày 18/12/2026 bị rate-limit (do chạy song song phiên bản đầu của Stage 6b) nên đã **bị xoá và chấm lại** (`FUJI_REDO_WINDOW`); sau đó giới hạn 2 request đồng thời/repository (Zenodo 4–6, Dryad 3) | Đảm bảo điểm không bị nhiễu bởi chính quá trình chạy lại | Không |

## 5. Các điểm không nhất quán phát hiện trong bài báo

Tất cả đã được kiểm chứng bằng code gốc và file phân tích gốc `original_code/covid_fairness_analysis.pdf`:

1. **Table 4, GitHub n = 368** là lỗi in: Abstract, Results và dữ liệu đều cho **n = 2.152** (mean (SD) 4,50 (0,13) đúng).
2. **Table 5, R² mô hình lĩnh vực tạp chí in 0,0143**; file phân tích gốc và tái lập đều cho **R² = 0,0161** (R² hiệu chỉnh = 0,0138). Ba mô hình còn lại khớp.
3. Bài báo viết p-value của số trích dẫn và SJR "đều > 0,29"; trong mô hình lĩnh vực tạp chí, **p(SJR) = 0,276**.
4. **Fig 3** (xu hướng theo năm) thực tế được tính trên **toàn bộ 6.180 bài** (gồm 480 bài FAIR = 1), không phải 5.700 bài như phần còn lại của phân tích (giá trị tái lập trên 6.180 bài khớp hình; trên 5.700 bài thì cao hơn ~0,1–0,3).
5. Điểm tối đa: bài báo ghi FAIR "1–22", R "0–8"; với F-UJI 2.2.7 + metric v0.5, tổng điểm có thể là **FAIR 24, R 10** (R1 = 4). Thực tế trong dữ liệu R1 tối đa chỉ đạt 3 vì ở F-UJI ≤ 2.2.x test `FsF-R1-01MD-3` luôn cho 0 (sửa ở commit `79c3087`). Đây cũng là bằng chứng cho phiên bản F-UJI đã dùng.
6. **Fig 3, thanh 95% CI** gần như không có độ rộng, trong khi CI 95% chuẩn tính từ chính dữ liệu của tác giả là ±0,03 đến ±0,16. Code vẽ hình không được chia sẻ nên không kiểm tra được (`REPORT.md`, mục A7).
7. **Accessibility chỉ gồm A1.** Phần Methods viết các thành phần con gồm "A1-A2", nhưng điểm Accessibility thực tế chỉ tính 3 metric của A1. Kiểm chứng bằng mã nguồn F-UJI 2.2.7 và code tác giả:
   - **A2**: metric `FsF-A2-01M` có định nghĩa trong `metrics_v0.5.yaml` và được chạy (`check_metadata_preservation()`, `fair_object_controller.py` dòng 110), nhưng kết quả không được đưa vào danh sách `results` (dòng 114–129). Phần tổng điểm chỉ tính trên `results`, nên A2 không đóng góp điểm nào. F-UJI trả về `total_metrics = 16`.
   - **A1.1, A1.2**: bộ metric FAIRsFAIR v0.5 không có metric riêng. Nội dung của A1.1 (giao thức mở) được kiểm tra qua `FsF-A1-02M`/`FsF-A1-03D` nhưng tính vào A1. A1.2 (xác thực/phân quyền) không được đánh giá.
   - Code tác giả lấy `result$summary$score_earned` (`original_code/fairness_covid.R` dòng 600, 631, 672, 712). Khoá này có đúng 17 mục: FAIR, F, F1–F4, A, A1, I, I1–I3, R, R1, R1.1–R1.3. Table 1 của bài báo vì vậy **không thiếu chỉ số** so với output của công cụ.
   - Hệ quả là dòng A và dòng A1 trong Table 1 giống hệt nhau. Điểm "FAIR" của F-UJI 2.2.7 không đánh giá A1.2 và A2, nhưng bài báo không nêu đây là hạn chế.

## 6. Kết quả

Toàn bộ kết quả, so sánh và nhận xét nằm trong **[`REPORT.md`](REPORT.md)**, trình bày theo đúng cấu trúc bài báo:

- **Phần A (tái lập):** mẫu nghiên cứu (Fig 1), Table 1–5, Fig 2, Fig 3, và các nhận định C1–C13. Mỗi bảng/hình có ba cột: bài báo, tái lập trên dữ liệu gốc, chạy lại 12/2026.
- **Phần B (phân tích mới, `R/09_new_insights.R`):**
  - N1: hồ sơ chỉ số con theo repository.
  - N2: xu hướng theo năm, chuẩn hoá theo cơ cấu repository.
  - N3: lĩnh vực tạp chí so với repository.
  - N4: DOI so với URL trang landing.
  - N5: độ ổn định của điểm 2023 → 2026.
  - N6: khoảng cách tới điểm tối đa.
- **Phần C:** kết luận.

Tóm tắt:

1. **Tái lập tính toán đạt 100%.** Mọi khác biệt là lỗi in của bài báo (mục 5).
2. **Stage 1–5 tái lập tốt.** Tỉ lệ chia sẻ dữ liệu 9,1% so với 8,1%; general-purpose repository 40,1% so với 38,4%.
3. **Điểm F-UJI không tái lập được ở mức từng URL** (12,4% giữ nguyên điểm; Spearman 0,38). Kết luận "repository là yếu tố quyết định" vẫn đúng (R² 0,81 → 0,62), nhưng thứ hạng repository đổi hoàn toàn.
4. **Phát hiện mới:** URL ghi bằng DOI gần như không bao giờ mất điểm (0,1%), còn URL trang landing mất 61% (N4). Khoảng 90% khác biệt giữa các lĩnh vực tạp chí là do repository (N3).

## 7. Môi trường

- R 4.4.1 (aarch64-apple-darwin20); gói CRAN mới nhất tại thời điểm cài (danh sách: `logs/sessionInfo_setup.txt`);
  rtransparent @307ee83 (v0.2.5), oddpub @58c46bc (v5.1.0), cài từ GitHub, ghi `PinnedCommit` vào DESCRIPTION.
- F-UJI 2.2.7 (`.tools/fuji`, commit `2c04b79` + patch), Python 3.9 conda env (`.envs/fuji`);
  phiên bản pip đầy đủ: `logs/fuji_pip_freeze.txt`. `server.ini` mặc định: metric v0.5,
  `debug_mode = true` (danh mục license/metadata standard lấy từ snapshot cục bộ của commit).
- Một đánh giá F-UJI mẫu đầy đủ (GitHub) để minh hoạ nguyên nhân GitHub tăng điểm (`REPORT.md`, mục A4): `outputs/stage6b/example_fuji_github_eval.json`.

### Lưu ý khi chạy trên macOS có đồng bộ iCloud

Nếu thư mục nằm trong `Documents`/`Desktop` được đồng bộ iCloud với chế độ *Tối ưu dung lượng máy Mac*,
macOS có thể đẩy file lên mây và xoá bản cục bộ (file "dataless") khi ổ đầy. Mỗi lần đọc lại phải tải về,
nên các bước đọc nhiều file nhỏ (XML, gói Python) có thể rất chậm, hoặc F-UJI khởi động rất lâu. Có hai cách
xử lý: chuyển thư mục ra ngoài vùng đồng bộ (ví dụ `~/projects/`), hoặc tải sẵn về máy (Finder → chuột phải →
*Tải xuống ngay*).

### Thời gian chạy thực tế (12/2026, MacBook 8 nhân)

Stage 1: ~1,5 giờ truy vấn (3.454 lô), cộng thêm ~2 giờ chờ khi Europe PMC search trả 503 (script tự chờ và chạy
tiếp). Stage 2: ~45 phút (6.180 bài) + ~25 phút (3.000 bài mẫu). Stage 3: ~30 phút. Stage 6 (F-UJI, 6.180 URL):
~4–5 giờ. Các stage còn lại: vài phút.
