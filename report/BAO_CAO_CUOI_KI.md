# Báo cáo cuối kỳ — Nhập môn Tin sinh học

## Đề tài: Pipeline gọi biến thể dòng mầm bằng Nextflow DSL2 và đối chuẩn với GIAB

Trường Đại học Khoa học Tự nhiên, ĐHQGHN · Khoa Toán - Cơ - Tin học

**Giảng viên:** PGS.TS. Nguyễn Thị Hồng Minh

**Nhóm sinh viên thực hiện (Nhóm 08)**

| Họ và tên | MSV |
|---|---|
| Nguyễn Khắc Huy | 23001525 |
| Nguyễn Hữu An | 23001493 |
| Lê Thái Hùng Anh | 23001494 |

Hà Nội, tháng 12 năm 2026

> Bản PDF (định dạng chính thức): [docs/BAO_CAO_CUOI_KI.pdf](../docs/BAO_CAO_CUOI_KI.pdf). Bản Markdown này có cùng nội dung để đọc nhanh trên GitHub.


## Lời cam đoan

Nhóm sinh viên thực hiện xin cam đoan rằng toàn bộ nội dung của báo cáo này là kết quả của quá trình tìm hiểu, xây dựng và thực nghiệm nghiêm túc của nhóm. Trong quá trình thực hiện, các thành viên đã chủ động phân công nhiệm vụ, phối hợp qua kho mã nguồn chung và thực hiện công việc theo kế hoạch, đồng thời tuân thủ các nguyên tắc và quy định về đạo đức trong nghiên cứu khoa học.

Mã nguồn pipeline, số liệu, bảng biểu và nhận định trình bày trong báo cáo được thực hiện và tổng hợp một cách trung thực, khách quan. Mọi số liệu đều sinh ra từ các lần chạy pipeline được mô tả trong báo cáo và có thể chạy lại bằng các lệnh và kịch bản đi kèm mã nguồn. Dữ liệu công khai (nf-core/test-datasets, 1000 Genomes, Genome in a Bottle, GENCODE) và các công cụ, tài liệu tham khảo đều được ghi rõ nguồn gốc và trích dẫn theo quy định.

Nhóm sinh viên thực hiện chịu trách nhiệm về tính trung thực, chính xác và tính nguyên gốc của toàn bộ nội dung trong báo cáo, đồng thời cam kết không sao chép, đạo văn hoặc sử dụng trái phép nội dung từ các công trình, tài liệu hay nguồn tham khảo khác.

*Hà Nội, tháng 12 năm 2026*

***Nhóm sinh viên thực hiện***

## Lời nói đầu

Giải trình tự thế hệ mới (NGS) cho phép đọc toàn bộ hệ gen của một người với chi phí ngày càng thấp. Từ hàng trăm triệu đoạn đọc ngắn, câu hỏi cơ bản là: người này mang những biến thể di truyền nào so với hệ gen tham chiếu? Trả lời câu hỏi đó cần một chuỗi nhiều bước (kiểm soát chất lượng, gióng hàng, gọi biến thể, lọc, chú giải), mỗi bước dùng một công cụ riêng. Chạy rời từng công cụ bằng tay dễ sai phiên bản, khác kết quả giữa các máy và khó kiểm chứng lại về sau.

Đề tài xây dựng một pipeline gọi biến thể dòng mầm bằng ngôn ngữ điều phối Nextflow DSL2, đóng gói trong container ghim phiên bản để chạy được bằng một lệnh trên mọi máy. Điểm nhóm đặc biệt quan tâm là câu hỏi tiếp theo: *pipeline chạy xong thì biến thể gọi ra có đúng không?* Vì vậy pipeline được kiểm chứng ở hai tầng. Tầng kỹ thuật kiểm tra pipeline chạy trọn và chạy lại cho kết quả giống hệt từng byte. Tầng sinh học so kết quả trên dữ liệu thật của mẫu chuẩn NA12878 với bộ biến thể chuẩn vàng của dự án Genome in a Bottle, để đếm chính xác bao nhiêu biến thể đúng, thừa và sót. Kết quả được trình bày thêm qua một dashboard web cho phép đi từ con số thống kê về đến từng đoạn đọc làm bằng chứng.

Nội dung báo cáo gồm năm chương:

- **Chương 1** giới thiệu đề tài, lý do lựa chọn, sáu câu hỏi kiểm soát của học phần, mục tiêu, phạm vi và cách tổ chức nhóm.
- **Chương 2** trình bày cơ sở lý thuyết: dữ liệu NGS và các định dạng tệp, kiểm soát chất lượng, gióng hàng bằng BWA-MEM, gọi biến thể bằng HaplotypeCaller, chuẩn hóa và lọc biến thể, chú giải, đối chuẩn với bộ chuẩn vàng và các nguyên tắc tái lập.
- **Chương 3** mô tả thiết kế và triển khai pipeline: kiến trúc, các quyết định kỹ thuật, bước đối chuẩn, kiểm thử tự động, tích hợp liên tục và dashboard web.
- **Chương 4** trình bày thực nghiệm và kết quả trên bộ kiểm thử 3 mẫu và trên dữ liệu thật NA12878, gồm đối chuẩn với GIAB, phân tích tác động của lọc cứng và phân tích từng dương tính giả.
- **Chương 5** tổng kết kết quả, nêu hạn chế và hướng phát triển.

Bên cạnh các con số đạt được, báo cáo nêu rõ những chỗ pipeline còn sai và giải thích nguyên nhân, vì chính những chỗ đó cho thấy kết luận của đề tài dừng ở đâu.

\begingroup\linespread{1.08}\selectfont

\endgroup

## Danh mục từ viết tắt

| Viết tắt | Tiếng Anh | Ý nghĩa |
|---|---|---|
| NGS | Next-Generation Sequencing | Giải trình tự thế hệ mới |
| SNP | Single Nucleotide Polymorphism | Biến thể một nucleotide |
| Indel | Insertion/Deletion | Chèn hoặc mất đoạn ngắn |
| FASTQ | – | Tệp trình tự đọc kèm điểm chất lượng |
| BAM / CRAM | Binary / Compressed Alignment Map | Tệp gióng hàng dạng nhị phân / nén theo tham chiếu |
| VCF | Variant Call Format | Tệp biến thể |
| MAPQ | Mapping Quality | Chất lượng ánh xạ của đoạn đọc |
| QUAL | Variant Quality | Điểm chất lượng của biến thể |
| GT | Genotype | Kiểu gen (0/0, 0/1, 1/1, 1/2) |
| Ts/Tv | Transition/Transversion | Tỉ số đồng hoán/dị hoán |
| GIAB | Genome in a Bottle | Dự án bộ biến thể chuẩn vàng của NIST |
| GA4GH | Global Alliance for Genomics and Health | Liên minh đưa ra chuẩn đối chuẩn biến thể |
| TP / FP / FN | True / False Positive, False Negative | Dương tính thật / dương tính giả / âm tính giả |
| DSL2 | Domain-Specific Language 2 | Cú pháp mô-đun của Nextflow |
| CI | Continuous Integration | Tích hợp liên tục |
| IGV | Integrative Genomics Viewer | Trình duyệt hệ gen |

## Chương 1. Tổng quan về đề tài

### 1.1. Giới thiệu đề tài

Biến thể dòng mầm (*germline variant*) là những khác biệt trình tự mà một cá thể mang từ khi sinh ra và có mặt trong mọi tế bào, khác với biến thể soma chỉ xuất hiện ở một nhóm tế bào như khối u. Hai loại biến thể phổ biến nhất là SNP (thay một nucleotide) và Indel (chèn hoặc mất một đoạn ngắn). Gọi biến thể dòng mầm từ dữ liệu giải trình tự là bước nền cho nghiên cứu di truyền quần thể, chẩn đoán bệnh di truyền và dược di truyền học.

Đề tài xây dựng pipeline `bioinfo-germline-nf v1.0.0` bằng **Nextflow DSL2** [10], theo các quy ước của cộng đồng `nf-core` [12]. Pipeline đi từ đoạn đọc thô (FASTQ) đến tệp biến thể đã chú giải (VCF), qua các bước: tải dữ liệu có kiểm tra mã băm SHA-256, kiểm soát chất lượng (`FastQC`, `fastp`), gióng hàng (`BWA-MEM`), đánh dấu đoạn đọc trùng lặp (`GATK MarkDuplicates`), gọi biến thể (`GATK HaplotypeCaller`), chuẩn hóa và lọc cứng (`bcftools`, `GATK VariantFiltration`), chú giải (`SnpEff`) và tổng hợp báo cáo (`MultiQC`). Nhóm bổ sung một bước **đối chuẩn** tùy chọn bằng `rtg vcfeval` [5] và một **dashboard web** để soát kết quả.

