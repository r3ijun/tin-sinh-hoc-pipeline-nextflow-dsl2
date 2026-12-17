# Kịch bản thuyết trình: Đồ án cuối kì (Nhóm 08)

**Slide:** `docs/DO_AN_CUOI_KI_slides.pdf`, gồm 17 slide tỉ lệ 16:9. File PDF có 19 trang vì hai slide hiện đáp án ở bước bấm thứ hai: slide 10 (hoạt động "Đoán xem") và slide 16 (Checkpoint). Muốn biên dịch lại: `xelatex DO_AN_CUOI_KI_slides.tex` (chạy 2 lần) trong thư mục `slides/`.
**Báo cáo:** `docs/BAO_CAO_CUOI_KI.pdf`. Dẫn chiếu trong file này có dạng **§mục, tr. số trang**, theo số trang in ở chân trang của báo cáo (trang bìa không đánh số). Nếu sửa báo cáo, cần kiểm tra lại số trang.

**Thời lượng:** khoảng 12 phút (mỗi người khoảng 4 phút), cộng 3 phút hỏi đáp.

| Phần | Người nói | MSSV | Slide | Nội dung | Thời lượng |
|---|---|---|---|---|---|
| 1 | Lê Thái Hùng Anh | 23001494 | 1–6 | Câu hỏi, sáu câu hỏi kiểm soát, dữ liệu, kiến trúc | ~4 phút |
| 2 | Nguyễn Hữu An | 23001493 | 7–11 | Quyết định kỹ thuật, kiểm chứng tầng 1, NA12878, đối chuẩn GIAB | ~4 phút |
| 3 | Nguyễn Khắc Huy | 23001525 | 12–17 | Lọc cứng, phân tích lỗi, dashboard, giới hạn, checkpoint, tổng kết | ~4 phút |

Chân mỗi slide ghi tên người đang trình bày. Muốn đổi thứ tự người nói, sửa ba lệnh `\speaker{...}` trong file `.tex`, sửa dải "Phần 1/2/3" ở slide 2 và bảng 3 trong báo cáo (§1.6, Bảng 3, tr. 10).

**Cách đọc file này:** mỗi slide có ba phần:
- **Ý chính:** những điều bắt buộc phải nói được.
- **Kiến thức cần ôn:** tóm tắt kèm chỗ đọc trong báo cáo, để trả lời được khi cô hỏi sâu.
- **Script:** lời nói gợi ý. Không cần thuộc từng chữ, chỉ cần nói đủ các ý chính.

---

# PHẦN 1 · Lê Thái Hùng Anh (slide 1–6, ~4 phút)

## Slide 1 · Trang bìa (15 giây)

**Ý chính**
- Chào cô và các bạn, giới thiệu nhóm 08 với ba thành viên.
- Nêu tên đề tài.
- Nêu mạch câu chuyện: Reads → Mapping → Biến thể → **Đối chuẩn**.

**Kiến thức cần ôn**
- **Gọi biến thể dòng mầm (germline):** tìm SNP/Indel mà cá thể mang từ lúc sinh ra, có mặt ở mọi tế bào. Khác với biến thể soma (somatic), ví dụ đột biến chỉ có trong khối u. Vì vậy, với người, kiểu gen kỳ vọng là 0/0, 0/1 hoặc 1/1 (lưỡng bội, `--sample-ploidy 2`). Xem §1.1, tr. 7 và §3.2, tr. 16.
- **Nextflow DSL2:** ngôn ngữ điều phối pipeline. Mỗi bước là một `process`; dữ liệu chảy giữa các bước qua `channel`; các bước được gom thành `workflow` và tái sử dụng được. Xem §2.8, tr. 15.

**Script**
> "Em chào cô và các bạn. Nhóm 08 gồm em, Hùng Anh, bạn Hữu An và bạn Khắc Huy, xin trình bày đồ án: *Pipeline gọi biến thể dòng mầm bằng Nextflow DSL2*. Khung bên phải là toàn bộ câu chuyện hôm nay: đọc mảnh, ghép, tìm khác biệt, như ở Bài 12. Ô cuối màu vàng là phần nhóm làm thêm: **kiểm chứng xem kết quả có đúng không**."

## Slide 2 · Nội dung chính (25 giây)

**Ý chính**
- Năm phần: câu hỏi và dữ liệu → kiến trúc → kiểm chứng kỹ thuật → dữ liệu thật và GIAB → dashboard và tổng kết.
- Dòng dưới cùng ghi ba phần và người nói.

**Kiến thức cần ôn**
- Quy trình "Reads → Mapping → Biến thể" của Bài 12 là bộ khung của pipeline. Đồ án biến nó thành phần mềm chạy bằng một lệnh. Xem §1.4 (Mục tiêu), tr. 8.
- Bốn mục tiêu của đồ án: xây pipeline; kiểm chứng kỹ thuật và tái lập; đo độ chính xác sinh học; trình bày kết quả. Xem §1.4, tr. 8.

**Script**
> "Bài trình bày có năm phần. Em nói phần câu hỏi, dữ liệu và kiến trúc. Bạn An nói phần kiểm chứng và đối chuẩn. Bạn Khắc Huy nói phần diễn giải, dashboard và tổng kết. Ở Bài 12, lớp mình đã đi qua quy trình *Reads, Mapping, Biến thể*. Nhóm dựng lại quy trình đó thành một phần mềm hoàn chỉnh, rồi hỏi tiếp một câu: **kết quả có đúng không?**"

## Slide 3 · Pipeline chạy xong. Biến thể có đúng không? (40 giây)

**Ý chính**
- Pipeline chạy không lỗi mới chứng minh được nó **chạy**, chưa chứng minh được nó **đúng**.
- Muốn chấm điểm thì cần một mẫu **đã có đáp án**.
- Có hai tầng kiểm chứng:
  - **Kỹ thuật:** chạy trọn từ đầu đến cuối, chạy lại ra đúng từng byte.
  - **Sinh học:** so với GIAB để đếm TP, FP, FN.

**Kiến thức cần ôn**
- **GIAB (Genome in a Bottle):** dự án của NIST, công bố bộ biến thể "chuẩn vàng" cho một số mẫu người (HG001 = NA12878, HG002…). Bộ chuẩn được lập bằng nhiều công nghệ giải trình tự và nhiều pipeline khác nhau, và chỉ cam kết đúng trong **vùng tin cậy cao**. Xem §2.7, tr. 14 và §4.3.1, tr. 23.
- **GA4GH:** tổ chức đưa ra khuyến nghị chuẩn về cách so sánh kết quả với GIAB (Krusche et al., 2019). Xem §2.7, tr. 14.
- **TP / FP / FN:**
  - TP: gọi ra và có trong đáp án.
  - FP: gọi ra nhưng không có trong đáp án (gọi thừa).
  - FN: có trong đáp án nhưng không gọi ra (bỏ sót).
  - Xem §2.7, tr. 14.

