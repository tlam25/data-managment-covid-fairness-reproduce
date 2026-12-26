# Báo cáo tái lập và mở rộng: *COVID-19-related research data availability and quality according to the FAIR principles*

Sofi-Mahmudi A., Raittio E., Khazaei Y., Ashraf J., Schwendicke F., Uribe S. E., Moher D. (2024).
*PLoS ONE* 19(11): e0313991. Dữ liệu và code gốc: OSF `ymd6w`.

Tài liệu này tổng hợp **kết quả** (bảng, hình, nhận xét). Cách chạy, cấu trúc code và các điểm buộc phải
khác với bài báo (D1–D10) nằm trong [`README.md`](README.md). Bảng so sánh sinh tự động, đầy đủ hơn:
[`outputs/comparison/COMPARISON.md`](outputs/comparison/COMPARISON.md).

**Ba cột số liệu dùng xuyên suốt:**

| Cột | Nghĩa | Nguồn |
|---|---|---|
| **Bài báo** | Số in trong bài báo (2024; dữ liệu thu thập 04–06/2023) | `paper_values/` |
| **Tái lập** | Chạy lại phân tích của tác giả trên chính dữ liệu tác giả công bố (OSF), 6.180 URL | `outputs/original/` |
| **Chạy lại 2026** | Chạy lại toàn bộ pipeline năm 12/2026, chấm lại từng URL bằng đúng F-UJI 2.2.7 (metric v0.5) | `outputs/fuji_rerun/` |

Định nghĩa giữ đúng như code gốc: loại các URL có FAIR = 1 (F-UJI không đọc được metadata) khỏi phân tích;
kiểm định Kruskal–Wallis cho các bảng nhóm; mô hình hồi quy `lm(FAIR ~ yếu tố + SJR 2020 + số trích dẫn)`.

**Tóm tắt kết quả**

1. **Tái lập tính toán đạt 100%.** Mọi bảng (Table 1–5) và hình (Fig 2, Fig 3) khớp với bài báo, trừ các lỗi in của bài báo (GitHub n = 368 trong Table 4; R² 0,0143 trong Table 5; thanh CI của Fig 3).
2. **Chạy lại 2026 giữ được các kết luận cấu trúc**: repository là yếu tố quyết định điểm FAIR; lĩnh vực tạp chí khác biệt có ý nghĩa nhưng giải thích rất ít; loại bài báo không khác biệt. **Nhưng thứ hạng thay đổi hoàn toàn**: Kendall τ giữa thứ hạng repository 2023 và 2026 bằng 0.
3. **Phát hiện mới quan trọng nhất (N4):** việc một URL còn được chấm điểm hay không năm 2026 phụ thuộc gần như hoàn toàn vào **dạng liên kết** tác giả ghi trong bài báo. Liên kết DOI: 0,1% mất điểm. Liên kết tới trang landing: 61% mất điểm.

---

# Phần A. Tái lập các kết quả của bài báo

## A0. Mẫu nghiên cứu (Fig 1)

| Bước | Bài báo (2023) | Chạy lại (12/2026) | Nhận xét |
|---|---|---|---|
| Bài COVID-19 trong LitCovid (export 2023-04-15) | 345.332 | **345.332** | Khớp |
| … có full text mở trên Europe PMC | 257.348 (74,5%) | **237.009** (68,6%) | Nhiều bài COVID-19 nay mất cờ OA (nhà xuất bản chỉ mở tạm thời trong đại dịch) |
| Tỉ lệ bài có chia sẻ dữ liệu (rtransparent) | 8,1% | **9,1%** (KTC 95% 8,1–10,2; mẫu 2.948 bài) | Tương đương |
| … trong đó dùng general-purpose repository | 38,4% | **40,1%** (KTC 95% 34,5–46,1) | Tương đương |
| 6.180 bài của bài báo: rtransparent nhận ra lại | 100% (tiêu chí chọn) | **5.907/5.908** tải được | Tương đương |
| URL dữ liệu cuối cùng có trong danh sách trích tự động | — | 97,0% (theo mã bản ghi) | Bước sàng lọc thủ công không tái lập được; đo bằng recall |
| URL được F-UJI chấm | 6.180 | 6.173 (7 lỗi 500) | |
| URL có FAIR = 1 (bị loại) | 480 (7,8%) | **2.038** (33,0%) | Thay đổi lớn nhất (xem A4, N4) |
| **URL đưa vào phân tích** | **5.700** | **4.135** | |

## A1. Table 1 — Summary of FAIR metrics

Mean (SD) [min–max], trên các URL có FAIR > 1.

| Chỉ số | Bài báo (n = 5.700) | Tái lập | Chạy lại 2026 (n = 4.135) | Thang điểm bài báo ghi | Thang điểm thật của F-UJI 2.2.7 |
|---|---|---|---|---|---|
| **FAIR** | 9,4 (4,88) [1,5–19] | ✔ khớp | 9,2 (4,13) [1,5–19] | 1–22 | 0–24 |
| **F** | 4,3 (1,85) [1,5–7] | ✔ | 3,8 (1,67) [1,5–7] | 1–7 | 0–7 |
| F1 | 1,5 (0,50) [1–2] | ✔ | 1,4 (0,45) [1–2] | 1–2 | 0–2 |
| F2 | 1,1 (0,66) [0–2] | ✔ | 0,9 (0,64) [0–2] | 0–2 | 0–2 |
| F3 | 0,2 (0,41) [0–1] | ✔ | 0,2 (0,37) [0–1] | 0–1 | 0–1 |
| F4 | 1,4 (0,52) [0–2] | ✔ | 1,3 (0,55) [0–2] | 0–2 | 0–2 |
| **A** (= A1) | 1,2 (0,49) [0–3] | ✔ | 1,0 (0,58) [0–2] | 0–3 | 0–3 |
| **I** | 1,3 (1,30) [0–4] | ✔ | 0,9 (1,11) [0–4] | 0–4 | 0–4 |
| I1 | 1,0 (0,92) [0–2] | ✔ | 0,6 (0,78) [0–2] | 0–2 | 0–2 |
| I2 | 0,1 (0,24) [0–1] | ✔ | 0,1 (0,26) [0–1] | 0–1 | 0–1 |
| I3 | 0,3 (0,45) [0–1] | ✔ | 0,2 (0,36) [0–1] | 0–1 | 0–1 |
| **R** | 2,6 (1,56) [0–7] | ✔ | 3,6 (1,36) [0–7] | 0–8 | 0–10 |
| R1 | 0,7 (0,60) [0–3] | ✔ | 1,0 (0,29) [0–2] | 0–2 | 0–4 |
| R1.1 | 0,8 (0,92) [0–2] | ✔ | 0,6 (0,81) [0–2] | 0–2 | 0–2 |
| R1.2 | 1,0 (0,10) [0–1] | ✔ | 0,9 (0,25) [0–1] | 0–2 | 0–2 |
| R1.3 | 0,2 (0,37) [0–1] | ✔ | 1,1 (0,43) [0–2] | 0–1 | 0–2 |

