# KỊCH BẢN THUYẾT TRÌNH CHI TIẾT — NHÓM 08

> **Học phần:** MAT3390 – Nhập môn Tin sinh học (ĐHKHTN – ĐHQGHN)  
> **Đề tài:** *Pipeline gọi biến thể dòng mầm bằng Nextflow DSL2 — Từ FASTQ đến VCF chú giải, đối chuẩn GIAB và dashboard web*  
> **Slide tương ứng:** `docs/DO_AN_CUOI_KI_slides.pdf` (17 slide, 19 trang PDF — phiên bản mới nhất `f97542b`)  
> **Tổng thời lượng:** **12 phút trình bày** (~4 phút/người) + **3–5 phút hỏi đáp**

---

## 1. Phân công & Mốc bấm giờ tổng thể

| Phần | Người trình bày | MSV | Slide (Trang PDF) | Mốc đồng hồ | Trọng tâm |
|---|---|---|---|---|---|
| **Phần 1** | **Lê Thái Hùng Anh** | `23001494` | Slide 1–6 (p. 1–6) | `00:00 – 04:00` | Đặt vấn đề, 6 câu hỏi, 2 bộ dữ liệu, kiến trúc Nextflow |
| **Phần 2** | **Nguyễn Hữu An** | `23001493` | Slide 7–11 (p. 7–12) | `04:00 – 08:00` | 4 quyết định kỹ thuật, Tầng 1, NA12878, GIAB & bảng kết quả |
| **Phần 3** | **Nguyễn Khắc Huy** | `23001525` | Slide 12–17 (p. 13–19) | `08:00 – 12:00` | Đánh đổi lọc cứng, soi 8 FP trên IGV, Dashboard, giới hạn & tổng kết |

### Quy ước ký hiệu sân khấu trong kịch bản
- `[CHUYỂN SLIDE]` — Bấm sang slide tiếp theo.
- `[BẤM HIỆN ĐÁP ÁN]` — Bấm bước thứ 2 của slide có hiệu ứng ẩn/hiện (**chỉ có ở Slide 10 và Slide 16**).
- `[CHỈ ...]` — Đưa tay / con trỏ / tia laser hướng mắt người nghe vào đúng vị trí trên slide.
- `[NHẤN]` — Nói chậm lại một nhịp, lên giọng rõ ràng ở cụm từ khóa.
- `[DỪNG 10s]` — Ngừng lại chờ lớp suy nghĩ và trả lời tương tác.

> **Nguyên tắc vàng khi nói:** Không đọc lại chữ trên slide; nói tự nhiên ở tốc độ vừa phải (~140 từ/phút). Nếu thấy lố giờ ở mốc `04:00` hoặc `08:00`, người tiếp theo rút gọn phần liệt kê số phụ nhưng **giữ nguyên thông điệp chính và 2 tương tác ở Slide 10 & Slide 16**.

---

# PHẦN 1 · LÊ THÁI HÙNG ANH (Slide 1–6 · `00:00 – 04:00`)

---

## Slide 1 · Trang bìa (`00:00 – 00:25` · 25 giây · PDF p. 1)

**Mục tiêu:** Chào hỏi ngắn gọn, giới thiệu 3 thành viên và đặt ngay điểm nhấn "ô màu vàng: Đối chuẩn GIAB".

> **Lời nói:**  
> "Em chào cô và các bạn. Nhóm 08 — gồm em là Hùng Anh, bạn Hữu An và bạn Khắc Huy — xin trình bày đồ án: **Pipeline gọi biến thể dòng mầm bằng Nextflow DSL2**.  
> `[CHỈ KHUNG PHẢI]` Sơ đồ bên phải là toàn bộ câu chuyện hôm nay: từ đọc mảnh FASTQ, ghép tham chiếu, đến tìm biến thể VCF như Bài 12. Điểm nhấn nhóm làm sâu hơn là `[CHỈ Ô VÀNG]` **ô cuối cùng: đối chuẩn GIAB** để kiểm chứng xem kết quả có thực sự đúng không."

`[CHUYỂN SLIDE]`

---

## Slide 2 · Nội dung chính (`00:25 – 00:50` · 25 giây · PDF p. 2)

**Mục tiêu:** Cho lớp bản đồ 5 chặng rõ ràng để dễ theo dõi.

> **Lời nói:**  
> "Bài gồm 5 phần. Em trình bày phần đặt câu hỏi, dữ liệu và kiến trúc pipeline. Bạn An trình bày quyết định kỹ thuật, kiểm chứng tái lập và đối chuẩn dữ liệu thật. Bạn Khắc Huy sẽ phân tích lỗi trên IGV, giới thiệu dashboard và tổng kết."

`[CHUYỂN SLIDE]`

---

