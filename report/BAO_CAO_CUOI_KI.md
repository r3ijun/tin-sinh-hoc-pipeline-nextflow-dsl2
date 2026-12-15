# Báo cáo đồ án cuối kì — MAT3390 Nhập môn Tin sinh học

## Pipeline gọi biến thể dòng mầm bằng Nextflow DSL2: từ FASTQ đến VCF chú giải, đối chuẩn GIAB và dashboard web

**Nhóm 09:** Nguyễn Khắc Huy (MSSV 23001525) · Nguyễn Hữu An (MSSV 23001493) · Lê Thái Hùng Anh (MSSV 23001494)
**Mã nguồn:** <https://github.com/r3ijun/tin-sinh-hoc-pipeline-nextflow-dsl2> · Hà Nội, tháng 12/2026

> Bản Markdown này có cùng nội dung với `BAO_CAO_CUOI_KI.tex` (bản PDF chính thức).

---

## Tóm tắt

Phân tích biến thể di truyền từ dữ liệu giải trình tự thế hệ mới (NGS) cần một chuỗi xử lý tự động, truy xuất được nguồn gốc và tái lập được. Nhóm xây dựng pipeline **Nextflow DSL2** `bioinfo-germline-nf v1.0.0` gồm các bước:

- tải dữ liệu có kiểm tra SHA-256;
- kiểm soát chất lượng (`FastQC`, `fastp`);
- gióng hàng tất định (`BWA-MEM`);
- đánh dấu trùng lặp và thống kê BAM (`GATK MarkDuplicates`, `samtools`);
- gọi biến thể dòng mầm (`GATK HaplotypeCaller`);
- chuẩn hóa và lọc cứng (`bcftools`, `GATK VariantFiltration`);
- chú giải (`SnpEff`) và tổng hợp `MultiQC`;
- một bước **đối chuẩn tùy chọn** bằng `rtg vcfeval`.

Pipeline được kiểm chứng ở hai tầng:

1. **Bộ kiểm thử 3 mẫu** (vùng 40 kb `chr22`, `nf-core/test-datasets`): 96/96 tiêu chí tự động đạt; hai lần chạy độc lập cho SHA-256 của VCF chú giải trùng 100%.
2. **Dữ liệu thật** của mẫu chuẩn **NA12878 (GIAB HG001)**: 595.646 cặp đọc Illumina 2×150 nt của 1000 Genomes (~30×), vùng 5 Mb `chr20`. So với bộ chuẩn vàng GIAB v4.2.1, biến thể sau lọc đạt **F1 = 99,45% cho SNP** (Precision 99,95%, Recall 98,96%) và **F1 = 99,35% cho Indel**.

Phân tích lỗi cho thấy lọc cứng GATK làm F1 của SNP giảm nhẹ (99,65% → 99,45%), chủ yếu do ngưỡng `SOR > 3`. Kết quả được trình bày qua một **dashboard web** có trình duyệt gen IGV để soát bằng chứng của từng biến thể.

---

## 1. Giới thiệu và mục tiêu

### 1.1. Đặt vấn đề

Giải trình tự thế hệ mới cho phép khảo sát biến thể di truyền (SNP và Indel) trên toàn hệ gen. Tuy nhiên, chạy rời từng công cụ bằng lệnh thủ công dễ dẫn tới sai phiên bản phần mềm, khác kết quả giữa các máy và khó kiểm chứng lại sau một thời gian. **Nextflow** và mô hình cộng đồng `nf-core` giải quyết bài toán này bằng ngôn ngữ luồng dữ liệu **DSL2**: mỗi bước là một mô-đun độc lập, chạy song song tự động, có bộ nhớ đệm (`-resume`) và gắn với container ghim phiên bản.

Một pipeline "chạy được" chưa đủ. Câu hỏi quan trọng hơn là *biến thể gọi ra có đúng không*. Để trả lời, nhóm đối chiếu kết quả với bộ chuẩn vàng Genome in a Bottle (GIAB) theo khuyến nghị của GA4GH.

### 1.2. Sáu câu hỏi kiểm soát

