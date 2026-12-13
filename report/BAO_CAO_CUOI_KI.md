# BÁO CÁO ĐỒ ÁN CUỐI KÌ — HỌC PHẦN NHẬP MÔN TIN SINH HỌC

**Đề tài:** Xây dựng Pipeline Tải Dữ Liệu, Kiểm Soát Chất Lượng, Gióng Hàng, Gọi Biến Thể Dòng Mầm (VCF), Chú Giải Chức Năng (Annotation) và Báo Cáo Tổng Hợp bằng Nextflow DSL2  
**Tên hệ thống:** `bioinfo-germline-nf` (phiên bản `1.0.0`)  
**Quy mô thực hiện:** Nhóm 3 thành viên  
**Ngôn ngữ điều phối:** Nextflow DSL2 (`v24.10.4`) & Container hóa Docker / BioContainers  

---

## Tóm tắt (Abstract)

Phân tích biến thể di truyền từ dữ liệu giải trình tự thế hệ mới (NGS) đòi hỏi nhiều bước xử lý nối tiếp nhau với yêu cầu cao về tính tự động hóa, khả năng truy xuất nguồn gốc (provenance) và tính tái lập (reproducibility). Trong đồ án này, nhóm xây dựng một pipeline tin sinh học hoàn chỉnh dạng mô-đun theo chuẩn **Nextflow DSL2** (`bioinfo-germline-nf v1.0.0`) bao phủ toàn bộ quy trình từ tải dữ liệu thô (`FASTQ` và bộ gen tham chiếu `FASTA`/`GTF` kèm kiểm tra toàn vẹn SHA-256), kiểm soát chất lượng và cắt lọc (`FastQC`, `fastp`), gióng hàng có tính tất định (`BWA-MEM` kèm thẻ Read Group `@RG`), sắp xếp/đánh chỉ mục/đánh dấu trùng lặp và thống kê BAM (`samtools`, `GATK MarkDuplicates`), gọi biến thể dòng mầm lưỡng bội (`GATK HaplotypeCaller`), chuẩn hóa tách đa alen và lọc cứng (`bcftools norm`, `GATK VariantFiltration`, `bcftools stats`), chú giải tác động chức năng (`SnpEff`), đến tổng hợp báo cáo tương tác (`MultiQC`) và bảng phiên bản phần mềm tự động.

Pipeline được triển khai đóng gói trong Docker với phiên bản phần mềm ghim cứng và kiểm thử thực tế trên **3 mẫu dòng mầm người** thuộc vùng `chr22` (GRCh38 subset từ `nf-core/test-datasets`). Toàn bộ 18 loại tiến trình hoàn thành không lỗi; bộ kiểm thử tự động `verify_outputs.py` vượt qua **96/96 tiêu chí kiểm chứng**, và thí nghiệm chạy lặp độc lập xác nhận **100% mã băm SHA-256 trùng khớp tuyệt đối** trên cả 3 tệp VCF chú giải cuối cùng. Báo cáo cũng nêu rõ phạm vi khoa học: kết quả tập trung chứng minh tính đúng đắn kỹ thuật và khả năng tái lập trên bộ mẫu kiểm thử, không tuyên bố độ chính xác sinh học do chưa đối chuẩn với tập chuẩn vàng (như GIAB).

---

## Chương 1. Giới thiệu và Mục tiêu

### 1.1. Bối cảnh bài toán
Giải trình tự DNA thế hệ mới (Next-Generation Sequencing — NGS) tạo ra hàng triệu đến hàng tỷ đoạn đọc ngắn (short reads) chứa thông tin về các biến thể di truyền như đa hình đơn nucleotide (SNP) và chèn/mất đoạn nhỏ (Indel). Tuy nhiên, việc vận hành thủ công từng dòng lệnh rời rạc (`FastQC`, `fastp`, `bwa`, `samtools`, `GATK`, `bcftools`, `SnpEff`, `MultiQC`) trên nhiều mẫu dễ phát sinh sai sót cấu hình, khó mở rộng song song, phụ thuộc môi trường hệ điều hành và đặc biệt khó tái lập kết quả giữa các thành viên trong nhóm nghiên cứu.

**Nextflow** (Di Tommaso et al., 2017) với mô hình lập trình luồng dữ liệu **DSL2** kết hợp công nghệ **container (Docker / BioContainers / Singularity)** là chuẩn công nghiệp hiện nay (tiêu biểu là cộng đồng `nf-core`) giúp giải quyết đồng thời bốn bài toán: mô-đun hóa mã nguồn, song song hóa tự động theo mẫu, khôi phục từ bộ nhớ đệm (`-resume`), và tái lập môi trường phần mềm nhất quán trên nhiều nền tảng.