### 1.2. Lý do lựa chọn đề tài

Đề tài được lựa chọn vì các lý do sau:

- **Gắn trực tiếp với nội dung học phần.** Quy trình “đọc mảnh, ghép, tìm khác biệt” của Bài 12 (từ đoạn đọc đến gióng hàng đến biến thể) chính là bộ khung của pipeline. Đề tài biến quy trình đó thành một phần mềm hoàn chỉnh chạy được trên dữ liệu thật.
- **Có thể kiểm chứng định lượng.** Với mẫu NA12878 đã có bộ biến thể chuẩn vàng, kết quả của pipeline được chấm điểm bằng Precision, Recall và F1 thay vì chỉ dừng ở “chạy được”.
- **Rèn luyện tính tái lập.** Phân tích tin sinh học chỉ có giá trị khi người khác chạy lại được và ra cùng kết quả. Đề tài đòi hỏi ghim phiên bản phần mềm, ghi nguồn gốc dữ liệu và kiểm thử tự động, những kỹ năng cần thiết khi làm việc với dữ liệu thật.

### 1.3. Sáu câu hỏi kiểm soát

Nhóm dùng khung “sáu câu hỏi kiểm soát” của học phần để định hướng toàn bộ đề tài (Bảng 1).

**Bảng 1: Sáu câu hỏi kiểm soát áp dụng cho đề tài**

| Câu hỏi | Nội dung | Trả lời trong đề tài |
|---|---|---|
| 1. Câu hỏi | Muốn biết điều gì? | Mẫu mang những SNP/Indel nào so với hệ gen tham chiếu GRCh38? |
| 2. Dữ liệu | Đoạn đọc dài bao nhiêu? Độ phủ? | Illumina paired-end; bộ kiểm thử 3 mẫu `chr22`; NA12878 2×150 nt, khoảng 35× trên 5 Mb `chr20`. |
| 3. Chất lượng | Đoạn đọc có đáng tin? | `FastQC` trước và sau lọc, `fastp`, tỉ lệ ánh xạ, tỉ lệ trùng lặp, MAPQ (Mục 4.2, 4.3). |
| 4. Phương pháp | Dùng thuật toán nào? | Gióng hàng (`BWA-MEM`) vì đã có hệ gen tham chiếu; `HaplotypeCaller` lắp ráp lại cục bộ theo haplotype (Chương 2). |
| 5. Kết quả | Bao nhiêu biến thể, bao nhiêu đoạn đọc ủng hộ? | VCF `PASS` kèm QUAL, DP, GT; Precision/Recall/F1 so với GIAB. |
| 6. Diễn giải | Biến thể ý nghĩa gì? Kết luận tới đâu? | Chú giải `SnpEff`; nêu rõ giới hạn: 1 mẫu, 5 Mb, lọc cứng (Chương 5). |

### 1.4. Mục tiêu

1. **Xây dựng pipeline Nextflow DSL2 hoàn chỉnh**: tải dữ liệu, kiểm soát chất lượng, gióng hàng, đánh dấu trùng lặp, gọi biến thể, chuẩn hóa và lọc, chú giải, báo cáo MultiQC và hồ sơ phiên bản, chạy bằng một lệnh.
2. **Kiểm chứng kỹ thuật và tính tái lập** trên bộ kiểm thử 3 mẫu: kiểm thử tự động, hai lần chạy cho cùng mã băm SHA-256, tích hợp liên tục trên GitHub Actions.
3. **Đo độ chính xác sinh học** trên dữ liệu thật NA12878 bằng bộ chuẩn GIAB HG001 (Precision, Recall, F1) và phân tích nguyên nhân các lỗi còn lại.
4. **Trình bày kết quả** qua dashboard web tương tác và nêu trung thực các giới hạn.

### 1.5. Phạm vi và dữ liệu

Đề tài dùng hai bộ dữ liệu công khai với hai mục đích khác nhau:

- **Bộ kiểm thử** từ `nf-core/test-datasets`: 3 mẫu người, tham chiếu là đoạn 40 kb của `chr22`. Bộ này chạy nhanh nên dùng cho kiểm thử tự động và tích hợp liên tục, nhưng không có đáp án nên chỉ kiểm chứng được mặt kỹ thuật.
- **Dữ liệu thật** của mẫu chuẩn NA12878 (GIAB HG001) từ dự án 1000 Genomes [2]: vùng 5 Mb của `chr20`, có bộ biến thể chuẩn vàng GIAB v4.2.1 [23] để chấm điểm.

Đề tài giới hạn ở gọi biến thể nhỏ (SNP, Indel) cho từng mẫu riêng lẻ. Biến thể cấu trúc lớn, gọi đồng thời nhiều mẫu và diễn giải lâm sàng nằm ngoài phạm vi.

### 1.6. Phương pháp thực hiện và tổ chức nhóm