**Script**
> "Câu hỏi mở đầu của nhóm là: *pipeline chạy xong rồi, vậy biến thể có đúng không?* Một pipeline chạy không lỗi mới chứng minh được nó **chạy**, chưa chứng minh được nó **đúng**. Bộ dữ liệu kiểm thử nhỏ không có đáp án, nên muốn chấm điểm từng biến thể thì phải dùng một mẫu mà đáp án đã biết trước. Vì vậy nhóm kiểm chứng ở hai tầng. Tầng một là kỹ thuật: pipeline có chạy trọn không, và chạy lại có ra đúng từng byte không. Tầng hai là sinh học: so với bộ chuẩn vàng GIAB thì bao nhiêu biến thể đúng, bao nhiêu thừa, bao nhiêu sót."

## Slide 4 · Sáu câu hỏi kiểm soát (40 giây)

**Ý chính**
- Nhóm dùng đúng khung sáu câu hỏi của học phần.
- **Câu 4:** chọn mapping chứ không lắp ráp de novo, vì đã có hệ gen tham chiếu GRCh38.
- **Câu 6:** nói trước giới hạn: 1 mẫu, 5 Mb, lọc cứng.

**Kiến thức cần ôn**
- Bảng sáu câu hỏi đầy đủ: §1.3, Bảng 1, tr. 8.
- **Mapping hay de novo:** khi đã có hệ gen tham chiếu chất lượng cao thì gióng read vào tham chiếu (mapping) rẻ và chính xác hơn. Lắp ráp de novo dùng cho loài chưa có tham chiếu hoặc khi tìm biến thể cấu trúc lớn (kiến thức Bài 12; §2.3, tr. 12).
- **BWA-MEM:** tìm hạt giống (seed) là các đoạn khớp tối đa (SMEM) nhờ chỉ mục FM-index/BWT, rồi mở rộng bằng Smith–Waterman có giới hạn băng. Thuật toán chịu được read dài và read bị cắt mềm (soft-clip). Xem §2.3, tr. 12.
- **HaplotypeCaller:**
  1. Tìm "vùng hoạt động" có dấu hiệu khác tham chiếu.
  2. Lắp ráp lại cục bộ các haplotype ứng viên bằng đồ thị De Bruijn.
  3. Tính xác suất mỗi read thuộc mỗi haplotype bằng PairHMM.
  4. Suy ra kiểu gen theo Bayes.
  - Nhờ lắp ráp lại, thuật toán gọi Indel tốt hơn cách đếm từng cột pileup. Xem §2.4, tr. 12.

**Script**
> "Để không đi lạc, nhóm dùng lại sáu câu hỏi kiểm soát của học phần. Câu hỏi là: mẫu mang những SNP và Indel nào so với GRCh38. Dữ liệu là read Illumina paired-end. Chất lượng được kiểm tra bằng FastQC, fastp, tỉ lệ ánh xạ, trùng lặp và MAPQ. Em nhấn câu bốn: nhóm chọn **mapping** bằng BWA-MEM chứ không lắp ráp de novo, vì người đã có hệ gen tham chiếu. Sau đó HaplotypeCaller lắp ráp lại cục bộ theo haplotype để gọi biến thể. Kết quả là VCF có QUAL, độ sâu, kiểu gen, cùng điểm F1 so với GIAB. Ở câu sáu, nhóm nói trước giới hạn: chỉ một mẫu, 5 Mb, và dùng lọc cứng."

## Slide 5 · Hai bộ dữ liệu, hai mục đích (50 giây)

**Ý chính**
- **Bộ test** (nf-core): 3 mẫu, tham chiếu là đoạn 40 kb của `chr22`. Chạy nhanh, dùng trong CI, nhưng **không có đáp án**.
- **NA12878** (GIAB HG001): 1000 Genomes, NovaSeq 2×150 nt, khoảng 30×. Nhóm lấy 5 Mb `chr20` với 595.646 cặp đọc, chú giải bằng GENCODE v44 và **có đáp án** GIAB v4.2.1.
- **Hộp vàng:** không tải cả tệp CRAM; dùng chỉ mục `.crai` để đọc từ xa đúng 5 Mb, rồi đổi về FASTQ.

**Kiến thức cần ôn**
- Dữ liệu bộ test: §4.2.1, tr. 20.
- Bảng dữ liệu NA12878: §4.3.1, Bảng 8, tr. 23.
  - Vùng `chr20:10.000.001–15.000.000`.
  - Bộ chuẩn có 7.318 biến thể trong vùng; 4,86 Mb thuộc vùng tin cậy cao.
  - Cửa sổ đánh giá bỏ 2 kb ở mỗi đầu.
- **CRAM và `.crai`:** CRAM là BAM nén theo tham chiếu, chỉ lưu phần khác tham chiếu nên nhỏ hơn BAM nhiều. `.crai` là chỉ mục cho phép `samtools` nhảy thẳng đến một vùng qua HTTP mà không tải cả tệp. Phải dùng đúng tham chiếu; nhóm kiểm tra MD5 của tham chiếu khớp trường `M5` trong header CRAM. Xem §2.1, tr. 11 và §3.3, tr. 18.
- **Vì sao đổi lại thành FASTQ:** để pipeline chạy lại từ read thô (QC → gióng hàng → gọi biến thể), giống hệt một mẫu mới, chứ không dùng lại BAM đã gióng sẵn của 1000 Genomes. Xem §3.3, tr. 18.
- **Tái lập dữ liệu:** script `scripts/prepare_giab_chr20.sh` ghi SHA-256 của từng tệp vào `dataset_info.json`. Xem §3.3, tr. 18.

**Script**
> "Nhóm dùng hai bộ dữ liệu cho hai mục đích. Bộ thứ nhất là bộ kiểm thử của nf-core: ba mẫu người, tham chiếu chỉ là một đoạn 40 kb của nhiễm sắc thể 22. Bộ này chạy rất nhanh nên dùng cho CI, nhưng **không có đáp án**, nên chỉ kiểm chứng được mặt kỹ thuật. Bộ thứ hai là dữ liệu thật: mẫu NA12878, chính là mẫu chuẩn HG001 của GIAB, giải trình tự NovaSeq khoảng 30×. Nhóm lấy vùng 5 Mb trên nhiễm sắc thể 20, gần 600 nghìn cặp đọc, và bộ này **có đáp án**. Điểm đáng chú ý là cách lấy dữ liệu: tệp CRAM gốc nặng hàng chục GB, nhưng nhờ chỉ mục `.crai`, nhóm chỉ đọc từ xa đúng 5 Mb cần dùng, rồi đổi về FASTQ để pipeline chạy lại từ read thô."

