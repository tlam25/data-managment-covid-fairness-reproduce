# So sánh kết quả: bài báo vs tái lập vs chạy lại

Bài báo: Sofi-Mahmudi A. et al. (2024), *COVID-19-related research data availability and quality according to the FAIR principles: A meta-research study*, PLoS ONE 19(11): e0313991.

Sinh tự động bởi `R/08_compare.R` ngày 2026-12-22.

Ý nghĩa các cột:

- **paper**: số liệu in trong bài báo (một số chi tiết lấy từ file phân tích gốc `covid_fairness_analysis.pdf` trên OSF).
- **reproduced**: chạy lại code phân tích (dịch từ `covid_fairness_analysis.qmd`) trên dữ liệu gốc `covid_fairness_results_final.csv` của tác giả. Đây là kiểm tra *tái lập tính toán* (computational reproducibility).
- **rerun**: chạy lại các bước thu thập dữ liệu với cùng cấu hình vào 12/2026 (Europe PMC + LitCovid, rtransparent, F-UJI 2.2.7). Đây là kiểm tra *tái lập toàn bộ pipeline*; kết quả chịu ảnh hưởng của việc dữ liệu/website thay đổi sau năm 2023.
- **✔ khớp / ✘ lệch**: so ở đúng độ chính xác mà bài báo in ra.

## 0. Các nhận định chính của bài báo

Mỗi dòng là một nhận định trong Abstract/Results/Discussion. `reproduced` = tính lại từ dữ liệu gốc của tác giả; `rerun` = tính từ điểm F-UJI chấm lại năm 2026. Bài báo không phân tích theo trường/đơn vị của tác giả.

|id  |claim                                                              |paper                              |reproduced                                                           |match_reproduced |rerun                                                              |match_rerun  |note                                                                                                                                                                                                                |
|:---|:------------------------------------------------------------------|:----------------------------------|:--------------------------------------------------------------------|:----------------|:------------------------------------------------------------------|:------------|:-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
|C1  |Loại bài có điểm FAIR cao nhất                                     |Review (9.80; n = 160)             |Review (9.80; n = 160)                                               |✔ giữ nguyên     |Observational (9.55; n = 94)                                       |✘ thay đổi   |                                                                                                                                                                                                                    |
|C2  |Loại bài có điểm FAIR thấp nhất                                    |Letter (7.83; n = 55)              |Letter (7.83; n = 55)                                                |✔ giữ nguyên     |Letter (8.20; n = 35)                                              |✔ giữ nguyên |                                                                                                                                                                                                                    |
|C3  |Khác biệt theo loại bài không có ý nghĩa thống kê (Kruskal–Wallis) |p = 0.15                           |p = 0.15                                                             |✔ giữ nguyên     |p = 0.36                                                           |✔ giữ nguyên |                                                                                                                                                                                                                    |
|C4  |Lĩnh vực tạp chí có điểm cao nhất (không tính nhóm 'other')        |Dentistry (13.67; n = 3)           |Dentistry (13.67; n = 3); bỏ nhóm n < 5: Immunology (10.40; n = 151) |✔ giữ nguyên     |Immunology (10.35; n = 134)                                        |✘ thay đổi   |Dentistry chỉ có n = 3                                                                                                                                                                                              |
|C5  |Lĩnh vực tạp chí có điểm thấp nhất                                 |Neuroscience (8.16; n = 63)        |Neuroscience (8.16; n = 63)                                          |✔ giữ nguyên     |Neuroscience (7.98; n = 23)                                        |✔ giữ nguyên |                                                                                                                                                                                                                    |
|C6  |Khác biệt theo lĩnh vực tạp chí có ý nghĩa thống kê                |p < 0.001                          |p < 0.001                                                            |✔ giữ nguyên     |p < 0.001                                                          |✔ giữ nguyên |                                                                                                                                                                                                                    |
|C7  |Repository có điểm cao nhất                                        |Harvard Dataverse (15.79; n = 244) |Harvard Dataverse (15.79; n = 244)                                   |✔ giữ nguyên     |Zenodo (13.97; n = 829)                                            |✘ thay đổi   |                                                                                                                                                                                                                    |
|C8  |Repository có điểm thấp nhất                                       |GitHub (4.50; n = 2,152)           |GitHub (4.50; n = 2,152)                                             |✔ giữ nguyên     |DataverseNL (1.50; n = 1); bỏ nhóm n < 5: GitHub (6.50; n = 2,114) |✔ giữ nguyên |Chạy lại: tính cả nhóm n = 1 thì DataverseNL thấp nhất; trong các nhóm n ≥ 5, GitHub vẫn thấp nhất                                                                                                                  |
|C9  |Khác biệt theo repository có ý nghĩa thống kê                      |p < 0.001                          |p < 0.001                                                            |✔ giữ nguyên     |p < 0.001                                                          |✔ giữ nguyên |                                                                                                                                                                                                                    |
|C10 |Yếu tố ảnh hưởng nhất đến điểm FAIR (R² cao nhất)                  |repository (R² = 0.809)            |repository (R² = 0.809)                                              |✔ giữ nguyên     |repository (R² = 0.622)                                            |✔ giữ nguyên |                                                                                                                                                                                                                    |
|C11 |Số trích dẫn và SJR không có ý nghĩa trong mọi mô hình             |mọi p > 0.29                       |p nhỏ nhất: SJR 0.276, trích dẫn 0.388                               |✘ thay đổi       |p nhỏ nhất: SJR 0.012, trích dẫn 0.251                             |✘ thay đổi   |Bài báo viết sai: p(SJR) ở mô hình lĩnh vực tạp chí là 0.276 < 0.29, nhưng kết luận 'không có ý nghĩa' (p ≥ 0.05) vẫn đúng ở bản tái lập. Chạy lại: SJR có ý nghĩa ở mô hình loại bài (p = 0.012) và mô hình đầy đủ |
|C12 |Thành phần đạt tốt nhất / thiếu hụt nhất (so với điểm tối đa)      |cao nhất F, thấp nhất R            |cao nhất F (61%), thấp nhất R (32%)                                  |✔ giữ nguyên     |cao nhất F (54%), thấp nhất I (22%)                                |✘ thay đổi   |Điểm tối đa dùng theo bài báo (F 7, A 3, I 4, R 8)                                                                                                                                                                  |
|C13 |Xu hướng theo năm (Fig 3)                                          |giảm nhẹ ở cả 4 thành phần         |2020→2023: F -0.40, A -0.14, I -0.26, R -0.25                        |✔ giữ nguyên     |2020→2023: F -0.07, A -0.08, I -0.05, R -0.10                      |✔ giữ nguyên |Chạy lại: mức giảm nhỏ hơn nhiều (≤ 0.1 điểm)                                                                                                                                                                       |