| Câu hỏi | Nội dung | Trả lời trong đồ án |
|---|---|---|
| **1. Câu hỏi** | Muốn biết điều gì? | Mẫu mang những SNP/Indel nào so với hệ gen tham chiếu GRCh38? |
| **2. Dữ liệu** | Read dài bao nhiêu? Độ phủ? | Illumina paired-end; bộ test 3 mẫu `chr22`; NA12878 2×150 nt, ~35× trên 5 Mb `chr20`. |
| **3. Chất lượng** | Read có đáng tin? | `FastQC` trước/sau, `fastp`, tỉ lệ ánh xạ, trùng lặp, MAPQ (Mục 4, 5). |
| **4. Phương pháp** | Dùng thuật toán nào? | Mapping (`BWA-MEM`) vì đã có hệ gen tham chiếu; `HaplotypeCaller` lắp ráp lại cục bộ theo haplotype. |
| **5. Kết quả** | Bao nhiêu biến thể, bao nhiêu read ủng hộ? | VCF `PASS` kèm QUAL, DP, GT; Precision/Recall/F1 so với GIAB. |
| **6. Diễn giải** | Biến thể ý nghĩa gì? Kết luận tới đâu? | Chú giải `SnpEff`; nêu rõ giới hạn (1 mẫu, 5 Mb, lọc cứng). |

### 1.3. Mục tiêu

1. **Xây dựng pipeline Nextflow DSL2 hoàn chỉnh**: tải dữ liệu → QC → gióng hàng → đánh dấu trùng lặp → gọi biến thể → chuẩn hóa/lọc → chú giải → báo cáo MultiQC và hồ sơ phiên bản.
2. **Kiểm chứng kỹ thuật và tính tái lập** trên bộ kiểm thử 3 mẫu: kiểm thử tự động, hai lần chạy cho cùng SHA-256, CI trên GitHub Actions.
3. **Đo độ chính xác sinh học** trên dữ liệu thật NA12878 bằng bộ chuẩn GIAB HG001 (Precision, Recall, F1).
4. **Trình bày kết quả** qua dashboard web tương tác và báo cáo trung thực về giới hạn.

---

## 2. Tổ chức dự án và phân công

Mã nguồn theo cấu trúc chuẩn Nextflow DSL2 (`main.nf`, `workflows/`, `modules/local/`, `conf/`, `docker/`, `tests/`, `scripts/`, `web/`, `.github/workflows/`). Nhờ đó ba thành viên phát triển song song mà ít xung đột. Mọi thay đổi đi qua Pull Request và CI trước khi gộp vào nhánh `main`.

| Thành viên | Vai trò chính | Mô-đun / thành phần | Sản phẩm bàn giao |
|---|---|---|---|
| Thành viên 1 | Ingestion, QC & Alignment | `FETCH_REFERENCE`, `FETCH_FASTQ`, `FASTQC`, `FASTP`, `BWA_INDEX`, `REFERENCE_PREP`, `BWA_MEM`, `GATK_MARKDUPLICATES`, `SAMTOOLS_STATS` | Checksum SHA-256, báo cáo QC, BAM đã sắp xếp/markdup, thống kê ánh xạ & độ phủ |
| Thành viên 2 | Variant Calling, Filtering & Annotation | `GATK_HAPLOTYPECALLER`, `BCFTOOLS_NORM`, `GATK_VARIANTFILTRATION`, `BCFTOOLS_POSTFILTER`, `SNPEFF_BUILD`, `SNPEFF_ANN`, `BENCHMARK_VCFEVAL` | VCF thô/chuẩn hóa/`PASS`, Ts/Tv, VCF chú giải, bảng đối chuẩn GIAB |
| Thành viên 3 | Kiến trúc Nextflow, MultiQC, CI, báo cáo | `main.nf`, `workflows/`, `conf/*`, `docker/`, `MULTIQC`, `tests/*`, CI, `web/` | Tích hợp DSL2, Docker, kiểm chứng tái lập, dashboard, báo cáo |

Phần thuyết trình chia đều thành ba phần nói nối tiếp nhau; kịch bản chi tiết từng slide nằm trong `slides/script.md`.

| Người trình bày | MSSV | Slide | Nội dung |
|---|---|---|---|
| Nguyễn Khắc Huy | 23001525 | 1–6 | Câu hỏi, sáu câu hỏi kiểm soát, hai bộ dữ liệu, kiến trúc pipeline (Mục 1, 3.1, 4.1, 5.1) |
| Nguyễn Hữu An | 23001493 | 7–11 | Quyết định kỹ thuật, kiểm chứng tầng 1, NA12878 và đối chuẩn GIAB (Mục 3.2–3.3, 4, 5.1–5.4, 7) |
| Lê Thái Hùng Anh | 23001494 | 12–17 | Lọc cứng, phân tích lỗi, dashboard, giới hạn, checkpoint, tổng kết (Mục 5.5–5.6, 6, 8, 9) |

