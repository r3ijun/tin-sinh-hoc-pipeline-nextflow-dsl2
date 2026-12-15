# Dashboard xem sẵn (để tập thuyết trình)

Bản chụp dashboard web từ các lần chạy pipeline thật. Mở được ngay **không cần Docker, Python hay chạy pipeline**.

| Bộ dữ liệu | Mở tệp này (nhấp đúp) |
|---|---|
| NA12878, 5 Mb `chr20`, đối chuẩn GIAB (dùng khi thuyết trình) | [`na12878/dashboard/index.html`](na12878/dashboard/index.html) |
| Bộ kiểm thử 3 mẫu `chr22` | [`test_3_mau/dashboard/index.html`](test_3_mau/dashboard/index.html) |

**Chạy được trong bản này:** tất cả các mục số liệu và biểu đồ, bảng tra cứu (lọc theo nhãn GIAB TP/FP/FN, tìm theo gen), chế độ tối. Với NA12878, các liên kết sang MultiQC, fastp, SnpEff và báo cáo thời gian của Nextflow cũng mở được.

**Không chạy được:** trình duyệt gen IGV. Để có IGV cần tệp BAM (hàng trăm MB) và máy chủ `web/serve.py`, nên bản này không kèm. Ảnh IGV dùng trong slide nằm ở [`docs/images/dashboard_igv.png`](../../docs/images/dashboard_igv.png). Với bộ test, các liên kết sang báo cáo phụ không mở được; xem [`examples/demo_results/`](../demo_results/) nếu cần.

**Gợi ý tập demo (slide 14):**
1. Mở `na12878/dashboard/index.html`.
2. Kéo xuống mục *Tra cứu*, đặt bộ lọc GIAB = **FP**: bảng còn 8 dòng.
3. Tìm dòng `chr20:10.153.762` (có thể gõ `10153762` vào ô tìm kiếm).

Đến bước bấm dòng thì bản này chỉ hiện thông báo, còn hôm thuyết trình bản đầy đủ sẽ mở IGV đúng vị trí đó.

**Bản đầy đủ** (có IGV) phải chạy pipeline trước:
- Bộ test: `nextflow run main.nf -profile test,docker --outdir results`, rồi `python web/serve.py --outdir results`.
- NA12878: chạy `scripts/prepare_giab_chr20.sh`, rồi `nextflow run main.nf -profile giab,docker --outdir results_giab`, rồi `python web/serve.py --outdir results_giab`.

Chi tiết các lệnh ở [README chính](../../README.md).