### 1.2. Mục tiêu cụ thể
Nhóm đặt ra 4 mục tiêu định lượng rõ ràng, kiểm chứng được:
1. **Xây dựng pipeline Nextflow DSL2 hoàn chỉnh** thực hiện xuyên suốt 7 giai đoạn: tải dữ liệu FASTQ & reference → `FastQC`/`fastp` → `BWA-MEM` → `samtools` sort/index/stats & `GATK MarkDuplicates` → `GATK HaplotypeCaller` (dòng mầm, `ploidy = 2`) → chuẩn hóa (`bcftools norm`) & lọc cứng VCF (`GATK VariantFiltration`) → chú giải chức năng (`SnpEff`) → `MultiQC` và báo cáo phiên bản phần mềm tự động.
2. **Chạy kiểm thử end-to-end thành công trên 3 mẫu kiểm thử dòng mầm người** (Human GRCh38 `chr22` subset từ `nf-core/test-datasets`), xuất đầy đủ sản phẩm BAM, VCF (raw/normalized/filtered/PASS/annotated), báo cáo SnpEff, MultiQC, Nextflow report/timeline/trace/DAG và hồ sơ truy xuất nguồn gốc SHA-256.
3. **Thiết lập quy trình kiểm thử và đảm bảo tính tái lập cho nhóm 3 người**, gồm: Dockerfile ghim phiên bản, cấu hình đa hồ sơ (`local`, `docker`, `singularity`, `conda`, `test`), kịch bản kiểm thử đầu ra tự động (`tests/verify_outputs.py`), kịch bản kiểm chứng bất biến 2 lần chạy (`tests/run_reproducibility_check.sh`) và tích hợp liên tục GitHub Actions (`.github/workflows/ci.yml`).
4. **Đánh giá trung thực phạm vi khoa học**: phân tích định lượng các chỉ số kỹ thuật thu được mà không đưa ra tuyên bố quá mức về độ nhạy/độ đặc hiệu sinh học khi chưa có bộ chuẩn vàng (truth set).

---

## Chương 2. Tổ chức Dự án & Phân công Nhóm 3 Thành viên

Để phát huy kiến trúc mô-đun của Nextflow DSL2, nhóm 3 thành viên chia trách nhiệm rõ ràng theo ba khối công việc độc lập nhưng liên kết chặt chẽ qua chuẩn đầu vào/đầu ra kênh dữ liệu:

| Thành viên | Vai trò | Phạm vi phụ trách kỹ thuật | Sản phẩm nghiệm thu |
| :--- | :--- | :--- | :--- |
| **Thành viên 1** | Ingestion, QC & Alignment Lead | `FETCH_REFERENCE`, `FETCH_FASTQ`, `FASTQC`, `FASTP`, `BWA_INDEX`, `REFERENCE_PREP`, `BWA_MEM`, `GATK_MARKDUPLICATES`, `SAMTOOLS_STATS`, `assets/samplesheet_*.csv` | Dữ liệu kiểm chứng SHA-256, báo cáo FastQC/fastp, BAM đã sắp xếp/index/markdup, bảng thống kê tỷ lệ ánh xạ & độ phủ |
| **Thành viên 2** | Variant Calling, Filtering & Annotation Lead | `GATK_HAPLOTYPECALLER`, `BCFTOOLS_NORM`, `GATK_VARIANTFILTRATION`, `BCFTOOLS_POSTFILTER`, `SNPEFF_BUILD`, `SNPEFF_ANN` | VCF dòng mầm thô, VCF chuẩn hóa, VCF lọc cứng PASS, thống kê Ts/Tv, VCF chú giải SnpEff và phân tích tác động biến thể |
| **Thành viên 3** | Nextflow Architecture, MultiQC, Reproducibility/CI & Report Lead | `main.nf`, `workflows/germline_variant_calling.nf`, `nextflow.config`, `conf/*`, `docker/Dockerfile`, `SOFTWARE_VERSIONS`, `MULTIQC`, `tests/*`, `.github/workflows/ci.yml`, báo cáo MD/LaTeX | Luồng DSL2 tích hợp, đóng gói Docker/BioContainers, báo cáo MultiQC + phiên bản, kiểm thử tự động & tái lập, hoàn thiện báo cáo |

Quy trình phối hợp mã nguồn sử dụng mô hình nhánh tính năng trên Git (`feat/m1-*`, `feat/m2-*`, `feat/m3-*`), đánh giá chéo qua Pull Request và kiểm chứng bắt buộc qua GitHub Actions CI trước khi hợp nhất vào nhánh `main` (chi tiết xem `docs/PROJECT_FRAMEWORK_TEAM3.md`).

---

## Chương 3. Thiết kế Kiến trúc Pipeline & Phương pháp Thực hiện

### 3.1. Sơ đồ kiến trúc luồng xử lý (DAG)

