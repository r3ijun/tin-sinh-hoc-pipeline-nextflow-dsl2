# Khung Làm Việc & Định Hướng Đồ Án Cuối Kì (Nhóm 3 Thành Viên)

**Học phần:** Nhập môn Tin sinh học  
**Chủ đề:** Xây dựng pipeline Tin sinh học bằng Nextflow DSL2 cho tải dữ liệu, kiểm soát chất lượng, gióng hàng, gọi biến thể dòng mầm (VCF), chú giải (Annotation) và báo cáo tổng hợp.

---

## 1. Mục tiêu và Phạm vi Khoa học

### 1.1. Mục tiêu cụ thể (Measurable Deliverables)
1. **Pipeline hoàn chỉnh, mô-đun hóa theo chuẩn Nextflow DSL2**:
   - **Giai đoạn 1 – Tải và xác thực dữ liệu**: Tải tự động bộ gen tham chiếu (FASTA, GTF) và các cặp đọc FASTQ từ nguồn công khai (`nf-core/test-datasets`, ENA/SRA) hoặc cục bộ; ghi nhận mã băm SHA-256 kiểm tra tính toàn vẹn.
   - **Giai đoạn 2 – Kiểm soát chất lượng & Tiền xử lý**: `FastQC` (trước và sau lọc) + `fastp` (cắt adapter tự động, lọc chất lượng `Q >= 20`, độ dài tối thiểu `30 bp`).
   - **Giai đoạn 3 – Gióng hàng & Xử lý BAM**: Lập chỉ mục tham chiếu (`bwa index`, `samtools faidx`, `gatk CreateSequenceDictionary`), gióng hàng `BWA-MEM` gắn đầy đủ thẻ Read Group (`@RG`), sắp xếp & đánh chỉ mục (`samtools sort/index`), đánh dấu trùng lặp PCR (`GATK MarkDuplicates`), thống kê BAM (`samtools flagstat`, `stats`, `idxstats`, `coverage`).
   - **Giai đoạn 4 – Gọi biến thể dòng mầm**: `GATK HaplotypeCaller` (chế độ lưỡng bội `ploidy = 2`).
   - **Giai đoạn 5 – Chuẩn hóa & Lọc VCF**: `bcftools norm` (tách đa alen, căn trái theo reference) + `GATK VariantFiltration` (lọc cứng riêng cho SNP và Indel theo khuyến nghị GATK) + `bcftools stats`.
   - **Giai đoạn 6 – Chú giải biến thể**: `SnpEff` (hỗ trợ xây dựng CSDL cục bộ từ FASTA+GTF cho tập kiểm thử nhẹ và dùng CSDL chuẩn như `GRCh38.105` cho toàn hệ gen).
   - **Giai đoạn 7 – Tổng hợp & Truy xuất nguồn gốc**: `MultiQC` hợp nhất toàn bộ chỉ số QC/BAM/VCF/SnpEff và bảng phiên bản phần mềm tự động (`software_versions.yml`, `pipeline_provenance.json`, Nextflow `report.html`, `timeline.html`, `trace.txt`, `dag.html`).
2. **Kiểm chứng thực thi end-to-end trên 3 mẫu kiểm thử** người (Human GRCh38 `chr22` subset từ `nf-core/test-datasets`), tạo đầy đủ đầu ra có thể kiểm chứng.
3. **Đảm bảo tính tái lập (Reproducibility)**: Đóng gói Docker + cấu hình BioContainers/Conda/Singularity, kiểm thử tự động `tests/verify_outputs.py`, kiểm chứng tính bất biến khi chạy lại, và CI qua GitHub Actions.

### 1.2. Giới hạn khoa học (Tuyên bố trung thực)
- Dự án tập trung vào **tính đúng đắn kỹ thuật của luồng xử lý (engineering correctness)**, **tính mô-đun hóa**, **tính tái lập (reproducibility)** và **khả năng tự động hóa báo cáo** trên bộ kiểm thử 3 mẫu.
- **Không tuyên bố độ chính xác sinh học (Precision / Recall / F1-score)** do chưa thực hiện đánh giá đối chuẩn (benchmark) với tập chuẩn vàng (truth set) như GIAB HG001/NA12878 bằng công cụ `hap.py` hoặc `rtg vcfeval`. Đây là hướng mở rộng rõ ràng ở phần thảo luận.