## 1. Luồng chọn mẫu và đặc điểm chung

|chỉ số                                                       |paper   |reproduced |match  |rerun                                                                            |ghi chú                                                                                                                                                                                       |
|:------------------------------------------------------------|:-------|:----------|:------|:--------------------------------------------------------------------------------|:---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
|COVID-19-related articles (LitCovid, 2020-01-01..2023-04-15) |345,332 |345,332    |✔ khớp |345,332                                                                          |                                                                                                                                                                                              |
|Open-access with full text in EPMC                           |257,348 |—          |       |237,009 (firstPublicationDate ≤ 2023-04-15: 236,805)                             |chạy lại (EPMC 12/2026) ít hơn: nhiều bài COVID-19 nay không còn cờ OA/license mở (nhiều khả năng do nhà xuất bản chỉ mở tạm thời trong đại dịch); 5.907/6.180 bài của paper còn trong tập OA |
|% open-access full text (of 345,332)                         |74.5    |—          |       |68.6                                                                             |                                                                                                                                                                                              |
|Not downloadable (technical issues)                          |7       |—          |       |49/3,000 trong mẫu (1.6%); 272/6.180 bài của paper không còn trong PMC OA subset |                                                                                                                                                                                              |
|Full-text articles analysed by rtransparent                  |257,341 |—          |       |2,948 (mẫu ngẫu nhiên)                                                           |                                                                                                                                                                                              |
|Detected to share data (rtransparent)                        |20,873  |—          |       |≈ 21,600 (ngoại suy: tỉ lệ mẫu × 236,838 bài có PMCID)                           |tái lập = không thể (tác giả không chia sẻ output rtransparent của 257 nghìn bài); chạy lại = ước lượng trên mẫu ngẫu nhiên                                                                   |
|% sharing data (of 257,341)                                  |8.1     |—          |       |9.1 (95% CI 8.1–10.2; mẫu n = 2,948)                                             |tái lập = không thể (tác giả không chia sẻ output rtransparent của 257 nghìn bài); chạy lại = ước lượng trên mẫu ngẫu nhiên                                                                   |
|Shared in a general-purpose repository                       |8,015   |—          |       |≈ 8,700 (ngoại suy)                                                              |tái lập = không thể (tác giả không chia sẻ output rtransparent của 257 nghìn bài); chạy lại = ước lượng trên mẫu ngẫu nhiên                                                                   |
|% general-purpose (of sharers)                               |38.4    |—          |       |40.1 (95% CI 34.5–46.1; n sharers = 269)                                         |tái lập = không thể (tác giả không chia sẻ output rtransparent của 257 nghìn bài); chạy lại = ước lượng trên mẫu ngẫu nhiên                                                                   |
|URLs included after manual screening                         |6,180   |6,180      |✔ khớp |—                                                                                |                                                                                                                                                                                              |
|Published 2020 (n)                                           |746     |746        |✔ khớp |—                                                                                |                                                                                                                                                                                              |
|Published 2021 (n)                                           |2,394   |2,394      |✔ khớp |—                                                                                |                                                                                                                                                                                              |
|Published 2022 (n)                                           |2,466   |2,466      |✔ khớp |—                                                                                |                                                                                                                                                                                              |
|Published 2023 (n)                                           |574     |574        |✔ khớp |—                                                                                |                                                                                                                                                                                              |
|Research articles (n)                                        |5,580   |5,580      |✔ khớp |—                                                                                |                                                                                                                                                                                              |
|Reviews (n)                                                  |182     |182        |✔ khớp |—                                                                                |                                                                                                                                                                                              |
|Observational studies (n)                                    |121     |121        |✔ khớp |—                                                                                |                                                                                                                                                                                              |
|RCTs (n)                                                     |107     |107        |✔ khớp |—                                                                                |                                                                                                                                                                                              |
|Letters (n)                                                  |64      |64         |✔ khớp |—                                                                                |                                                                                                                                                                                              |
|Distinct journals                                            |1,067   |1,067      |✔ khớp |—                                                                                |số tạp chí trên 6.180 bài (trên 5.700 bài là 1.011)                                                                                                                                           |
|PLoS ONE (n)                                                 |816     |816        |✔ khớp |—                                                                                |                                                                                                                                                                                              |
|Scientific Reports (n)                                       |327     |327        |✔ khớp |—                                                                                |                                                                                                                                                                                              |
|Nature Communications (n)                                    |209     |209        |✔ khớp |—                                                                                |                                                                                                                                                                                              |
|Repositories with FAIR score = 1 (excluded)                  |480     |480        |✔ khớp |2,038                                                                            |                                                                                                                                                                                              |
|Repositories in final FAIR analyses                          |5,700   |5,700      |✔ khớp |4,135                                                                            |                                                                                                                                                                                              |