**Nhận xét**

- Tái lập khớp cả 17 dòng.
- Cột thang điểm bài báo ghi chưa chính xác. Ví dụ R1 có giá trị tối đa quan sát là 3 nhưng bài báo ghi thang 0–2. Với F-UJI 2.2.7 và metric v0.5, tổng tối đa là 24 (R là 10).
- **Chạy lại:** điểm FAIR trung bình gần như không đổi (9,4 → 9,2), nhưng cơ cấu bên trong thay đổi:
  - F, A, I giảm.
  - R tăng mạnh (2,6 → 3,6), chủ yếu nhờ R1.3 (0,2 → 1,1): F-UJI nay nhận ra namespace Dublin Core trong trang GitHub và các repository khác.
  - Sự ổn định của điểm trung bình là ngẫu nhiên: tập 4.135 URL năm 2026 khác hẳn tập 5.700 URL năm 2023 (GitHub chiếm 51% thay vì 38%).

**Table 1 có thiếu chỉ số FAIR nào không?**

Bộ nguyên tắc FAIR gốc có 15 mục (F1–F4, A1, A1.1, A1.2, A2, I1–I3, R1, R1.1–R1.3), nhưng Table 1 chỉ có 17 dòng
và không có A1.1, A1.2, A2. Đây **không phải lỗi bỏ sót** của bài báo. Điểm được chấm theo 16 metric FAIRsFAIR
v0.5 mà F-UJI 2.2.7 tính điểm, không chấm trực tiếp theo 15 nguyên tắc:

| Nguyên tắc FAIR | Metric F-UJI v0.5 | Có trong điểm? |
|---|---|---|
| F1 | FsF-F1-01D, FsF-F1-02D | ✔ |
| F2, F3, F4 | FsF-F2-01M, FsF-F3-01M, FsF-F4-01M | ✔ |
| A1 | FsF-A1-01M (mức truy cập), FsF-A1-02M (giao thức truy cập metadata), FsF-A1-03D (giao thức truy cập dữ liệu) | ✔ |
| A1.1 (giao thức mở, miễn phí) | Không có metric riêng. Nội dung được kiểm tra qua A1-02M/A1-03D nhưng tính vào A1 | — |
| A1.2 (xác thực/phân quyền) | Không có metric | ✘ |
| A2 (metadata còn tồn tại khi dữ liệu mất) | FsF-A2-01M có định nghĩa và được chạy, nhưng **không được đưa vào kết quả tính điểm** | ✘ |
| I1, I2, I3 | FsF-I1-01M, FsF-I2-01M, FsF-I3-01M | ✔ |
| R1 | FsF-R1-01MD | ✔ |
| R1.1, R1.2 | FsF-R1.1-01M, FsF-R1.2-01M | ✔ |
| R1.3 | FsF-R1.3-01M, FsF-R1.3-02D | ✔ |

- Trong mã nguồn F-UJI 2.2.7 (`fuji_server/controllers/fair_object_controller.py`), kiểm tra A2 được gọi ở dòng 110 nhưng kết quả không có trong danh sách `results` (dòng 114–129). Phần tổng điểm chỉ tính trên danh sách này, nên F-UJI trả về `total_metrics = 16`.
- Code tác giả lấy `result$summary$score_earned`. Khoá này có đúng 17 mục (FAIR, F, F1–F4, A, A1, I, I1–I3, R, R1, R1.1–R1.3), trùng với 17 dòng của Table 1. Lần chạy lại 2026 dùng cùng phiên bản nên cũng như vậy.
- Hệ quả: **dòng A và dòng A1 giống hệt nhau**, vì Accessibility chỉ gồm A1. Phần Methods viết các thành phần con gồm "A1-A2", nhưng thực tế A2 không được tính. Điểm "FAIR" của F-UJI 2.2.7 không đánh giá A1.2 và A2. Đây là một hạn chế của công cụ mà bài báo không nêu ra (README, mục 5.7).

## A2. Table 2 — FAIRness score for each article type (mean and SD)

| Loại bài | n bài báo | Bài báo | Tái lập | n chạy lại | Chạy lại 2026 |
|---|---|---|---|---|---|
| Review | 160 | **9,80 (5,06)** cao nhất | ✔ | 111 | 8,86 (4,37) |
| Observational | 115 | 9,37 (4,87) | ✔ | 94 | **9,55 (4,42)** cao nhất |
| RCT | 90 | 9,04 (4,20) | ✔ | 44 | 9,40 (4,28) |
| Letter | 55 | **7,83 (4,30)** thấp nhất | ✔ | 35 | **8,20 (3,48)** thấp nhất |
| Nghiên cứu khác | 5.280 | 9,40 (4,89) | ✔ | 3.851 | 9,22 (4,11) |
| Kruskal–Wallis p | | 0,15 | ✔ | | 0,36 |