## Slide 3 · Pipeline chạy xong. Biến thể có đúng không? (`00:50 – 01:30` · 40 giây · PDF p. 3)

**Mục tiêu:** Tách rạch ròi 2 tầng kiểm chứng (Kỹ thuật vs Sinh học) — đây là xương sống của cả đồ án.

> **Lời nói:**  
> "Một pipeline chạy không báo lỗi `[NHẤN]` mới chỉ chứng minh nó **chạy được**, chưa chứng minh biến thể gọi ra là **đúng**. Muốn chấm điểm từng biến thể thì cần một mẫu đã có đáp án.  
> Vì vậy nhóm kiểm chứng theo **hai tầng**:  
> `[CHỈ HỘP XANH]` **Tầng 1 — kỹ thuật:** chạy trọn vẹn, đủ đầu ra, và chạy lại trên máy khác vẫn ra giống hệt từng byte.  
> `[CHỈ HỘP ĐỎ]` **Tầng 2 — sinh học:** chạy mẫu đã có chuẩn vàng **GIAB** để đếm chính xác số biến thể đúng, thừa và sót."

`[CHUYỂN SLIDE]`

---

## Slide 4 · Sáu câu hỏi kiểm soát (`01:30 – 02:10` · 40 giây · PDF p. 4)

**Mục tiêu:** Chứng minh đồ án bám sát khung tư duy 6 câu hỏi của học phần; nhấn vào quyết định chọn *mapping* và nói rõ giới hạn từ đầu.

> **Lời nói:**  
> "Nhóm thiết kế bài toán theo đúng **sáu câu hỏi kiểm soát** của học phần.  
> Câu hỏi là tìm SNP và Indel so với hệ gen tham chiếu người **GRCh38**, từ read Illumina paired-end được kiểm soát chất lượng xuyên suốt.  
> `[CHỈ Ô 4]` Ở câu 4, nhóm chọn **mapping** bằng BWA-MEM chứ không lắp ráp *de novo* vì người đã có tham chiếu chuẩn; sau đó dùng **HaplotypeCaller** lắp ráp cục bộ để gọi tốt cả Indel.  
> `[CHỈ Ô 5 VÀ 6]` Đầu ra có VCF, điểm F1 so với GIAB, chú giải SnpEff — và nói rõ giới hạn từ đầu: 1 mẫu, 5 Mb, lọc cứng."

`[CHUYỂN SLIDE]`

---

## Slide 5 · Hai bộ dữ liệu, hai mục đích (`02:10 – 03:00` · 50 giây · PDF p. 5)

**Mục tiêu:** Làm rõ vì sao phải có 2 bộ dữ liệu và nêu điểm kỹ thuật thông minh khi trích 5 Mb từ tệp CRAM từ xa.

> **Lời nói:**  
> "Ứng với hai tầng, nhóm dùng **hai bộ dữ liệu**.  
> `[CHỈ CỘT TRÁI]` **Bộ test nf-core**: 3 mẫu người trên đoạn 40 kb của `chr22`, chạy nhanh cho CI nhưng **không có đáp án**, nên chỉ kiểm chứng kỹ thuật.  
> `[CHỈ CỘT PHẢI]` **Dữ liệu thật NA12878** — chính là mẫu chuẩn **HG001** của GIAB, giải trình tự NovaSeq 2×150 từ 1000 Genomes. Nhóm lấy **5 Mb trên `chr20`** với gần **600 nghìn cặp đọc** và có đầy đủ đáp án.  
> `[CHỈ HỘP VÀNG]` Thay vì tải cả tệp CRAM nặng hàng chục GB, nhóm dùng chỉ mục `.crai` đọc từ xa đúng 5 Mb rồi **đổi về FASTQ thô**, để pipeline chạy lại toàn bộ từ đầu như một mẫu mới."

`[CHUYỂN SLIDE]`

---

## Slide 6 · Kiến trúc pipeline Nextflow DSL2 (`03:00 – 04:00` · 60 giây · PDF p. 6)

**Mục tiêu:** Đi một lượt mạch lạc từ trái sang phải qua 7 bước chính + nhánh tham chiếu song song + nhánh đối chuẩn tùy chọn, rồi bàn giao mượt sang An.