## 2. Table 1 — Điểm FAIR (mean (SD) [min–max]), n = 5.700

|metric |paper               |paper_possible |reproduced          |match  |rerun               |fuji_max_score |
|:------|:-------------------|:--------------|:-------------------|:------|:-------------------|:--------------|
|FAIR   |9.4 (4.88) [1.5–19] |1–22           |9.4 (4.88) [1.5–19] |✔ khớp |9.2 (4.13) [1.5–19] |0–24           |
|F      |4.3 (1.85) [1.5–7]  |1–7            |4.3 (1.85) [1.5–7]  |✔ khớp |3.8 (1.67) [1.5–7]  |0–7            |
|F1     |1.5 (0.50) [1–2]    |1–2            |1.5 (0.50) [1–2]    |✔ khớp |1.4 (0.45) [1–2]    |0–2            |
|F2     |1.1 (0.66) [0–2]    |0–2            |1.1 (0.66) [0–2]    |✔ khớp |0.9 (0.64) [0–2]    |0–2            |
|F3     |0.2 (0.41) [0–1]    |0–1            |0.2 (0.41) [0–1]    |✔ khớp |0.2 (0.37) [0–1]    |0–1            |
|F4     |1.4 (0.52) [0–2]    |0–2            |1.4 (0.52) [0–2]    |✔ khớp |1.3 (0.55) [0–2]    |0–2            |
|A      |1.2 (0.49) [0–3]    |0–3            |1.2 (0.49) [0–3]    |✔ khớp |1.0 (0.58) [0–2]    |0–3            |
|A1     |1.2 (0.49) [0–3]    |0–3            |1.2 (0.49) [0–3]    |✔ khớp |1.0 (0.58) [0–2]    |0–3            |
|I      |1.3 (1.30) [0–4]    |0–4            |1.3 (1.30) [0–4]    |✔ khớp |0.9 (1.11) [0–4]    |0–4            |
|I1     |1.0 (0.92) [0–2]    |0–2            |1.0 (0.92) [0–2]    |✔ khớp |0.6 (0.78) [0–2]    |0–2            |
|I2     |0.1 (0.24) [0–1]    |0–1            |0.1 (0.24) [0–1]    |✔ khớp |0.1 (0.26) [0–1]    |0–1            |
|I3     |0.3 (0.45) [0–1]    |0–1            |0.3 (0.45) [0–1]    |✔ khớp |0.2 (0.36) [0–1]    |0–1            |
|R      |2.6 (1.56) [0–7]    |0–8            |2.6 (1.56) [0–7]    |✔ khớp |3.6 (1.36) [0–7]    |0–10           |
|R1     |0.7 (0.60) [0–3]    |0–2            |0.7 (0.60) [0–3]    |✔ khớp |1.0 (0.29) [0–2]    |0–4            |
|R1.1   |0.8 (0.92) [0–2]    |0–2            |0.8 (0.92) [0–2]    |✔ khớp |0.6 (0.81) [0–2]    |0–2            |
|R1.2   |1.0 (0.10) [0–1]    |0–2            |1.0 (0.10) [0–1]    |✔ khớp |0.9 (0.25) [0–1]    |0–2            |
|R1.3   |0.2 (0.37) [0–1]    |0–1            |0.2 (0.37) [0–1]    |✔ khớp |1.1 (0.43) [0–2]    |0–2            |