---

## 3. Kiến trúc pipeline và phương pháp

### 3.1. Sơ đồ luồng dữ liệu

```text
1a. FETCH_REFERENCE (FASTA + GTF + SHA-256)        1b. FETCH_FASTQ (paired-end + SHA-256)
  ├─ 3a. BWA_INDEX                                   2. FastQC & fastp
  ├─ 3b. REFERENCE_PREP (faidx + dict)               3c. BWA-MEM + samtools sort/index
  └─ 6a. SNPEFF_BUILD                                3d–e. MarkDuplicates + samtools stats/coverage
                                                     4. GATK HaplotypeCaller (ploidy 2)
                                                     5. bcftools norm + lọc cứng → PASS ──→ 6c. BENCHMARK_VCFEVAL (tùy chọn, GIAB)
                                                     6b. SNPEFF_ANN
                              7. SOFTWARE_VERSIONS & MULTIQC (multiqc_report.html + provenance.json)
```

Nhánh chuẩn bị tham chiếu (trái) chạy song song với nhánh xử lý mẫu (phải); mỗi mẫu là một luồng độc lập trong kênh Nextflow. Bước 6c chỉ chạy khi có bộ chuẩn vàng (`-profile giab`).

### 3.2. Các quyết định kỹ thuật chính

- **QC hai chặng** (`FastQC` trước/sau + `fastp`): tự phát hiện adapter ghép cặp, cắt đuôi theo cửa sổ trượt, ngưỡng `--qualified_quality_phred 15`, độ dài tối thiểu 30 nt.
- **Gióng hàng tất định** (`BWA-MEM` + `samtools`): `-K 100000000` cố định kích thước lô nên kết quả không đổi theo số luồng CPU; gán đủ thẻ Read Group `@RG` mà GATK bắt buộc.
- **Gọi biến thể và lọc cứng theo GATK Best Practices**:
  - `HaplotypeCaller` với `--sample-ploidy 2`;
  - `bcftools norm -m -any` tách đa alen và căn trái;
  - lọc SNP: `QD<2`, `QUAL<30`, `SOR>3`, `FS>60`, `MQ<40`, `DP<5`;
  - lọc Indel: `QD<2`, `QUAL<30`, `FS>200`, `DP<5`.
- **Chú giải SnpEff**: chế độ `build` tạo CSDL ngay trong pipeline từ FASTA + GTF (Ensembl cho bộ test, GENCODE v44 cho NA12878).
- **Truy xuất nguồn gốc**: mỗi mô-đun xuất `versions.yml`; pipeline hợp nhất phiên bản và SHA-256 đầu vào thành `pipeline_provenance.json` và nhúng vào báo cáo MultiQC.

### 3.3. Phương pháp đối chuẩn với GIAB

Bước `BENCHMARK_VCFEVAL` dùng `rtg vcfeval`. Công cụ này so khớp theo *haplotype* chứ không so từng dòng VCF, nên cùng một biến thể viết theo hai cách vẫn được tính là khớp. Việc so sánh chỉ diễn ra trong **vùng tin cậy cao** của GIAB. Đánh giá chạy hai lần: trên VCF *trước lọc* và trên VCF `PASS`, để đo riêng tác động của lọc cứng.

- Precision = TP<sub>call</sub> / (TP<sub>call</sub> + FP)
- Recall = TP<sub>truth</sub> / (TP<sub>truth</sub> + FN)
- F1 = 2 · Precision · Recall / (Precision + Recall)

### 3.4. Vận hành

```bash
# Bộ kiểm thử 3 mẫu (Windows: .\scripts\run_in_docker.ps1)
nextflow run main.nf -profile test,docker --outdir results
bash tests/run_reproducibility_check.sh test,local  # 2 lần, so SHA-256

# Dữ liệu thật NA12878 + đối chuẩn GIAB
bash scripts/prepare_giab_chr20.sh   # trích 5 Mb chr20 + tải bộ chuẩn
nextflow run main.nf -profile giab,docker --outdir results_giab

# Dashboard web
python web/build_dashboard.py --outdir results_giab \
    --dataset-info data/giab/dataset_info.json \
    --intervals data/giab/calling_region.bed \
    --truth-vcf data/giab/truth_HG001_region.vcf.gz
python web/serve.py --outdir results_giab
```