## Slide 6 · Kiến trúc pipeline Nextflow DSL2 (60 giây + câu chuyển)

**Ý chính**
- Sáu bước chính: tải + SHA-256 → QC → BAM → VCF → PASS → ANN, rồi MultiQC.
- Nhánh xanh dương chuẩn bị tham chiếu chạy **song song** với nhánh mẫu.
- Ô đỏ nét đứt là bước **06c BENCH** (`rtg vcfeval`), chỉ bật trong profile `giab`.
- Chạy bằng **một lệnh**; có 4 cấu hình chạy.

**Kiến thức cần ôn**
- Sơ đồ DAG đầy đủ: §3.1, Hình 1, tr. 16–17. Lệnh chạy: §3.6, tr. 19.
- Bảng phân công mô-đun (18 mô-đun trong `modules/local/`): §1.6, Bảng 2, tr. 9.
- **Vai trò từng bước:**
  - `FASTQC` / `fastp`: đánh giá chất lượng; cắt adapter và đuôi chất lượng thấp.
  - `BWA_MEM`: gióng hàng.
  - `GATK_MARKDUPLICATES`: đánh dấu read trùng do PCR hoặc do quang học, để một mảnh DNA không bị đếm nhiều lần.
  - `SAMTOOLS_STATS`: thống kê ánh xạ.
  - `HaplotypeCaller`: gọi biến thể.
  - `bcftools norm` + `VariantFiltration`: chuẩn hóa và lọc.
  - `SnpEff`: chú giải.
  - `MultiQC`: gom báo cáo.
- **Container:** mỗi bước chạy trong image Docker hoặc Singularity đã ghim phiên bản, nên máy nào cũng chạy cùng phần mềm. Bảng phiên bản: §4.1, Bảng 4, tr. 20.
- **Profile:** `test`, `giab` chọn dữ liệu; `docker`, `singularity`, `conda`, `local` chọn môi trường chạy.
- Nextflow có `-resume`: chạy lại chỉ làm những bước có đầu vào thay đổi.

**Script**
> "Đây là kiến trúc pipeline. Mỗi ô là một mô-đun Nextflow chạy trong container đã ghim phiên bản, và các mẫu chạy song song. Đi từ trái sang phải: tải dữ liệu và kiểm mã băm SHA-256, kiểm tra chất lượng bằng FastQC và fastp, gióng hàng bằng BWA-MEM rồi đánh dấu read trùng, gọi biến thể bằng HaplotypeCaller, chuẩn hóa và lọc cứng, rồi chú giải bằng SnpEff. Cuối cùng mọi thứ được gom vào báo cáo MultiQC. Nhánh xanh dương phía dưới chuẩn bị tham chiếu (FASTA, chỉ mục BWA, cơ sở dữ liệu SnpEff) và chạy song song với nhánh mẫu. Ô đỏ nét đứt là bước nhóm thêm vào: đối chuẩn bằng `rtg vcfeval`, chỉ bật khi chạy profile `giab`. Toàn bộ pipeline chạy bằng **một lệnh**."
>
> **Câu chuyển:** "Kiến trúc là vậy. Tiếp theo, bạn An sẽ trình bày các quyết định kỹ thuật và cách nhóm kiểm chứng pipeline."

---

# PHẦN 2 · Nguyễn Hữu An (slide 7–11, ~4 phút)

## Slide 7 · Bốn quyết định kỹ thuật đáng chú ý (55 giây)

**Ý chính**
1. **Gióng hàng tất định** (`bwa mem -K 100000000`): kết quả không đổi theo số luồng CPU.
2. **Chuẩn hóa trước khi lọc** (`bcftools norm -m -any`): tách đa alen, căn trái Indel.
3. **Lọc cứng theo GATK:** ngưỡng riêng cho SNP và cho Indel.
4. **Truy xuất nguồn gốc:** mỗi mô-đun ghi `versions.yml`; pipeline gộp lại thành `provenance.json`.
- Hộp vàng: quyết định số 3 sẽ quay lại ở phần kết quả.

**Kiến thức cần ôn**
- Danh sách quyết định: §3.2, tr. 16–17.
- **`-K`:** mặc định BWA chia read thành lô theo số luồng, mà thống kê insert size lại ước lượng theo lô, nên số luồng khác nhau cho kết quả hơi khác nhau. Cố định `-K` (số base mỗi lô) thì kết quả tất định.
- **Chuẩn hóa:** cùng một Indel trong vùng lặp có thể viết ở nhiều vị trí. *Căn trái* chọn một cách viết duy nhất. `-m -any` tách một dòng đa alen (`A→C,T`) thành nhiều dòng hai alen, để mỗi dòng một biến thể, dễ đếm và dễ so sánh.
- **Ý nghĩa các ngưỡng lọc:**
  - `QD`: QUAL chia cho độ sâu của read mang alen thay thế; thấp nghĩa là bằng chứng yếu so với độ sâu.
  - `FS` (Fisher Strand) và `SOR` (Strand Odds Ratio): đo **lệch mạch**, tức alen thay thế chỉ thấy trên một mạch DNA. Đây là dấu hiệu lỗi kỹ thuật.
  - `MQ`: chất lượng ánh xạ trung bình (RMS); thấp nghĩa là read có thể đến từ vùng lặp khác.
  - `DP`: độ sâu.
  - Ngưỡng SNP: `QD<2`, `QUAL<30`, `SOR>3`, `FS>60`, `MQ<40`, `DP<5`.
  - Ngưỡng Indel: `QD<2`, `QUAL<30`, `FS>200`, `DP<5`.
  - Xem §2.5, tr. 13.
- **`HIGH` / `MODERATE`** là phân loại mức tác động của SnpEff (ví dụ missense là MODERATE, splice donor là HIGH). Xem §2.6, tr. 14.