## 3. Fig 2 — Mức tuân thủ FAIR (%)

|component        |level                |paper |reproduced |match  |rerun |
|:----------------|:--------------------|:-----|:----------|:------|:-----|
|Findability      |moderate_or_advanced |100.0 |100.0      |✔ khớp |100.0 |
|Accessibility    |moderate_or_advanced |21.5  |21.5       |✔ khớp |16.8  |
|Interoperability |moderate_or_advanced |46.7  |46.7       |✔ khớp |29.1  |
|Reusability      |moderate_or_advanced |61.3  |61.3       |✔ khớp |95.3  |
|Findability      |incomplete           |0.0   |0.0        |✔ khớp |0.0   |
|Findability      |initial              |0.0   |0.0        |✔ khớp |0.0   |
|Findability      |moderate             |81.8  |81.8       |✔ khớp |92.6  |
|Findability      |advanced             |18.2  |18.2       |✔ khớp |7.4   |
|Accessibility    |incomplete           |0.8   |0.8        |✔ khớp |16.9  |
|Accessibility    |initial              |77.7  |77.7       |✔ khớp |66.3  |
|Accessibility    |moderate             |19.2  |19.2       |✔ khớp |16.8  |
|Accessibility    |advanced             |2.3   |2.3        |✔ khớp |0.0   |
|Interoperability |incomplete           |42.1  |42.1       |✔ khớp |55.7  |
|Interoperability |initial              |11.2  |11.2       |✔ khớp |15.2  |
|Interoperability |moderate             |45.4  |45.4       |✔ khớp |29.0  |
|Interoperability |advanced             |1.4   |1.4        |✔ khớp |0.1   |
|Reusability      |incomplete           |1.0   |1.0        |✔ khớp |4.7   |
|Reusability      |initial              |37.7  |37.7       |✔ khớp |0.1   |
|Reusability      |moderate             |61.3  |61.3       |✔ khớp |95.3  |
|Reusability      |advanced             |0.0   |0.0        |✔ khớp |0.0   |

## 4. Table 2 — Điểm FAIR theo loại bài báo (mean (SD))

|group          |n_paper |paper       |n_reproduced |reproduced  |match  |n_rerun |rerun       |
|:--------------|:-------|:-----------|:------------|:-----------|:------|:-------|:-----------|
|review         |160     |9.80 (5.06) |160          |9.80 (5.06) |✔ khớp |111     |8.86 (4.37) |
|observational  |115     |9.37 (4.87) |115          |9.37 (4.87) |✔ khớp |94      |9.55 (4.42) |
|rct            |90      |9.04 (4.20) |90           |9.04 (4.20) |✔ khớp |44      |9.40 (4.28) |
|letters        |55      |7.83 (4.30) |55           |7.83 (4.30) |✔ khớp |35      |8.20 (3.48) |
|other_research |5,280   |9.40 (4.89) |5,280        |9.40 (4.89) |✔ khớp |3,851   |9.22 (4.11) |
|p_value        |        |0.15        |             |0.15        |✔ khớp |        |0.36        |