```mermaid
flowchart TD
    IN["Samplesheet CSV + Reference URLs"] --> FR["1a. FETCH_REFERENCE (FASTA + GTF + SHA256)"]
    IN --> FF["1b. FETCH_FASTQ (3 Paired-End Samples + SHA256)"]

    FR --> BI["3a. BWA_INDEX"]
    FR --> RP["3b. REFERENCE_PREP (faidx + GATK Dict)"]
    FR --> SB["6a. SNPEFF_BUILD (GRCh38_chr22_subset)"]

    FF --> Q1["2a. FASTQC_RAW"]
    FF --> FP["2b. FASTP (Adapter Trim & Q15 Filter)"]
    FP --> Q2["2c. FASTQC_TRIM"]

    FP --> BM["3c. BWA_MEM (-K 100000000, @RG) + samtools sort/index"]
    BI --> BM
    BM --> MD["3d. GATK_MARKDUPLICATES + index"]
    MD --> SS["3e. SAMTOOLS_STATS (flagstat/stats/idxstats/coverage)"]

    MD --> HC["4. GATK_HAPLOTYPECALLER (ploidy=2)"]
    RP --> HC

    HC --> BN["5a. BCFTOOLS_NORM (-m -any -f ref)"]
    RP --> BN
    BN --> VF["5b. GATK_VARIANTFILTRATION (SNP & Indel Hard Filters)"]
    RP --> VF
    VF --> BP["5c. BCFTOOLS_POSTFILTER (PASS + bcftools stats)"]
    RP --> BP

    BP --> SA["6b. SNPEFF_ANN (Functional Impact Annotation)"]
    SB --> SA

    Q1 --> MQ["7b. MULTIQC (multiqc_report.html)"]
    FP --> MQ
    Q2 --> MQ
    MD --> MQ
    SS --> MQ
    BP --> MQ
    SA --> MQ
    SV["7a. SOFTWARE_VERSIONS (versions.yml + provenance.json)"] --> MQ
```

### 3.2. Mô tả chi tiết các giai đoạn xử lý

1. **Giai đoạn 1 — Tải và xác thực dữ liệu (`FETCH_REFERENCE`, `FETCH_FASTQ`)**:
   - Đọc danh sách mẫu từ tệp CSV (`sample, fastq_1, fastq_2, library, platform`), hỗ trợ cả URL từ xa (HTTP/HTTPS với cơ chế thử lại `--retry 3`) lẫn tệp cục bộ.
   - Kiểm tra tính toàn vẹn tệp nén (`gzip -t`), giải nén FASTA/GTF khi cần và sinh bảng băm **SHA-256** lưu trữ trong hồ sơ provenance.

2. **Giai đoạn 2 — Kiểm soát chất lượng & Tiền xử lý (`FASTQC_RAW`, `FASTP`, `FASTQC_TRIM`)**:
   - Đánh giá chất lượng đọc thô bằng `FastQC v0.12.1`.
   - Tiền xử lý cặp đọc bằng `fastp v0.23.4` với tính năng tự động phát hiện adapter đầu cuối ghép cặp (`--detect_adapter_for_pe`), cắt đuôi cửa sổ trượt (`--cut_tail --cut_window_size 4`), ngưỡng chất lượng Phred mặc định `--qualified_quality_phred 15` (cấu hình được qua `--fastp_qualified_quality`) và độ dài tối thiểu `30 bp`.
   - Đánh giá lại bằng `FastQC` sau lọc để định lượng sự cải thiện chất lượng.

3. **Giai đoạn 3 — Chuẩn bị tham chiếu, Gióng hàng & Thống kê BAM**:
   - Lập chỉ mục tham chiếu song song: `bwa index` (phục vụ gióng hàng), `samtools faidx` và `gatk CreateSequenceDictionary` (bắt buộc cho GATK).
   - Gióng hàng bằng `BWA-MEM v0.7.18` với cờ **`-K 100000000`** (cố định kích thước khối đọc nhằm đảm bảo kết quả gióng hàng **tất định, không phụ thuộc số luồng CPU**), cờ **`-Y`** (soft-clipping cho gióng hàng bổ sung theo khuyến nghị GATK) và đầy đủ thẻ Read Group (`@RG\tID:...\tSM:...\tPL:ILLUMINA\tLB:...\tPU:...`).
   - Sắp xếp theo tọa độ và lập chỉ mục bằng `samtools sort/index`, sau đó đánh dấu đọc trùng lặp PCR/optical bằng `GATK MarkDuplicates`.
   - Thống kê toàn diện BAM bằng `samtools flagstat`, `samtools stats`, `samtools idxstats` và `samtools coverage`.

4. **Giai đoạn 4 — Gọi biến thể dòng mầm (`GATK_HAPLOTYPECALLER`)**:
   - Sử dụng `GATK HaplotypeCaller v4.5.0.0` (chế độ lưỡng bội `--sample-ploidy 2`) tái lắp ráp cục bộ các vùng hoạt động (active regions) để phát hiện đồng thời SNP và Indel với độ tin cậy cao hơn các phương pháp dựa trên pileup đơn thuần.