**Nhận xét.** Kết luận chính của bài báo (loại bài báo không ảnh hưởng đến điểm FAIR) vẫn đúng: p = 0,36.
Thứ tự cao nhất đổi từ review sang observational, nhưng chênh lệch giữa các nhóm (≤ 1,4 điểm) nhỏ hơn nhiều
so với SD (≈ 4,3), nên việc "nhóm nào cao nhất" ở bảng này không có ý nghĩa thống kê ở cả hai lần.
Letter thấp nhất ở cả hai lần.

## A3. Table 3 — FAIRness score for each journal subject area (mean and SD)

| Lĩnh vực tạp chí | n bài báo | Bài báo | Tái lập | n chạy lại | Chạy lại 2026 |
|---|---|---|---|---|---|
| Dentistry | 3 | **13,67 (3,51)** cao nhất | ✔ | 2 | 10,25 (2,47) |
| Immunology | 151 | 10,40 (5,14) | ✔ | 134 | **10,35 (3,74)** cao nhất |
| Biochemistry | 811 | 10,28 (4,89) | ✔ | 686 | 10,01 (4,23) |
| Nursing | 11 | 10,27 (5,17) | ✔ | 7 | 8,57 (3,66) |
| Multidisciplinary | 1.527 | 9,91 (4,95) | ✔ | 1.074 | 9,36 (4,08) |
| Pharmacology | 35 | 9,40 (5,47) | ✔ | 28 | 8,52 (3,83) |
| Health professions | 580 | 9,10 (5,05) | ✔ | 420 | 8,74 (3,90) |
| Medicine | 492 | 9,00 (4,88) | ✔ | 381 | 9,13 (4,13) |
| Psychology | 368 | 8,45 (2,98) | ✔ | **48** | 10,18 (4,38) |
| Neuroscience | 63 | **8,16 (3,73)** thấp nhất | ✔ | 23 | **7,98 (2,85)** thấp nhất |
| Khác | 1.659 | 8,85 (4,97) | ✔ | 1.332 | 8,74 (4,14) |
| Kruskal–Wallis p | | < 0,001 | ✔ | | < 0,001 |

**Nhận xét**

- "Dentistry cao nhất" trong bài báo chỉ dựa trên **3 bài**. Nếu chỉ xét các lĩnh vực có n ≥ 30 thì Immunology cao nhất ở cả hai lần (10,40 và 10,35).
- Psychology giảm từ 368 xuống 48 bài trong tập phân tích năm 2026, vì 87,5% bài psychology dùng OSF, và URL OSF nay hầu hết bị FAIR = 1 (N5).
- Khác biệt vẫn có ý nghĩa (p < 0,001). Phần B (N3) cho thấy khác biệt này gần như hoàn toàn do repository mà mỗi lĩnh vực hay dùng.

## A4. Table 4 — FAIRness score for each repository (mean and SD)

| Repository | n bài báo | Bài báo | Tái lập | n chạy lại | Chạy lại 2026 | Thứ hạng 2023 → 2026 |
|---|---|---|---|---|---|---|
| Harvard Dataverse | 244 | **15,79 (3,65)** cao nhất | ✔ | 147 | 7,89 (2,45) | 1 → 7 |
| figshare | 740 | 14,57 (3,50) | ✔ | 381 | 9,89 (2,72) | 2 → 6 |
| Mendeley Data | 349 | 13,90 (1,17) | ✔ | 349 | 12,61 (1,39) | 3 → 2 |
| GigaDB | 7 | 13,79 (1,95) | ✔ | 7 | 10,50 (2,71) | 4 → 4 |
| Zenodo | 897 | 13,76 (2,28) | ✔ | 829 | **13,97 (5,14)** cao nhất | 5 → 1 |
| Dryad | 140 | 13,73 (4,31) | ✔ | 140 | 12,29 (3,86) | 6 → 3 |
| OSF | 1.134 | 8,43 (2,16) | ✔ | 137 | 9,93 (2,91) | 7 → 5 |
| DataverseNL | 2 | 7,00 (7,78) | ✔ | 1 | 1,50 | — |
| GitHub | **368** (lỗi in; đúng là 2.152) | **4,50 (0,13)** thấp nhất | ✔ (n = 2.152) | 2.114 | **6,50 (0,16)** thấp nhất | 8 → 8 |
| Kruskal–Wallis p | | < 0,001 | ✔ | | < 0,001 | |

**Nhận xét**

- Repository tạo ra khác biệt lớn nhất trong cả ba bảng nhóm, ở cả hai lần (khoảng cách cao nhất – thấp nhất là 11 điểm năm 2023 và 7,5 điểm năm 2026).
- Thứ hạng thay đổi gần như hoàn toàn: Kendall τ = 0 trên 8 repository có n ≥ 5 (`outputs/new_insights/n5_rank_kendall.txt`). Chỉ GitHub giữ vị trí thấp nhất.
- Nguyên nhân được xác định bằng chẩn đoán HTTP (Stage 6b, mẫu 40 URL/repository):

| Repository | Điểm cùng URL 2023 → 2026 (tất cả URL) | Nguyên nhân |
|---|---|---|
| Zenodo, Mendeley Data, Dryad | 13,7 → 12,9; 13,7 → 12,4; 13,5 → 12,1 | Vẫn truy cập được, có metadata nhúng hoặc metadata DataCite qua DOI → ổn định |
| GitHub | 4,4 → 6,3 | +2 điểm ở gần như mọi URL: F-UJI nay nhận ra `SoftwareSourceCode` (R1) và namespace Dublin Core (R1.3) |
| OSF | 6,5 → 1,8 | Trang render phía client, không có metadata nhúng → 66% URL mất điểm |
| figshare | 14,2 → 5,4 | 100% trang landing trả về trang challenge chặn bot |
| Harvard Dataverse | 14,9 → 4,9 | 92,5% trang landing trả về trang challenge chặn bot |

## A5. Table 5 — R² for different linear regression models, adjusted for the number of citations and SJR score