**Script**
> "Em xin trình bày tiếp bốn quyết định kỹ thuật. Thứ nhất, gióng hàng **tất định**: BWA-MEM ước lượng một số thống kê theo từng lô read, nên chạy 4 luồng hay 16 luồng có thể ra BAM khác nhau. Cố định kích thước lô bằng `-K` thì kết quả luôn giống nhau. Thứ hai, **chuẩn hóa trước khi lọc**: tách các vị trí đa alen và căn trái Indel, để mỗi dòng VCF chỉ là một biến thể và có một cách viết duy nhất, nhờ vậy mới so được với đáp án. Thứ ba, **lọc cứng** theo ngưỡng khuyến nghị của GATK: QD, QUAL, độ lệch mạch SOR và FS, chất lượng ánh xạ MQ, độ sâu DP. Các bạn nhớ giúp em quyết định số ba này, nó sẽ quay lại ở phần kết quả. Thứ tư, **truy xuất nguồn gốc**: mỗi bước ghi lại phiên bản phần mềm, và pipeline gộp chúng cùng mã băm đầu vào thành một tệp provenance."

## Slide 8 · Tầng 1: chạy đúng và chạy lại ra y hệt (50 giây)

**Ý chính**
- **96/96** tiêu chí kiểm thử tự động đạt.
- **SHA-256 trùng 100%** giữa hai lần chạy sạch. Kết quả cũng trùng khi chạy trên máy Windows của thành viên khác.
- **CI xanh** ở mỗi Pull Request.
- Bảng: hai mẫu chỉ ánh xạ được 1,9%; dòng chú thích dưới bảng giải thích lý do.

**Kiến thức cần ôn**
- Kiểm thử, tái lập, CI và mã băm từng mẫu: §3.4, tr. 18 và §4.2.4, tr. 22.
- `tests/verify_outputs.py` kiểm tra tệp đầu ra, số bản ghi, định dạng và phiên bản.
- **Cách so SHA-256:** bỏ các dòng `##` chứa thời gian chạy trong VCF trước khi băm. Nếu không bỏ, mỗi lần chạy sẽ khác nhau dù dữ liệu giống hệt.
- **CI (GitHub Actions):**
  - Mỗi PR đều dựng image Docker, chạy pipeline và chạy bộ kiểm thử.
  - Lỗi CI cũ là `history.lock`: container không ghi được vào thư mục mount. Lỗi được sửa bằng cách chạy container với UID của runner.
- **Số liệu bộ test:** §4.2.2, Bảng 5, tr. 21.
  - Hai mẫu đầu ánh xạ 1,90% và 1,84%, độ sâu 9,6×.
  - SAMPLE_03 ánh xạ 96,48%, độ sâu 489×.
  - Số biến thể PASS lần lượt là 15, 13, 365 (§4.2.3, Bảng 6, tr. 22).
  - Lý do ánh xạ thấp: read của hai mẫu đầu lấy từ vùng rộng hơn đoạn tham chiếu 40 kb, nên phần lớn read không có chỗ để gióng.

**Script**
> "Tầng một là kiểm chứng kỹ thuật, với ba con số. Một: bộ kiểm thử tự động đạt **96 trên 96** tiêu chí, gồm tệp đầu ra, số bản ghi, định dạng và phiên bản. Hai: chạy sạch hai lần độc lập, mã băm SHA-256 của các VCF trùng **100%**, kể cả khi chạy lại trên máy Windows của thành viên khác. Ba: **CI** trên GitHub Actions chạy toàn bộ pipeline ở mỗi Pull Request. Ở bảng dưới, hai mẫu đầu chỉ ánh xạ được khoảng 1,9%. Lúc đầu nhóm cũng nghi là lỗi, nhưng kiểm tra lại thì thấy read được lấy từ vùng rộng hơn đoạn tham chiếu 40 kb. Đây là đặc điểm của dữ liệu, không phải lỗi pipeline."

## Slide 9 · NA12878: dữ liệu thật chất lượng cao (40 giây)

**Ý chính**
- Bảng chất lượng bên trái, năm dòng:
  - 595.646 cặp đọc;
  - Q30 đạt 97,5%;
  - 99,98% read ánh xạ được;
  - độ sâu 35,5×;
  - trùng lặp 10,8%.
- 8.185 bản ghi PASS (6.438 SNP, 1.710 Indel). **Ts/Tv = 2,05** là dấu hiệu tập SNP ít nhiễu.
- Có 9 biến thể tác động HIGH hoặc MODERATE, và **cả 9 đều là biến thể thật** theo GIAB.

**Kiến thức cần ôn**
- Chất lượng đọc và gióng hàng: §4.3.2, tr. 23.
  - Q30: 97,39% trước lọc, 97,53% sau lọc.
  - fastp giữ lại 99,58% số đọc.
  - 99,92% read ghép cặp đúng.
  - MAPQ trung bình 59,8; insert size trung bình 440 bp.
- Biến thể và chú giải: §4.3.3, tr. 23.
  - Trước lọc có 8.254 bản ghi (6.503 SNP, 1.714 Indel, 37 alen `*`), Ts/Tv 2,03.
- **Q30:** tỉ lệ base có xác suất sai ≤ 1/1000 (Phred 30). Xem §2.1, tr. 11.
- **Ts/Tv:** transition (A↔G, C↔T) chia cho transversion. Xem §2.5, tr. 13.
  - Lỗi ngẫu nhiên cho Ts/Tv ≈ 0,5, vì có 2 kiểu transition và 4 kiểu transversion.
  - Hệ gen người toàn bộ có Ts/Tv khoảng 2,0–2,1; vùng exome khoảng 3.
  - Ts/Tv gần 2 nghĩa là tập SNP ít lẫn lỗi.
- **Alen `*`:** ký hiệu "bị một mất đoạn phía trên che mất". Alen này xuất hiện khi tách các vị trí đa alen, nên số SNP cộng số Indel không bằng tổng số bản ghi (chú thích dưới Bảng 6, §4.2.3, tr. 22).
- **Gen có biến thể HIGH/MODERATE:**
  - HIGH: `splice_donor` trong *LINC01722*.
  - MODERATE (missense): *ANKEF1*, *SLX4IP*, *SPTLC3*, *ESF1*, *SEL1L2*, *FLRT3*.

**Script**
> "Sang dữ liệu thật NA12878. Chất lượng rất cao: gần 600 nghìn cặp đọc, 97,5% base đạt Q30, gần như 100% read ánh xạ được, độ sâu trung bình 35,5×, khớp với mức khoảng 30× mà 1000 Genomes công bố. Pipeline gọi được hơn 8 nghìn biến thể PASS. Một dấu hiệu gián tiếp là tỉ số transition trên transversion bằng 2,05, đúng khoảng 2,0 đến 2,1 thường gặp ở người; nếu lẫn nhiều lỗi ngẫu nhiên, tỉ số này sẽ tụt về gần 0,5. SnpEff tìm ra một biến thể tác động HIGH và tám biến thể MODERATE, và cả chín đều được GIAB xác nhận là biến thể thật. Nhưng một dấu hiệu gián tiếp thì chưa đủ, nên nhóm chấm điểm trực tiếp."