5. **Giai đoạn 5 — Chuẩn hóa và Lọc cứng VCF (`BCFTOOLS_NORM`, `GATK_VARIANTFILTRATION`, `BCFTOOLS_POSTFILTER`)**:
   - Chuẩn hóa biến thể bằng `bcftools norm -m -any -f reference.fasta -c w`: tách các vị trí đa alen (multiallelic) thành từng dòng nhị alen độc lập và căn trái (left-alignment) đối chiếu với bộ gen tham chiếu.
   - Phân tách riêng SNP (`SelectVariants --select-type-to-include SNP`) và phi-SNP/Indel (`--select-type-to-exclude SNP`) để đảm bảo không bỏ sót bản ghi nào, sau đó áp dụng **lọc cứng (Hard Filtering)** theo hướng dẫn GATK Best Practices:
     - **SNP:** `QD < 2.0`, `QUAL < 30.0`, `SOR > 3.0`, `FS > 60.0`, `MQ < 40.0`, `DP < 5`.
     - **Indel / phi-SNP:** `QD < 2.0`, `QUAL < 30.0`, `FS > 200.0`, `DP < 5`.
   - Hợp nhất lại (`GATK MergeVcfs`), trích xuất tệp chỉ gồm biến thể đạt chuẩn (`bcftools view -f PASS`) và sinh thống kê chi tiết (`bcftools stats`) cho cả tập trước và sau lọc.

6. **Giai đoạn 6 — Chú giải chức năng (`SNPEFF_BUILD`, `SNPEFF_ANN`)**:
   - Pipeline hỗ trợ linh hoạt 3 chế độ SnpEff: `build` (tự động xây dựng CSDL nhẹ ngay trong pipeline từ cặp FASTA + GTF, rất phù hợp cho bộ kiểm thử khu trú mà không cần tải CSDL 4 GB), `download` (tải CSDL chuẩn như `GRCh38.105`), và `cache` (dùng CSDL cục bộ có sẵn).
   - `SnpEff v5.2` gắn trường `INFO/ANN` dự đoán gen, bản sao (transcript), biến đổi cDNA/protein (chuẩn HGVS) và phân tầng mức độ tác động (`HIGH`, `MODERATE`, `LOW`, `MODIFIER`), đồng thời xuất báo cáo HTML, CSV (cho MultiQC) và thống kê theo gen.

7. **Giai đoạn 7 — Truy xuất phiên bản & Báo cáo tổng hợp (`SOFTWARE_VERSIONS`, `MULTIQC`)**:
   - Mỗi module Nextflow tự xuất tệp `versions.yml` với chuỗi phiên bản trích xuất trực tiếp từ công cụ lúc thực thi.
   - Tiến trình `SOFTWARE_VERSIONS` hợp nhất thành `software_versions.yml`, `pipeline_provenance.json` (kèm toàn bộ SHA-256 đầu vào) và bảng HTML nhúng vào MultiQC (`software_versions_mqc.yml`).
   - `MultiQC v1.25.1` tổng hợp tự động kết quả từ 7 nhóm công cụ (FastQC raw, fastp, FastQC trimmed, Picard/GATK MarkDuplicates, Samtools, BCFtools, SnpEff) và bảng phiên bản vào một tệp `multiqc_report.html` duy nhất.

### 3.3. Thiết kế đảm bảo tính tái lập (Reproducibility)
- **Đóng gói môi trường đa nền tảng**:
  - `docker/Dockerfile` sử dụng `mambaorg/micromamba:1.5.10` ghim chính xác phiên bản từng gói Bioconda/conda-forge, đi kèm kịch bản `scripts/run_in_docker.ps1` giúp chạy ổn định trên Windows (kể cả khi đường dẫn dự án chứa dấu cách hoặc tiếng Việt).
  - `conf/containers.config` ghim các image `quay.io/biocontainers/*` độc lập cho từng tiến trình khi chạy `-profile test,docker` hoặc `-profile test,singularity` trên Linux/WSL2/HPC.
- **Kiểm thử tự động hóa**:
  - `tests/verify_outputs.py` kiểm tra tự động 96 điều kiện (tồn tại tệp, dung lượng khác 0, tính nhất quán số lượng bản ghi PASS và Annotated VCF, sự hiện diện header `INFO/ANN`, đủ công cụ trong `software_versions.yml` và SHA-256 trong `pipeline_provenance.json`).
  - `tests/run_reproducibility_check.sh` & `scripts/run_repro_docker.ps1` chạy độc lập 2 lần và so sánh mã băm SHA-256 của toàn bộ dòng biến thể đầu ra.
  - `.github/workflows/ci.yml` tự động hóa kiểm thử trên GitHub Actions mỗi khi có commit hoặc Pull Request.