## 5. Table 3 — Điểm FAIR theo lĩnh vực tạp chí (mean (SD))

|group             |n_paper |paper        |n_reproduced |reproduced   |match  |n_rerun |rerun        |
|:-----------------|:-------|:------------|:------------|:------------|:------|:-------|:------------|
|dentistry         |3       |13.67 (3.51) |3            |13.67 (3.51) |✔ khớp |2       |10.25 (2.47) |
|immunology        |151     |10.40 (5.14) |151          |10.40 (5.14) |✔ khớp |134     |10.35 (3.74) |
|biochemistry      |811     |10.28 (4.89) |811          |10.28 (4.89) |✔ khớp |686     |10.01 (4.23) |
|nursing           |11      |10.27 (5.17) |11           |10.27 (5.17) |✔ khớp |7       |8.57 (3.66)  |
|multidisciplinary |1,527   |9.91 (4.95)  |1,527        |9.91 (4.95)  |✔ khớp |1,074   |9.36 (4.08)  |
|pharmacology      |35      |9.40 (5.47)  |35           |9.40 (5.47)  |✔ khớp |28      |8.52 (3.83)  |
|health            |580     |9.10 (5.05)  |580          |9.10 (5.05)  |✔ khớp |420     |8.74 (3.90)  |
|medicine          |492     |9.00 (4.88)  |492          |9.00 (4.88)  |✔ khớp |381     |9.13 (4.13)  |
|psychology        |368     |8.45 (2.98)  |368          |8.45 (2.98)  |✔ khớp |48      |10.18 (4.38) |
|neuroscience      |63      |8.16 (3.73)  |63           |8.16 (3.73)  |✔ khớp |23      |7.98 (2.85)  |
|other             |1,659   |8.85 (4.97)  |1,659        |8.85 (4.97)  |✔ khớp |1,332   |8.74 (4.14)  |
|p_value           |        |<0.001       |             |<0.001       |✔ khớp |        |<0.001       |

## 6. Table 4 — Điểm FAIR theo repository (mean (SD))

|group       |n_paper |paper        |n_reproduced |reproduced   |match  |n_rerun |rerun        |note                                               |
|:-----------|:-------|:------------|:------------|:------------|:------|:-------|:------------|:--------------------------------------------------|
|dataverse   |244     |15.79 (3.65) |244          |15.79 (3.65) |✔ khớp |147     |7.89 (2.45)  |Harvard Dataverse                                  |
|figshare    |740     |14.57 (3.50) |740          |14.57 (3.50) |✔ khớp |381     |9.89 (2.72)  |                                                   |
|mendeley    |349     |13.90 (1.17) |349          |13.90 (1.17) |✔ khớp |349     |12.61 (1.39) |                                                   |
|gigadb      |7       |13.79 (1.95) |7            |13.79 (1.95) |✔ khớp |7       |10.50 (2.71) |                                                   |
|zenodo      |897     |13.76 (2.28) |897          |13.76 (2.28) |✔ khớp |829     |13.97 (5.14) |                                                   |
|dryad       |140     |13.73 (4.31) |140          |13.73 (4.31) |✔ khớp |140     |12.29 (3.86) |                                                   |
|osf         |1,134   |8.43 (2.16)  |1,134        |8.43 (2.16)  |✔ khớp |137     |9.93 (2.91)  |                                                   |
|dataversenl |2       |7.00 (7.78)  |2            |7.00 (7.78)  |✔ khớp |1       |1.50 ( NA)   |Dataverse NL                                       |
|github      |368     |4.50 (0.13)  |2,152        |4.50 (0.13)  |✘ lệch |2,114   |6.50 (0.16)  |Table 4 in sai n=368; Abstract/Results ghi n=2,152 |
|p_value     |        |<0.001       |             |<0.001       |✔ khớp |        |<0.001       |                                                   |

## 7. Table 5 — R² của các mô hình hồi quy tuyến tính (hiệu chỉnh theo số trích dẫn và SJR)