---

## 4. Kết quả trên bộ kiểm thử 3 mẫu

### 4.1. Dữ liệu

Bộ dữ liệu dòng mầm người từ `nf-core/test-datasets` (nhánh `modules`) gồm:

- tham chiếu vùng con `chr22` GRCh38 dài 40.001 bp;
- chú giải Ensembl tương ứng (gen `CCT8L2` và lân cận);
- 3 cặp mẫu Illumina paired-end `SAMPLE_01`, `SAMPLE_02`, `SAMPLE_03`.

Bộ này dùng để kiểm chứng *kỹ thuật* (chạy trọn, tái lập), không có bộ chuẩn vàng.

### 4.2. Tiền xử lý và gióng hàng

| Chỉ số | `SAMPLE_01` | `SAMPLE_02` | `SAMPLE_03` |
|---|---:|---:|---:|
| Số đọc thô | 533.472 | 535.442 | 374.690 |
| Tổng số base thô (bp) | 53.374.665 | 53.571.425 | 46.086.870 |
| Hàm lượng GC (%) | 49,23 | 49,32 | 52,58 |
| Q30 trước → sau `fastp` (%) | 0,00 → 0,00 | 0,00 → 0,00 | 91,10 → 92,03 |
| Tỉ lệ giữ lại sau `fastp` (%) | 100,00 | 100,00 | 99,75 |
| Tổng bản ghi BAM (`flagstat`) | 533.555 | 535.533 | 381.226 |
| Đọc ánh xạ vào `chr22` | 10.148 (1,90%) | 9.879 (1,84%) | 367.806 (96,48%) |
| Ghép cặp đúng | 0,17% | 0,24% | 83,77% |
| Tỉ lệ trùng lặp | 38,46% | 36,85% | 32,44% |
| Độ che phủ vùng `chr22` | 20,04% | 19,90% | 30,71% |
| Độ sâu trung bình | 9,61× | 9,56× | 489,17× |
| Mean BaseQ / Mean MapQ | 17,3 / 17,4 | 17,3 / 18,0 | 34,7 / 31,1 |

**Nhận xét:**

- `SAMPLE_01` và `SAMPLE_02` có chất lượng nền quanh Q17 (bộ mô phỏng nhẹ của `nf-core/sarek`), nên nhóm dùng ngưỡng `Q15` thay vì `Q20` để không lọc trắng dữ liệu.
- Hai mẫu này chỉ ánh xạ khoảng 1,9% vì bộ đọc lấy từ vùng rộng hơn đoạn tham chiếu 40 kb. Đây là đặc điểm của dữ liệu, không phải lỗi pipeline.
- `SAMPLE_03` có chất lượng cao (Q30 92%), ánh xạ 96,48% với độ sâu 489×.

### 4.3. Gọi biến thể, lọc và chú giải

| Chỉ số biến thể | `SAMPLE_01` | `SAMPLE_02` | `SAMPLE_03` |
|---|---:|---:|---:|
| Biến thể thô (`HaplotypeCaller`) | 71 | 59 | 504 |
| Bản ghi sau chuẩn hóa (`bcftools norm`)<sup>a</sup> | 71 | 62 | 530 |
| SNP / Indel trước lọc | 67 / 4 | 60 / 1 | 468 / 53 |
| **Biến thể đạt `PASS` (tỉ lệ giữ lại)** | **15 (21,1%)** | **13 (21,0%)** | **365 (68,9%)** |
| SNP / Indel đạt `PASS` | 15 / 0 | 12 / 1 | 328 / 33 |
| Ts/Tv (trước lọc → `PASS`) | 3,47 → 14,00 | 3,62 → 5,00 | 2,87 → 3,21 |
| SnpEff `HIGH` / `MODERATE` | 0 / 0 | 1 / 0 | 3 / 13 |
| SnpEff `LOW` / `MODIFIER` | 0 / 15 | 0 / 12 | 6 / 339 |