---

## Chương 4. Thiết lập Thực nghiệm và Kết quả Kiểm thử

### 4.1. Bộ dữ liệu kiểm thử (3 mẫu Human GRCh38 `chr22`)
Bộ dữ liệu được chọn từ kho chuẩn công khai `nf-core/test-datasets` (nhánh `modules`), gồm:
- **Hệ gen tham chiếu:** `genome.fasta` — vùng con `chr22` của hệ gen người GRCh38, độ dài **40.001 bp** (SHA-256: `48d0bbb8...cf9d05`).
- **Chú giải gen:** `genome.gtf` — tệp GTF Ensembl/Havana tương ứng trên `chr22`, chứa gen mã hóa protein `CCT8L2` (`ENSG00000198445`) và các gen giả/lân cận (`KCNMB3P1`, `AP000547.1/3/4`, `TPTEP1`) (SHA-256: `82f312b8...09447`).
- **3 mẫu cặp đọc Illumina (Paired-End):**
  - `SAMPLE_01` (`test_1/2.fastq.gz`): 533.472 đoạn đọc (100 bp/đọc), bộ dữ liệu kiểm thử chuẩn `nf-core/sarek` có chất lượng nền thấp (~Q17.3) và tỷ lệ ánh xạ khu trú vào vùng 40 kb.
  - `SAMPLE_02` (`test2_1/2.fastq.gz`): 535.442 đoạn đọc (100 bp/đọc), cấu trúc tương tự `SAMPLE_01` để kiểm chứng biến thể và lọc cứng ở độ sâu thấp (~9,6×).
  - `SAMPLE_03` (`test_duplex_umi_1/2.fastq.gz`): 374.690 đoạn đọc (~123 bp/đọc), chất lượng cao chuẩn Illumina (`Q30 = 91,10%`), độ phủ sâu (~489×) tập trung trực tiếp trên vùng `chr22`.

> **Lưu ý hiệu chỉnh kỹ thuật phát hiện qua thực nghiệm:** Trong lần chạy thử đầu tiên với ngưỡng lọc `fastp` nghiêm ngặt `Q20`, do `SAMPLE_01` và `SAMPLE_02` có điểm chất lượng nền phân bố quanh Phred Q17 (`Q30 = 0%`), `fastp` đã loại bỏ toàn bộ đọc của `SAMPLE_02`. Nhóm đã chẩn đoán trực tiếp từ tệp `SAMPLE_02.fastp.json`, hiệu chỉnh ngưỡng về chuẩn mặc định của `fastp` (`--qualified_quality_phred 15`) và tái sử dụng cơ chế `-resume` của Nextflow để giữ nguyên cache các bước tải/index trước đó.

### 4.2. Kết quả Tiền xử lý (`fastp`) và Gióng hàng / Thống kê BAM (`BWA-MEM`, `MarkDuplicates`, `samtools`)

| Chỉ số | `SAMPLE_01` | `SAMPLE_02` | `SAMPLE_03` |
| :--- | :---: | :---: | :---: |
| Số đọc thô (Raw reads) | 533.472 | 535.442 | 374.690 |
| Tổng base thô (bp) | 53.374.665 | 53.571.425 | 46.086.870 |
| Hàm lượng GC (%) | 49,23% | 49,32% | 52,58% |
| Tỉ lệ Q30 trước → sau `fastp` | 0,00% → 0,00% | 0,00% → 0,00% | 91,10% → 92,03% |
| Đọc giữ lại sau `fastp` (%) | 533.472 (100,00%) | 535.442 (100,00%) | 373.760 (99,75%) |
| Tổng bản ghi BAM (`flagstat`) | 533.555 | 535.533 | 381.226 |
| Đọc ánh xạ vào `chr22` (%) | 10.148 (1,90%) | 9.879 (1,84%) | 367.806 (96,48%) |
| Tỉ lệ ghép cặp đúng (`properly paired`) | 0,17% | 0,24% | 83,77% |
| Tỉ lệ trùng lặp (`MarkDuplicates`) | 38,46% | 36,85% | 32,44% |
| Độ che phủ `chr22` (`coverage`) | 20,04% | 19,90% | 30,71% |
| Độ sâu trung bình (`meandepth`) | 9,61× | 9,56× | 489,17× |
| Mean BaseQ / Mean MapQ | 17,3 / 17,4 | 17,3 / 18,0 | 34,7 / 31,1 |

**Nhận xét:** Sự tương phản rõ nét giữa `SAMPLE_01`/`SAMPLE_02` (độ sâu thấp ~9,6×, ánh xạ ~1,9% do bộ đọc lấy từ vùng rộng hơn đoạn 40 kb) và `SAMPLE_03` (ánh xạ 96,48%, ghép cặp đúng 83,77%, Q30 tăng từ 91,10% lên 92,03% sau `fastp`, độ sâu 489,17×) cho phép kiểm thử pipeline trên cả hai kịch bản chất lượng dữ liệu thực tế khác nhau.