|model        |paper_r2 |analysis_pdf_r2 |n_obs |reproduced_r2 |reproduced_adj_r2 |match_paper |match_analysis_pdf |p_sjr2020 |p_citedByCount |rerun_r2 |rerun_n |
|:------------|:--------|:---------------|:-----|:-------------|:-----------------|:-----------|:------------------|:---------|:--------------|:--------|:-------|
|repository   |0.809    |0.809           |4,947 |0.8088        |0.8084            |✔ khớp      |✘ lệch             |0.723     |0.388          |0.6219   |3,560   |
|journal_area |0.014    |0.016           |4,978 |0.0161        |0.0138            |✘ lệch      |✔ khớp             |0.276     |0.449          |0.0131   |3,587   |
|article_type |0.002    |0.002           |4,978 |0.0015        |0.0003            |✔ khớp      |✔ khớp             |0.418     |0.400          |0.0032   |3,587   |
|full         |0.812    |0.812           |4,947 |0.8116        |0.8107            |✔ khớp      |✘ lệch             |0.894     |0.457          |0.6238   |3,560   |

## 8. Fig 3 — Trung bình theo năm của F, A, I, R

Giá trị paper đọc xấp xỉ từ hình (sai số khoảng ±0,02). `all_rows` = tính trên toàn bộ 6.180 bài (kể cả FAIR = 1); `excl_fair1` = trên 5.700 bài.

|component |year |paper |source                              |all_rows |excl_fair1 |match_all_rows |match_excl_fair1 |rerun_all_rows |
|:---------|:----|:-----|:-----------------------------------|:--------|:----------|:--------------|:----------------|:--------------|
|F         |2020 |4.23  |đọc xấp xỉ từ Fig 3 (sai số ~±0.02) |4.23     |4.40       |✔ khớp         |✘ lệch           |2.87           |
|F         |2021 |4.00  |đọc xấp xỉ từ Fig 3                 |4.00     |4.27       |✔ khớp         |✘ lệch           |2.79           |
|F         |2022 |4.00  |đọc xấp xỉ từ Fig 3                 |4.00     |4.25       |✔ khớp         |✘ lệch           |2.94           |
|F         |2023 |3.83  |đọc xấp xỉ từ Fig 3                 |3.83     |4.12       |✔ khớp         |✘ lệch           |2.80           |
|A         |2020 |1.20  |đọc xấp xỉ từ Fig 3                 |1.20     |1.26       |✔ khớp         |✘ lệch           |0.72           |
|A         |2021 |1.13  |đọc xấp xỉ từ Fig 3                 |1.13     |1.23       |✔ khớp         |✘ lệch           |0.69           |
|A         |2022 |1.14  |đọc xấp xỉ từ Fig 3                 |1.14     |1.23       |✔ khớp         |✘ lệch           |0.65           |
|A         |2023 |1.05  |đọc xấp xỉ từ Fig 3                 |1.06     |1.17       |✔ khớp         |✘ lệch           |0.63           |
|I         |2020 |1.39  |đọc xấp xỉ từ Fig 3                 |1.39     |1.46       |✔ khớp         |✘ lệch           |0.60           |
|I         |2021 |1.23  |đọc xấp xỉ từ Fig 3                 |1.23     |1.35       |✔ khớp         |✘ lệch           |0.54           |
|I         |2022 |1.22  |đọc xấp xỉ từ Fig 3                 |1.22     |1.32       |✔ khớp         |✘ lệch           |0.62           |
|I         |2023 |1.13  |đọc xấp xỉ từ Fig 3                 |1.14     |1.25       |✔ khớp         |✘ lệch           |0.55           |
|R         |2020 |2.50  |đọc xấp xỉ từ Fig 3                 |2.50     |2.63       |✔ khớp         |✘ lệch           |2.38           |
|R         |2021 |2.32  |đọc xấp xỉ từ Fig 3                 |2.32     |2.53       |✔ khớp         |✘ lệch           |2.36           |
|R         |2022 |2.38  |đọc xấp xỉ từ Fig 3                 |2.38     |2.58       |✔ khớp         |✘ lệch           |2.45           |
|R         |2023 |2.25  |đọc xấp xỉ từ Fig 3                 |2.25     |2.48       |✔ khớp         |✘ lệch           |2.28           |

## 9. Độ khớp từng URL: điểm FAIR gốc (2023) vs F-UJI 2.2.7 chấm lại (12/2026)

Độ phủ: n_target 6180; n_ok 6173; n_error 7; n_not_run 0.