<sup>a</sup> SNP + Indel có thể nhỏ hơn tổng bản ghi (ví dụ `SAMPLE_03`: 468 + 53 = 521 < 530). Phần chênh là các bản ghi alen `*` (*spanning deletion*) sinh ra khi `bcftools norm -m -any` tách vị trí đa alen nằm trong một mất đoạn; `bcftools stats` không xếp chúng vào SNP hay Indel.

Các biến thể `PASS` có tác động `HIGH`/`MODERATE` trên gen `CCT8L2` (`ENST00000359963.4`):

| Mẫu | Vị trí | REF → ALT | QUAL | Hiệu ứng | Tác động | Protein (HGVS) |
|---|---|---|---:|---|---|---|
| `SAMPLE_02` | chr22:18848 | `GGTGGTGGACA` → `G` | 64,60 | `frameshift` | HIGH | `p.Val556fs` |
| `SAMPLE_03` | chr22:18953 | `GGTGCCTGGGC` → `G` | 391,01 | `frameshift` | HIGH | `p.Gly521fs` |
| `SAMPLE_03` | chr22:18970 | `AGTCACTAT` → `A` | 291,97 | `frameshift` | HIGH | `p.His516fs` |
| `SAMPLE_03` | chr22:20474 | `A` → `ACC` | 165,60 | `frameshift` | HIGH | `p.His17fs` |
| `SAMPLE_03` | chr22:20503 | `T` → `C` | 441,64 | `missense` | MODERATE | `p.Thr8Ala` |
| `SAMPLE_03` | chr22:20507 | `T` → `C` | 437,64 | `missense` | MODERATE | `p.Ile6Met` |
| `SAMPLE_03` | chr22:18855 | `G` → `C` | 362,90 | `missense` | MODERATE | `p.Ser557Cys` |

> **Lưu ý diễn giải:** bộ kiểm thử không có bộ chuẩn vàng, nên các con số trên chỉ cho thấy pipeline chạy đúng về kỹ thuật. Chúng không nói lên độ chính xác sinh học. Câu hỏi "gọi có đúng không" được trả lời ở Mục 5.

---

## 5. Kết quả trên dữ liệu thật NA12878 và đối chuẩn GIAB

### 5.1. Dữ liệu và cách chuẩn bị

Script `scripts/prepare_giab_chr20.sh` chuẩn bị toàn bộ đầu vào và ghi SHA-256 của từng tệp vào `dataset_info.json`. Thay vì tải cả tệp CRAM hàng chục GB, script dùng chỉ mục `.crai` để `samtools` đọc từ xa đúng vùng cần thiết, rồi chuyển về FASTQ paired-end. Nhờ vậy pipeline chạy lại từ read thô, giống như với dữ liệu mới.

| Thành phần | Giá trị |
|---|---|
| **Mẫu** | NA12878 = GIAB HG001 (nữ, Utah, CEPH) |
| **Read** | 1000 Genomes high-coverage (NYGC); `ERR3239334`, Illumina NovaSeq 2×150 nt, ~30× toàn hệ gen |
| **Vùng** | `chr20:10.000.001–15.000.000` (5 Mb); 595.646 cặp đọc |
| **Tham chiếu** | UCSC hg38 `chr20`; MD5 khớp trường `M5` trong header CRAM |
| **Chú giải** | GENCODE v44 basic, lọc `chr20` |
| **Bộ chuẩn vàng** | GIAB HG001 NISTv4.2.1 GRCh38: 7.318 biến thể trong vùng; 4,86 Mb tin cậy cao trong cửa sổ đánh giá |
| **Cửa sổ đánh giá** | `chr20:10.002.001–14.998.000` (bỏ 2 kb mỗi đầu, nơi read bị cắt cụt khi trích vùng) |

### 5.2. Chất lượng đọc và gióng hàng

Dữ liệu NovaSeq có chất lượng rất cao:

- Q30 đạt 97,39% trước lọc và 97,53% sau lọc; `fastp` giữ lại 99,58% số đọc.
- 99,98% số đọc ánh xạ được, 99,92% ghép cặp đúng.
- Tỉ lệ trùng lặp 10,78%, MAPQ trung bình 59,8, insert size trung bình 440 bp.
- Độ sâu trên vùng gọi biến thể là **35,5×**, khớp với độ phủ ~30× công bố của 1000 Genomes.

### 5.3. Biến thể gọi được