## Slide 10 · Chấm điểm bằng bộ chuẩn vàng GIAB (60 giây)

**Ý chính**
- Sơ đồ Venn: TP là phần giao; FN là có trong đáp án nhưng không gọi ra; FP là gọi ra nhưng không có trong đáp án.
- **Precision** trả lời "gọi ra có đúng không"; **Recall** trả lời "có bỏ sót không"; **F1** là trung bình điều hòa của hai số này.
- `rtg vcfeval` so theo **haplotype**: cùng một Indel viết hai cách vẫn tính là khớp.
- Chỉ chấm trong **vùng tin cậy cao**.
- **Hoạt động "Đoán xem"** (bảng bên phải): hỏi lớp 4 vị trí là đúng, thừa hay sót, rồi bấm để hiện đáp án: A là TP, B là FP, C là FN, D là FP + FN (có biến thể thật nhưng sai kiểu gen).
- Bước tự kiểm tra (lấy chính VCF làm đáp án ra 100%) không có trên slide; nói thêm nếu còn thời gian.

**Kiến thức cần ôn**
- Phương pháp và công thức: §2.7, tr. 14. Điểm tinh tế:
  - `TP_call` đếm theo VCF của pipeline, còn `TP_truth` đếm theo bộ chuẩn.
  - Hai số có thể lệch nhẹ khi một biến thể được biểu diễn bằng số dòng khác nhau ở hai phía.
  - Vì vậy Precision dùng `TP_call`, còn Recall dùng `TP_truth`.
- **So theo haplotype:** vcfeval áp các biến thể lên trình tự tham chiếu để tạo haplotype, rồi so trình tự kết quả chứ không so chuỗi ký tự trong VCF. Hai cách viết khác nhau nhưng cho cùng trình tự thì vẫn tính là khớp.
- **So cả kiểu gen:** gọi `0/1` trong khi đáp án là `1/1` thì bị tính là sai. Xem câu hỏi 2 ở slide Checkpoint.
- **Vùng tin cậy cao:** 4,86 Mb trong cửa sổ đánh giá. Bỏ 2 kb ở mỗi đầu vì read ở rìa bị cắt cụt khi trích vùng. Xem §4.3.1, Bảng 8, tr. 23.
- **Tự kiểm tra:** chạy vcfeval với VCF PASS của SAMPLE_03 làm cả "đáp án" lẫn "kết quả" thì ra P = R = F1 = 100%, chứng tỏ bước chấm không tự sinh lỗi. Xem §4.3.4, tr. 24.

**Script**
> "Đây là cách nhóm chấm điểm. Vòng xanh dương là đáp án của GIAB, vòng xanh lá là những gì pipeline gọi ra. Phần giao là TP, gọi đúng. Phần chỉ có trong pipeline là FP, gọi thừa. Phần chỉ có trong đáp án là FN, bỏ sót. Precision trả lời câu *gọi ra có đúng không*, Recall trả lời câu *có bỏ sót không*, còn F1 gộp hai số đó lại. Công cụ chấm là `rtg vcfeval`, theo chuẩn GA4GH. Nó so theo **haplotype**: cùng một Indel trong vùng lặp có thể viết ở hai vị trí khác nhau, nếu so từng dòng thì bị tính sai, còn vcfeval dựng lại trình tự nên vẫn tính là khớp. Nhóm chỉ chấm trong vùng mà GIAB tin cậy cao. Giờ mời cả lớp thử chấm bốn vị trí bên phải: vị trí nào là đúng, thừa hay sót?"
>
> *(Chờ lớp trả lời khoảng 10 giây, rồi bấm để hiện đáp án.)*
>
> "A là TP. B là FP vì đáp án không có. C là FN vì pipeline bỏ sót. Còn D đáng chú ý nhất: vị trí đó có biến thể thật, nhưng pipeline gọi sai kiểu gen nên bị tính cả FP lẫn FN. Lát nữa bạn Khắc Huy sẽ cho thấy một nửa số lỗi của pipeline thuộc đúng kiểu D này."

## Slide 11 · Tầng 2: hơn 99% biến thể được gọi đúng (50 giây + câu chuyển)

**Ý chính**
- F1 sau lọc đạt **99,45% với SNP** và **99,35% với Indel**.
- Precision SNP là 99,95%, Recall SNP là 98,96%.
- Bảng so sánh trước lọc và sau lọc.
- **Hộp vàng:** F1 của SNP **giảm** sau khi lọc (99,65% → 99,45%). Câu hỏi để ngỏ: bộ lọc đang làm hại?

**Kiến thức cần ôn**
- Bảng kết quả: §4.3.4, Bảng 9, tr. 24.
  - Bộ chuẩn có 6.077 SNP và 981 Indel.
  - SNP trước lọc: TP 6.051, FP 16, FN 26.
  - SNP sau lọc: TP 6.014, FP 3, FN 63.
  - Indel không đổi giữa hai mức: TP 973, FP 5, FN 8.
- **Tự tính lại để trả lời khi bị hỏi:** Precision SNP sau lọc = 6.014 / (6.014 + 3) = 99,95%; Recall = 6.014 / (6.014 + 63) = 98,96%.
- **Mức 99% có bất thường không:** không. Kết quả tương đương mức thường được báo cáo cho pipeline GATK ở độ phủ khoảng 30×, và đây chỉ là vùng tin cậy cao, tức phần "dễ" của hệ gen. Xem §4.3.4, tr. 24 và §5.2, tr. 28.

**Script**
> "Và đây là kết quả tầng hai. Sau khi lọc, F1 đạt **99,45%** với SNP và **99,35%** với Indel. Precision của SNP là 99,95%: trong hơn sáu nghìn SNP gọi ra chỉ có 3 cái sai. Recall là 98,96%, tức còn sót 63 SNP. Nhưng các bạn để ý hộp vàng: F1 của SNP **trước khi lọc** là 99,65%, cao hơn **sau khi lọc**. Tức là bước lọc, vốn để làm sạch kết quả, lại làm điểm tổng thể đi xuống."
>
> **Câu chuyển:** "Vậy bộ lọc đã làm gì? Bạn Khắc Huy sẽ phân tích tiếp phần này."

---

# PHẦN 3 · Nguyễn Khắc Huy (slide 12–17, ~4 phút)

## Slide 12 · Lọc cứng: được gì, mất gì? (60 giây)