---

## 2. Kiến trúc Pipeline (Nextflow DSL2)

```mermaid
flowchart TD
    A["Samplesheet CSV + Reference URLs"] --> B1["FETCH_REFERENCE (FASTA + GTF + SHA256)"]
    A --> B2["FETCH_FASTQ (3 Paired-end Samples + SHA256)"]

    B1 --> C1["BWA_INDEX"]
    B1 --> C2["REFERENCE_PREP (samtools faidx + GATK Dict)"]
    B1 --> C3["SNPEFF_BUILD (Custom GRCh38_chr22 DB)"]

    B2 --> D1["FASTQC_RAW"]
    B2 --> D2["FASTP (Adapter Trim & Q15 Filter)"]
    D2 --> D3["FASTQC_TRIMMED"]

    D2 --> E1["BWA_MEM (Align + @RG + samtools sort/index)"]
    C1 --> E1

    E1 --> E2["GATK_MARKDUPLICATES + samtools index"]
    E2 --> E3["SAMTOOLS_STATS (flagstat / stats / idxstats / coverage)"]

    E2 --> F1["GATK_HAPLOTYPECALLER (Germline Diploid VCF)"]
    C2 --> F1

    F1 --> G1["VCF_NORMALIZE_FILTER (bcftools norm + GATK VariantFiltration + bcftools stats)"]
    C2 --> G1

    G1 --> H1["SNPEFF_ANN (Functional Annotation)"]
    C3 --> H1

    D1 --> I1["MULTIQC"]
    D2 --> I1
    D3 --> I1
    E2 --> I1
    E3 --> I1
    G1 --> I1
    H1 --> I1
    I2["SOFTWARE_VERSIONS (versions.yml + provenance)"] --> I1
```

---

## 3. Phân công Nhiệm vụ cho Nhóm 3 Thành viên

> **Ghi chú (12/2026):** bảng dưới đây là kế hoạch phân công ban đầu. Phân công chính thức của Nhóm 08 (Nguyễn Khắc Huy, Nguyễn Hữu An, Lê Thái Hùng Anh) nằm ở Bảng 2 của báo cáo [`docs/BAO_CAO_CUOI_KI.pdf`](BAO_CAO_CUOI_KI.pdf), khớp với phần mỗi người trình bày.

| Thành viên | Vai trò chính | Module / Tệp phụ trách | Sản phẩm bàn giao (Deliverables) |
| :--- | :--- | :--- | :--- |
| **Thành viên 1** | **Ingestion, QC & Alignment Lead** | `fetch_reference`, `fetch_fastq`, `fastqc`, `fastp`, `bwa_index`, `reference_prep`, `bwa_mem`, `gatk_markduplicates`, `samtools_stats`, `assets/samplesheet_*.csv` | Tải dữ liệu kèm SHA-256, tiền xử lý FASTQ, gióng hàng BWA-MEM với `@RG`, BAM đã sắp xếp/index/markdup, bảng thống kê tỷ lệ ánh xạ & độ phủ |
| **Thành viên 2** | **Variant Calling, Filtering & Annotation Lead** | `gatk_haplotypecaller`, `vcf_normalize_filter`, `snpeff_build`, `snpeff_ann` | Gọi biến thể germline bằng GATK HaplotypeCaller, chuẩn hóa đa alen (`bcftools norm`), lọc cứng SNP/Indel (`VariantFiltration`), chú giải SnpEff và phân tích tác động biến thể |
| **Thành viên 3** | **Nextflow Architecture, MultiQC, Reproducibility/CI & Report Lead** | `main.nf`, `workflows/germline_variant_calling.nf`, `nextflow.config`, `conf/*`, `docker/Dockerfile`, `software_versions`, `multiqc`, `tests/*`, `.github/workflows/ci.yml`, `report/*` | Kết nối kênh Nextflow DSL2, đóng gói Docker/BioContainers, báo cáo MultiQC + phiên bản, kiểm thử tự động & kiểm chứng tái lập, tổng hợp báo cáo cuối kì (MD + LaTeX) |