- **Trước lọc:** 8.254 bản ghi (6.503 SNP, 1.714 Indel, 37 alen `*`), Ts/Tv = 2,03.
- **Sau lọc:** **8.185 bản ghi `PASS`** (6.438 SNP, 1.710 Indel), Ts/Tv = 2,05. Giá trị này nằm trong khoảng 2,0–2,1 thường gặp của hệ gen người toàn bộ, là một dấu hiệu gián tiếp rằng tập SNP ít nhiễu.
- **SnpEff:**
  - 1 biến thể `HIGH` (`splice_donor` trong `LINC01722`);
  - 8 `MODERATE` (missense trong `ANKEF1`, `SLX4IP`, `SPTLC3`, `ESF1`, `SEL1L2`, `FLRT3`);
  - 17 `LOW` và 8.122 `MODIFIER`.

Cả 9 biến thể `HIGH`/`MODERATE` đều được GIAB xác nhận là đúng (TP).

### 5.4. Độ chính xác so với GIAB

| Mức | Loại | Chuẩn | TP | FP | FN | Precision | Recall | F1 |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| Trước lọc | SNP | 6.077 | 6.051 | 16 | 26 | 99,74% | 99,57% | 99,65% |
| Trước lọc | Indel | 981 | 973 | 5 | 8 | 99,52% | 99,18% | 99,35% |
| **Sau lọc (`PASS`)** | **SNP** | 6.077 | 6.014 | 3 | 63 | **99,95%** | 98,96% | **99,45%** |
| **Sau lọc (`PASS`)** | **Indel** | 981 | 973 | 5 | 8 | 99,52% | 99,18% | **99,35%** |

Với độ phủ khoảng 35×, pipeline gọi đúng hơn 99% biến thể trong vùng tin cậy cao. Mức này tương đương các kết quả thường được báo cáo cho pipeline GATK trên NA12878 ở độ phủ tương tự. Bước đối chuẩn cũng được tự kiểm tra: khi lấy chính VCF `PASS` của `SAMPLE_03` làm "chuẩn" cho nó, kết quả ra đúng P = R = F1 = 100%.

### 5.5. Lọc cứng: được gì, mất gì?

Lọc cứng **loại được 13 dương tính giả SNP** (16 → 3) nhưng **bỏ mất 37 SNP đúng** (6.051 → 6.014). Vì vậy Precision tăng nhưng F1 giảm từ 99,65% xuống 99,45%; với Indel, bộ lọc không đổi kết quả. Bảng dưới cho thấy tiêu chí nào gây ra đánh đổi này (một biến thể có thể dính nhiều tiêu chí).

| Nhãn `FILTER` | TP bị loại | FP bị loại |
|---|---:|---:|
| `HighSOR` (SOR > 3) | 23 | 7 |
| `LowMQ` (MQ < 40) | 9 | 3 |
| `HighSOR;LowMQ` | 2 | 1 |
| `LowQD` (QD < 2) | 2 | 2 |
| `LowMQ;LowQD` | 1 | 0 |
| **Tổng** | **37** | **13** |

> Riêng ngưỡng `SOR > 3` (lệch mạch) loại 25 SNP đúng nhưng chỉ bỏ được 8 dương tính giả. Ngưỡng lọc cứng của GATK là "mặc định an toàn" cho mọi loại dữ liệu. Với dữ liệu PCR-free độ phủ cao như NovaSeq, ngưỡng này quá chặt. Ngưỡng lọc là một **lựa chọn đánh đổi**, không phải "sự thật sinh học".

### 5.6. Phân tích lỗi

**8 dương tính giả sau lọc** (3 SNP, 5 Indel) đều được nhóm mở ra soát trên IGV và đối chiếu trình tự tham chiếu. Hai nhóm dưới đây chồng lấn: 3 ca (`10.153.762`, `11.434.232`, `13.998.954`) vừa sai kiểu gen vừa nằm trong vùng lặp; chỉ `12.587.375` không thuộc nhóm nào.

- **4/8 là sai kiểu gen tại vị trí có biến thể thật**, không phải biến thể "bịa":
  - `chr20:12.804.219`: pipeline gọi dị hợp `0/1`, GIAB ghi đồng hợp `1/1`;
  - `chr20:13.998.954`: pipeline gọi `1/1`, GIAB ghi `0/1`;
  - `chr20:10.153.762` và `11.434.232`: hai vị trí đa alen `1/2`, pipeline chỉ gọi được một alen.