Mã nguồn theo cấu trúc chuẩn Nextflow DSL2 (`main.nf`, `workflows/`, `modules/local/`, `conf/`, `docker/`, `tests/`, `scripts/`, `web/`), lưu trên kho GitHub chung (<https://github.com/r3ijun/tin-sinh-hoc-pipeline-nextflow-dsl2>). Mỗi bước xử lý là một mô-đun độc lập, nhờ đó ba thành viên phát triển song song mà ít xung đột (Bảng 2). Mọi thay đổi đi qua Pull Request và được tích hợp liên tục kiểm tra trước khi gộp vào nhánh chính.

**Bảng 2: Phân công nhiệm vụ và sản phẩm bàn giao**

| Thành viên | Vai trò chính | Mô-đun / thành phần | Sản phẩm bàn giao |
|---|---|---|---|
| Nguyễn Khắc Huy | Câu hỏi đề tài, dữ liệu, kiến trúc pipeline | `main.nf`, `workflows/`, `conf/*`, `FETCH_REFERENCE`, `FETCH_FASTQ`, `FASTQC`, `FASTP`, `BWA_INDEX`, `REFERENCE_PREP`, `BWA_MEM`, `GATK_MARKDUPLICATES`, `SAMTOOLS_STATS` | Khung DSL2, mã băm SHA-256, báo cáo QC, BAM đã đánh dấu trùng lặp, thống kê ánh xạ và độ phủ |
| Nguyễn Hữu An | Quyết định kỹ thuật, gọi biến thể, kiểm chứng tái lập, đối chuẩn GIAB | `GATK_HAPLOTYPECALLER`, `BCFTOOLS_NORM`, `BENCHMARK_VCFEVAL`, cấu hình `giab` và `prepare_giab_chr20.sh`, `docker/`, `tests/*`, CI | VCF thô và chuẩn hóa, kiểm chứng tái lập, tích hợp liên tục, bảng đối chuẩn GIAB |
| Lê Thái Hùng Anh | Lọc cứng, chú giải, phân tích lỗi, dashboard | `GATK_VARIANTFILTRATION`, `BCFTOOLS_POSTFILTER`, `SNPEFF_BUILD`, `SNPEFF_ANN`, `MULTIQC`, `web/` | VCF `PASS`, Ts/Tv, VCF chú giải, phân tích dương tính giả, báo cáo MultiQC, dashboard |

Báo cáo và slide do cả nhóm cùng soạn. Phần thuyết trình được chia đều thành ba phần nói nối tiếp nhau, mỗi người trình bày đúng mảng mình phụ trách (Bảng 3); kịch bản chi tiết từng slide nằm trong tệp `slides/script.md` của kho mã nguồn.

**Bảng 3: Phân công thuyết trình**

| Người trình bày | MSV | Slide | Nội dung |
|---|---|---|---|
| Nguyễn Khắc Huy | 23001525 | 1–6 | Câu hỏi, sáu câu hỏi kiểm soát, hai bộ dữ liệu, kiến trúc pipeline |
| Nguyễn Hữu An | 23001493 | 7–11 | Quyết định kỹ thuật, kiểm chứng tầng kỹ thuật, NA12878 và đối chuẩn GIAB |
| Lê Thái Hùng Anh | 23001494 | 12–17 | Lọc cứng, phân tích lỗi, dashboard, giới hạn, câu hỏi kiểm tra, tổng kết |

## Chương 2. Cơ sở lý thuyết

### 2.1. Dữ liệu giải trình tự và các định dạng tệp

Máy giải trình tự Illumina đọc các mảnh DNA ngắn (thường 100–150 nucleotide mỗi đầu). Ở chế độ **paired-end**, mỗi mảnh được đọc từ cả hai đầu, cho một cặp đoạn đọc cách nhau một khoảng xấp xỉ biết trước (*insert size*). Thông tin cặp giúp đặt đoạn đọc vào hệ gen chính xác hơn, nhất là ở vùng lặp.

**FASTQ** [6] lưu mỗi đoạn đọc bằng bốn dòng: tên, trình tự, dấu phân cách và chuỗi điểm chất lượng. Mỗi base có một điểm Phred [13]

$$
Q = -10 \log_{10} p,
$$

trong đó $p$ là xác suất base bị đọc sai. Như vậy $Q = 20$ ứng với xác suất sai $1/100$ và $Q = 30$ ứng với $1/1000$. Chỉ số **Q30** là tỉ lệ base có $Q \geq 30$, thường dùng để đánh giá nhanh chất lượng một lần chạy.

**SAM/BAM** [18] lưu kết quả gióng hàng: mỗi đoạn đọc có vị trí trên tham chiếu, chuỗi CIGAR mô tả khớp, chèn, mất và cắt mềm, cùng điểm **MAPQ** (xác suất vị trí ánh xạ bị sai, cũng theo thang Phred). **CRAM** là dạng nén theo tham chiếu: chỉ lưu những chỗ khác tham chiếu nên nhỏ hơn BAM nhiều, nhưng muốn giải nén phải có đúng tệp tham chiếu. Tệp chỉ mục (`.bai`, `.crai`) cho phép đọc thẳng một vùng mà không cần đọc cả tệp.

**VCF** [7] lưu biến thể: mỗi dòng gồm vị trí, alen tham chiếu (REF), alen thay thế (ALT), điểm chất lượng QUAL, cột FILTER (`PASS` hoặc tên các tiêu chí lọc không đạt), các trường thông tin như độ sâu DP và kiểu gen GT của mẫu. Với sinh vật lưỡng bội như người, kiểu gen `0/0` là đồng hợp giống tham chiếu, `0/1` là dị hợp, `1/1` là đồng hợp alen thay thế và `1/2` là dị hợp mang hai alen thay thế khác nhau.

### 2.2. Kiểm soát chất lượng đoạn đọc

Trước khi gióng hàng cần loại bỏ những phần dữ liệu không đáng tin:

- **Đoạn adapter**: khi mảnh DNA ngắn hơn độ dài đọc, máy đọc lấn sang trình tự adapter nhân tạo. Nếu không cắt, phần này gây lệch gióng hàng và biến thể giả.
- **Đuôi chất lượng thấp**: chất lượng base thường giảm dần về cuối đoạn đọc. Cắt theo cửa sổ trượt bỏ phần đuôi có chất lượng trung bình dưới ngưỡng.
- **Đoạn đọc trùng lặp**: nhiều cặp đoạn đọc có cùng vị trí bắt đầu ở cả hai đầu thường là bản sao của cùng một mảnh DNA, sinh ra do khuếch đại PCR hoặc do hiệu ứng quang học trên tấm chạy. Nếu đếm chúng như bằng chứng độc lập, một lỗi PCR có thể bị nhân lên thành biến thể giả. Công cụ `MarkDuplicates` giữ lại một bản có tổng chất lượng base cao nhất và đánh dấu các bản còn lại để bước gọi biến thể bỏ qua.

`FastQC` [1] vẽ phân bố chất lượng, hàm lượng GC và mức trùng lặp; `fastp` [3] vừa phát hiện và cắt adapter, vừa lọc theo chất lượng và độ dài trong một lượt.

### 2.3. Gióng hàng đoạn đọc vào hệ gen tham chiếu

Khi loài đã có hệ gen tham chiếu chất lượng cao, cách hiệu quả là **gióng hàng** (*mapping*) từng đoạn đọc vào tham chiếu, thay vì lắp ráp *de novo* toàn bộ hệ gen. Gióng hàng hàng trăm triệu đoạn đọc vào hệ gen 3,1 tỉ base bằng quy hoạch động thuần túy là không khả thi, nên các công cụ hiện đại dùng chiến lược *hạt giống và mở rộng* (*seed-and-extend*).

`BWA-MEM` [16] xây chỉ mục FM-index dựa trên biến đổi Burrows–Wheeler của tham chiếu [17]. Chỉ mục này cho phép tìm mọi vị trí xuất hiện của một chuỗi con trong thời gian tỉ lệ với độ dài chuỗi con, không phụ thuộc kích thước hệ gen. Thuật toán gồm ba bước:

1. **Tìm hạt giống**: tìm các đoạn khớp chính xác dài tối đa (SMEM) giữa đoạn đọc và tham chiếu.
2. **Xâu chuỗi**: gom các hạt giống nằm gần nhau và cùng thứ tự thành chuỗi, mỗi chuỗi là một vị trí ứng viên.
3. **Mở rộng**: gióng hàng Smith–Waterman có giới hạn dải quanh mỗi chuỗi để cho phép sai khớp, chèn, mất; phần đầu đoạn đọc không khớp được *cắt mềm* (*soft-clip*).

Điểm MAPQ được ước lượng từ chênh lệch điểm giữa vị trí tốt nhất và vị trí tốt thứ hai. Đoạn đọc nằm trong vùng lặp có nhiều vị trí điểm gần bằng nhau nên MAPQ thấp, và bước gọi biến thể sẽ giảm trọng số của chúng.

### 2.4. Gọi biến thể dòng mầm bằng HaplotypeCaller

Cách đơn giản nhất để gọi biến thể là đếm alen ở từng cột của bản gióng hàng (*pileup*). Cách này dễ sai ở vùng có Indel, vì cùng một Indel có thể được các đoạn đọc khác nhau gióng theo nhiều cách. `GATK HaplotypeCaller` [19, 9] giải quyết bằng cách lắp ráp lại cục bộ:

1. **Xác định vùng hoạt động**: quét hệ gen tìm những vùng có dấu hiệu khác tham chiếu (sai khớp, chèn, mất, cắt mềm).
2. **Lắp ráp lại cục bộ**: trong mỗi vùng, xây đồ thị De Bruijn từ các đoạn đọc và trình tự tham chiếu, rồi lấy ra các *haplotype* ứng viên là các đường đi có trọng số cao.
3. **Tính khả năng của đoạn đọc**: với mỗi cặp đoạn đọc $r$ và haplotype $H$, mô hình Markov ẩn cặp (PairHMM) tính $P(r \mid H)$, có tính đến điểm chất lượng của từng base.
4. **Suy ra kiểu gen**: với giả định lưỡng bội, khả năng của kiểu gen $G = \{H_1, H_2\}$ là
    
$$ P(D \mid G) = \prod_{r \in D} \left[ \tfrac{1}{2} P(r \mid H_1) + \tfrac{1}{2} P(r \mid H_2) \right], $$

    rồi kết hợp với xác suất tiên nghiệm theo công thức Bayes để chọn kiểu gen có xác suất hậu nghiệm lớn nhất. Điểm QUAL phản ánh độ tin cậy rằng vị trí đó thật sự có biến thể.

### 2.5. Chuẩn hóa và lọc biến thể

**Chuẩn hóa.** Cùng một biến thể có thể được viết theo nhiều cách trong VCF. Ví dụ, mất một chữ `A` trong chuỗi `AAAA` có thể đặt ở bất kỳ vị trí nào trong chuỗi. Chuẩn hóa [21] chọn một cách viết duy nhất: *căn trái* Indel về vị trí sớm nhất có thể và bỏ các base thừa. Một dòng đa alen (ví dụ `A`→`C,T`) được tách thành nhiều dòng hai alen, để mỗi dòng ứng với đúng một biến thể. Khi tách một vị trí đa alen nằm trong một mất đoạn, VCF dùng alen `*` để chỉ “alen bị mất đoạn phía trên che mất” (*spanning deletion*).

**Lọc cứng.** Khi chỉ có một mẫu, GATK khuyến nghị lọc bằng ngưỡng cố định trên các chú thích của từng biến thể [22]:

- **QD** (*Quality by Depth*): QUAL chia cho độ sâu của các đoạn đọc mang alen thay thế. QD thấp nghĩa là bằng chứng yếu so với lượng dữ liệu.
- **FS** (*Fisher Strand*) và **SOR** (*Strand Odds Ratio*): đo *lệch mạch*, tức alen thay thế chỉ xuất hiện trên đoạn đọc của một mạch DNA trong khi alen tham chiếu xuất hiện trên cả hai. Cả hai dựa trên bảng $2\times2$ (alen tham chiếu/thay thế × mạch xuôi/ngược). FS là giá trị $p$ của kiểm định chính xác Fisher theo thang Phred; SOR dựa trên tỉ số chênh đối xứng và ít bị phóng đại ở độ sâu cao hơn FS. Lệch mạch mạnh thường là dấu hiệu lỗi kỹ thuật.
- **MQ** (*RMS Mapping Quality*): trung bình bình phương của MAPQ các đoạn đọc tại vị trí; MQ thấp nghĩa là đoạn đọc có thể thuộc một vùng lặp khác của hệ gen.
- **QUAL** và **DP**: chất lượng biến thể và độ sâu tối thiểu.

Ngưỡng khuyến nghị cho SNP là `QD < 2`, `QUAL < 30`, `SOR > 3`, `FS > 60`, `MQ < 40`; cho Indel là `QD < 2`, `QUAL < 30`, `FS > 200`. Nhóm thêm `DP < 5` cho cả hai loại. Biến thể vi phạm một ngưỡng sẽ mang tên tiêu chí đó trong cột FILTER thay vì `PASS`.

**Tỉ số Ts/Tv.** Đồng hoán (*transition*: A↔G, C↔T) xảy ra trong tự nhiên nhiều hơn dị hoán (*transversion*). Trên toàn hệ gen người, tỉ số Ts/Tv của SNP thật vào khoảng 2,0–2,1 [9]; vùng mã hóa cao hơn, khoảng 3. Lỗi ngẫu nhiên cho Ts/Tv khoảng 0,5 vì có 2 kiểu đồng hoán và 4 kiểu dị hoán. Vì vậy Ts/Tv của một tập SNP là chỉ báo gián tiếp về mức nhiễu.

### 2.6. Chú giải biến thể

`SnpEff` [4] đối chiếu vị trí biến thể với chú giải gen (tệp GTF) để dự đoán hệ quả lên bản phiên mã, rồi xếp vào bốn mức tác động:

- `HIGH`: có khả năng làm hỏng protein, ví dụ lệch khung đọc (*frameshift*), codon kết thúc sớm, phá vị trí cắt nối (*splice donor/acceptor*).
- `MODERATE`: thay đổi protein nhưng không phá hủy, ví dụ đổi một amino acid (*missense*).
- `LOW`: ít ảnh hưởng, ví dụ đột biến đồng nghĩa.
- `MODIFIER`: nằm ngoài vùng mã hóa (intron, vùng giữa gen).

Mức tác động là dự đoán dựa trên cấu trúc gen, không phải kết luận về khả năng gây bệnh.

### 2.7. Đối chuẩn với bộ biến thể chuẩn vàng

**Genome in a Bottle** (GIAB) là dự án do Viện Tiêu chuẩn và Công nghệ Quốc gia Hoa Kỳ (NIST) dẫn dắt, công bố bộ biến thể “chuẩn vàng” cho một số mẫu người, trong đó HG001 chính là mẫu NA12878 [23]. Bộ chuẩn được lập bằng nhiều công nghệ giải trình tự và nhiều pipeline độc lập, và chỉ cam kết độ đúng trong **vùng tin cậy cao** được công bố kèm theo. So một VCF với bộ chuẩn trong vùng này, mỗi biến thể được xếp vào một trong ba nhóm:

- **TP**: có trong cả kết quả và bộ chuẩn (gọi đúng);
- **FP**: có trong kết quả nhưng không có trong bộ chuẩn (gọi thừa);
- **FN**: có trong bộ chuẩn nhưng không có trong kết quả (bỏ sót).

Theo khuyến nghị của GA4GH [15], phép so sánh nên khớp theo **haplotype** chứ không so chuỗi ký tự của từng dòng VCF. Công cụ `rtg vcfeval` [5] áp các biến thể lên trình tự tham chiếu để dựng lại haplotype của cả hai phía rồi so trình tự kết quả. Nhờ vậy hai cách viết khác nhau của cùng một Indel vẫn được tính là khớp. Phép so sánh xét cả kiểu gen: gọi `0/1` trong khi bộ chuẩn ghi `1/1` bị tính là sai. Ba chỉ số được dùng là

$$
\text{Precision} = \frac{TP_{\text{call}}}{TP_{\text{call}} + FP}, \quad
\text{Recall} = \frac{TP_{\text{truth}}}{TP_{\text{truth}} + FN}, \quad
F_1 = \frac{2 \cdot \text{Precision} \cdot \text{Recall}}{\text{Precision} + \text{Recall}}.
$$

Trong đó $TP_{\text{call}}$ đếm theo phía VCF của pipeline và $TP_{\text{truth}}$ đếm theo phía bộ chuẩn; hai số có thể lệch nhau nhẹ khi một biến thể được biểu diễn bằng số dòng khác nhau ở hai phía. Precision trả lời câu hỏi “biến thể gọi ra có đúng không”, Recall trả lời “có bỏ sót không”, còn $F_1$ là trung bình điều hòa của hai chỉ số.

### 2.8. Pipeline tái lập với Nextflow và container

**Nextflow** [10] mô tả pipeline theo mô hình luồng dữ liệu. Mỗi bước là một `process` khai báo đầu vào, đầu ra và lệnh chạy; dữ liệu chảy giữa các bước qua `channel`; các bước được ghép thành `workflow`. Nextflow tự chạy song song những tác vụ không phụ thuộc nhau (ví dụ các mẫu khác nhau) và lưu bộ nhớ đệm theo mã băm của đầu vào, nên khi chạy lại với `-resume` chỉ những bước có đầu vào thay đổi mới chạy lại. Cú pháp **DSL2** cho phép tách mỗi `process` thành một mô-đun dùng lại được.

Để kết quả không phụ thuộc máy chạy, mỗi bước chạy trong một **container** (Docker hoặc Singularity) ghim đúng phiên bản phần mềm. Một pipeline được gọi là *tái lập* khi cùng đầu vào và cùng tham số luôn cho cùng đầu ra. Điều này đòi hỏi thêm: thuật toán tất định (không phụ thuộc số luồng hay thứ tự lập lịch), ghi lại phiên bản phần mềm và mã băm của dữ liệu đầu vào. Khi đó có thể dùng mã băm của tệp kết quả làm bằng chứng hai lần chạy cho kết quả giống hệt nhau.

## Chương 3. Thiết kế và triển khai pipeline

### 3.1. Kiến trúc tổng thể

Hình 1 là đồ thị có hướng không chu trình (DAG) của pipeline. Nhánh chuẩn bị tham chiếu (trái) chạy song song với nhánh xử lý mẫu (phải); mỗi mẫu là một luồng độc lập trong kênh Nextflow. Pipeline có bốn cấu hình môi trường chạy (`local`, `docker`, `singularity`, `conda`) và hai cấu hình dữ liệu (`test` cho bộ kiểm thử, `giab` cho NA12878).

```text
FETCH_REFERENCE ─┬─> BWA_INDEX ──────────┐
                 ├─> REFERENCE_PREP ─────┤ (tham chiếu, chạy song song)
                 └─> SNPEFF_BUILD ───────┤
FETCH_FASTQ ─> FastQC & fastp ─> BWA-MEM + samtools ─> MarkDuplicates & samtools stats
   ─> GATK HaplotypeCaller ─> bcftools norm & Filter ─> SNPEFF_ANN ─> SOFTWARE_VERSIONS & MULTIQC
                                └─> (tùy chọn, -profile giab) BENCHMARK_VCFEVAL
```

*Hình 1: Kiến trúc luồng xử lý của `bioinfo-germline-nf v1.0.0`. Nét liền: dữ liệu chính (FASTA/FASTQ/BAM/VCF); nét đứt: tệp thống kê (fastp, FastQC, MarkDuplicates, samtools, `bcftools stats`, vcfeval) đưa vào MultiQC. Bước 6c (viền đứt, tùy chọn) chấm cả VCF trước lọc và VCF `PASS`, chỉ chạy khi có bộ chuẩn vàng (`-profile giab`)*

### 3.2. Các mô-đun và quyết định kỹ thuật

- **Tải dữ liệu có kiểm tra**: `FETCH_REFERENCE` và `FETCH_FASTQ` tính SHA-256 của mọi tệp đầu vào; mã băm được ghi vào hồ sơ nguồn gốc của lần chạy.
- **Kiểm soát chất lượng hai chặng**: `FastQC` trước và sau, `fastp` tự phát hiện adapter ở chế độ paired-end, cắt đuôi theo cửa sổ trượt, ngưỡng `--qualified_quality_phred 15` và độ dài tối thiểu 30 nt. Ngưỡng Q15 được chọn thay vì Q20 vì hai mẫu kiểm thử có chất lượng nền quanh Q17 (Mục 4.2.2).
- **Gióng hàng tất định**: `BWA-MEM` ước lượng thống kê insert size theo từng lô đoạn đọc, mà kích thước lô mặc định phụ thuộc số luồng. Tham số `-K 100000000` cố định số base mỗi lô nên kết quả không đổi khi chạy 4 hay 16 luồng. Mỗi BAM được gán đủ thẻ Read Group `@RG` mà GATK bắt buộc, rồi sắp xếp và lập chỉ mục bằng `samtools` [8].
- **Gọi biến thể và lọc cứng theo GATK Best Practices**: `HaplotypeCaller` với `--sample-ploidy 2`; `bcftools norm -m -any` tách đa alen và căn trái *trước* khi lọc, để mỗi dòng là một biến thể; lọc SNP và Indel riêng với các ngưỡng ở Mục 2.5.
- **Chú giải**: `SnpEff` chạy chế độ `build` để tạo cơ sở dữ liệu ngay trong pipeline từ FASTA và GTF (Ensembl cho bộ kiểm thử, GENCODE v44 [14] cho NA12878), không phụ thuộc cơ sở dữ liệu tải sẵn.
- **Truy xuất nguồn gốc**: mỗi mô-đun xuất `versions.yml`; pipeline hợp nhất phiên bản phần mềm và mã băm đầu vào thành `pipeline_provenance.json` và nhúng vào báo cáo `MultiQC` [11].

### 3.3. Bước đối chuẩn và cấu hình `giab`

Bước `BENCHMARK_VCFEVAL` dùng `rtg vcfeval` với tham chiếu ở định dạng SDF và tệp BED vùng tin cậy cao của GIAB. Đánh giá chạy hai lần: trên VCF đã chuẩn hóa *trước lọc* và trên VCF `PASS`, để đo riêng tác động của lọc cứng. Bước này chỉ bật trong cấu hình `giab`, nên cấu hình `test` và tích hợp liên tục không đổi.

Dữ liệu cho cấu hình `giab` được chuẩn bị bằng kịch bản `prepare_giab_chr20.sh` trong thư mục `scripts/`. Thay vì tải cả tệp CRAM của NA12878 nặng hàng chục GB, kịch bản dùng chỉ mục `.crai` để `samtools` đọc từ xa đúng vùng cần thiết, kiểm tra MD5 của tham chiếu khớp trường `M5` trong header CRAM, rồi chuyển về FASTQ paired-end. Nhờ vậy pipeline chạy lại từ đoạn đọc thô như với một mẫu mới. Kịch bản cũng tải bộ chuẩn GIAB, tệp chú giải GENCODE và ghi SHA-256 của mọi tệp vào `dataset_info.json`. Vùng lấy mặc định là `chr20:10.000.001-15.000.000` và đổi được qua biến môi trường `GIAB_START`, `GIAB_END`.

### 3.4. Kiểm thử, tái lập và tích hợp liên tục

- **Kiểm thử tự động**: `tests/verify_outputs.py` kiểm tra 96 tiêu chí trên kết quả của bộ kiểm thử: sự tồn tại của tệp đầu ra, số bản ghi, định dạng tệp và phiên bản phần mềm.
- **Kiểm chứng tái lập**: kịch bản `tests/run_reproducibility_check.sh` chạy pipeline hai lần trong hai thư mục sạch độc lập rồi so SHA-256 của VCF chú giải. Các dòng metadata `##` chứa thời điểm chạy được bỏ trước khi băm, vì chúng luôn khác nhau giữa hai lần chạy dù dữ liệu giống hệt.
- **Tích hợp liên tục**: GitHub Actions dựng image Docker, chạy toàn bộ pipeline trên bộ kiểm thử và chạy bộ kiểm thử tự động ở mỗi Pull Request. Container được chạy với UID của máy chạy để Nextflow ghi được thư mục làm việc.

### 3.5. Dashboard web

Để soát kết quả mà không phải mở từng tệp, nhóm xây dựng dashboard tĩnh bằng `web/build_dashboard.py`, chỉ dùng thư viện chuẩn của Python. Kịch bản đọc thư mục kết quả và nhúng toàn bộ số liệu vào một tệp HTML duy nhất. Giao diện bám theo phong cách slide bài giảng của học phần và có chế độ tối. Dashboard gồm 8 mục:

- chỉ số tổng quan;
- QC và gióng hàng;
- thống kê biến thể và mật độ biến thể dọc vùng;
- tác động SnpEff;
- bảng đối chuẩn GIAB, kèm hộp tự tính đánh đổi của lọc cứng;
- bảng tra cứu biến thể, lọc được theo mẫu, loại, tác động, nhãn GIAB (TP/FP/FN) và gen/vị trí;
- thời gian chạy từng tiến trình;
- phiên bản phần mềm.

Nhấp một dòng trong bảng tra cứu sẽ mở vị trí đó trong trình duyệt hệ gen **igv.js** [20], hiển thị đoạn đọc BAM, VCF chú giải và bộ chuẩn GIAB cạnh nhau. Máy chủ cục bộ `web/serve.py` hỗ trợ HTTP Range nên IGV chỉ đọc đúng đoạn BAM cần xem. Kết quả minh họa ở Mục 4.4.

### 3.6. Vận hành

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

## Chương 4. Thực nghiệm và kết quả

### 4.1. Môi trường thực nghiệm

Các lần chạy được thực hiện trong image Docker `germline-nf-runner:1.0.0` trên máy 8 nhân CPU, chạy cả trên Windows (Docker Desktop) và trên máy Linux của GitHub Actions. Phiên bản phần mềm do pipeline tự ghi nhận được liệt kê ở Bảng 4.

**Bảng 4: Phiên bản phần mềm ghi nhận tự động (`software_versions.yml`)**

| Công cụ | Phiên bản | Chức năng |
|---|---|---|
| `Nextflow` | `24.10.4` | Điều phối luồng, `-resume`, báo cáo trace/DAG |
| `FastQC` /`fastp` | `0.12.1` /`0.23.4` | Đánh giá và lọc chất lượng đoạn đọc |
| `BWA` | `0.7.18-r1243-dirty` | Lập chỉ mục, gióng hàng BWA-MEM |
| `samtools` /`bcftools` | `1.20` /`1.20` | Xử lý BAM; chuẩn hóa, lọc, thống kê VCF |
| `GATK4` | `4.5.0.0` | MarkDuplicates, HaplotypeCaller, VariantFiltration |
| `SnpEff` | `5.2` | Xây cơ sở dữ liệu và chú giải |
| `rtg-tools` | `3.12.1` | `vcfeval`: đối chuẩn với GIAB |
| `MultiQC` | `1.25.1` | Tổng hợp báo cáo QC và phiên bản |
| `igv.js` | `3.8.10` | Trình duyệt hệ gen trong dashboard |

### 4.2. Kết quả trên bộ kiểm thử 3 mẫu

#### 4.2.1. Dữ liệu

Bộ dữ liệu dòng mầm người từ `nf-core/test-datasets` (nhánh `modules`) gồm tham chiếu vùng con `chr22` GRCh38 dài 40.001 bp, chú giải Ensembl tương ứng (gen `CCT8L2` và lân cận), cùng 3 cặp mẫu Illumina paired-end `SAMPLE_01`, `SAMPLE_02`, `SAMPLE_03`. Bộ này dùng để kiểm chứng *kỹ thuật* (chạy trọn, tái lập) và không có bộ chuẩn vàng.

#### 4.2.2. Tiền xử lý và gióng hàng

**Bảng 5: Tiền xử lý (`fastp`), gióng hàng (`BWA-MEM`) và thống kê BAM trên 3 mẫu kiểm thử**

| Chỉ số | `SAMPLE_01` | `SAMPLE_02` | `SAMPLE_03` |
|---|---|---|---|
| Số đoạn đọc thô | 533.472 | 535.442 | 374.690 |
| Tổng số base thô (bp) | 53.374.665 | 53.571.425 | 46.086.870 |
| Hàm lượng GC (%) | 49,23 | 49,32 | 52,58 |
| Q30 trước → sau `fastp` (%) | 0,00 → 0,00 | 0,00 → 0,00 | 91,10 → 92,03 |
| Tỉ lệ giữ lại sau `fastp` (%) | 100,00 | 100,00 | 99,75 |
| Tổng bản ghi BAM (`flagstat`) | 533.555 | 535.533 | 381.226 |
| Đoạn đọc ánh xạ vào `chr22` | 10.148 (1,90%) | 9.879 (1,84%) | 367.806 (96,48%) |
| Ghép cặp đúng (`properly paired`) | 0,17% | 0,24% | 83,77% |
| Tỉ lệ trùng lặp (`MarkDuplicates`) | 38,46% | 36,85% | 32,44% |
| Độ che phủ vùng `chr22` | 20,04% | 19,90% | 30,71% |
| Độ sâu trung bình (`meandepth`) | 9,61× | 9,56× | 489,17× |
| Mean BaseQ / Mean MapQ | 17,3 / 17,4 | 17,3 / 18,0 | 34,7 / 31,1 |

**Nhận xét.** `SAMPLE_01` và `SAMPLE_02` có chất lượng nền quanh Q17 (bộ mô phỏng nhẹ của `nf-core/sarek`), nên nhóm dùng ngưỡng Q15 thay vì Q20 để không lọc trắng dữ liệu. Hai mẫu này chỉ ánh xạ khoảng 1,9% vì bộ đoạn đọc được lấy từ vùng rộng hơn đoạn tham chiếu 40 kb, nên phần lớn đoạn đọc không có chỗ để gióng. Đây là đặc điểm của dữ liệu, không phải lỗi pipeline. `SAMPLE_03` có chất lượng cao (Q30 92%), ánh xạ 96,48% với độ sâu 489×.

#### 4.2.3. Gọi biến thể, lọc và chú giải

**Bảng 6: Biến thể qua các bước gọi, chuẩn hóa, lọc cứng và chú giải SnpEff trên bộ kiểm thử**

| Chỉ số biến thể | `SAMPLE_01` | `SAMPLE_02` | `SAMPLE_03` |
|---|---|---|---|
| Biến thể thô (`HaplotypeCaller`) | 71 | 59 | 504 |
| Bản ghi sau chuẩn hóa (`bcftools norm`)<sup>a</sup> | 71 | 62 | 530 |
| SNP / Indel trước lọc | 67 / 4 | 60 / 1 | 468 / 53 |
| **Biến thể đạt `PASS` (tỉ lệ giữ lại)** | **15 (21,1%)** | **13 (21,0%)** | **365 (68,9%)** |
| SNP / Indel đạt `PASS` | 15 / 0 | 12 / 1 | 328 / 33 |
| Ts/Tv (trước lọc → `PASS`) | 3,47 → 14,00 | 3,62 → 5,00 | 2,87 → 3,21 |
| SnpEff `HIGH` /`MODERATE` | 0 / 0 | 1 / 0 | 3 / 13 |
| SnpEff `LOW` /`MODIFIER` | 0 / 15 | 0 / 12 | 6 / 339 |

<sup>a</sup> SNP + Indel có thể nhỏ hơn tổng bản ghi (ví dụ `SAMPLE_03`: 468 + 53 = 521 < 530). Phần chênh là các bản ghi alen `*` (*spanning deletion*) sinh ra khi `bcftools norm -m -any` tách vị trí đa alen nằm trong một mất đoạn; `bcftools stats` không xếp chúng vào SNP hay Indel.

**Bảng 7: Biến thể `PASS` có tác động `HIGH`/`MODERATE` trên gen `CCT8L2` (`ENST00000359963.4`)**

| Mẫu | Vị trí | REF → ALT | QUAL | Hiệu ứng | Tác động | Protein |
|---|---|---|---|---|---|---|
| `SAMPLE_02` | chr22:18848 | `GGTGGTGGACA` → `G` | 64,60 | `frameshift` | HIGH | `p.Val556fs` |
| `SAMPLE_03` | chr22:18953 | `GGTGCCTGGGC` → `G` | 391,01 | `frameshift` | HIGH | `p.Gly521fs` |
| `SAMPLE_03` | chr22:18970 | `AGTCACTAT` → `A` | 291,97 | `frameshift` | HIGH | `p.His516fs` |
| `SAMPLE_03` | chr22:20474 | `A` → `ACC` | 165,60 | `frameshift` | HIGH | `p.His17fs` |
| `SAMPLE_03` | chr22:20503 | `T` → `C` | 441,64 | `missense` | MODERATE | `p.Thr8Ala` |
| `SAMPLE_03` | chr22:20507 | `T` → `C` | 437,64 | `missense` | MODERATE | `p.Ile6Met` |
| `SAMPLE_03` | chr22:18855 | `G` → `C` | 362,90 | `missense` | MODERATE | `p.Ser557Cys` |

Bộ kiểm thử không có bộ chuẩn vàng, nên các con số trên chỉ cho thấy pipeline chạy đúng về kỹ thuật, chưa nói lên độ chính xác sinh học. Câu hỏi “gọi có đúng không” được trả lời ở Mục 4.3.

#### 4.2.4. Kiểm thử tự động và tái lập

Bộ kiểm thử tự động đạt **96/96** tiêu chí. Hai lần chạy sạch độc lập cho SHA-256 của VCF chú giải **trùng 100%** trên cả 3 mẫu:

- `SAMPLE_01`: `1d502244627fd8e7...560f80`;
- `SAMPLE_02`: `5beb62e7ce95296f...da94ea`;
- `SAMPLE_03`: `5ebb9372554e1a9a...69e88e`.

Kết quả này cũng đạt khi một thành viên khác chạy lại trên máy Windows của mình, và tích hợp liên tục trên GitHub Actions cho kết quả đạt ở mỗi Pull Request.

### 4.3. Kết quả trên dữ liệu thật NA12878

#### 4.3.1. Dữ liệu

Bảng 8 tóm tắt bộ dữ liệu thật, được chuẩn bị bằng kịch bản ở Mục 3.3.

**Bảng 8: Bộ dữ liệu thật dùng để đối chuẩn**

| Thành phần | Giá trị |
|---|---|
| Mẫu | NA12878 = GIAB HG001 (nữ, Utah, CEPH) |
| Đoạn đọc | 1000 Genomes high-coverage, NYGC [2]; `ERR3239334`, Illumina NovaSeq 2×150 nt, khoảng 30× toàn hệ gen |
| Vùng | `chr20:10.000.001-15.000.000` (5 Mb); 595.646 cặp đoạn đọc |
| Tham chiếu | UCSC hg38 `chr20`; MD5 khớp trường `M5` trong header CRAM |
| Chú giải | GENCODE v44 basic, lọc `chr20` [14] |
| Bộ chuẩn vàng | GIAB HG001 NISTv4.2.1 GRCh38 [23]: 7.318 biến thể trong vùng; 4,86 Mb tin cậy cao trong cửa sổ đánh giá |
| Cửa sổ đánh giá | `chr20:10.002.001-14.998.000` (bỏ 2 kb mỗi đầu, nơi đoạn đọc bị cắt cụt khi trích vùng) |

#### 4.3.2. Chất lượng đoạn đọc và gióng hàng

Dữ liệu NovaSeq có chất lượng rất cao: Q30 đạt 97,39% trước lọc và 97,53% sau lọc, `fastp` giữ lại 99,58% số đoạn đọc. Có 99,98% số đoạn đọc ánh xạ được và 99,92% ghép cặp đúng. Tỉ lệ trùng lặp là 10,78%, MAPQ trung bình 59,8, insert size trung bình 440 bp. Độ sâu trên vùng gọi biến thể là **35,5×**, khớp với độ phủ khoảng 30× mà 1000 Genomes công bố.

#### 4.3.3. Biến thể gọi được

Trước lọc có 8.254 bản ghi (6.503 SNP, 1.714 Indel, 37 alen `*`), Ts/Tv = 2,03. Sau lọc còn **8.185 bản ghi `PASS`** (6.438 SNP, 1.710 Indel), Ts/Tv = 2,05. Giá trị này nằm trong khoảng 2,0–2,1 thường gặp của hệ gen người toàn bộ (Mục 2.5), là một dấu hiệu gián tiếp rằng tập SNP ít nhiễu. SnpEff xếp 1 biến thể `HIGH` (`splice_donor` trong `LINC01722`), 8 `MODERATE` (missense trong `ANKEF1`, `SLX4IP`, `SPTLC3`, `ESF1`, `SEL1L2`, `FLRT3`), 17 `LOW` và 8.122 `MODIFIER`. Cả 9 biến thể `HIGH`/`MODERATE` đều được GIAB xác nhận là đúng (TP).

#### 4.3.4. Độ chính xác so với GIAB

**Bảng 9: Kết quả `rtg vcfeval` của NA12878 so với GIAB HG001 v4.2.1, trong vùng tin cậy cao**

| Mức | Loại | Chuẩn | TP | FP | FN | Precision | Recall | F1 |
|---|---|---|---|---|---|---|---|---|
| Trước lọc | SNP | 6.077 | 6.051 | 16 | 26 | 99,74% | 99,57% | 99,65% |
| Trước lọc | Indel | 981 | 973 | 5 | 8 | 99,52% | 99,18% | 99,35% |
| **Sau lọc (`PASS`)** | **SNP** | 6.077 | 6.014 | 3 | 63 | **99,95%** | 98,96% | **99,45%** |
| **Sau lọc (`PASS`)** | **Indel** | 981 | 973 | 5 | 8 | 99,52% | 99,18% | **99,35%** |

Cột TP là $TP_{\text{truth}}$ (số biến thể của bộ chuẩn được gọi đúng), dùng cho Recall. Precision tính theo $TP_{\text{call}}$ là số dòng tương ứng trong VCF của pipeline (Mục 2.7): SNP 6.055 trước lọc và 6.018 sau lọc, Indel 1.032. Indel có $TP_{\text{call}}$ lớn hơn $TP_{\text{truth}}$ vì một biến thể có thể ứng với nhiều dòng ở phía pipeline (chẳng hạn khi `bcftools norm -m -any` tách vị trí đa alen); ví dụ 1.032 / (1.032 + 5) = 99,52%.

Với độ phủ khoảng 35×, pipeline gọi đúng hơn 99% biến thể trong vùng tin cậy cao. Mức này tương đương các kết quả thường được báo cáo cho pipeline GATK trên NA12878 ở độ phủ tương tự. Bước đối chuẩn cũng được tự kiểm tra: khi lấy chính VCF `PASS` của `SAMPLE_03` làm “chuẩn” cho nó, kết quả ra đúng P = R = F1 = 100%, chứng tỏ bước chấm không tự sinh ra sai lệch.

#### 4.3.5. Tác động của lọc cứng

So hai mức trong Bảng 9: lọc cứng **loại được 13 dương tính giả SNP** (16 → 3) nhưng **bỏ mất 37 SNP đúng** (6.051 → 6.014). Vì vậy Precision tăng nhưng Recall giảm nhiều hơn, khiến F1 giảm từ 99,65% xuống 99,45%. Với Indel, bộ lọc không làm thay đổi kết quả. Bảng 10 cho thấy tiêu chí nào gây ra sự đánh đổi này.

**Bảng 10: Tiêu chí lọc đã loại các SNP đúng (TP) và dương tính giả (FP); một biến thể có thể vi phạm nhiều tiêu chí**

| Nhãn `FILTER` | TP bị loại | FP bị loại |
|---|---|---|
| `HighSOR` (SOR > 3) | 23 | 7 |
| `LowMQ` (MQ < 40) | 9 | 3 |
| `HighSOR;LowMQ` | 2 | 1 |
| `LowQD` (QD < 2) | 2 | 2 |
| `LowMQ;LowQD` | 1 | 0 |
| **Tổng** | **37** | **13** |

Cộng cả các tổ hợp, riêng ngưỡng `SOR > 3` (lệch mạch) loại 25 SNP đúng nhưng chỉ bỏ được 8 dương tính giả. Ngưỡng lọc cứng của GATK được chọn để an toàn cho mọi loại dữ liệu; với dữ liệu PCR-free độ phủ cao như NovaSeq, ngưỡng này quá chặt. Ngưỡng lọc là một **lựa chọn đánh đổi** giữa Precision và Recall, không phải “sự thật sinh học”, và chỉ khi có bộ chuẩn vàng mới đo được cái giá của lựa chọn đó.

#### 4.3.6. Phân tích lỗi

**8 dương tính giả sau lọc** (3 SNP, 5 Indel) đều được nhóm mở ra soát trên IGV và đối chiếu trình tự tham chiếu. Hai nhóm dưới đây chồng lấn: 3 ca (`10.153.762`, `11.434.232`, `13.998.954`) vừa sai kiểu gen vừa nằm trong vùng lặp; chỉ `12.587.375` không thuộc nhóm nào.

- **4/8 là sai kiểu gen tại vị trí có biến thể thật**, không phải biến thể “bịa”:

  - `chr20:12.804.219`: pipeline gọi dị hợp `0/1`, GIAB ghi đồng hợp `1/1`;
  - `chr20:13.998.954`: pipeline gọi `1/1`, GIAB ghi `0/1`;
  - `chr20:10.153.762` và `11.434.232`: hai vị trí đa alen `1/2`, pipeline chỉ gọi được một alen.

- **6/8 nằm trong vùng lặp ngắn hoặc độ phức tạp thấp**: chuỗi poly-A dài 18 nt (`11.434.232`, `13.998.954`), poly-T (`14.990.497`), lặp `(AAAG)`<sub>n</sub> (`10.153.762`), và cụm giàu C (`10.333.489` cùng `10.333.494`, hai biến thể cách nhau 5 bp, QUAL thấp). Đây đúng là kiểu lỗi trượt polymerase khi sao chép chuỗi lặp và gióng hàng sai vị trí Indel, đã nêu ở phần “Nguồn sai số” của Bài 12.

**63 SNP bị bỏ sót sau lọc** gồm 26 SNP mà `HaplotypeCaller` không gọi ra và 37 SNP bị lọc cứng loại. Như vậy hơn một nửa số bỏ sót đến từ bộ lọc, không phải từ bước gọi biến thể.

#### 4.3.7. Hiệu năng

Trên NA12878 với 8 CPU, toàn bộ pipeline chạy trong **2 phút 54 giây**. Bước tốn thời gian nhất là `HaplotypeCaller` (45,8 s); bước tốn bộ nhớ nhất là `MarkDuplicates` (đỉnh RSS 4,2 GB); `BENCHMARK_VCFEVAL` mất 9,2 s cho cả hai mức. Trên bộ kiểm thử, điểm nghẽn là `HaplotypeCaller` của `SAMPLE_03` (2 phút 20 giây) vì độ sâu 489×.

### 4.4. Dashboard web

Hình 2 là dashboard của lần chạy NA12878: trang đầu với chỉ số tổng quan và mục đối chuẩn GIAB. Hình 3 minh họa thao tác soát lỗi: lọc bảng tra cứu theo nhãn FP rồi nhấp vào một dòng để mở vị trí đó trong IGV.

![Hình 2](../docs/images/dashboard_giab.png)

![Hình 2](../docs/images/dashboard_benchmark.png)

*Hình 2: Dashboard: trang đầu và chỉ số tổng quan (trên); bảng đối chuẩn GIAB và hộp đánh đổi của lọc cứng (dưới)*

![Hình 3](../docs/images/dashboard_igv.png)

*Hình 3: Lọc 8 dương tính giả rồi mở `chr20:10.153.762` trong IGV: đoạn đọc BAM có mất đoạn tại vùng lặp `(AAAG)`<sub>n</sub>; GIAB ghi hai alen (`1/2`) trong khi VCF của pipeline chỉ có một*

## Chương 5. Kết luận

### 5.1. Kết quả đạt được

Nhóm đã xây dựng pipeline gọi biến thể dòng mầm hoàn chỉnh bằng Nextflow DSL2, đóng gói trong container ghim phiên bản, chạy từ đoạn đọc thô đến VCF chú giải bằng một lệnh. Pipeline được kiểm chứng ở hai tầng:

- **Kỹ thuật:** bộ kiểm thử đạt 96/96 tiêu chí, SHA-256 của kết quả trùng 100% giữa các lần chạy và giữa các máy, tích hợp liên tục kiểm tra mỗi thay đổi.
- **Sinh học:** trên dữ liệu thật NA12878, F1 so với bộ chuẩn GIAB đạt 99,45% cho SNP và 99,35% cho Indel trong vùng tin cậy cao.

Phân tích lỗi chỉ ra một điểm cụ thể để cải tiến là ngưỡng lọc `SOR`, và cho thấy các lỗi còn lại tập trung ở vùng lặp ngắn, đúng với các nguồn sai số đã học. Dashboard web giúp đi ngược từ con số thống kê về bằng chứng của từng đoạn đọc. Đề tài đáp ứng mục tiêu của học phần là đi *từ dữ liệu thô đến kết luận có kiểm chứng, và nói rõ kết luận dừng ở đâu*.

### 5.2. Hạn chế

- **Phạm vi đối chuẩn còn hẹp:** mới đo trên 1 mẫu, 5 Mb của `chr20` (khoảng 0,16% hệ gen) và chỉ trong vùng tin cậy cao. Vùng khó (lặp đoạn, MHC, nhiễm sắc thể giới tính) có thể cho kết quả kém hơn.
- **Lọc cứng chưa tối ưu:** như Mục 4.3.5 cho thấy, ngưỡng `SOR` mặc định làm mất SNP đúng.
- **Chưa có hiệu chỉnh chất lượng base và gọi đồng thời nhiều mẫu:** pipeline gọi từng mẫu độc lập, chưa áp dụng `BaseRecalibrator`.
- **Chưa có chú giải lâm sàng:** mức tác động `HIGH` theo SnpEff chưa có nghĩa là gây bệnh.

### 5.3. Hướng phát triển

- Chạy trên toàn bộ `chr20` hoặc toàn hệ gen, thêm các mẫu HG002–HG007, và báo cáo độ chính xác theo từng loại vùng bằng bộ *GIAB stratifications*.
- Chọn ngưỡng lọc có căn cứ bằng bộ chuẩn (chọn trên một vùng hoặc mẫu, kiểm tra trên vùng hoặc mẫu khác để tránh quá khớp), hoặc thay bằng VQSR/CNNScoreVariants khi có nhiều mẫu.
- Thêm hiệu chỉnh chất lượng base (BQSR, dùng dbSNP và Mills) và gọi đồng thời nhiều mẫu qua gVCF (`GenomicsDBImport` + `GenotypeGVCFs`) cho nghiên cứu quần thể.
- Bổ sung tần số alen quần thể (gnomAD) và phân loại ý nghĩa lâm sàng (ClinVar) trước khi diễn giải ý nghĩa bệnh của biến thể.

## Tài liệu tham khảo

1. Andrews, Simon (2010). FastQC: a quality control tool for high throughput sequence data. *Babraham Bioinformatics, https://www.bioinformatics.babraham.ac.uk/projects/fastqc/*.
2. Byrska-Bishop, Marta; Evani, Uday S.; Zhao, Xuefang; others (2022). High-coverage whole-genome sequencing of the expanded 1000 Genomes Project cohort including 602 trios. *Cell, 185(18), 3426–3440*.
3. Chen, Shifu; Zhou, Yanqing; Chen, Yaru; Gu, Jia (2018). fastp: an ultra-fast all-in-one FASTQ preprocessor. *Bioinformatics, 34(17), i884–i890*.
4. Cingolani, Pablo; Platts, Adrian; Wang, Le Lily; Coon, Melissa; Nguyen, Tung; Wang, Luan; Land, Susan J; Lu, Xiangyi; Ruden, Douglas M (2012). A program for annotating and predicting the effects of single nucleotide polymorphisms, SnpEff: SNPs in the genome of Drosophila melanogaster strain w1118; iso-2; iso-3. *Fly, 6(2), 80–92*.
5. Cleary, John G.; Braithwaite, Ross; Gaastra, Kurt; Hilbush, Brian S.; Inglis, Stuart; Irvine, Sean A.; Jackson, Alan; Littin, Richard; Rathod, Mehul; Ware, David; Zook, Justin M.; Trigg, Len; De La Vega, Francisco M. (2015). Comparing Variant Call Files for Performance Benchmarking of Next-Generation Sequencing Variant Calling Pipelines. *bioRxiv*.
6. Cock, Peter J. A.; Fields, Christopher J.; Goto, Naohisa; Heuer, Michael L.; Rice, Peter M. (2010). The Sanger FASTQ file format for sequences with quality scores, and the Solexa/Illumina FASTQ variants. *Nucleic Acids Research, 38(6), 1767–1771*.
7. Danecek, Petr; Auton, Adam; Abecasis, Goncalo; Albers, Cornelis A.; Banks, Eric; DePristo, Mark A.; Handsaker, Robert E.; Lunter, Gerton; Marth, Gabor T.; Sherry, Stephen T.; McVean, Gilean; Durbin, Richard; 1000 Genomes Project Analysis Group (2011). The variant call format and VCFtools. *Bioinformatics, 27(15), 2156–2158*.
8. Danecek, Petr; Bonfield, James K; Liddle, Jennifer; Marshall, John; Ohan, Valeriu; Pollard, Martin O; Whitwham, Andrew; Keane, Thomas; McCarthy, Shane A; Davies, Robert M; Li, Heng (2021). Twelve years of SAMtools and BCFtools. *GigaScience, 10(2), giab008*.
9. DePristo, Mark A.; Banks, Eric; Poplin, Ryan; Garimella, Kiran V.; Maguire, Jared R.; Hartl, Christopher; Philippakis, Anthony A.; del Angel, Guillermo; Rivas, Manuel A.; Hanna, Matt; McKenna, Aaron; Fennell, Tim J.; Kernytsky, Andrew M.; Sivachenko, Andrey Y.; Cibulskis, Kristian; Gabriel, Stacey B.; Altshuler, David; Daly, Mark J. (2011). A framework for variation discovery and genotyping using next-generation DNA sequencing data. *Nature Genetics, 43(5), 491–498*.
10. Di Tommaso, Paolo; Chatzou, Maria; Floden, Evan W; Barja, Pablo Prieto; Palumbo, Emilio; Notredame, Cedric (2017). Nextflow enables reproducible computational workflows. *Nature Biotechnology, 35(4), 316–319*.
11. Ewels, Philip; Magnusson, Måns; Lundin, Sverker; Käller, Max (2016). MultiQC: summarize analysis results for multiple tools and samples in a single report. *Bioinformatics, 32(19), 3047–3048*.
12. Ewels, Philip A; Peltzer, Alexander; Fillinger, Sven; Patel, Harshil; Alneberg, Johannes; Wilm, Andreas; Garcia, Maxime Ulysse; Di Tommaso, Paolo; Nahnsen, Sven (2020). The nf-core framework for community-curated bioinformatics pipelines. *Nature Biotechnology, 38(3), 276–278*.
13. Ewing, Brent; Green, Phil (1998). Base-calling of automated sequencer traces using Phred. II. Error probabilities. *Genome Research, 8(3), 186–194*.
14. Frankish, Adam; Carbonell-Sala, Silvia; Diekhans, Mark; others (2023). GENCODE: reference annotation for the human and mouse genomes in 2023. *Nucleic Acids Research, 51(D1), D942–D949*.
15. Krusche, Peter; Trigg, Len; Boutros, Paul C.; Mason, Christopher E.; De La Vega, Francisco M.; Moore, Benjamin L.; others (2019). Best practices for benchmarking germline small-variant calls in human genomes. *Nature Biotechnology, 37, 555–560*.
16. Li, Heng (2013). Aligning sequence reads, clone sequences and assembly contigs with BWA-MEM. *arXiv preprint arXiv:1303.3997*.
17. Li, Heng; Durbin, Richard (2009). Fast and accurate short read alignment with Burrows-Wheeler transform. *Bioinformatics, 25(14), 1754–1760*.
18. Li, Heng; Handsaker, Bob; Wysoker, Alec; Fennell, Tim; Ruan, Jue; Homer, Nils; Marth, Gabor; Abecasis, Goncalo; Durbin, Richard; 1000 Genome Project Data Processing Subgroup (2009). The Sequence Alignment/Map format and SAMtools. *Bioinformatics, 25(16), 2078–2079*.
19. Poplin, Ryan; Ruano-Rubio, Valentin; DePristo, Mark A; Fennell, Tim J; Carneiro, Mauricio O; Van der Auwera, Geraldine A; Kling, David E; Gauthier, Laura D; Levy-Moonshine, Ami; Roazen, David; others (2018). Scaling accurate genetic variant discovery to tens of thousands of samples. *bioRxiv, 201178*.
20. Robinson, James T.; Thorvaldsdottir, Helga; Turner, Douglass; Mesirov, Jill P. (2023). igv.js: an embeddable JavaScript implementation of the Integrative Genomics Viewer (IGV). *Bioinformatics, 39(1), btac830*.
21. Tan, Adrian; Abecasis, Gonçalo R.; Kang, Hyun Min (2015). Unified representation of genetic variants. *Bioinformatics, 31(13), 2202–2204*.
22. Van der Auwera, Geraldine A; O'Connor, Brian D (2020). Genomics in the Cloud: Using Docker, GATK, and WDL in Terra. *O'Reilly Media*.
23. Zook, Justin M; McDaniel, Jennifer; Olson, Nathan D; Wagner, Justin; Parikh, Hemang; Heaton, Haynes; Irvine, Sean A; Trigg, Len; Truty, Rebecca; McLean, Cory Y; others (2019). An open resource for accurately benchmarking small variant and reference calls. *Nature Biotechnology, 37(5), 561–566*.