| Mô hình (+ SJR 2020 + số trích dẫn) | R² bài báo | R² tái lập (R² hiệu chỉnh; n) | p SJR / p trích dẫn (tái lập) | R² chạy lại 2026 (R² hiệu chỉnh; n) | p SJR / p trích dẫn (chạy lại) |
|---|---|---|---|---|---|
| Repository | **0,8088** | ✔ 0,8088 (0,8084; 4.947) | 0,72 / 0,39 | **0,622** (0,621; 3.560) | 0,08 / 0,91 |
| Lĩnh vực tạp chí | 0,0143 | ✘ **0,0161** (0,0138; 4.978); file phân tích gốc cũng cho 0,0161 | 0,28 / 0,45 | 0,013 (0,010; 3.587) | 0,44 / 0,32 |
| Loại bài báo | 0,0015 | ✔ 0,0015 (0,0003; 4.978) | 0,42 / 0,40 | 0,003 (0,002; 3.587) | **0,012** / 0,25 |
| Đầy đủ (cả 3 yếu tố) | 0,8116 | ✔ 0,8116 (0,8107; 4.947) | 0,89 / 0,46 | 0,624 (0,621; 3.560) | **0,027** / 0,79 |

**Nhận xét**

- **Repository là yếu tố ảnh hưởng nhất ở cả hai lần.** Mô hình đầy đủ gần như không giải thích thêm gì so với mô hình chỉ có repository (0,812 so với 0,809; 0,624 so với 0,622).
- R² giảm từ 0,81 xuống 0,62 vì điểm trong cùng một repository nay biến động hơn. Ví dụ, SD của Zenodo tăng từ 2,28 lên 5,14: cùng repository nhưng URL DOI và URL landing nhận điểm khác hẳn nhau (N4).
- Bài báo viết p của SJR và số trích dẫn "đều > 0,29", nhưng trong mô hình lĩnh vực tạp chí p(SJR) = 0,276.
- Năm 2026, SJR có ý nghĩa ở hai mô hình, nhưng hệ số rất nhỏ và **đổi dấu** giữa hai mô hình: +0,044 điểm cho mỗi đơn vị SJR ở mô hình loại bài, −0,026 ở mô hình đầy đủ. Đây không phải bằng chứng cho một tác động thật của SJR.

## A6. Fig 2 — Mức tuân thủ FAIR theo thành phần

Mức: incomplete = 0, initial = 1, advanced = điểm tối đa (F 7, A 3, I 4, R 8), còn lại là moderate.

| Bài báo | Tái lập (n = 5.700) | Chạy lại 2026 (n = 4.135) |
|---|---|---|
| ![](paper_values/figures/paper_fig2.png) | ![](outputs/original/figures/fig2_fair_levels.png) | ![](outputs/fuji_rerun/figures/fig2_fair_levels.png) |

Hình tái lập khớp bài báo ở cả 16 ô, sai lệch ≤ 0,1%. Hình chạy lại khác rõ ở các ô sau:

| Thành phần | Bài báo / tái lập | Chạy lại 2026 | Nguyên nhân |
|---|---|---|---|
| Findability | advanced 18,2% | advanced 7,4% | Năm 2023 các URL đạt F tối đa chủ yếu là figshare (464) và Harvard Dataverse (204); năm 2026 chỉ còn Zenodo (302) |
| Accessibility | incomplete 0,8%; moderate + advanced 21,5% | incomplete 16,9%; moderate + advanced 16,8% | Mọi URL figshare và Harvard Dataverse còn trong phân tích có A = 0 |
| Interoperability | incomplete 42,1%; moderate + advanced 46,7% | incomplete 55,7%; moderate + advanced 29,1% | GitHub (I gần như luôn = 0) tăng tỉ trọng từ 38% lên 51% |
| Reusability | initial 37,7%; moderate 61,3% | initial 0,1%; moderate 95,3% | 37,7% "initial" năm 2023 gần như toàn là GitHub (R = 1). Năm 2026 GitHub được R = 3 |

Nhận định "Reusability thiếu hụt nhất" của bài báo vì vậy không còn thấy trên hình chạy lại: thành phần thấp
nhất (so với điểm tối đa) nay là Interoperability (22%).

## A7. Fig 3 — Trung bình F, A, I, R theo năm xuất bản (kèm 95% CI)

| Bài báo | Tái lập (n = 6.180) | Chạy lại 2026 (n = 6.173) |
|---|---|---|
| ![](paper_values/figures/paper_fig3.png) | ![](outputs/original/figures/fig3_yearly_trend.png) | ![](outputs/fuji_rerun/figures/fig3_yearly_trend.png) |

| Thành phần | Bài báo 2020 → 2023 (đọc từ hình) | Tái lập | Chạy lại 2026 |
|---|---|---|---|
| F | 4,23 → 3,83 | 4,23 → 3,83 ✔ | 2,87 → 2,80 |
| A | 1,20 → 1,05 | 1,20 → 1,06 ✔ | 0,72 → 0,63 |
| I | 1,39 → 1,13 | 1,39 → 1,14 ✔ | 0,60 → 0,55 |
| R | 2,50 → 2,25 | 2,50 → 2,25 ✔ | 2,38 → 2,28 |

**Nhận xét**