- **6/8 nằm trong vùng lặp ngắn hoặc độ phức tạp thấp**:
  - chuỗi poly-A dài 18 nt (`11.434.232`, `13.998.954`);
  - poly-T (`14.990.497`);
  - lặp `(AAAG)n` (`10.153.762`);
  - cụm giàu C (`10.333.489` cùng `10.333.494`, hai biến thể cách nhau 5 bp, QUAL thấp).

  Đây đúng là kiểu lỗi trượt polymerase và gióng hàng sai đã nêu ở phần "Nguồn sai số" của Bài 12.

**63 SNP bị bỏ sót sau lọc** gồm 26 SNP mà `HaplotypeCaller` không gọi ra và 37 SNP bị lọc cứng loại. Như vậy hơn một nửa số bỏ sót đến từ bộ lọc, không phải từ bước gọi biến thể.

---

## 6. Dashboard web

Để soát kết quả mà không phải mở từng tệp, nhóm xây dựng dashboard tĩnh (`web/build_dashboard.py`, chỉ dùng thư viện chuẩn Python). Giao diện bám theo theme slide bài giảng của học phần: dải màu teal, thanh điều hướng dạng các bước, đường dẫn breadcrumb, hộp ghi chú vàng, và có chế độ tối. Dashboard gồm 8 mục:

- chỉ số tổng quan;
- QC và gióng hàng;
- thống kê biến thể và mật độ biến thể dọc vùng;
- tác động SnpEff;
- bảng đối chuẩn GIAB, kèm hộp tự tính đánh đổi của lọc cứng;
- bảng tra cứu biến thể, lọc được theo mẫu, loại, tác động, nhãn GIAB (TP/FP/FN) và gen/vị trí;
- thời gian chạy từng tiến trình;
- phiên bản phần mềm.

Nhấp một dòng trong bảng sẽ mở vị trí đó trong **igv.js**, hiển thị read BAM, VCF chú giải và bộ chuẩn GIAB cạnh nhau. Máy chủ cục bộ `web/serve.py` hỗ trợ HTTP Range nên IGV chỉ đọc đúng đoạn BAM cần xem.

![Dashboard: trang bìa và chỉ số tổng quan](../docs/images/dashboard_giab.png)

![Dashboard: bảng đối chuẩn GIAB và hộp đánh đổi của lọc cứng](../docs/images/dashboard_benchmark.png)

![Lọc 8 dương tính giả rồi mở chr20:10.153.762 trong IGV](../docs/images/dashboard_igv.png)

---

## 7. Kiểm thử, tái lập và hiệu năng

- **Kiểm thử tự động:** `tests/verify_outputs.py` kiểm tra 96 tiêu chí (tệp đầu ra, số bản ghi, định dạng, phiên bản), đạt **96/96**.
- **Tái lập:** hai lần chạy sạch độc lập cho SHA-256 của VCF chú giải (bỏ các dòng metadata thời gian `##`) **trùng 100%** trên cả 3 mẫu:
  - `SAMPLE_01`: `1d502244627fd8e7...560f80`;
  - `SAMPLE_02`: `5beb62e7ce95296f...da94ea`;
  - `SAMPLE_03`: `5ebb9372554e1a9a...69e88e`.

  Kết quả này cũng đạt khi một thành viên khác chạy lại trên máy Windows của mình.
- **CI:** GitHub Actions dựng image Docker và chạy toàn bộ pipeline cùng bộ kiểm thử ở mỗi Pull Request.
- **Hiệu năng (NA12878, 8 CPU):** toàn bộ pipeline chạy trong **2 phút 54 giây**.
  - Bước tốn thời gian nhất là `HaplotypeCaller` (45,8 s).
  - Bước tốn bộ nhớ nhất là `MarkDuplicates` (đỉnh RSS 4,2 GB).
  - `BENCHMARK_VCFEVAL` mất 9,2 s cho cả hai mức.
  - Trên bộ test, điểm nghẽn là `HaplotypeCaller` của `SAMPLE_03` (2 phút 20 giây) vì độ sâu 489×.