|repository  |n     |mean_orig |mean_rerun |mean_diff |pct_identical |pct_within_1 |spearman |pct_orig_eq1 |pct_rerun_eq1 |
|:-----------|:-----|:---------|:----------|:---------|:-------------|:------------|:--------|:------------|:-------------|
|TẤT CẢ      |6,173 |8.733     |6.501      |-2.232    |12.360        |18.468       |0.382    |7.776        |33.015        |
|github      |2,193 |4.438     |6.298      |1.860     |1.870         |2.280        |0.689    |1.870        |3.602         |
|osf         |1,520 |6.540     |1.805      |-4.736    |30.197        |30.855       |0.379    |25.395       |90.987        |
|zenodo      |904   |13.665    |12.895     |-0.770    |7.633         |32.854       |0.570    |0.774        |8.296         |
|figshare    |761   |14.195    |5.449      |-8.746    |3.548         |8.804        |0.280    |2.760        |49.934        |
|mendeley    |355   |13.683    |12.415     |-1.268    |34.648        |39.718       |0.234    |1.690        |1.690         |
|dataverse   |259   |14.861    |4.911      |-9.950    |8.880         |8.880        |0.364    |6.178        |43.243        |
|dryad       |142   |13.546    |12.130     |-1.415    |12.676        |56.338       |0.694    |1.408        |1.408         |
|other       |31    |11.355    |9.452      |-1.903    |6.452         |38.710       |0.406    |3.226        |3.226         |
|gigadb      |7     |13.786    |10.500     |-3.286    |0.000         |0.000        |0.447    |0.000        |0.000         |
|dataversenl |1     |1.500     |1.500      |0.000     |100.000       |100.000      |         |0.000        |0.000         |

|component |mean_orig |mean_rerun |pct_identical |spearman |
|:---------|:---------|:----------|:-------------|:--------|
|FAIR      |8.733     |6.501      |12.360        |0.382    |
|F         |4.007     |2.860      |52.195        |0.406    |
|A         |1.133     |0.670      |56.132        |0.132    |
|I         |1.237     |0.578      |58.124        |0.683    |
|R         |2.356     |2.393      |19.407        |0.318    |

## 10. Các bước pipeline khác

**Stage 5 — dựng lại biến phân loại (L·OVE, pubType, SCImago 2022)**

|variable             |n     |n_match |pct_match |n_true_orig |n_true_rebuilt |
|:--------------------|:-----|:-------|:---------|:-----------|:--------------|
|is_rct               |6,180 |6,180   |100       |107         |107            |
|is_observational     |6,180 |6,180   |100       |121         |121            |
|is_review            |6,180 |6,180   |100       |182         |182            |
|is_reseach           |6,180 |6,180   |100       |5,580       |5,580          |
|is_letter            |6,180 |6,180   |100       |64          |64             |
|is_biochem           |6,180 |6,180   |100       |839         |839            |
|is_dentistry         |6,180 |6,180   |100       |3           |3              |
|is_health            |6,180 |6,180   |100       |863         |863            |
|is_immunology        |6,180 |6,180   |100       |281         |281            |
|is_medicine          |6,180 |6,180   |100       |880         |880            |
|is_multidisciplinary |6,180 |6,180   |100       |1,647       |1,647          |
|is_neuroscience      |6,180 |6,180   |100       |158         |158            |
|is_nursing           |6,180 |6,180   |100       |15          |15             |
|is_pharmacology      |6,180 |6,180   |100       |110         |110            |
|is_psychology        |6,180 |6,180   |100       |503         |503            |
|sjr2020              |6,180 |6,180   |100       |            |               |
|scimago_hindex       |6,180 |6,180   |100       |            |               |
|scimago_publisher    |6,180 |6,180   |100       |            |               |
|scimago_area         |6,180 |6,180   |100       |            |               |
|scimago_category     |6,180 |6,180   |100       |            |               |

**Stage 3 — rtransparent (oddpub)**

|set      |n_xml |n_parsed |n_open_data |pct_open_data |pct_open_lo |pct_open_hi |n_general |pct_general_of_open |pct_general_lo |pct_general_hi |pct_general_of_all |pct_general_all_lo |pct_general_all_hi |
|:--------|:-----|:--------|:-----------|:-------------|:-----------|:-----------|:---------|:-------------------|:--------------|:--------------|:------------------|:------------------|:------------------|
|included |5,908 |5,908    |5,907       |99.983        |99.904      |99.997      |5,907     |100.000             |99.935         |100.000        |99.983             |99.904             |99.997             |
|sample   |2,951 |2,948    |269         |9.125         |8.138       |10.218      |108       |40.149              |34.469         |46.106         |3.664              |3.043              |4.404              |

**Stage 4 — trích xuất URL tự động (recall của URL cuối cùng sau sàng lọc thủ công)**

`strict` = DOI/URL chuẩn hoá trùng nhau; `record_id` = cùng repository và cùng mã bản ghi (người sàng lọc thường đổi DOI thành URL trang landing; `xml_text()` nối liền các node nên ứng viên hay dính ký tự rác ở cuối).