**Ý chính**
- Mỗi nhãn lọc có hai thanh: **đỏ** là số TP bị mất, **teal** là số FP được loại.
- Ngưỡng gây hại nhiều nhất là **`SOR > 3`**: loại 25 SNP đúng nhưng chỉ bỏ được 8 SNP sai.
- Lý do: ngưỡng GATK là "mặc định an toàn" cho mọi loại dữ liệu, nên quá chặt với NovaSeq PCR-free độ phủ cao.
- **Thông điệp:** ngưỡng lọc là lựa chọn đánh đổi Precision ↔ Recall; có bộ chuẩn vàng mới **đo** được cái giá của lựa chọn đó.

**Kiến thức cần ôn**
- Phân tích lọc cứng và bảng theo từng nhãn: §4.3.5, Bảng 10, tr. 24.

  | Nhãn lọc | SNP đúng bị mất | SNP sai được loại |
  |---|---|---|
  | `HighSOR` | 23 | 7 |
  | `LowMQ` | 9 | 3 |
  | `HighSOR;LowMQ` | 2 | 1 |
  | `LowQD` | 2 | 2 |
  | `LowMQ;LowQD` | 1 | 0 |
  | **Tổng** | **37** | **13** |

  - Trên slide, mỗi nhãn được cộng cả các tổ hợp có chứa nó: SOR = 23 + 2 = **25 / 8**; MQ = 9 + 2 + 1 = 12 / 4; QD = 2 + 1 = 3 / 2.
  - Vì một biến thể có thể mang nhiều nhãn, tổng của ba thanh lớn hơn 37 / 13.
- **Kiểm tra chéo với Bảng 9:** FP từ 16 xuống 3 (loại được 13); TP từ 6.051 xuống 6.014 (mất 37). Kết quả: Precision tăng, Recall giảm, F1 giảm. Indel không đổi.
- **SOR:** đo xem alen thay thế có bị dồn về một mạch DNA không, so với alen tham chiếu. SOR được thiết kế để ít bị phóng đại ở độ sâu cao hơn FS. Ngưỡng 3 là mặc định chung; dữ liệu chất lượng cao có thể nới ngưỡng **có căn cứ**, tức là dùng chính bộ chuẩn để chọn. Xem §2.5, tr. 13 và §5.3, tr. 28.
- **PCR-free:** thư viện không khuếch đại PCR nên ít lỗi do PCR. Cũng vì vậy mà các ngưỡng thiết kế cho dữ liệu nhiều nhiễu trở nên quá chặt.

**Script**
> "Em xin trình bày tiếp phần diễn giải. Câu hỏi bạn An để lại là: bộ lọc đã làm gì? Biểu đồ này tách theo từng tiêu chí lọc. Thanh đỏ là số SNP đúng bị loại oan, thanh xanh là số SNP sai được loại đúng. Thanh đỏ dài nhất thuộc về `SOR > 3`, tiêu chí đo độ lệch mạch: nó loại **25 SNP đúng** nhưng chỉ bỏ được **8 SNP sai**. Lý do là ngưỡng của GATK được chọn để an toàn cho mọi loại dữ liệu, nên với dữ liệu NovaSeq chất lượng cao, độ phủ cao như thế này thì quá chặt. Thông điệp nhóm muốn nhấn là: ngưỡng lọc không phải sự thật sinh học, mà là một **lựa chọn đánh đổi** giữa Precision và Recall. Chỉ khi có bộ chuẩn vàng, ta mới đo được cái giá của lựa chọn đó."

## Slide 13 · 8 dương tính giả: soát từng ca trên IGV (60 giây)

**Ý chính**
- **4/8 là biến thể thật nhưng sai kiểu gen:** gọi `0/1` thay vì `1/1` hoặc ngược lại, hoặc vị trí đa alen `1/2` chỉ gọi được một alen.
- **6/8 nằm trong vùng lặp ngắn hoặc độ phức tạp thấp:** poly-A, poly-T, `(AAAG)n`, cụm giàu C. Đây đúng các nguồn sai số đã học ở Bài 12.
- Hai nhóm chồng lấn nhau: 3 ca thuộc cả hai.
- 63 SNP bị sót = 26 không được gọi + **37 do bộ lọc**.
- Ảnh IGV: `chr20:10.153.762`.

**Kiến thức cần ôn**
- Danh sách từng ca: §4.3.6, tr. 25. Tám FP gồm 3 SNP và 5 Indel.
  - Sai kiểu gen:
    - `12.804.219`: gọi 0/1, chuẩn là 1/1.
    - `13.998.954`: gọi 1/1, chuẩn là 0/1.
    - `10.153.762` và `11.434.232`: vị trí đa alen 1/2, chỉ gọi được một alen.
  - Vùng lặp:
    - poly-A 18 nt: `11.434.232`, `13.998.954`;
    - poly-T: `14.990.497`;
    - `(AAAG)n`: `10.153.762`;
    - cụm giàu C: `10.333.489` và `10.333.494`, cách nhau 5 bp, QUAL thấp.
  - Ba ca chồng lấn: `10.153.762`, `11.434.232`, `13.998.954`. Chỉ `12.587.375` không thuộc nhóm nào.
- **Vì sao vùng lặp gây lỗi** (Bài 12, phần nguồn sai số):
  - Polymerase "trượt" khi sao chép chuỗi lặp, làm thêm hoặc bớt một đơn vị lặp.
  - Aligner khó đặt đúng vị trí Indel trong chuỗi lặp.
  - Kết quả là Indel giả hoặc sai độ dài.
- **Vì sao sai kiểu gen vẫn tính FP:** vcfeval so cả kiểu gen, nên một lần gọi sai kiểu gen bị tính vừa là FP (phía pipeline) vừa là FN (phía đáp án).
- Hình IGV trong báo cáo: §4.4, Hình 3, tr. 27.

**Script**
> "Sau khi lọc còn 8 dương tính giả. Nhóm không dừng ở con số mà mở từng ca ra soát trên IGV. Kết quả khá thú vị: một nửa, **4 trên 8**, thật ra là biến thể có thật, chỉ sai kiểu gen, ví dụ gọi dị hợp trong khi đáp án là đồng hợp. Còn **6 trên 8** nằm trong vùng lặp ngắn hoặc độ phức tạp thấp: chuỗi poly-A dài 18 nucleotide, poly-T, đoạn lặp AAAG. Đây đúng là các nguồn sai số đã học ở Bài 12: polymerase trượt trên chuỗi lặp, và aligner khó đặt đúng vị trí Indel. Hai nhóm này chồng lấn, có 3 ca thuộc cả hai. Ảnh bên phải là ca ở vị trí 10.153.762: các read có mất đoạn trong vùng lặp AAAG, GIAB ghi đây là vị trí hai alen, còn pipeline chỉ gọi được một. Về phía bỏ sót, 63 SNP bị sót thì có 37 là do bộ lọc, tức hơn một nửa."