- Đường trung bình tái lập khớp cả 16 điểm (sai lệch ≤ 0,02). Từ đó xác định được Fig 3 được tính trên **toàn bộ 6.180 URL** (gồm cả 480 URL FAIR = 1), không phải 5.700 URL như các phần còn lại. Nếu chỉ tính trên 5.700 URL thì các giá trị cao hơn 0,1–0,3.
- **Thanh 95% CI trong bài báo gần như không có độ rộng.** CI chuẩn (mean ± t·SD/√n) phải rộng ±0,03 đến ±0,16, ví dụ F năm 2020: 4,23 [4,09–4,37]. Code vẽ Fig 3 không có trong code tác giả chia sẻ.
- **Chạy lại:** mức điểm thấp hơn hẳn, vì 33% URL nay có FAIR = 1. Xu hướng giảm gần như biến mất: thay đổi ≤ 0,1 điểm và các CI chồng lên nhau.
- Bài báo tự mâu thuẫn ở điểm này: Results viết "nhìn chung có xu hướng giảm", còn Discussion viết "không có thay đổi đáng kể". N2 cho thấy một phần đáng kể của xu hướng giảm năm 2023 đến từ thay đổi cơ cấu repository.
- S1 Fig (xu hướng theo tháng) có trong phụ lục trực tuyến, không có trong PDF. Hình dựng lại nằm ở `outputs/<original|fuji_rerun>/figures/s1_monthly_trend.png` nhưng không có hình gốc để so.

## A8. Các nhận định của bài báo còn đúng không?

| # | Nhận định trong bài báo | Tái lập | Chạy lại 2026 |
|---|---|---|---|
| C1 | Review có điểm FAIR cao nhất (9,80) | ✔ | ✘ Observational (9,55) |
| C2 | Letter thấp nhất (7,83) | ✔ | ✔ (8,20) |
| C3 | Loại bài báo không khác biệt (p = 0,15) | ✔ | ✔ p = 0,36 |
| C4 | Dentistry cao nhất (13,67; n = 3) | ✔ | ✘ Immunology (10,35) |
| C5 | Neuroscience thấp nhất (8,16) | ✔ | ✔ (7,98) |
| C6 | Lĩnh vực tạp chí khác biệt có ý nghĩa | ✔ | ✔ p < 0,001 |
| C7 | Harvard Dataverse cao nhất (15,79) | ✔ | ✘ Zenodo (13,97); Harvard Dataverse 7,89 |
| C8 | GitHub thấp nhất (4,50) | ✔ | ✔ GitHub (6,50), trong các nhóm n ≥ 5 |
| C9 | Repository khác biệt có ý nghĩa | ✔ | ✔ p < 0,001 |
| C10 | Repository là yếu tố ảnh hưởng nhất (R² 0,809) | ✔ | ✔ R² 0,622 |
| C11 | SJR và số trích dẫn không có ý nghĩa, "mọi p > 0,29" | ✘ lỗi diễn đạt: p(SJR) = 0,276 | ✘ SJR có ý nghĩa ở 2 mô hình (hệ số rất nhỏ, đổi dấu) |
| C12 | Findability tốt nhất, Reusability thiếu hụt nhất | ✔ F 61%, R 32% | ✘ F 54%, Interoperability thấp nhất (22%) |
| C13 | Điểm giảm nhẹ theo năm | ✔ | ✔ nhưng ≤ 0,1 điểm |

Chi tiết cách tính: mục 0 của `COMPARISON.md` và `outputs/comparison/comparison_key_findings.csv`.

---

# Phần B. Phân tích mới (không có trong bài báo)

Script: [`R/09_new_insights.R`](R/09_new_insights.R) → `outputs/new_insights/` (CSV + `figures/`).
Dùng đúng các hàm phân loại repository / lĩnh vực / loại bài của phân tích gốc. Điểm tối đa từng chỉ số con
lấy theo F-UJI 2.2.7 / metric v0.5 (F1 2, F2 2, F3 1, F4 2, A1 3, I1 2, I2 1, I3 1, R1 4, R1.1 2, R1.2 2, R1.3 2).

## N1. Mỗi repository thiếu gì? Hồ sơ chỉ số con FAIR

Bài báo chỉ báo điểm tổng theo repository. Hình dưới tách điểm thành 12 chỉ số con, tính theo % điểm tối đa,
để thấy mỗi repository mạnh và yếu ở đâu.

![](outputs/new_insights/figures/n1_subscore_heatmap.png)

Toàn bộ tập phân tích, % điểm tối đa (`n1_subscore_profile_by_repository.csv`):

| Chỉ số con | Ý nghĩa | 2023 | 2026 |
|---|---|---|---|
| F1 | Định danh duy nhất & bền vững | 74 | 70 |
| F2 | Metadata mô tả | 56 | 44 |
| F3 | Metadata chứa định danh dữ liệu | 22 | 17 |
| F4 | Metadata tìm được bởi máy | 72 | 67 |
| A1 | Giao thức / mức truy cập | 41 | 33 |
| I1 | Metadata theo chuẩn hình thức | 50 | 32 |
| I2 | Từ vựng có ngữ nghĩa | **6** | **7** |
| I3 | Liên kết tới thực thể khác | 27 | 16 |
| R1 | Nội dung dữ liệu được mô tả | **16** | 25 |
| R1.1 | Giấy phép | 38 | 28 |
| R1.2 | Nguồn gốc (provenance) | 50 | 47 |
| R1.3 | Chuẩn metadata cộng đồng | **8** | 55 |

**Nhận xét**

- **Điểm yếu chung của mọi repository là I2 (từ vựng có ngữ nghĩa) và R1 (mô tả nội dung dữ liệu).** Năm 2023 không repository nào vượt 43% ở I2. Ở R1, mọi repository trừ Harvard Dataverse đều ≤ 25%. Đây là phần mà *người nộp dữ liệu* phải cung cấp (mô tả biến, kiểu file, kích thước), không phải phần nền tảng tự sinh. Vì vậy chọn repository tốt không đủ để đạt FAIR cao.
- **GitHub đạt 0 ở 7/12 chỉ số con**: F3, I1, I2, I3, R1, R1.1, R1.3 (năm 2023). Nó chỉ có điểm ở các phần mà mọi trang web đều có. Đây là lý do GitHub thấp nhất ở cả hai lần: GitHub là nơi lưu mã nguồn, không phải repository dữ liệu.
- **Mendeley Data có giấy phép (R1.1 99%) và liên kết (I3 99%) rất tốt, nhưng F3 và R1.3 bằng 0.** Lý do: metadata của Mendeley Data không ghi định danh của chính bộ dữ liệu và không theo chuẩn cộng đồng.
- **Năm 2026, A1 bằng 0 ở figshare và Harvard Dataverse, và F3 gần như bằng 0 (≤ 6%) ở mọi repository trừ Zenodo (83%).** Đây là dấu hiệu F-UJI chỉ còn đọc được metadata tối thiểu từ DOI (DataCite) mà không vào được trang landing.
- R1.3 tăng từ 8% lên 55% chỉ do F-UJI nay nhận ra namespace Dublin Core trong HTML, không phải do metadata tốt lên (xem A1).

