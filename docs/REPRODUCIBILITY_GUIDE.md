# Quy Trình Kiểm Thử & Đảm Bảo Tính Tái Lập (Reproducibility Guide)

Tài liệu này quy định quy trình kiểm thử tại máy cá nhân (local) và kiểm thử liên tục (CI) cho nhóm 3 thành viên, nhằm đảm bảo kết quả phân tích sinh tin học có thể tái lập 100% giữa các máy tính khác nhau (Windows, macOS, Linux).

---

## 1. Bốn Trụ cột Tái lập trong Pipeline

1. **Quản lý luồng khai báo (Nextflow DSL2)**:
   - Tách biệt rõ logic xử lý (`modules/local/`), luồng dữ liệu (`workflows/`), và cấu hình thực thi (`conf/`).
   - Hỗ trợ cơ chế cache & khôi phục theo mã băm tác vụ (`-resume`).
2. **Đóng gói môi trường ghim phiên bản (Containerization & Version Pinning)**:
   - **Chế độ BioContainers (`-profile test,docker`)**: Khuyên dùng trên Linux/WSL2/macOS/CI — mỗi tiến trình chạy trong một Docker image `quay.io/biocontainers/*` độc lập với tag cố định.
   - **Chế độ All-in-One Runner (`docker/Dockerfile`)**: Khuyên dùng trên Windows (nhất là khi đường dẫn thư mục chứa dấu cách hoặc tiếng Việt) — toàn bộ Nextflow + công cụ Bioconda được ghim phiên bản chính xác trong một image chung.
   - **Chế độ Conda/Singularity (`-profile test,conda` hoặc `-profile test,singularity`)**: Hỗ trợ chạy trên máy chủ HPC không có quyền root Docker.
3. **Truy xuất nguồn gốc dữ liệu & phần mềm (Provenance)**:
   - Kiểm tra mã băm **SHA-256** cho tệp FASTA, GTF và tất cả FASTQ sau khi tải.
   - Tự động thu thập `versions.yml` từ từng bước và sinh `results/pipeline_info/software_versions.yml` + `pipeline_provenance.json`.
   - Xuất tự động Nextflow `execution_report.html`, `execution_timeline.html`, `execution_trace.txt`, `pipeline_dag.html`.
4. **Kiểm thử tự động hóa (Automated Verification & CI)**:
   - `tests/verify_outputs.py`: Xác minh tự động cấu trúc thư mục, tính toàn vẹn file BAM/BAI, VCF/TBI, SnpEff, MultiQC và đối chiếu định dạng.
   - `tests/run_reproducibility_check.sh`: Thực hiện chạy 2 lần độc lập và đối chiếu nội dung biến thể (bỏ qua dòng timestamp header) để xác nhận tính tất định (deterministic).
   - `.github/workflows/ci.yml`: Tự động chạy kiểm thử trên GitHub Actions mỗi khi có commit hoặc Pull Request.

---

## 2. Hướng dẫn Chạy Kiểm thử trên Local

### Cách A — Windows (Docker Desktop, khuyên dùng cho sinh viên)
Mở PowerShell tại thư mục gốc dự án và chạy:

```powershell
.\scripts\run_in_docker.ps1
```

Script sẽ tự động:
1. Build Docker image `germline-nf-runner:1.0.0` (chỉ mất vài phút lần đầu, các lần sau dùng cache).
2. Mount thư mục dự án vào `/workspace` (tránh hoàn toàn lỗi đường dẫn có dấu cách hoặc dấu tiếng Việt trên Windows).
3. Chạy Nextflow với `-profile test,local` trên 3 mẫu kiểm thử.
4. Chạy bộ kiểm thử tự động `tests/verify_outputs.py` để xác minh đầu ra.

### Cách B — Linux / WSL2 / macOS (Nextflow + BioContainers Docker)
Đảm bảo đã cài Nextflow (`>=23.10`) và Docker:

```bash
bash scripts/run_local.sh docker
```

Hoặc chạy trực tiếp bằng lệnh Nextflow:

```bash
nextflow run main.nf -profile test,docker --outdir results
python3 tests/verify_outputs.py --outdir results --samplesheet assets/samplesheet_test.csv
```

### Cách C — Chạy lại từ cache (`-resume`)
Khi chỉnh sửa chỉ một bước cuối (ví dụ đổi ngưỡng lọc VCF hoặc cấu hình MultiQC), thêm `-resume` để Nextflow tái sử dụng toàn bộ kết quả cache của các bước trước:

```bash
nextflow run main.nf -profile test,docker --outdir results -resume
```

---

## 3. Quy trình Kiểm chứng Tái lập (Reproducibility Verification)

Để chứng minh với giảng viên rằng pipeline cho kết quả **nhất quán giữa hai lần chạy độc lập**:

```bash
# Bên trong Docker runner hoặc trên Linux/WSL2:
bash tests/run_reproducibility_check.sh
```

Kịch bản thực hiện:
1. Chạy lần 1 vào `results_run1` (thư mục `work_run1`).
2. Chạy lần 2 vào `results_run2` (thư mục `work_run2`, không dùng chung cache).
3. So sánh checksum SHA-256 của toàn bộ bản ghi biến thể (loại trừ dòng comment thời gian/command line của GATK/SnpEff) giữa `results_run1` và `results_run2` cho cả 3 mẫu.
4. Báo cáo `PASS` khi 100% bản ghi biến thể (CHROM, POS, REF, ALT, QUAL, FILTER, INFO, FORMAT, GT) trùng khớp tuyệt đối.

---

## 4. Quy trình Thêm Dữ liệu Thật Mới

Để chạy pipeline trên bộ mẫu mới (ví dụ 2–3 mẫu WGS/WES thực tế từ ENA/SRA hoặc máy giải trình tự cục bộ):

1. Tạo tệp CSV dựa trên `assets/samplesheet_template.csv`:
   ```csv
   sample,fastq_1,fastq_2,library,platform
   NA12878_sub,/path/to/R1.fastq.gz,/path/to/R2.fastq.gz,LIB1,ILLUMINA
   ```
2. Chạy pipeline với tham số chỉ định reference và chế độ SnpEff:
   - Dùng CSDL SnpEff xây từ GTF cục bộ:
     ```bash
     nextflow run main.nf -profile docker \
       --input my_samples.csv \
       --fasta /path/to/GRCh38.fa \
       --gtf /path/to/gencode.gtf \
       --snpeff_mode build \
       --snpeff_db GRCh38_custom \
       --outdir results_real
     ```
   - Hoặc dùng CSDL SnpEff chuẩn (`GRCh38.105`) đã tải sẵn / tải tự động:
     ```bash
     nextflow run main.nf -profile docker \
       --input my_samples.csv \
       --fasta /path/to/GRCh38.fa \
       --snpeff_mode download \
       --snpeff_db GRCh38.105 \
       --outdir results_real
     ```