> **Lời nói:**  
> "Đây là kiến trúc **Nextflow DSL2** của nhóm: mỗi ô là một mô-đun chạy trong container ghim sẵn phiên bản.  
> `[CHỈ HÀNG CHÍNH TỪ TRÁI SANG PHẢI]` Luồng từng mẫu đi qua 7 bước: tải và kiểm SHA-256 → QC bằng FastQC, fastp → gióng hàng BWA-MEM và MarkDuplicates → gọi biến thể bằng HaplotypeCaller → chuẩn hóa và lọc cứng ra PASS → chú giải SnpEff → gom báo cáo MultiQC.  
> `[CHỈ NHÁNH XANH DƯƠNG]` Nhánh xanh dương chuẩn bị tham chiếu, chỉ mục BWA và cơ sở dữ liệu SnpEff chạy **song song** với nhánh mẫu.  
> `[CHỈ Ô ĐỎ 06c]` Ô đỏ nét đứt là bước đối chuẩn `rtg vcfeval`, tự bật khi dùng `-profile giab`. Toàn bộ chạy bằng **một lệnh duy nhất** trên 4 môi trường.  
>   
> **Câu chuyển sang An:** Bên trong kiến trúc này, nhóm đã chọn những quyết định kỹ thuật nào để kết quả vừa tái lập vừa đối chuẩn được? Em xin mời bạn **Hữu An** tiếp tục."

`[CHUYỂN SLIDE — ĐỔI NGƯỜI NÓI: HUY → AN (Mốc chuẩn: 04:00)]`

---

# PHẦN 2 · NGUYỄN HỮU AN (Slide 7–11 · `04:00 – 08:00`)

---

## Slide 7 · Bốn quyết định kỹ thuật đáng chú ý (`04:00 – 04:50` · 50 giây · PDF p. 7)

**Mục tiêu:** Giải thích ngắn gọn *tại sao* chọn 4 kỹ thuật này; cài câu móc (foreshadowing) vào Quyết định số 3 cho Slide 11–12.

> **Lời nói:**  
> "Em chào cô và các bạn, em là Hữu An. Nhóm chốt **bốn quyết định kỹ thuật** then chốt:  
> `[CHỈ Ô 1]` **Một, gióng hàng tất định:** mặc định BWA-MEM chia lô theo số luồng CPU nên chạy 4 hay 16 nhân có thể ra BAM hơi lệch. Cố định kích thước lô bằng cờ `-K` giúp kết quả y hệt nhau.  
> `[CHỈ Ô 2]` **Hai, chuẩn hóa trước khi lọc:** dùng `bcftools norm` tách đa alen và căn trái Indel để mỗi biến thể chỉ có một cách viết duy nhất.  
> `[CHỈ Ô 3]` **Ba, lọc cứng theo ngưỡng GATK** riêng cho SNP và Indel dựa trên QD, QUAL, lệch mạch SOR/FS, MQ và DP. `[NHẤN]` Các bạn nhớ giúp em quyết định số 3 này, nó sẽ quay lại rất bất ngờ ở phần kết quả.  
> `[CHỈ Ô 4]` **Bốn, truy xuất nguồn gốc:** gom `versions.yml` và mã băm SHA-256 đầu vào thành tệp `provenance.json`."

`[CHUYỂN SLIDE]`

---

## Slide 8 · Tầng 1: chạy đúng và chạy lại ra y hệt (`04:50 – 05:35` · 45 giây · PDF p. 8)

**Mục tiêu:** Khẳng định Tầng 1 đạt 100%, và **chủ động giải thích con số 1,90%** trước khi người nghe kịp thắc mắc.

> **Lời nói:**  
> "Ở **Tầng 1 — kỹ thuật** trên 3 mẫu kiểm thử, pipeline đạt **96/96** tiêu chí kiểm thử tự động. Khi chạy lại sạch 2 lần — kể cả trên máy Windows của thành viên khác — `[NHẤN]` mã băm **SHA-256 của cả 3 VCF trùng khớp 100%**, và GitHub Actions CI xanh ở mọi Pull Request.  
> `[CHỈ BẢNG BÊN PHẢI]` Có thể các bạn sẽ thắc mắc vì sao `SAMPLE_01` và `SAMPLE_02` chỉ ánh xạ **1,90%** và **1,84%**, còn `SAMPLE_03` đạt **96,48%**?  
> Đây **không phải lỗi**: hai mẫu đầu chứa read của cả `chr22` nhưng tham chiếu test chỉ là lát cắt 40 kb, nên ~98% read nằm ngoài vùng đó; còn mẫu 3 đã được lọc riêng cho đúng đoạn 40 kb này."

`[CHUYỂN SLIDE]`

---

## Slide 9 · NA12878: dữ liệu thật chất lượng cao (`05:35 – 06:15` · 40 giây · PDF p. 9)

**Mục tiêu:** Chứng minh đầu vào dữ liệu thật sạch, đạt chuẩn trước khi đối chuẩn; chỉ ra chỉ số sinh học kinh điển `Ts/Tv = 2,05`.