**Metric không URL nào đạt (2026).** Theo `n6_metric_pass_rate_2026.csv`:

- `FsF-A1-01M` (metadata ghi rõ mức truy cập: public, embargoed, restricted…) đạt **0%** trên toàn bộ 6.173 URL.
- `FsF-I2-01M` (từ vựng có ngữ nghĩa) chỉ đạt 4,9%.
- `FsF-R1.3-02D` (định dạng file theo chuẩn cộng đồng) chỉ đạt 9,6%.

Cả ba là các yêu cầu mà repository có thể tự động hoá (thêm trường `accessRights` hoặc `conditionsOfAccess` vào schema.org/DataCite), nên đây là gợi ý cải thiện rẻ nhất cho các repository.

## N2. Xu hướng giảm theo năm: chất lượng giảm hay cơ cấu repository thay đổi?

Bài báo ghi nhận điểm giảm dần từ 2020 đến 2023 (Fig 3) nhưng không tìm hiểu nguyên nhân.

![](outputs/new_insights/figures/n2a_repository_mix_by_year.png)

Cơ cấu repository thay đổi theo năm (`n2_repository_mix_by_year.csv`):

- OSF, có điểm thấp (8,4), tăng từ 19,6% (2020) lên 31,5% (2023).
- figshare (14,6) giảm từ 12,5% xuống 9,4%; Harvard Dataverse (15,8) giảm từ 4,7% xuống 2,4%.

Nói cách khác, theo thời gian các tác giả chuyển dần sang repository có điểm thấp hơn.

![](outputs/new_insights/figures/n2b_standardized_trend.png)

Hệ số theo năm (điểm FAIR thay đổi mỗi năm, `n2_year_slope.csv`), trước và sau khi điều chỉnh repository:

| Dữ liệu | Tập URL | Hệ số thô (p) | Hệ số khi điều chỉnh repository (p) |
|---|---|---|---|
| 2023 | Tất cả 6.180 URL (như Fig 3) | **−0,24** (0,003) | −0,07 (0,12) |
| 2023 | 5.700 URL phân tích | −0,17 (0,031) | −0,08 (0,018) |
| 2026 | 4.135 URL phân tích | 0,00 (0,99) | −0,12 (0,023) |

Chuẩn hoá trực tiếp (giữ cơ cấu repository cố định ở mức chung), trên tất cả URL năm 2023:

- Trung bình thô giảm 1,04 điểm từ 2020 đến 2023 (9,31 → 8,27).
- Trung bình chuẩn hoá chỉ giảm 0,66 điểm (9,19 → 8,53).

**Nhận xét**

- Khoảng 1/3 (theo chuẩn hoá) đến 2/3 (theo hệ số hồi quy) mức giảm trong Fig 3 là do tác giả dùng nhiều OSF hơn, không phải do chất lượng metadata trong cùng một repository giảm.
- Trên đúng tập dữ liệu của Fig 3 (6.180 URL), sau khi điều chỉnh repository thì xu hướng giảm **không còn có ý nghĩa thống kê** (p = 0,12).
- Trên tập 5.700 URL vẫn còn một xu hướng giảm nhỏ (−0,08 điểm/năm). Vì vậy, kết luận cân bằng là có giảm nhẹ trong cùng repository, nhưng phần lớn tín hiệu trong Fig 3 đến từ thay đổi cơ cấu.
- Phát hiện này giải thích mâu thuẫn trong bài báo giữa Results ("xu hướng giảm") và Discussion ("không thay đổi đáng kể").

## N3. Khác biệt giữa các lĩnh vực tạp chí có phải do repository?

Bài báo phỏng đoán ở phần Discussion rằng khác biệt theo lĩnh vực có thể do thói quen chọn repository, nhưng
không kiểm định. Ở đây tính điểm *kỳ vọng* của mỗi lĩnh vực: lấy trung bình điểm của repository mà từng bài
trong lĩnh vực đó dùng, rồi so với điểm thực tế.

![](outputs/new_insights/figures/n3_journal_area_expected_vs_observed.png)

| Lĩnh vực (2023) | n | Thực tế | Kỳ vọng từ repository | Chênh lệch | % OSF | % GitHub |
|---|---|---|---|---|---|---|
| Biochemistry | 811 | 10,28 | 10,41 | −0,13 | 3,6 | 36,5 |
| Immunology | 151 | 10,40 | 10,30 | +0,10 | 5,3 | 36,4 |
| Multidisciplinary | 1.527 | 9,91 | 9,82 | +0,09 | 20,8 | 33,3 |
| Health professions | 580 | 9,10 | 9,05 | +0,05 | 20,5 | 41,4 |
| Medicine | 492 | 9,00 | 9,07 | −0,07 | 14,6 | 44,1 |
| Psychology | 368 | 8,45 | 8,92 | −0,47 | **87,5** | 2,4 |
| Neuroscience | 63 | 8,16 | 8,40 | −0,24 | **60,3** | 23,8 |

So sánh mô hình hồi quy (R² tăng thêm, cùng điều chỉnh SJR và số trích dẫn; `n3_journal_area_partial_r2.csv`):

| | 2023 | 2026 |
|---|---|---|
| R² của lĩnh vực tạp chí khi đứng một mình | 0,0166 | 0,0113 |
| R² lĩnh vực tạp chí thêm được sau khi đã có repository | 0,0016 (p < 0,001) | 0,0009 (p = 0,58) |
| **Phần ảnh hưởng của lĩnh vực được repository giải thích** | **91%** | **92%** |
| R² loại bài báo thêm được sau khi đã có repository | 0,0012 | 0,0010 |

