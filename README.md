# bioinfo-germline-nf — Pipeline Gọi Biến Thể Dòng Mầm & Chú Giải (Nextflow DSL2)

> **Đồ án cuối kì học phần Nhập môn Tin sinh học — Nhóm 08 (Nguyễn Khắc Huy · Nguyễn Hữu An · Lê Thái Hùng Anh)**

Pipeline hoàn chỉnh theo chuẩn **Nextflow DSL2** thực hiện tự động toàn bộ quy trình từ tải dữ liệu thô (`FASTQ` + `Reference FASTA/GTF`) đến kiểm soát chất lượng, gióng hàng, thống kê BAM, gọi biến thể dòng mầm, chuẩn hóa/lọc VCF, chú giải chức năng và tổng hợp báo cáo tương tác.

## Tổng quan Luồng xử lý

```text
FETCH_REFERENCE / FETCH_FASTQ (SHA-256)
  ├── FastQC (Raw) ───────────────────────────────────────────────┐
  └── fastp (Adapter Trim & Q15) ──► FastQC (Trimmed) ────────────┤
        └── BWA-MEM (-K 100000000, @RG) + samtools sort/index     │
              └── GATK MarkDuplicates ────────────────────────────┼──► MultiQC
                    ├── samtools (flagstat/stats/idxstats/cov) ───┤     + Software
                    └── GATK HaplotypeCaller (ploidy=2)           │     Versions
                          └── bcftools norm (-m -any -f ref)      │
                                └── GATK VariantFiltration        │
                                      └── bcftools PASS + stats ──┤
                                            └── SnpEff Annotation ┘
                              (tùy chọn) rtg vcfeval vs GIAB ─────────────┘
```

## Cấu trúc Dự án

- [main.nf](main.nf) — Điểm khởi chạy chính Nextflow DSL2.
- [workflows/germline_variant_calling.nf](workflows/germline_variant_calling.nf) — Luồng điều phối 7 giai đoạn.
- [modules/local/](modules/local/) — 18 module độc lập (mỗi module xuất `versions.yml`).
- [conf/](conf/) — Cấu hình tài nguyên (`base.config`), BioContainers ghim phiên bản (`containers.config`), và cấu hình kiểm thử 3 mẫu (`test.config`).
- [docker/Dockerfile](docker/Dockerfile) — Container all-in-one (Nextflow + công cụ Bioconda ghim phiên bản) giúp chạy đồng nhất trên Windows/macOS/Linux.
- [web/](web/) — Dashboard web tĩnh từ thư mục kết quả (`build_dashboard.py`) và máy chủ cục bộ có HTTP Range cho trình duyệt gen IGV (`serve.py`).
- [examples/demo_dashboard/](examples/demo_dashboard/) — **Dashboard xem sẵn**, nhấp đúp là mở, không cần chạy pipeline (không có IGV).
- [tests/](tests/) — Kiểm thử tự động đầu ra (`verify_outputs.py`) và kiểm chứng tái lập 2 lần chạy độc lập (`run_reproducibility_check.sh`).
- [docs/PROJECT_FRAMEWORK_TEAM3.md](docs/PROJECT_FRAMEWORK_TEAM3.md) — Định hướng, khung làm việc & phân công nhóm 3 thành viên.
- [docs/REPRODUCIBILITY_GUIDE.md](docs/REPRODUCIBILITY_GUIDE.md) — Quy trình kiểm thử và đảm bảo tính tái lập.
- [report/BAO_CAO_CUOI_KI.md](report/BAO_CAO_CUOI_KI.md) & [report/BAO_CAO_CUOI_KI.tex](report/BAO_CAO_CUOI_KI.tex) — Báo cáo cuối kì (Markdown & LaTeX).
- [docs/BAO_CAO_CUOI_KI.pdf](docs/BAO_CAO_CUOI_KI.pdf) & [docs/DO_AN_CUOI_KI_slides.pdf](docs/DO_AN_CUOI_KI_slides.pdf) — **Bản PDF đã biên dịch** của báo cáo và slide (biên dịch lại khi sửa `.tex`).
- [slides/DO_AN_CUOI_KI_slides.tex](slides/DO_AN_CUOI_KI_slides.tex) & [slides/script.md](slides/script.md) — Slide thuyết trình Beamer (theme slide bài giảng) và kịch bản nói. Biên dịch bằng XeLaTeX.

## Chạy nhanh (Quick Start)

### 1. Trên Windows (Docker Desktop — khuyên dùng)
```powershell
.\scripts\run_in_docker.ps1
```

### 2. Trên Linux / WSL2 / macOS (Nextflow + Docker BioContainers)
```bash
bash scripts/run_local.sh docker
```