| Công cụ | Phiên bản | Chức năng |
|---|---|---|
| `Nextflow` | `24.10.4` | Điều phối luồng, `-resume`, báo cáo trace/DAG |
| `FastQC` / `fastp` | `0.12.1` / `0.23.4` | Đánh giá và lọc chất lượng đọc |
| `BWA` | `0.7.18-r1243-dirty` | Lập chỉ mục, gióng hàng BWA-MEM |
| `samtools` / `bcftools` | `1.20` / `1.20` | Xử lý BAM; chuẩn hóa, lọc, thống kê VCF |
| `GATK4` | `4.5.0.0` | MarkDuplicates, HaplotypeCaller, VariantFiltration |
| `SnpEff` | `5.2` | Xây CSDL và chú giải |
| `rtg-tools` | `3.12.1` | `vcfeval`: đối chuẩn với GIAB |
| `MultiQC` | `1.25.1` | Tổng hợp báo cáo QC và phiên bản |
| `igv.js` | `3.8.10` | Trình duyệt gen trong dashboard |

---

## 8. Giới hạn và hướng phát triển

1. **Phạm vi đối chuẩn còn hẹp:** mới đo trên 1 mẫu, 5 Mb của `chr20` (khoảng 0,16% hệ gen) và chỉ trong vùng tin cậy cao. Vùng khó (lặp đoạn, MHC, nhiễm sắc thể giới tính) có thể cho kết quả kém hơn. Bước tiếp theo là chạy toàn bộ `chr20` hoặc toàn hệ gen, thêm HG002–HG007, và phân tầng theo bộ *GIAB stratifications*.
2. **Lọc cứng chưa tối ưu:** như Mục 5 cho thấy, ngưỡng `SOR` mặc định làm mất SNP đúng. Có thể nới ngưỡng có căn cứ bằng chính bộ chuẩn, hoặc thay bằng VQSR/CNNScoreVariants khi có nhiều mẫu.
3. **Chưa có BQSR và joint genotyping:** pipeline gọi từng mẫu độc lập. Nghiên cứu quần thể cần `BaseRecalibrator` (dbSNP, Mills) và gọi đồng thời qua gVCF (`GenomicsDBImport` + `GenotypeGVCFs`).
4. **Chú giải lâm sàng:** cần thêm tần số quần thể gnomAD và ClinVar trước khi diễn giải ý nghĩa bệnh. Một biến thể `HIGH` theo SnpEff chưa có nghĩa là gây bệnh.

---

## 9. Kết luận

Nhóm đã xây dựng pipeline gọi biến thể dòng mầm hoàn chỉnh bằng Nextflow DSL2, đóng gói Docker ghim phiên bản và kiểm chứng ở hai tầng:

- **Kỹ thuật:** bộ test đạt 96/96 tiêu chí và SHA-256 trùng 100% giữa các lần chạy.
- **Sinh học:** trên dữ liệu thật NA12878, F1 so với GIAB đạt 99,45% cho SNP và 99,35% cho Indel.

Phân tích lỗi chỉ ra một điểm cụ thể để cải tiến: lọc cứng theo `SOR`. Dashboard web giúp đi ngược từ con số thống kê về bằng chứng của từng read. Pipeline đáp ứng mục tiêu của học phần là *từ dữ liệu thô đến kết luận có kiểm chứng, và nói rõ kết luận dừng ở đâu*.

---

## Tài liệu tham khảo

Danh mục đầy đủ (định dạng BibTeX) ở [`references.bib`](references.bib). Gồm:

- **Nextflow, nf-core và công cụ xử lý:** Nextflow (Di Tommaso và cs., 2017); nf-core (Ewels và cs., 2020); FastQC (Andrews, 2010); fastp (Chen và cs., 2018); BWA-MEM (Li, 2013); SAMtools/BCFtools (Danecek và cs., 2021).
- **Gọi biến thể và chú giải:** GATK (Poplin và cs., 2018; Van der Auwera & O'Connor, 2020); SnpEff (Cingolani và cs., 2012); MultiQC (Ewels và cs., 2016).
- **Đối chuẩn:** GIAB (Zook và cs., 2019); rtg vcfeval (Cleary và cs., 2015); GA4GH benchmarking (Krusche và cs., 2019).
- **Dữ liệu và hiển thị:** 1000 Genomes high-coverage (Byrska-Bishop và cs., 2022); GENCODE (Frankish và cs., 2023); igv.js (Robinson và cs., 2023).