### 4.3. Kết quả Gọi biến thể, Chuẩn hóa, Lọc cứng và Chú giải (`GATK`, `bcftools`, `SnpEff`)

| Chỉ số biến thể | `SAMPLE_01` | `SAMPLE_02` | `SAMPLE_03` |
| :--- | :---: | :---: | :---: |
| Biến thể thô (`HaplotypeCaller`) | 71 | 59 | 504 |
| Bản ghi sau chuẩn hóa (`bcftools norm`) | 71 | 62 | 530 |
| SNP / Indel trước lọc (`filtered.vcf`) | 67 / 4 | 60 / 1 | 468 / 53 |
| **Biến thể đạt `PASS` (tỉ lệ giữ lại)** | **15 (21,1%)** | **13 (21,0%)** | **365 (68,9%)** |
| SNP / Indel đạt `PASS` | 15 / 0 | 12 / 1 | 328 / 33 |
| Tỉ số Ts/Tv (trước lọc → `PASS`) | 3,47 → 14,00 | 3,62 → 5,00 | 2,87 → 3,21 |
| Chú giải `SnpEff` — Mức `HIGH` | 0 | 1 | 3 |
| Chú giải `SnpEff` — Mức `MODERATE` | 0 | 0 | 13 |
| Chú giải `SnpEff` — Mức `LOW` | 0 | 0 | 6 |
| Chú giải `SnpEff` — Mức `MODIFIER` | 15 | 12 | 339 |
| Gen được chú giải | `CCT8L2`, `KCNMB3P1`, `AP000547.3/4` | `CCT8L2`, `KCNMB3P1`, `AP000547.4`, `TPTEP1` | `CCT8L2`, `KCNMB3P1`, `AP000547.3/4`, `TPTEP1` |

*(Lưu ý: Trên `SAMPLE_03`, tổng 365 bản ghi PASS bao gồm 328 SNP, 33 Indel và 4 biến thể đa nucleotide/phức hợp; 361 bản ghi có mức tác động phân loại trong `ANN` gồm 3 `HIGH`, 13 `MODERATE`, 6 `LOW` và 339 `MODIFIER`.)*

**Một số biến thể chú giải tiêu biểu trên gen mã hóa protein `CCT8L2` (`ENSG00000198445`, `ENST00000359963.4`):**

| Mẫu | Vị trí (`chr22`) | REF → ALT | QUAL | Hiệu ứng (`SnpEff`) | Mức tác động | Biến đổi HGVS (cDNA / Protein) |
| :--- | :---: | :---: | :---: | :--- | :---: | :--- |
| `SAMPLE_02` | 18.848 | `GGTGGTGGACA` → `G` | 64,60 | `frameshift_variant` | **HIGH** | `c.1667_*2delTGTCCACCAC` / `p.Val556fs` |
| `SAMPLE_03` | 18.953 | `GGTGCCTGGGC` → `G` | 391,01 | `frameshift_variant` | **HIGH** | `c.1562_1571delGCCCAGGCAC` / `p.Gly521fs` |
| `SAMPLE_03` | 18.970 | `AGTCACTAT` → `A` | 291,97 | `frameshift_variant` | **HIGH** | `c.1547_1554delATAGTGAC` / `p.His516fs` |
| `SAMPLE_03` | 20.474 | `A` → `ACC` | 165,60 | `frameshift_variant` | **HIGH** | `c.50_51insGG` / `p.His17fs` |
| `SAMPLE_03` | 20.503 | `T` → `C` | 441,64 | `missense_variant` | **MODERATE** | `c.22A>G` / `p.Thr8Ala` |
| `SAMPLE_03` | 20.507 | `T` → `C` | 437,64 | `missense_variant` | **MODERATE** | `c.18A>G` / `p.Ile6Met` |
| `SAMPLE_03` | 18.855 | `G` → `C` | 362,90 | `missense_variant` | **MODERATE** | `c.1670C>G` / `p.Ser557Cys` |

**Phân tích kỹ thuật:**
- Bước `bcftools norm -m -any` đã tách thành công các vị trí đa alen trên `SAMPLE_02` (59 → 62 bản ghi) và `SAMPLE_03` (504 → 530 bản ghi), giúp bộ lọc và chú giải đánh giá riêng biệt từng alen thay thế.
- Bộ lọc cứng GATK phát huy tác dụng rõ rệt: loại bỏ gần 79% biến thể chất lượng thấp ở `SAMPLE_01`/`SAMPLE_02` (độ sâu thấp, BaseQ ~17), trong khi giữ lại 68,9% biến thể chất lượng cao ở `SAMPLE_03` (độ sâu ~489×, BaseQ 34,7).