### 3. Kiểm chứng tính tái lập (2 lần chạy độc lập)
```bash
bash tests/run_reproducibility_check.sh test,local
```

### 4. Dữ liệu thật quy mô lớn hơn + benchmark GIAB (profile `giab`)

Mẫu **NA12878 (GIAB HG001)**, WGS Illumina NovaSeq ~30× của 1000 Genomes (NYGC), vùng **chr20:10–15 Mb**,
đối chiếu với bộ chuẩn vàng **GIAB HG001 NISTv4.2.1** bằng `rtg vcfeval` (Precision / Recall / F1 cho SNP và Indel).

```bash
# Bước 1 (một lần): trích vùng từ CRAM công khai trên EBI, tải tham chiếu chr20, GENCODE v44, truth GIAB
docker run --rm --user "$(id -u):$(id -g)" -e HOME=/tmp -v "$PWD:/workspace" -w /workspace germline-nf-runner:1.0.0 bash scripts/prepare_giab_chr20.sh
# Bước 2: chạy pipeline + benchmark
docker run --rm --user "$(id -u):$(id -g)" -e HOME=/tmp -v "$PWD:/workspace" -w /workspace germline-nf-runner:1.0.0 \
    nextflow run main.nf -profile giab,local --outdir results_giab
```
Đổi vùng bằng biến môi trường `GIAB_START` / `GIAB_END` ở bước 1. Lượt chạy nào cũng có thể bật benchmark bằng
`--truth_vcf <vcf.gz> --truth_bed <bed> --truth_sample <tên mẫu>`; kết quả nằm ở `<outdir>/benchmark/` và trong MultiQC.

### 5. Dashboard web

```bash
python web/build_dashboard.py --outdir results_giab \
    --dataset-info data/giab/dataset_info.json --intervals data/giab/calling_region.bed \
    --truth-vcf data/giab/truth_HG001_region.vcf.gz
python web/serve.py --outdir results_giab        # mở http://127.0.0.1:8000/dashboard/
```
Với bộ test: `python web/build_dashboard.py --outdir results` rồi `python web/serve.py --outdir results`.
Dashboard gồm: chỉ số tổng quan, QC & gióng hàng, thống kê biến thể và mật độ dọc vùng, tác động SnpEff,
bảng benchmark GIAB, bảng tra cứu biến thể (lọc theo gen / loại / tác động / TP-FP-FN) liên kết với trình duyệt gen
**IGV.js** (đọc BAM, VCF, bộ chuẩn), thời gian chạy theo tiến trình và phiên bản phần mềm. Chỉ cần Python 3 (thư viện
chuẩn); IGV.js tải từ CDN jsDelivr nên cần Internet.

Giao diện bám theo theme slide bài giảng MAT3390 (dải teal, thanh điều hướng dạng các bước, breadcrumb, hộp ghi chú vàng, có chế độ tối).
Thêm `--team "Nhóm 08: A · B · C"` để in tên nhóm ở trang bìa và chân trang.

![Tra cứu biến thể và IGV trên dashboard (NA12878, ca dương tính giả so với GIAB)](docs/images/dashboard_igv.png)

Ảnh toàn trang: [docs/images/dashboard_giab.png](docs/images/dashboard_giab.png).

## Kết quả Đầu ra Chính (`results/`)

| Thư mục | Nội dung |
| :--- | :--- |
| `results/reference/` | Reference FASTA/GTF, chỉ mục `.fai`, `.dict`, `bwa_index/`, CSDL `snpeff_db/`, SHA-256 |
| `results/qc/` | Báo cáo `FastQC` trước & sau lọc, `fastp` JSON/HTML |
| `results/alignment/` | BAM đã sắp xếp & đánh chỉ mục, BAM đánh dấu trùng lặp, thống kê `samtools` |
| `results/variants/` | VCF thô (`HaplotypeCaller`), chuẩn hóa (`bcftools norm`), gắn nhãn & `PASS`, `bcftools stats` |
| `results/annotation/snpeff/` | VCF chú giải `ANN`, báo cáo HTML/CSV và thống kê theo gen của `SnpEff` |
| `results/benchmark/` | (khi có `--truth_vcf`) Bảng Precision/Recall/F1 và thư mục `rtg vcfeval` cho VCF trước lọc (`all`) và sau lọc (`pass`) |
| `results/dashboard/` | Dashboard web sinh bởi `web/build_dashboard.py` |
| `results/multiqc/` | Báo cáo tổng hợp tương tác `multiqc_report.html` |
| `results/pipeline_info/` | `software_versions.yml`, `pipeline_provenance.json`, Nextflow `execution_report.html`, `execution_timeline.html`, `execution_trace.txt`, `pipeline_dag.html` |