> **Nguyên tắc phối hợp chung:** Cả 3 thành viên cùng review Pull Request chéo, cùng chạy thử ít nhất 1 lần toàn bộ pipeline trên máy cá nhân để xác nhận tái lập độc lập, và cùng hoàn thiện phần phân tích kết quả trong báo cáo cuối kì.

---

## 4. Lộ trình Thực hiện Đề xuất (6 Tuần)

| Tuần | Giai đoạn | Công việc trọng tâm | Cột mốc kiểm tra (Milestone) |
| :---: | :--- | :--- | :--- |
| **Tuần 1** | Khởi tạo & Thiết kế | Thống nhất bộ dữ liệu (`nf-core/test-datasets` Human chr22), thiết kế sơ đồ kênh DSL2, tạo repo Git & chuẩn nhánh | Hoàn tất thiết kế kiến trúc & `samplesheet_test.csv` |
| **Tuần 2** | Xây dựng tiền xử lý & gióng hàng | Thành viên 1 triển khai `FETCH_*`, `FASTQC`, `FASTP`, `BWA_MEM`, `MARKDUPLICATES`, `SAMTOOLS_STATS` | Chạy thành công tới bước tạo BAM & `flagstat` cho 3 mẫu |
| **Tuần 3** | Gọi biến thể & Chú giải | Thành viên 2 triển khai `GATK_HAPLOTYPECALLER`, `VCF_NORMALIZE_FILTER`, `SNPEFF_BUILD`, `SNPEFF_ANN` | Sinh thành công VCF đã lọc PASS và VCF chú giải SnpEff |
| **Tuần 4** | Tích hợp & Báo cáo tự động | Thành viên 3 tích hợp toàn luồng vào `germline_variant_calling.nf`, thêm `SOFTWARE_VERSIONS`, `MULTIQC`, cấu hình Docker/BioContainers | Chạy end-to-end 1 lệnh duy nhất, sinh `multiqc_report.html` |
| **Tuần 5** | Kiểm thử & Tái lập | Viết `tests/verify_outputs.py`, kiểm chứng chạy lại 2 lần (`-resume` & clean run), cấu hình GitHub Actions CI | Pass 100% test tự động trên máy cả 3 thành viên & CI |
| **Tuần 6** | Báo cáo & Trình bày | Trích xuất bảng số liệu thật, viết báo cáo Markdown & LaTeX, chuẩn bị slide thuyết trình và demo live | Nộp mã nguồn + báo cáo hoàn chỉnh |

---

## 5. Quy chuẩn Kỹ thuật & Quản lý Mã nguồn (Git Workflow)

1. **Nhánh Git (Branching Model)**:
   - `main`: Luôn ở trạng thái chạy được (protected, chỉ merge qua Pull Request khi CI pass).
   - `feat/m1-qc-align`: Nhánh của Thành viên 1.
   - `feat/m2-calling-annot`: Nhánh của Thành viên 2.
   - `feat/m3-orchestration-ci`: Nhánh của Thành viên 3.
2. **Chuẩn hóa phiên bản (Pinning)**:
   - Mọi công cụ tin sinh học đều ghim phiên bản cụ thể trong `conf/containers.config` và `docker/Dockerfile` (không dùng tag `:latest`).
   - Mọi process đều xuất tệp `versions.yml` theo chuẩn YAML để tự động hợp nhất.
3. **Tiêu chí nghiệm thu (Definition of Done)**:
   - Pipeline chạy hết 0 lỗi (exit code 0) trên 3 mẫu kiểm thử.
   - `tests/verify_outputs.py` vượt qua toàn bộ kiểm tra cấu trúc đầu ra và số lượng biến thể/bản ghi.
   - Báo cáo MultiQC hiển thị đầy đủ các mục: FastQC, fastp, MarkDuplicates, Samtools, BCFtools, SnpEff, Software Versions.
   - Chạy lại độc lập tạo ra cùng tập biến thể lọc và chú giải (kiểm chứng bất biến).
