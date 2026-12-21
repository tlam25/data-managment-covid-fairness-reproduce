# Tái lập: *COVID-19-related research data availability and quality according to the FAIR principles*

Sofi-Mahmudi A., Raittio E., Khazaei Y., Ashraf J., Schwendicke F., Uribe S.E., Moher D. (2024).
PLoS ONE 19(11): e0313991. https://doi.org/10.1371/journal.pone.0313991
Code và dữ liệu gốc của tác giả: https://osf.io/ymd6w

Thư mục này chứa toàn bộ code để **chạy lại mọi thực nghiệm của bài báo** với cùng cấu hình,
cùng phiên bản công cụ, và các **bảng so sánh với số liệu in trong bài báo**.

> Kết quả tổng hợp: [`outputs/comparison/COMPARISON.md`](outputs/comparison/COMPARISON.md)

---

## 1. Hai mức tái lập

| Mức | Câu hỏi | Đầu vào | Kết quả |
|---|---|---|---|
| **Tái lập tính toán** (*computational reproducibility*), cột `reproduced` | Code phân tích của tác giả, chạy trên dữ liệu của tác giả, có cho ra đúng các bảng/hình của bài báo không? | `covid_fairness_results_final.csv` (OSF) | **Khớp 100%** mọi số liệu tái lập được (Table 1–5, Fig 2–3, đặc điểm chung), trừ các lỗi in trong bài báo (mục 5) |
| **Tái lập toàn bộ pipeline** (*replication*), cột `rerun` | Chạy lại từ đầu (tìm kiếm → tải full text → rtransparent → trích URL → F-UJI) với cùng cấu hình vào 12/2026 thì kết quả ra sao? | Europe PMC, PMC OAI, các repository (trực tuyến) | Xem mục 6 |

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
├── R/                     # 01–08: các stage; analysis_lib.R: hàm phân tích; utils.R
├── setup/                 # cài đặt gói R pin version, F-UJI 2.2.7 (+ patch), start/stop F-UJI
├── original_code/         # code gốc của tác giả tải từ OSF (không sửa), kèm PDF phân tích gốc
├── paper_values/          # số liệu chép từ bài báo (để so sánh)
├── outputs/
│   ├── original/          # Stage 7 trên dữ liệu gốc (tái lập tính toán)
│   ├── rebuilt_covariates/# Stage 7 với biến phân loại tự dựng lại (Stage 5)
│   ├── fuji_rerun/        # Stage 7 với điểm F-UJI chấm lại năm 2026
│   ├── stage1 … stage6b/  # kết quả từng stage của pipeline
│   └── comparison/        # BẢNG SO SÁNH: COMPARISON.md + các file CSV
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
| D7 | Dữ liệu trực tuyến thay đổi sau 2023 (bài COVID-19 mất cờ OA; endpoint PMC OAI đổi địa chỉ; repository đổi giao diện, chặn bot) | Không kiểm soát được | Cột `rerun` khác `paper`: xem mục 6 |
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

## 6. Kết quả chạy lại pipeline (12/2026)

Chạy ngày 18/12/2026. Chi tiết đầy đủ: [`outputs/comparison/COMPARISON.md`](outputs/comparison/COMPARISON.md).

### 6.1 Chọn mẫu và phát hiện chia sẻ dữ liệu (Stage 1–4)

| Chỉ số | Bài báo (2023) | Chạy lại (12/2026) | Nhận xét |
|---|---|---|---|
| Bài COVID-19 trong LitCovid (export 2023-04-15) | 345.332 | **345.332** | Khớp |
| Bài OA có full text trên Europe PMC | 257.348 (74,5%) | **237.009** (68,6%) | Ít hơn ~20 nghìn: nhiều bài COVID-19 nay không còn cờ OA/license mở (nhiều khả năng nhà xuất bản chỉ mở tạm thời trong đại dịch). 5.907/6.180 bài của paper vẫn còn trong tập OA |
| Không tải được full text | 7 | 49/3.000 bài mẫu (1,6%); 272/6.180 bài của paper | Endpoint PMC OAI mới trả `cannotDisseminateFormat` cho bài không còn trong OA subset |
| rtransparent trên 6.180 bài của paper (5.908 còn tải được) | 100% (tiêu chí chọn bài) | **5.907/5.908 (99,98%)** phát hiện chia sẻ dữ liệu ở general-purpose repository | rtransparent/oddpub bản pin cho cùng kết luận |
| Tỉ lệ chia sẻ dữ liệu | 8,1% | **9,1%** (KTC 95% 8,1–10,2; mẫu 2.948 bài) | Tương đương |
| … trong đó ở general-purpose repository | 38,4% | **40,1%** (KTC 95% 34,5–46,1) | Tương đương |
| Recall trích URL tự động (URL cuối cùng nằm trong danh sách ứng viên) | — | 88,0% (so khớp chặt); **97,0%** (theo mã bản ghi) | Bước tự động gần như luôn tìm được URL mà người sàng lọc chọn |

### 6.2 Đánh giá FAIR bằng F-UJI 2.2.7 (Stage 6–7)

6.173/6.180 URL được chấm thành công; 7 URL (Dataverse ngoài Harvard) làm F-UJI 2.2.7 báo lỗi 500.