> **Lời nói:**  
> "Sang dữ liệu thật **NA12878** vùng 5 Mb `chr20`:  
> `[CHỈ BẢNG TRÁI]` Đầu vào rất sạch: **97,5%** base đạt Q30 sau lọc, **99,98%** ánh xạ, độ sâu vùng gọi **35,5×** và trùng lặp chỉ **10,8%**.  
> `[CHỈ KHUNG PHẢI]` Pipeline gọi được **8.185 biến thể PASS** (6.438 SNP, 1.710 Indel), tỉ số **Ts/Tv đạt 2,05** — đúng chuẩn 2,0–2,1 của hệ gen người. Chú giải SnpEff ghi nhận **1 biến thể HIGH** (`LINC01722`) và **8 MODERATE** — đối chiếu GIAB thì **cả 9 đều là dương tính thật**."

`[CHUYỂN SLIDE]`

---

## Slide 10 · Chấm điểm bằng bộ chuẩn vàng GIAB (`06:15 – 07:10` · 55 giây · PDF p. 10–11 · **2 BƯỚC REVEAL**)

**Mục tiêu:** Giải thích TP/FP/FN, tương tác nhanh 15 giây với lớp ở ca D (`1/1` vs `0/1`), và nhấn vai trò của `rtg vcfeval`.

> **Lời nói (Trang 10 — Đáp án đang ẨN):**  
> "Nhóm chấm điểm trên **4,86 Mb vùng tin cậy cao** bằng **`rtg vcfeval`** — công cụ so khớp theo **haplotype** theo chuẩn GA4GH.  
> `[CHỈ VENN TRÁI]` Gọi đúng là **TP**, thừa là **FP**, sót là **FN**.  
> `[CHỈ BẢNG PHẢI]` Em có một câu đố nhanh cho cả lớp ở bảng bên phải: ca A trùng khớp là đúng, ca B gọi thừa là FP, ca C bỏ sót là FN. `[NHẤN]` Nhưng ở **ca D**: GIAB là `1/1`, pipeline gọi đúng vị trí nhưng ra `0/1` — theo các bạn tính là đúng, thừa, sót hay cả hai ạ?"  
>   
> `[DỪNG 8–10s — CHỜ LỚP TRẢ LỜI]`  
>   
> `[BẤM HIỆN ĐÁP ÁN — Chuyển sang PDF p. 11]`  
> "Chính xác ạ! Ca D tính **vừa FP vừa FN**, vì `vcfeval` chấm cả **kiểu gen**. Các bạn nhớ ca D này nhé, lát nữa sẽ gặp lại ngay trên dữ liệu thật."

`[CHUYỂN SLIDE]`

---

## Slide 11 · Tầng 2: hơn 99% biến thể được gọi đúng (`07:10 – 08:00` · 50 giây · PDF p. 12)

**Mục tiêu:** Báo cáo ngắn gọn kết quả F1 > 99% cho cả SNP và Indel, rồi **tung câu hỏi nút thắt** về chuyện F1 giảm sau khi lọc để chuyển mượt sang Khắc Huy.

> **Lời nói:**  
> "Và đây là bảng điểm **Tầng 2** trên NA12878.  
> `[CHỈ TỔNG QUAN BẢNG]` Cả hai loại biến thể đều vượt mốc **F1 trên 99%**: sau lọc, **SNP đạt F1 99,45%** (Precision **99,95%**), còn **Indel đạt F1 99,35%** với chỉ 5 FP và 8 FN.  
> `[CHỈ 2 DÒNG SNP]` Nhưng nhìn kỹ hai dòng SNP có một điểm rất đáng chú ý: sau khi áp dụng bộ lọc cứng GATK ở quyết định số 3, FP giảm mạnh từ 16 xuống **3**, nhưng FN tăng vọt từ 26 lên **63**, làm **F1 giảm từ 99,65% xuống 99,45%**.  
>   
> `[CHỈ HỘP VÀNG]` **Câu chuyển sang Khắc Huy:** Phải chăng bộ lọc đang làm hại nhiều hơn làm lợi? Và 8 dương tính giả còn lại là gì? Em xin mời bạn **Khắc Huy** giải đáp ạ."

`[CHUYỂN SLIDE — ĐỔI NGƯỜI NÓI: AN → HÙNG ANH (Mốc chuẩn: 08:00)]`

---

# PHẦN 3 · NGUYỄN KHẮC HUY (Slide 12–17 · `08:00 – 12:00`)

---

## Slide 12 · Lọc cứng: được gì, mất gì? (`08:00 – 08:50` · 50 giây · PDF p. 13)

**Mục tiêu:** Giải mã hiện tượng F1 giảm ở Slide 11 bằng biểu đồ thanh ngang; rút ra bài học cốt lõi về đánh đổi Precision ↔ Recall.