### 4.4. Báo cáo Phiên bản Phần mềm, Hiệu năng Thực thi và Kiểm chứng Tái lập

**Bảng phiên bản phần mềm thu thập tự động (`results/pipeline_info/software_versions.yml`):**

| Thành phần / Công cụ | Phiên bản chính xác | Vai trò trong pipeline |
| :--- | :---: | :--- |
| `bioinfo-germline-nf` | `1.0.0` | Pipeline đồ án |
| `Nextflow` | `24.10.4` | Động cơ điều phối luồng DSL2 |
| `curl` | `8.24.0` | Tải FASTQ và Reference FASTA/GTF |
| `FastQC` | `0.12.1` | Kiểm soát chất lượng đọc thô & sau lọc |
| `fastp` | `0.23.4` | Cắt adapter và lọc chất lượng đọc |
| `BWA` | `0.7.18-r1243-dirty` | Lập chỉ mục và gióng hàng BWA-MEM |
| `samtools` | `1.20` | `faidx`, `sort`, `index`, `flagstat`, `stats`, `idxstats`, `coverage` |
| `GATK4` | `4.5.0.0` | `CreateSequenceDictionary`, `MarkDuplicates`, `HaplotypeCaller`, `SelectVariants`, `VariantFiltration`, `MergeVcfs` |
| `bcftools` | `1.20` | Chuẩn hóa `norm`, tách `PASS`, thống kê `stats` |
| `SnpEff` | `5.2` | Xây dựng CSDL cục bộ `GRCh38_chr22_subset` & chú giải biến thể |
| `MultiQC` | `1.25.1` | Tổng hợp 39 báo cáo QC/stats và bảng phiên bản |

**Hiệu năng thực thi thực tế (trích từ `results/pipeline_info/execution_trace.txt`):**
- Thời gian thực thi trên môi trường Docker cục bộ (4 CPU): tổng cộng ~3 phút 34 giây cho toàn bộ chuỗi xử lý sau tiền xử lý.
- Điểm nghẽn tính toán chính là `GATK_HAPLOTYPECALLER` trên mẫu độ sâu cao `SAMPLE_03` (`2m 20s`, bộ nhớ đỉnh `4,0 GB` RSS), so với chỉ `5,6s–5,8s` (`~0,5 GB` RSS) trên `SAMPLE_01`/`SAMPLE_02`.
- `BWA_MEM` chạy song song hiệu quả (`7,2s–15,9s`, đạt `252%–337%` CPU); `SNPEFF_BUILD` chỉ mất `635 ms`; `SNPEFF_ANN` mất `0,9s–1,4s`/mẫu; `MULTIQC` hoàn tất trong `4,9s`.

**Kết quả kiểm thử tự động & kiểm chứng tính tái lập:**
- Bộ kiểm thử tự động `tests/verify_outputs.py`: **96/96 kiểm tra đạt (0 lỗi)**.
- So sánh mã băm SHA-256 (loại trừ dòng header chứa dấu thời gian `##`) trên 3 tệp VCF chú giải cuối cùng giữa **Lần chạy 1** và **Lần chạy 2** (chạy lại độc lập từ bước chuẩn bị tham chiếu & gióng hàng):

| Tệp đầu ra (`results/annotation/snpeff/`) | Mã băm SHA-256 (Lần 1 = Lần 2) | Kết luận |
| :--- | :--- | :---: |
| `SAMPLE_01.annotated.vcf.gz` | `1d502244627fd8e725dbe83a4dd8f1edbf121a9d1dc84109165e3d40ab560f80` | **TRÙNG KHỚP 100%** |
| `SAMPLE_02.annotated.vcf.gz` | `5beb62e7ce95296f14770a5659841925ded1d5ca10c3e5386054bac8bcda94ea` | **TRÙNG KHỚP 100%** |
| `SAMPLE_03.annotated.vcf.gz` | `5ebb9372554e1a9a18d421f365481ef002744c4947cf62ced143640e0669e88e` | **TRÙNG KHỚP 100%** |

---

## Chương 5. Giới hạn Khoa học và Hướng Phát triển