## Slide 14 · Dashboard web: từ con số về bằng chứng (40 giây, hoặc demo 1 phút)

**Ý chính**
- Giao diện theo slide bài giảng của môn, có chế độ tối.
- Có 8 mục.
- Thao tác chính: **lọc FP → bấm một dòng → IGV** hiện read BAM, VCF và đáp án cạnh nhau.

**Kiến thức cần ôn**
- Dashboard: §3.5, tr. 18 và §4.4, tr. 25–27 (Hình 2 tr. 26, Hình 3 tr. 27).
- **Cách hoạt động:**
  - `web/build_dashboard.py` đọc thư mục kết quả và **nhúng toàn bộ số liệu vào một tệp HTML tĩnh** (chỉ dùng thư viện chuẩn của Python).
  - `web/serve.py` là máy chủ cục bộ hỗ trợ HTTP Range, để igv.js đọc từng đoạn BAM/VCF theo chỉ mục thay vì tải cả tệp.
  - igv.js tải từ CDN, nên phần IGV cần Internet.
- **Lệnh chạy:** `python web/serve.py --outdir results_giab`. Xem §3.6, tr. 19.

**Script**
> "Để đi ngược từ con số thống kê về bằng chứng, nhóm làm một dashboard web, thiết kế theo đúng phong cách slide bài giảng của cô. Dashboard có 8 mục, từ tổng quan, QC, biến thể, chú giải, benchmark, đến bảng tra cứu kèm trình duyệt gen IGV. Thao tác quan trọng nhất là: lọc bảng theo nhãn GIAB, chọn FP, bấm vào một dòng, và IGV mở đúng vị trí đó, hiện read, biến thể của pipeline và đáp án của GIAB cạnh nhau. Ảnh IGV ở slide trước được chụp từ chính dashboard này."

*(Nếu demo: chạy `python web/serve.py --outdir results_giab` từ trước. Trong mục "Tra cứu", đặt bộ lọc GIAB = FP rồi bấm dòng `chr20:10153762`. Mở sẵn tab trình duyệt để không mất thời gian.)*

## Slide 15 · Kết luận dừng ở đâu? (40 giây)

**Ý chính**
- **Giới hạn:**
  - 1 mẫu, 5 Mb (khoảng 0,16% hệ gen), chỉ trong vùng tin cậy cao;
  - lọc cứng làm mất SNP đúng;
  - chưa có BQSR và joint genotyping;
  - HIGH theo SnpEff ≠ gây bệnh.
- **Hướng phát triển:**
  - mở rộng sang toàn chr20 và HG002–HG007, phân tầng vùng khó;
  - chọn ngưỡng lọc bằng bộ chuẩn, hoặc dùng VQSR/CNN;
  - thêm BQSR và gVCF;
  - thêm gnomAD và ClinVar.

**Kiến thức cần ôn**
- Giới hạn và hướng phát triển: §5.2–5.3, tr. 28.
- **BQSR:** hiệu chỉnh lại điểm chất lượng base dựa trên các vị trí đã biết là biến thể (dbSNP, Mills) để sửa sai lệch hệ thống của máy giải trình tự.
- **Joint genotyping qua gVCF:** gọi nhiều mẫu cùng lúc (`GenomicsDBImport` + `GenotypeGVCFs`), giúp phân biệt "không có biến thể" với "không đủ dữ liệu". Cần thiết cho nghiên cứu quần thể.
- **VQSR / CNNScoreVariants:** lọc bằng mô hình học từ dữ liệu thay vì ngưỡng cố định. VQSR cần nhiều biến thể (nhiều mẫu hoặc toàn hệ gen) để học, nên không phù hợp với 5 Mb.
- **GIAB stratifications:** bộ BED chia hệ gen thành vùng dễ và vùng khó (lặp đoạn, MHC, độ phức tạp thấp…) để báo cáo độ chính xác theo từng loại vùng.
- **gnomAD / ClinVar:** gnomAD cho tần số alen trong quần thể; ClinVar cho phân loại ý nghĩa lâm sàng. Một biến thể HIGH mà phổ biến trong quần thể thì khó là nguyên nhân gây bệnh hiếm.

**Script**
> "Nhóm cũng nói rõ kết luận dừng ở đâu. Con số 99% chỉ đo trên một mẫu, 5 Mb, tức khoảng 0,16% hệ gen, và chỉ trong vùng tin cậy cao; ở vùng khó như lặp đoạn hay MHC, kết quả có thể thấp hơn. Bộ lọc mặc định đang làm mất SNP đúng. Pipeline chưa có hiệu chỉnh chất lượng base BQSR và chưa gọi đồng thời nhiều mẫu. Một biến thể HIGH theo SnpEff cũng chưa có nghĩa là gây bệnh. Hướng tiếp theo là mở rộng vùng và số mẫu, chọn ngưỡng lọc bằng chính bộ chuẩn, và thêm dữ liệu quần thể như gnomAD, ClinVar. Nguyên tắc chung: số đo trên dữ liệu nào thì chỉ nói về dữ liệu đó."

## Slide 16 · Checkpoint: 3 câu hỏi nhanh (60 giây)

**Ý chính**
- Hỏi lần lượt từng câu, chờ lớp trả lời khoảng 10–15 giây, rồi bấm sang để hiện đáp án. Slide này có 2 bước hiển thị.

**Kiến thức cần ôn**
- **Câu 1:** sót nhiều hơn thừa: 63 FN so với 3 FP, và phần lớn số sót đến từ bộ lọc. Xem §4.3.4–4.3.6, tr. 24–25.
- **Câu 2:** tính là sai, cụ thể là một FP cộng một FN, vì vcfeval so cả kiểu gen dù vị trí đó có biến thể thật. Xem §2.7, tr. 14 và §4.3.6, tr. 25.
- **Câu 3:** chạy lại phải ra đúng từng byte để mọi khác biệt sau này chỉ có thể đến từ dữ liệu hoặc tham số, không phải từ môi trường chạy. Có tính tất định thì mới so sánh được hai lần chạy, và mới dùng mã băm làm bằng chứng được. Xem §2.8, tr. 15 và §4.2.4, tr. 22.