| Chỉ số | Bài báo | Chạy lại |
|---|---|---|
| URL có FAIR = 1 (bị loại) | 480 | **2.038** |
| URL đưa vào phân tích | 5.700 | **4.135** |
| Điểm FAIR, mean (SD) [min–max] | 9,4 (4,88) [1,5–19] | 9,2 (4,13) [1,5–19] |
| Kruskal–Wallis theo repository / lĩnh vực / loại bài | p < 0,001 / p < 0,001 / p = 0,15 | p < 0,001 / p < 0,001 / p = 0,36 |
| R² mô hình repository / lĩnh vực / loại bài / đầy đủ | 0,809 / 0,014 (đúng: 0,016) / 0,002 / 0,812 | 0,622 / 0,013 / 0,003 / 0,624 |

So sánh **từng URL** (điểm 2023 so với điểm 2026, trên tất cả 6.173 URL): chỉ 12,4% URL có điểm giống hệt, Spearman ρ = 0,38. Mức độ khác nhau phụ thuộc mạnh vào repository:

| Repository | n | FAIR 2023 | FAIR 2026 | Nguyên nhân (Stage 6b, mẫu 40 URL/repository) |
|---|---|---|---|---|
| Zenodo | 904 | 13,7 | 12,9 | Truy cập được, 95% trang có metadata nhúng → ổn định |
| Mendeley Data | 355 | 13,7 | 12,4 | Truy cập được, 97,5% có metadata nhúng → ổn định |
| Dryad | 142 | 13,5 | 12,1 | 85% trang trả về challenge chặn bot, nhưng F-UJI vẫn lấy được metadata DataCite qua DOI |
| GitHub | 2.193 | 4,4 | 6,3 | +2 điểm ở gần như mọi URL: F-UJI 2.2.7 nay nhận ra `object_type = SoftwareSourceCode` (R1-01MD) và namespace Dublin Core (R1.3-01M). Năm 2023 cả hai test này đều = 0, do markup của GitHub thay đổi hoặc tác giả dùng bản F-UJI khác 2.2.7 (không phân biệt được) |
| OSF | 1.520 | 6,5 | 1,8 | Trang OSF nay là ứng dụng render phía client: 0% có metadata nhúng, không hỗ trợ content negotiation → 91% bị FAIR = 1 |
| figshare | 761 | 14,2 | 5,4 | 100% trả về trang challenge chặn bot (HTTP 202) → 50% bị FAIR = 1 |
| Harvard Dataverse | 259 | 14,9 | 4,9 | 92,5% trả về trang challenge chặn bot → 43% bị FAIR = 1 |

### 6.3 Kết luận về khả năng tái lập

1. **Tái lập tính toán: đạt hoàn toàn.** Từ dữ liệu và code của tác giả, mọi bảng/hình đều khớp đến chữ số cuối cùng được in. Các khác biệt duy nhất là lỗi in/không nhất quán trong bài báo (mục 5).
2. **Các bước dựa trên văn bản (Stage 1–5): tái lập tốt.** Tỉ lệ chia sẻ dữ liệu (≈ 8–9%) và tỉ lệ dùng general-purpose repository (≈ 40%) nằm trong sai số mẫu; rtransparent bản pin nhận diện lại 99,98% bài; biến phân loại khớp 100%.
3. **Điểm FAIR tự động (Stage 6): không tái lập được ở mức từng URL** sau 3,5 năm, dù dùng đúng phiên bản F-UJI và cùng cấu hình. Nguyên nhân chính nằm ở hạ tầng web chứ không ở công cụ: cơ chế chặn bot (figshare, Harvard Dataverse), giao diện render phía client (OSF), và thay đổi markup (GitHub). Các kết luận định tính vẫn đứng vững: repository là yếu tố quyết định điểm FAIR (R² 0,62–0,81), lĩnh vực tạp chí và loại bài báo giải thích rất ít (R² ≤ 0,02). Tuy nhiên **thứ hạng các repository thay đổi** (2023: Harvard Dataverse > figshare > Mendeley…; 2026: Zenodo > Mendeley > Dryad…), nên kết luận "repository nào FAIR hơn" chỉ đúng tại thời điểm đánh giá.

## 7. Môi trường

- R 4.4.1 (aarch64-apple-darwin20); gói CRAN mới nhất tại thời điểm cài (danh sách: `logs/sessionInfo_setup.txt`);
  rtransparent @307ee83 (v0.2.5), oddpub @58c46bc (v5.1.0), cài từ GitHub, ghi `PinnedCommit` vào DESCRIPTION.
- F-UJI 2.2.7 (`.tools/fuji`, commit `2c04b79` + patch), Python 3.9 conda env (`.envs/fuji`);
  phiên bản pip đầy đủ: `logs/fuji_pip_freeze.txt`. `server.ini` mặc định: metric v0.5,
  `debug_mode = true` (danh mục license/metadata standard lấy từ snapshot cục bộ của commit).
- Một đánh giá F-UJI mẫu đầy đủ (GitHub) để minh hoạ mục 6.2: `outputs/stage6b/example_fuji_github_eval.json`.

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