### 5.1. Giới hạn hiện tại (Đánh giá trung thực)
1. **Chưa đánh giá độ chính xác sinh học (Benchmarking):** Bộ kiểm thử hiện tại chỉ dùng vùng nhỏ `chr22` (40 kb) từ `nf-core/test-datasets` nhằm kiểm chứng kỹ thuật end-to-end và tính tái lập. Pipeline **chưa** tính các chỉ số Precision, Recall hay F1-score đối chiếu với tập chuẩn vàng (truth set).
2. **Chưa thực hiện hiệu chỉnh điểm chất lượng nền (BQSR) và gọi biến thể đồng thời nhiều mẫu (Joint Genotyping):** Để giữ quy mô phù hợp đồ án nhập môn và dữ liệu nhỏ, pipeline hiện gọi biến thể từng mẫu riêng lẻ (per-sample VCF) thay vì xuất gVCF (`-ERC GVCF`) → `GenomicsDBImport` → `GenotypeGVCFs` và áp dụng `BaseRecalibrator`/`ApplyBQSR` vốn yêu cầu tập biến thể đã biết lớn (dbSNP, Mills Indels).
3. **Phạm vi chú giải:** Tập kiểm thử dùng CSDL SnpEff xây từ GTF vùng `chr22` 40 kb; khi áp dụng dữ liệu lâm sàng hoặc toàn hệ gen cần sử dụng CSDL chuẩn đầy đủ (`--snpeff_mode download --snpeff_db GRCh38.105`) kết hợp nguồn tần số quần thể (gnomAD) và dữ liệu lâm sàng (ClinVar).

### 5.2. Hướng phát triển mở rộng
1. **Đánh giá độ chính xác chuẩn hóa với GIAB (Genome in a Bottle):** Chạy pipeline trên bộ mẫu chuẩn `HG001/NA12878` (chr20 hoặc toàn hệ gen) và đối chuẩn bằng `hap.py` hoặc `rtg vcfeval` để báo cáo định lượng Precision/Recall/F1 cho cả SNP và Indel.
2. **Nâng cấp GATK Joint Genotyping & BQSR:** Bổ sung tùy chọn `--joint_genotyping` (gVCF + `GenotypeGVCFs`) và BQSR khi có tệp `--dbsnp` / `--known_indels`.
3. **Bổ sung kiểm thử đơn vị ở mức module bằng `nf-test`:** Chuẩn hóa bộ kiểm thử từng module theo hệ sinh thái `nf-core` hiện đại.

---

## Chương 6. Kết luận

Nhóm đã hoàn thành đầy đủ mục tiêu đề tài: định hướng kiến trúc, tổ chức phân công cho nhóm 3 thành viên, xây dựng hoàn chỉnh pipeline **Nextflow DSL2** (`bioinfo-germline-nf v1.0.0`) xuyên suốt từ tải dữ liệu đến chú giải biến thể và báo cáo MultiQC, đóng gói container hóa đảm bảo chạy đồng nhất trên nhiều hệ điều hành, kiểm thử tự động thành công **96/96 tiêu chí** trên **3 mẫu dòng mầm người**, và chứng minh **tính tái lập 100%** qua đối chiếu SHA-256 giữa hai lần chạy độc lập. Hệ thống sẵn sàng được mở rộng sang dữ liệu giải trình tự thực tế quy mô lớn hơn bằng cách thay đổi tệp `samplesheet.csv` và tham số hệ gen tham chiếu mà không cần sửa mã nguồn.

---

## Tài liệu tham khảo

1. Di Tommaso, P., Chatzou, M., Floden, E. W., Barja, P. P., Palumbo, E., & Notredame, C. (2017). Nextflow enables reproducible computational workflows. *Nature Biotechnology*, 35(4), 316–319. https://doi.org/10.1038/nbt.3820
2. Ewels, P. A., et al. (2020). The nf-core framework for community-curated bioinformatics pipelines. *Nature Biotechnology*, 38(3), 276–278. https://doi.org/10.1038/s41587-020-0439-x
3. Andrews, S. (2010). FastQC: A Quality Control Tool for High Throughput Sequence Data. Babraham Bioinformatics.
4. Chen, S., Zhou, Y., Chen, Y., & Gu, J. (2018). fastp: an ultra-fast all-in-one FASTQ preprocessor. *Bioinformatics*, 34(17), i884–i890.
5. Li, H. (2013). Aligning sequence reads, clone sequences and assembly contigs with BWA-MEM. *arXiv preprint arXiv:1303.3997*.
6. Danecek, P., et al. (2021). Twelve years of SAMtools and BCFtools. *GigaScience*, 10(2), giab008.
7. Poplin, R., et al. (2018). Scaling accurate genetic variant discovery to tens of thousands of samples. *bioRxiv*, 201178.
8. Van der Auwera, G. A., & O'Connor, B. D. (2020). *Genomics in the Cloud: Using Docker, GATK, and WDL in Terra*. O'Reilly Media.
9. Cingolani, P., et al. (2012). A program for annotating and predicting the effects of single nucleotide polymorphisms, SnpEff. *Fly*, 6(2), 80–92.
10. Ewels, P., Magnusson, M., Lundin, S., & Käller, M. (2016). MultiQC: summarize analysis results for multiple tools and samples in a single report. *Bioinformatics*, 32(19), 3047–3048.
11. Zook, J. M., et al. (2019). An open resource for accurately benchmarking small variant and reference calls. *Nature Biotechnology*, 37(5), 561–566.
