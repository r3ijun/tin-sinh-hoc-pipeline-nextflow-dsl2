# Kết quả Mẫu Chạy Thực Nghiệm (`examples/demo_results/`)

Thư mục này lưu giữ bản chụp nhẹ (snapshot) các tệp báo cáo tổng hợp được sinh từ lần chạy kiểm thử thực tế của `bioinfo-germline-nf v1.0.0` trên 3 mẫu dòng mầm người (`SAMPLE_01`, `SAMPLE_02`, `SAMPLE_03`, vùng GRCh38 `chr22` từ `nf-core/test-datasets`):

- `multiqc_report.html`: Báo cáo MultiQC tương tác tổng hợp 39 báo cáo QC/BAM/VCF/SnpEff và bảng phiên bản phần mềm.
- `software_versions.yml`: Bảng phiên bản công cụ thu thập tự động từ từng tiến trình Nextflow.
- `pipeline_provenance.json`: Hồ sơ truy xuất nguồn gốc kèm mã băm SHA-256 của toàn bộ tệp FASTA/GTF/FASTQ đầu vào.
- `summary_metrics.json`: Số liệu định lượng trích xuất tự động từ `fastp`, `samtools`, `MarkDuplicates`, `bcftools stats` và `SnpEff`.
- `execution_trace.txt`: Nhật ký thời gian chạy, CPU và bộ nhớ thực tế của toàn bộ tiến trình Nextflow.
- `pipeline_dag.html`: Sơ đồ DAG luồng xử lý Nextflow DSL2.

> Các tệp trung gian dung lượng lớn (`work/`, `results/alignment/*.bam`, `results/fastq/*`) được loại trừ khỏi Git theo `.gitignore` để giữ repository gọn nhẹ; có thể tái tạo đầy đủ bằng lệnh `.\scripts\run_in_docker.ps1` hoặc `bash scripts/run_local.sh docker`.