> **Lời nói:**  
> "Em chào cô và các bạn, em là Khắc Huy. Để xem bộ lọc cứng vừa rồi được gì, mất gì, nhóm tách từng nhãn lọc đối chiếu lại với GIAB.  
> `[CHỈ BIỂU ĐỒ TRÁI]` Thanh đỏ là SNP **đúng** bị cắt oan; thanh xanh là **FP** được loại đúng. Tổng cộng bộ lọc chặn được **13 FP** nhưng đánh đổi bằng **37 SNP đúng**.  
> `[CHỈ THANH HighSOR]` Riêng **`HighSOR`** (`SOR > 3`) cắt mất **25 SNP đúng** so với chỉ 8 FP — vì đây là ngưỡng mặc định chung của GATK, hơi quá chặt với dữ liệu **NovaSeq PCR-free** độ sâu cao.  
> `[CHỈ HỘP VÀNG]` Bài học rút ra là: `[NHẤN]` **mọi ngưỡng lọc đều là đánh đổi giữa Precision và Recall** — và chỉ khi có tập chuẩn vàng, ta mới đo được cái giá của sự đánh đổi đó."

`[CHUYỂN SLIDE]`

---

## Slide 13 · 8 dương tính giả: soát từng ca trên IGV (`08:50 – 09:40` · 50 giây · PDF p. 14)

**Mục tiêu:** Không dừng ở bảng số; đưa người nghe xuống tận bằng chứng read thô trên IGV để thấy lỗi thật trông như thế nào.

> **Lời nói:**  
> "Với **8 dương tính giả** còn lại sau lọc (3 SNP và 5 Indel), nhóm mở trực tiếp từng ca trên **IGV** và thấy rõ hai nguyên nhân:  
> `[CHỈ CỘT TRÁI]` **4/8 ca** là biến thể thật nhưng gọi **sai kiểu gen** — đúng như ca D ở câu đố lúc nãy. Và **6/8 ca** rơi vào **vùng lặp ngắn** như poly-A 18 base, poly-T hay `(AAAG)n` (3 ca giao nhau giữa hai nhóm), khớp hoàn toàn với nguồn lỗi ở Bài 12.  
> `[CHỈ ẢNH IGV PHẢI]` Ví dụ ngay tại `chr20:10.153.762` trong vùng lặp `(AAAG)n`: GIAB có hai alen `1/2`, nhưng read bị dịch khung khiến pipeline chỉ bắt được một alen."

`[CHUYỂN SLIDE]`

---

## Slide 14 · Dashboard web: từ con số về bằng chứng (`09:40 – 10:25` · 45 giây · PDF p. 15)

**Mục tiêu:** Giới thiệu công cụ trực quan hóa kết quả do nhóm xây dựng (nối liền số liệu tổng quan với bằng chứng IGV chỉ bằng 1 cú click).

> **Lời nói (Phương án tiêu chuẩn — dùng ảnh trên slide):**  
> "Để không phải gõ tay từng tọa độ lên IGV, nhóm xây dựng một **Dashboard web** gồm 8 mục phân tích, nối trực tiếp với đầu ra của pipeline.  
> `[CHỈ 2 ẢNH DASHBOARD]` Điểm hữu ích nhất là `[NHẤN]` **đi từ con số về tận bằng chứng**: lọc danh sách **FP**, bấm vào một dòng biến thể bất kỳ, khung **IGV nhúng sẵn** sẽ tự nhảy tới đúng tọa độ đó, chồng song song 3 lớp: read BAM, VCF của pipeline và đáp án GIAB — tất cả chạy qua một lệnh `python web/serve.py`."

> *(Ghi chú phương án Demo trực tiếp 25 giây nếu cô muốn xem live: xem Mục 2 bên dưới.)*

`[CHUYỂN SLIDE]`

---

## Slide 15 · Kết luận dừng ở đâu? (`10:25 – 11:05` · 40 giây · PDF p. 16)

**Mục tiêu:** Thể hiện tư duy khoa học trung thực — nói rõ biên độ của kết luận trước khi tổng kết.

> **Lời nói:**  
> "Vậy **kết luận hơn 99% này dừng ở đâu?**  
> `[CHỈ HỘP ĐỎ]` Về **giới hạn**: kết quả chỉ đo trên **1 mẫu NA12878**, vùng **5 Mb** (0,16% hệ gen) trong vùng tin cậy cao; lọc cứng cắt bớt SNP đúng; chưa có BQSR hay gọi gộp nhiều mẫu; và mức **HIGH** của SnpEff **không đồng nghĩa** gây bệnh lâm sàng.  
> `[CHỈ HỘP XANH]` **Hướng phát triển** tiếp theo là mở rộng ra toàn `chr20` cùng các mẫu HG002–HG007, tinh chỉnh ngưỡng hoặc dùng VQSR trên tập độc lập, thêm BQSR/gVCF, và tra cứu lâm sàng với gnomAD, ClinVar.  
> `[CHỈ HỘP VÀNG]` Tóm lại: mỗi con số chỉ đúng cho đúng phạm vi đã đo."