|set      |n_articles |n_with_xml |n_with_candidates |median_candidates |n_found_strict |recall_strict_pct |n_found_record_id |recall_record_id_pct |
|:--------|:----------|:----------|:-----------------|:-----------------|:--------------|:-----------------|:-----------------|:--------------------|
|included |6,180      |5,908      |5,908             |3                 |5,197          |88                |5,730             |97                   |

|repository |n     |recall_strict_pct |recall_record_id_pct |
|:----------|:-----|:-----------------|:--------------------|
|github     |2,059 |95.0              |97.2                 |
|osf        |1,427 |94.2              |98.8                 |
|zenodo     |858   |79.6              |95.5                 |
|figshare   |680   |74.9              |97.9                 |
|mendeley   |344   |61.6              |99.1                 |
|dataverse  |228   |98.7              |98.7                 |
|other      |168   |75.0              |75.0                 |
|dryad      |134   |98.5              |98.5                 |
|gigadb     |7     |85.7              |100.0                |
|dvnl       |3     |100.0             |100.0                |

**Stage 6b — khả năng truy cập URL dữ liệu (User-Agent F-UJI)**

|repository  |outcome                      |n  |pct   |
|:-----------|:----------------------------|:--|:-----|
|dataverse   |trang chặn bot (challenge)   |37 |92.5  |
|dataverse   |không còn tồn tại (404/410)  |2  |5.0   |
|dataverse   |2xx, KHÔNG có metadata nhúng |1  |2.5   |
|dataversenl |2xx, có metadata nhúng       |1  |50.0  |
|dataversenl |không còn tồn tại (404/410)  |1  |50.0  |
|dryad       |trang chặn bot (challenge)   |34 |85.0  |
|dryad       |không còn tồn tại (404/410)  |5  |12.5  |
|dryad       |lỗi kết nối/timeout          |1  |2.5   |
|figshare    |trang chặn bot (challenge)   |40 |100.0 |
|gigadb      |2xx, KHÔNG có metadata nhúng |7  |100.0 |
|github      |2xx, KHÔNG có metadata nhúng |38 |95.0  |
|github      |không còn tồn tại (404/410)  |2  |5.0   |
|mendeley    |2xx, có metadata nhúng       |39 |97.5  |
|mendeley    |không còn tồn tại (404/410)  |1  |2.5   |
|osf         |2xx, KHÔNG có metadata nhúng |39 |97.5  |
|osf         |lỗi kết nối/timeout          |1  |2.5   |
|other       |trang chặn bot (challenge)   |15 |41.7  |
|other       |2xx, có metadata nhúng       |13 |36.1  |
|other       |2xx, KHÔNG có metadata nhúng |5  |13.9  |
|other       |lỗi kết nối/timeout          |2  |5.6   |
|other       |không còn tồn tại (404/410)  |1  |2.8   |
|zenodo      |2xx, có metadata nhúng       |38 |95.0  |
|zenodo      |không còn tồn tại (404/410)  |2  |5.0   |

**Stage 6b — trang landing có metadata nhúng (JSON-LD / Dublin Core / citation / RDFa) mà F-UJI đọc được**

|repository  |n_checked |pct_bot_challenge |pct_2xx |pct_embedded_metadata |pct_gone |mean_FAIR_orig |mean_FAIR_rerun |
|:-----------|:---------|:-----------------|:-------|:---------------------|:--------|:--------------|:---------------|
|dataverse   |40        |92.5              |2.5     |0.0                   |5.0      |15.43          |5.18            |
|dryad       |40        |85.0              |0.0     |0.0                   |12.5     |13.14          |11.81           |
|figshare    |40        |100.0             |0.0     |0.0                   |0.0      |14.25          |5.58            |
|github      |40        |0.0               |95.0    |0.0                   |5.0      |4.41           |6.22            |
|mendeley    |40        |0.0               |97.5    |97.5                  |2.5      |13.68          |12.43           |
|osf         |40        |0.0               |97.5    |0.0                   |0.0      |5.35           |1.55            |
|zenodo      |40        |0.0               |95.0    |95.0                  |5.0      |13.35          |12.45           |
|other       |36        |41.7              |50.0    |36.1                  |2.8      |12.01          |9.45            |
|gigadb      |7         |0.0               |100.0   |0.0                   |0.0      |13.79          |10.50           |
|dataversenl |2         |0.0               |50.0    |50.0                  |50.0     |7.00           |1.50            |