**Script**
> "Trước khi tổng kết, nhóm có ba câu hỏi nhanh. Câu một: Precision 99,95% nhưng Recall 98,96%, vậy pipeline đang thừa hay sót nhiều hơn?" *(chờ)* "Sót nhiều hơn: 63 so với 3, và phần lớn do bộ lọc. Câu hai: gọi `0/1` trong khi GIAB ghi `1/1`, tính là đúng hay sai?" *(chờ)* "Sai, vì vcfeval so cả kiểu gen. Câu ba: vì sao chạy lại phải ra đúng từng byte?" *(chờ)* "Để nếu kết quả thay đổi thì ta biết chắc là do dữ liệu hoặc tham số, chứ không phải do máy chạy."

## Slide 17 · Tổng kết (30 giây)

**Ý chính**
- Năm dòng: pipeline · kỹ thuật · sinh học · diễn giải · dashboard.
- Quay lại câu hỏi mở đầu: **đúng hơn 99% trong vùng đã đo**, và giờ nhóm biết *sai ở đâu, vì sao*.
- Cảm ơn và mời đặt câu hỏi.

**Kiến thức cần ôn**
- Kết luận: §5.1, tr. 28. Tóm tắt toàn bộ: Lời nói đầu, tr. 2.

**Script**
> "Tóm lại, nhóm đã xây một pipeline Nextflow hoàn chỉnh, chạy trong Docker ghim phiên bản, từ FASTQ đến VCF chú giải. Về kỹ thuật, pipeline đạt 96 trên 96 tiêu chí và chạy lại ra đúng từng byte. Về sinh học, trên dữ liệu thật NA12878, F1 so với GIAB đạt 99,45% cho SNP và 99,35% cho Indel. Phân tích lỗi chỉ ra một điểm cải tiến cụ thể là ngưỡng SOR, và cho thấy lỗi tập trung ở vùng lặp ngắn. Quay lại câu hỏi mở đầu: pipeline chạy xong có đúng không? **Đúng hơn 99% trong vùng đã đo**, và quan trọng hơn, giờ nhóm biết nó sai ở đâu và vì sao. Nhóm em xin cảm ơn cô và các bạn đã lắng nghe, mời cô và các bạn đặt câu hỏi."

---

# Hỏi đáp: ai trả lời câu nào

Người phụ trách phần nào trả lời câu hỏi thuộc phần đó; hai người còn lại bổ sung nếu cần.

**Hùng Anh (phần 1: dữ liệu, kiến trúc)**
- *Vì sao dùng Nextflow mà không viết script bash?*
  - Nextflow tự chạy song song các mẫu và có `-resume` (chỉ chạy lại bước có thay đổi).
  - Mỗi bước tách thành mô-đun trong container, nên dễ thay công cụ và dễ chạy trên máy khác hoặc trên cụm.
  - Pipeline tự sinh trace và DAG.
- *Vì sao chỉ 5 Mb?*
  - Để pipeline chạy khoảng 3 phút trên laptop mà vẫn có hơn 7.000 biến thể chuẩn để chấm.
  - Muốn đổi vùng thì đặt `GIAB_START` và `GIAB_END` trong script chuẩn bị dữ liệu. Xem §3.3, tr. 18 và §4.3.7, tr. 25.
- *Lấy dữ liệu NA12878 ở đâu, có tái lập được không?*
  - Đọc từ CRAM `ERR3239334` của 1000 Genomes qua chỉ mục `.crai`.
  - SHA-256 của mọi tệp được ghi trong `dataset_info.json`.

**An (phần 2: kiểm chứng, đối chuẩn)**
- *Tái lập đúng từng byte bằng cách nào?*
  - Docker ghim phiên bản; `-K` cố định cho BWA; sắp xếp ổn định.
  - Bỏ các dòng `##` chứa thời gian khi băm.
- *F1 99% có cao bất thường không?*
  - Không. Đây là vùng tin cậy cao, tức phần dễ, và kết quả tương đương mức thường báo cáo cho GATK ở khoảng 30×.
- *Precision và Recall dùng hai loại TP khác nhau?*
  - Đúng. `TP_call` đếm theo phía pipeline, `TP_truth` đếm theo phía bộ chuẩn. Xem §2.7, tr. 14.
- *Ts/Tv nói lên điều gì?*
  - Lỗi ngẫu nhiên kéo Ts/Tv về khoảng 0,5; hệ gen người toàn bộ khoảng 2,0–2,1.
  - Ts/Tv bằng 2,05 nghĩa là tập SNP ít nhiễu. Đây chỉ là dấu hiệu gián tiếp, nên nhóm vẫn chấm điểm với GIAB.

**Huy (phần 3: diễn giải, dashboard)**
- *Vì sao không dùng VQSR?*
  - VQSR cần nhiều biến thể (nhiều mẫu hoặc toàn hệ gen) để học mô hình; với 1 mẫu và 5 Mb, lọc cứng là lựa chọn GATK khuyến nghị.
- *Nới ngưỡng SOR thì có phải "chỉnh cho đẹp số" không?*
  - Có nguy cơ quá khớp nếu chọn ngưỡng trên chính vùng dùng để báo cáo.
  - Cách đúng là chọn ngưỡng trên một vùng hoặc mẫu (ví dụ HG002), rồi kiểm tra trên vùng hoặc mẫu khác.
- *Dashboard có chạy trên máy khác được không?*
  - Được. Chỉ cần Python 3, và trang HTML nhúng sẵn số liệu.
  - Phần IGV cần chạy `serve.py` (để đọc BAM theo đoạn) và cần Internet (để tải igv.js).

---

# Chuẩn bị trước buổi thuyết trình

- [ ] Mỗi người đọc phần báo cáo được dẫn chiếu trong phần của mình, và ít nhất đọc lướt §4.3.4–4.3.6 (tr. 24–25), vì câu hỏi hay rơi vào đó.
- [ ] Tập nói một lượt có bấm giờ: mỗi phần không quá 4 phút 15 giây.
- [ ] Tập hai câu chuyển (cuối slide 6 và cuối slide 11) để chuyển người nói không bị ngắt quãng.
- [ ] Ai muốn xem trước phần dashboard (slide 14) thì dùng bản xem sẵn: nhấp đúp `examples/demo_dashboard/na12878/dashboard/index.html`, không cần chạy pipeline. Bản này không có IGV; hôm thuyết trình dùng máy của Huy có bản đầy đủ.
- [ ] Nếu demo dashboard trên máy của Huy:
  - chạy `serve.py` từ trước;
  - mở sẵn tab trình duyệt;
  - kiểm tra có Internet để IGV tải được.