`[CHUYỂN SLIDE]`

---

## Slide 16 · Checkpoint: 3 câu hỏi nhanh (`11:05 – 11:35` · 30 giây · PDF p. 17–18 · **2 BƯỚC REVEAL**)

**Mục tiêu:** Ôn nhanh 3 ý đinh của cả bài; tương tác nhanh 1 câu để giữ không khí tỉnh táo trước khi chốt.

> **Lời nói (Trang 17 — Đáp án đang ẨN):**  
> "Trước khi kết thúc, em có 3 câu kiểm tra nhanh:  
> Câu 1: Precision 99,95% còn Recall 98,96% — vậy đang gọi thừa hay bỏ sót nhiều hơn?  
> Câu 2: Gọi `0/1` khi GIAB là `1/1` — đúng hay sai?  
> Câu 3: Vì sao chạy lại cần giống từng byte?  
> Lớp mình đoán nhanh câu 1 giúp em ạ!"  
>   
> `[DỪNG 5–8s — CHỜ LỚP ĐÁP]`  
>   
> `[BẤM HIỆN ĐÁP ÁN — Chuyển sang PDF p. 18]`  
> "Đúng rồi ạ! **Câu 1 là bỏ sót nhiều hơn** (63 FN so với 3 FP, chủ yếu do bộ lọc). **Câu 2 là sai**, tính cả FP lẫn FN. **Câu 3**: giống từng byte để mọi khác biệt đều đến từ dữ liệu hay tham số, không phải từ môi trường."

`[CHUYỂN SLIDE]`

---

## Slide 17 · Tổng kết (`11:35 – 12:00` · 25 giây · PDF p. 19)

**Mục tiêu:** Khép vòng câu chuyện bằng việc trả lời trực diện câu hỏi ở Slide 3, cảm ơn và mở phần Q&A.

> **Lời nói:**  
> "Tổng kết lại, Nhóm 08 đã hoàn thiện pipeline Nextflow DSL2 chạy bằng một lệnh, đạt **96/96** tiêu chí kỹ thuật và tái lập từng byte, đạt **F1 trên 99%** trên dữ liệu thật NA12878, giải thích được từng ca lỗi trên IGV và gói gọn trong dashboard web.  
> `[CHỈ HỘP VÀNG]` Trả lời câu hỏi mở đầu — *Biến thể có đúng không?* — `[NHẤN]` **Đúng hơn 99% trong vùng đã đo, và ta biết chính xác nó sai ở đâu, vì sao.**  
> Toàn bộ mã nguồn đều công khai trên GitHub. Em cảm ơn cô và các bạn đã lắng nghe, nhóm xin nhận câu hỏi ạ!"

---

## 2. Phương án Demo trực tiếp Dashboard + IGV (Tùy chọn ở Slide 14 hoặc phần Q&A)

- **Khi nào nên demo:** Chỉ chạy live nếu máy tính trình chiếu đã bật sẵn server trước giờ thuyết trình (không khởi động lệnh trực tiếp trên bục để tránh tốn giờ).
- **Lệnh chuẩn bị trước giờ G (máy có kết quả `results_giab`):**
  ```bash
  python web/serve.py --outdir results_giab --port 8080
  ```
  *(Hoặc nếu chỉ mở nhanh bản demo đóng gói sẵn trên repo: mở `examples/demo_dashboard/na12878/dashboard/index.html` — lưu ý bản tĩnh này có đầy đủ 8 mục bảng/biểu đồ, còn track BAM của IGV chỉ tải đầy đủ khi phục vụ qua `serve.py` hỗ trợ HTTP Range).*
- **3 thao tác demo trong 25 giây:**
  1. Kéo tới bảng **Đối chuẩn GIAB** → chỉ nhanh 2 thẻ `99,45%` SNP và `99,35%` Indel.
  2. Xuống bảng biến thể → bấm bộ lọc **FP** → bấm chọn dòng `chr20:10.153.762`.
  3. Chỉ 3 track hiện song song trên **IGV** (`BAM reads`, `Pipeline VCF`, `GIAB truth`) → quay lại slide.

---

## 3. Ngân hàng Hỏi – Đáp Phản biện (Q&A)

> **Quy tắc trả lời:** Đúng người phụ trách đứng ra trả lời trước (ngắn gọn 20–30 giây), thành viên khác chỉ bổ sung khi cần.

### A. Nhóm câu hỏi Kiến trúc & Dữ liệu — **Lê Thái Hùng Anh**