**Nhận xét**

- **Khoảng 90% khác biệt giữa các lĩnh vực tạp chí là do lựa chọn repository.** Với mọi lĩnh vực có n ≥ 100, điểm kỳ vọng từ repository lệch điểm thực tế ≤ 0,5 điểm.
- Psychology và Neuroscience thấp nhất vì cộng đồng này dùng OSF (87,5% và 60,3%), chứ không phải vì nhà nghiên cứu tâm lý học mô tả dữ liệu kém hơn: trong cùng repository, họ chỉ thấp hơn 0,2–0,5 điểm.
- Năm 2026, sau khi đã tính repository, lĩnh vực tạp chí không còn giải thích thêm gì (p = 0,58).
- Hàm ý: muốn cải thiện FAIR theo lĩnh vực thì can thiệp vào **khuyến nghị repository** của tạp chí sẽ hiệu quả hơn can thiệp vào hành vi của tác giả.

## N4. Ghi DOI hay ghi URL trang landing?

Trong 6 repository có cấp DOI (Zenodo, figshare, Dryad, Mendeley Data, Harvard Dataverse, OSF), tác giả các bài
báo trích dẫn dữ liệu theo hai kiểu: bằng DOI (`https://doi.org/10.5281/zenodo.…`) hoặc bằng URL trang landing
(`https://figshare.com/articles/…`, `https://osf.io/abc12`). Có 37% URL dùng DOI; riêng OSF chỉ 9%.

![](outputs/new_insights/figures/n4_doi_vs_landing.png)

Tỉ lệ URL **mất điểm** (FAIR > 1 năm 2023 nhưng FAIR ≤ 1 năm 2026; `n4_lost_by_link_type_year.csv`):

| Dạng liên kết | n | 2020 | 2021 | 2022 | 2023 | Tổng |
|---|---|---|---|---|---|---|
| DOI | 1.455 | 0% | 0% | 0,1% | 0% | **0,1%** |
| URL landing | 2.486 | 60,3% | 55,2% | 67,5% | 66,4% | **61,1%** |

Điểm FAIR trung bình (tất cả URL), DOI so với URL landing (`n4_doi_vs_landing.csv`):

| Repository | 2023: DOI / landing | 2026: DOI / landing | % URL landing có FAIR = 1 năm 2026 |
|---|---|---|---|
| Harvard Dataverse | 16,1 / 13,3 | 7,9 / **1,0** | 100% |
| figshare | 15,3 / 13,1 | 9,8 / **1,0** | 100% |
| OSF | 10,5 / 6,2 | 9,8 / **1,0** | 100% |
| Zenodo | 13,7 / 13,6 | 13,0 / 12,7 | 21% |
| Mendeley Data | 13,7 / 13,7 | 13,5 / 11,7 | 2,8% |
| Dryad | 13,1 / 14,4 | 11,7 / 12,8 | 3,9% |

Hồi quy `FAIR ~ dạng liên kết + repository` (`n4_doi_effect_lm.csv`): khi cùng repository, URL landing thấp
hơn DOI **1,6 điểm năm 2023** (p < 10⁻³³) và **4,8 điểm năm 2026** (p < 10⁻²²⁰).

**Nhận xét**

- **Đây là phát hiện mới quan trọng nhất.**
  - Năm 2026, *mọi* URL landing của figshare, Harvard Dataverse và OSF chỉ còn FAIR = 1.
  - Còn *mọi* URL DOI của cùng ba repository vẫn được chấm (7,9–9,8 điểm).
  - Khi gọi qua DOI, F-UJI lấy metadata từ DataCite bằng content negotiation, nên không bị trang challenge chặn bot của repository cản lại.
- Hiện tượng mất điểm **không liên quan đến tuổi của bài báo** (URL landing năm 2020 mất 60%, năm 2023 mất 66%). Đây không phải "link rot" kiểu cũ, mà là thay đổi hạ tầng web xảy ra đồng loạt.
- Ngay cả năm 2023, khi chưa có chặn bot, URL landing đã thấp hơn DOI 1,6 điểm. F-UJI chấm F1 (định danh bền vững) thấp hơn cho URL landing, và với OSF, trang landing không có metadata.
- Hàm ý thực tiễn:
  - Tạp chí nên yêu cầu tác giả ghi **DOI** của bộ dữ liệu trong Data Availability Statement.
  - Các nghiên cứu đánh giá FAIR tự động nên chuẩn hoá URL landing về DOI trước khi chấm. Nếu không, điểm phản ánh cách tác giả gõ liên kết nhiều hơn chất lượng dữ liệu.

## N5. Độ ổn định của điểm FAIR theo thời gian (cùng URL, 2023 → 2026)

Bài báo coi điểm F-UJI như một thuộc tính cố định của bộ dữ liệu. Chấm lại cùng 6.173 URL sau 3,5 năm cho thấy
điều ngược lại.

![](outputs/new_insights/figures/n5_repository_2023_vs_2026.png)

| Repository | n | FAIR 2023 → 2026 | % giữ nguyên điểm | % lệch ≤ 1 điểm | % mất điểm | Spearman ρ |
|---|---|---|---|---|---|---|
| **Tất cả** | 6.173 | 8,73 → 6,50 | 12,4 | 18,5 | 25,3 | 0,38 |
| GitHub | 2.193 | 4,44 → 6,30 | 1,9 | 2,3 | 1,9 | 0,69 |
| OSF | 1.520 | 6,54 → 1,80 | 30,2 | 30,9 | **65,6** | 0,38 |
| Zenodo | 904 | 13,67 → 12,89 | 7,6 | 32,9 | 7,5 | 0,57 |
| figshare | 761 | 14,20 → 5,45 | 3,6 | 8,8 | **47,2** | 0,28 |
| Mendeley Data | 355 | 13,68 → 12,42 | 34,6 | 39,7 | 0 | 0,23 |
| Harvard Dataverse | 259 | 14,86 → 4,91 | 8,9 | 8,9 | **37,1** | 0,36 |
| Dryad | 142 | 13,55 → 12,13 | 12,7 | 56,3 | 0 | 0,69 |