1. **Vì sao nhóm dùng Nextflow DSL2 thay vì viết một script Bash tuần tự?**  
   - **Trả lời:** Script Bash tuần tự rất khó mở rộng và dễ gãy giữa chừng: nếu lỗi ở bước HaplotypeCaller phải chạy lại từ đầu hoặc sửa tay. Nextflow DSL2 tách mỗi bước thành mô-đun chạy trong container độc lập, tự động chạy song song các mẫu và nhánh tham chiếu, hỗ trợ `-resume` chỉ chạy lại bước thay đổi, và chuyển dễ dàng giữa Docker, Singularity hay Conda bằng đúng một cờ `-profile`.

2. **Tại sao phải đổi tệp CRAM về FASTQ rồi chạy lại từ đầu, không dùng thẳng BAM/CRAM của 1000 Genomes?**  
   - **Trả lời:** Mục đích đồ án là kiểm chứng **toàn bộ pipeline của nhóm**, từ cắt lọc fastp, gióng hàng BWA-MEM đến đánh dấu trùng lặp và gọi biến thể. Nếu dùng thẳng CRAM đã gióng sẵn thì bỏ mất nửa đầu pipeline. Ngoài ra nhóm kiểm tra MD5 của tham chiếu khớp trường `M5` trong header CRAM trước khi trích xuất để đảm bảo giải mã không sai lệch.

3. **Vì sao không dùng lắp ráp *de novo* mà chọn mapping?**  
   - **Trả lời:** Hệ gen người GRCh38 đã là một hệ gen tham chiếu cực kỳ hoàn chỉnh. Khi đã có tham chiếu chuẩn, mapping bằng BWA-MEM nhanh hơn rất nhiều, đòi hỏi độ sâu và tài nguyên thấp hơn, và định vị tọa độ SNP/Indel trực tiếp để đối chuẩn được với GIAB. Lắp ráp *de novo* phù hợp hơn cho sinh vật chưa có tham chiếu hoặc tìm biến thể cấu trúc lớn.

4. **Trình tự chuẩn bị `prepare_giab_chr20.sh` có đảm bảo ai tải lại cũng ra đúng dữ liệu không?**  
   - **Trả lời:** Có ạ. Script tải cố định từ cùng URL của 1000 Genomes và GIAB v4.2.1, dùng tọa độ cố định `chr20:10000001-15000000` và ghi mã băm SHA-256 của từng tệp đầu ra vào `dataset_info.json` để kiểm tra chéo.

---

### B. Nhóm câu hỏi Kỹ thuật, Thống kê & Đối chuẩn — **Nguyễn Hữu An**

5. **Vì sao trên bảng Indel (Slide 11), TP = 973 và FP = 5, nếu tính `973 / (973 + 5)` thì ra 99,49% chứ không phải 99,52%?**  
   - **Trả lời:** *(Câu hỏi rất tinh tế — trả lời trúng điểm 10!)* Rất cảm ơn câu hỏi ạ. Khi so khớp theo haplotype, `rtg vcfeval` phân biệt hai số lượng: **`TP_truth` = 973** (số bản ghi trong tập chuẩn GIAB được khớp, dùng tính Recall: `973 / 981 = 99,18%`) và **`TP_call` = 1.032** (số bản ghi trong VCF của pipeline khớp vào các biến thể đó, vì sau bước tách đa alen `-m -any`, một số Indel phức tạp trong GIAB tương ứng với 2 bản ghi đã tách bên pipeline). Do đó Precision tính theo định nghĩa chuẩn của `vcfeval` là `1.032 / (1.032 + 5) = 99,52%`.

6. **Vì sao nhóm chọn ngưỡng chất lượng cắt read của `fastp` là Q15 thay vì Q20?**  
   - **Trả lời:** Trong quá trình chạy thử trên bộ kiểm thử nf-core, nhóm phát hiện `SAMPLE_02` có chất lượng base trung bình thấp (~Q17). Khi để Q20, hầu như toàn bộ read của mẫu này bị loại sạch. Hiệu chỉnh mặc định xuống Q15 giúp giữ lại đủ read cho các mẫu chất lượng trung bình mà vẫn cắt tốt đuôi nhiễu ở NA12878 (97,5% base sau lọc đạt Q30).

7. **Cờ `-K 100000000` trong BWA-MEM hoạt động cụ thể như thế nào?**  
   - **Trả lời:** Mặc định, BWA-MEM tính kích thước mỗi lô dữ liệu tỉ lệ với số luồng (`10 Mb × số luồng`) và ước lượng phân bố kích thước đoạn chèn (*insert size*) trên từng lô đó. Vì vậy thay đổi số CPU sẽ làm ranh giới lô dịch chuyển và làm lệch nhẹ vị trí hoặc MAPQ của một số read. Cố định `-K 100000000` (100 triệu base/lô) đảm bảo ranh giới lô không phụ thuộc số luồng, giúp đầu ra tất định 100%.

8. **Tại sao so SHA-256 của VCF phải lọc bỏ các dòng header `##` trước khi băm?**  
   - **Trả lời:** Vì GATK và SnpEff tự động ghi ngày giờ chạy (timestamp) và đường dẫn tuyệt đối của thư mục làm việc vào các dòng siêu dữ liệu `##` ở đầu tệp VCF. Nếu băm cả các dòng này thì hai lần chạy khác thời điểm sẽ luôn khác mã băm, dù toàn bộ cột dữ liệu biến thể giống hệt nhau từng ký tự.

---

### C. Nhóm câu hỏi Lọc cứng, Diễn giải Sinh học & Dashboard — **Nguyễn Khắc Huy**

9. **Thấy `SOR > 3` cắt mất 25 SNP đúng, tại sao nhóm không sửa ngay ngưỡng `SOR` lên 4 hoặc 5 cho F1 tăng lên?**  
   - **Trả lời:** Nhóm cố tình **không** tinh chỉnh lại ngưỡng trên chính mẫu NA12878 để tránh lỗi **học vẹt dữ liệu (overfitting)** vào tập kiểm tra. Thay vào đó, nhóm giữ nguyên bộ ngưỡng GATK Best Practices làm chuẩn đối chứng, đo trung thực đánh đổi Precision–Recall, và ghi nhận việc hiệu chỉnh ngưỡng phải thực hiện trên một tập độc lập khác (ví dụ HG002) rồi mới đánh giá lại trên NA12878.

10. **Một biến thể được SnpEff gắn nhãn `HIGH` (như gen `LINC01722`) có nghĩa là người mang mẫu NA12878 bị bệnh di truyền không?**  
    - **Trả lời:** **Không ạ.** Nhãn `HIGH` của SnpEff chỉ phản ánh mức tác động dự đoán theo cấu trúc gen (như mất vị trí cắt nối exon hoặc tạo bộ ba kết thúc sớm), chứ chưa hề xét đến tần suất trong quần thể hay bằng chứng lâm sàng. Thực tế NA12878 là người khỏe mạnh, và `LINC01722` là gen RNA không mã hóa protein. Muốn đánh giá khả năng gây bệnh cần tra thêm tần suất alen trên **gnomAD** và phân loại lâm sàng theo hướng dẫn ACMG/AMP trên **ClinVar**.

11. **Vì sao trong 8 ca FP lại có đến 6 ca rơi vào vùng lặp ngắn (poly-A, `(AAAG)n`)?**  
    - **Trả lời:** Ở vùng lặp ngắn, hiện tượng trượt mạch của enzyme polymerase trong giải trình tự (*polymerase slippage*) dễ tạo ra các read dài/ngắn hơn 1–2 đơn vị lặp. Ngoài ra, read ngắn 150 bp khó neo chắc chắn qua toàn bộ đoạn lặp, làm đồ thị De Bruijn cục bộ của HaplotypeCaller dễ mất một alen hoặc ước lượng lệch tỉ lệ alen dị hợp tử.

12. **Dashboard web hoạt động thế nào để IGV hiển thị được tệp BAM nặng mà không cần tải hết cả tệp lên trình duyệt?**  
    - **Trả lời:** Script `web/serve.py` là một HTTP server Python gọn nhẹ có hỗ trợ **HTTP Byte-Range requests (`206 Partial Content`)**. Nhờ tệp chỉ mục `.bai`, thư viện `igv.js` trên trình duyệt chỉ gửi yêu cầu tải đúng vài kilobyte dữ liệu read nằm quanh tọa độ biến thể người dùng vừa bấm chọn, nên phản hồi gần như tức thì.

---

## 4. Checklist 5 phút trước giờ lên bảng

- [ ] Mở sẵn file trình chiếu `docs/DO_AN_CUOI_KI_slides.pdf` ở chế độ toàn màn hình (kiểm tra tổng cộng **19 trang PDF**).
- [ ] Tập thử bấm 2 bước ẩn/hiện tại **Slide 10** (p. 10 → p. 11) và **Slide 16** (p. 17 → p. 18) để không bấm lỡ làm lộ đáp án trước khi hỏi lớp.
- [ ] Nếu dự định demo Dashboard: chạy sẵn `python web/serve.py --outdir results_giab --port 8080` ở một tab trình duyệt, zoom sẵn 100% và kiểm tra click 1 dòng FP thấy track IGV hiện lên.
- [ ] Thống nhất 2 tín hiệu đồng hồ: người ngồi dưới giơ tay nhẹ khi chạm mốc **`03:45`** (Hùng Anh sắp kết) và **`07:45`** (An sắp kết) để cả nhóm chốt gọn trong đúng **12 phút**.