Chuyển mức (nhóm điểm 2023 → 2026, `n5_transition_matrix.csv`):

- 67,5% URL có điểm 6,5–12 năm 2023 nay chỉ còn FAIR ≤ 1.
- 19,2% URL có điểm > 12 (nhóm tốt nhất) nay cũng chỉ còn FAIR ≤ 1.
- 88,4% URL có điểm 1,5–6 (gần như toàn bộ là GitHub) được *tăng* lên 6,5–12.

**Nhận xét**

- Chỉ 12% URL giữ nguyên điểm, và tương quan thứ hạng giữa hai lần chấm chỉ ρ = 0,38. Điểm F-UJI là một phép đo **"bộ dữ liệu + hạ tầng web + phiên bản công cụ" tại một thời điểm**, không phải thuộc tính cố định của bộ dữ liệu.
- Repository dùng DOI và metadata nhúng (Zenodo, Mendeley Data, Dryad) ổn định: không hoặc ít mất điểm, điểm trung bình chỉ giảm 0,8–1,4. Repository bị đánh giá qua trang landing (OSF, figshare, Harvard Dataverse) dao động mạnh.
- Thứ hạng repository không bền: Kendall τ = 0 (A4). Mọi khuyến nghị kiểu "repository X FAIR nhất" cần ghi kèm thời điểm và phiên bản công cụ đánh giá.

## N6. Khoảng cách tới điểm tối đa

| | 2023 | 2026 |
|---|---|---|
| Điểm cao nhất quan sát được (trên 24) | 19 (79%) | 19 (79%) |
| Trung vị | 7,5 | 6,5 |
| % URL đạt ≥ 50% điểm tối đa (≥ 12) | 41,6% | 32,7% |
| % URL đạt ≥ 2/3 điểm tối đa (≥ 16) | 16,8% | 10,2% |

Không URL nào vượt 79% điểm tối đa ở cả hai lần. Một phần lý do là có những metric mà không URL nào đạt được
(`FsF-A1-01M`, xem N1), và test `FsF-R1-01MD-3` luôn cho 0 ở F-UJI ≤ 2.2.x. Vì vậy điểm tối đa thực tế của
F-UJI 2.2.7 thấp hơn điểm tối đa danh nghĩa, và việc so sánh "% của điểm tối đa" giữa các nghiên cứu dùng
phiên bản F-UJI khác nhau cần thận trọng.

---

# Phần C. Kết luận

1. **Tái lập tính toán: đạt hoàn toàn.** Mọi bảng và hình khớp. Chỉ phát hiện lỗi in hoặc diễn đạt (GitHub n = 368, R² 0,0143, "p > 0,29", thanh CI của Fig 3, Methods nêu A2 nhưng A2 không được tính điểm).
2. **Các bước dựa trên văn bản (chọn mẫu, phát hiện chia sẻ dữ liệu): tái lập tốt.** Tỉ lệ chia sẻ dữ liệu (8–9%) và tỉ lệ dùng general-purpose repository (≈ 40%) nằm trong sai số mẫu.
3. **Điểm FAIR tự động: không tái lập được ở mức từng URL** sau 3,5 năm, dù dùng đúng phiên bản công cụ. Kết luận cấu trúc (repository quyết định; lĩnh vực và loại bài giải thích rất ít) vẫn đứng vững, nhưng thứ hạng và mức điểm thay đổi.
4. **Phân tích mới bổ sung ba điều bài báo chưa chỉ ra:**
   - Xu hướng giảm theo năm phần lớn là do cơ cấu repository (N2).
   - Khác biệt theo lĩnh vực tạp chí là khoảng 90% do repository (N3).
   - Yếu tố quyết định điểm còn ổn định theo thời gian hay không là **dạng liên kết DOI so với URL landing** (N4): DOI gần như không bao giờ mất điểm, URL landing mất 61%.

   Khuyến nghị thực tiễn rõ nhất: **ghi DOI của bộ dữ liệu** trong Data Availability Statement, và chuẩn hoá về DOI trước khi đánh giá FAIR tự động.

## Phụ lục: file kết quả

| Phần | File |
|---|---|
| Table 1–5 (so sánh) | `outputs/comparison/comparison_table{1,2_article_type,3_journal_area,4_repository,5_r2}.csv` |
| Fig 2, Fig 3 | `outputs/comparison/comparison_fair_levels.csv`, `comparison_fig3.csv`; hình ở `outputs/{original,fuji_rerun}/figures/` |
| Nhận định C1–C13 | `outputs/comparison/comparison_key_findings.csv` |
| N1 | `outputs/new_insights/n1_subscore_profile_by_repository.csv`, `figures/n1_subscore_heatmap.png` |
| N2 | `n2_repository_mix_by_year.csv`, `n2_year_trend_standardized.csv`, `n2_year_slope.csv`, `figures/n2a_*.png`, `figures/n2b_*.png` |
| N3 | `n3_journal_area_vs_repository_mix.csv`, `n3_journal_area_partial_r2.csv`, `figures/n3_*.png` |
| N4 | `n4_doi_vs_landing.csv`, `n4_doi_effect_lm.csv`, `n4_lost_by_link_type_year.csv`, `figures/n4_*.png` |
| N5 | `n5_stability_by_repository.csv`, `n5_stability_by_pubyear.csv`, `n5_transition_matrix.csv`, `n5_repository_rank.csv`, `n5_rank_kendall.txt`, `figures/n5_*.png` |
| N6 | `n6_ceiling.csv`, `n6_metric_pass_rate_2026.csv` |
