# Kịch bản thuyết trình: Đồ án cuối kì (Nhóm 09)

Slide: `DO_AN_CUOI_KI_slides.pdf` (17 slide, 16:9; PDF có 18 trang vì slide checkpoint hiện đáp án ở bước 2). Muốn biên dịch lại thì nhấp đúp `render.exe`.

**Thời lượng gợi ý:** khoảng 12 phút, cộng 3 phút hỏi đáp.

**Người nói:** nhóm tự phân. Gợi ý chia theo ba phần:
- **Người 1:** slide 1–5.
- **Người 2:** slide 6–9.
- **Người 3:** slide 10–17.

**Demo trực tiếp (tùy chọn, khoảng 1 phút ở slide 14):** chạy `python web/serve.py --outdir results_giab`. Sau đó:
1. Trong bảng tra cứu, chọn bộ lọc GIAB = FP.
2. Bấm dòng `chr20:10.153.762` để IGV mở vị trí đó.

---

## 1. Trang bìa (15 giây)

"Nhóm 09 xin trình bày đồ án: pipeline gọi biến thể dòng mầm bằng Nextflow. Khung bên phải là toàn bộ câu chuyện: đọc mảnh, ghép, tìm khác biệt, và bước mới so với Bài 12 là **kiểm chứng**."

## 2. Nội dung chính (20 giây)

Đọc lần lượt 5 phần. Nhấn hộp vàng: "Bài 12 dựng quy trình Reads → Mapping → Biến thể. Đồ án dựng lại quy trình đó thành phần mềm, rồi hỏi tiếp: kết quả có đúng không?"

## 3. Câu hỏi mở đầu (40 giây)

"Pipeline chạy không lỗi chỉ chứng minh nó **chạy**. Muốn biết nó **đúng** cần một mẫu đã có đáp án." Giới thiệu hai tầng kiểm chứng: kỹ thuật (chạy lại ra đúng từng byte) và sinh học (đếm đúng, thừa, sót so với GIAB).

## 4. Sáu câu hỏi kiểm soát (40 giây)

Dùng đúng khung sáu câu hỏi của học phần. Nhấn câu 4: chọn mapping vì đã có hệ gen tham chiếu (nối Bài 12, phần mapping hay de novo). Nhấn câu 6: nói trước giới hạn là 1 mẫu, 5 Mb.

## 5. Hai bộ dữ liệu (50 giây)

- **Bộ test:** nhỏ, chạy nhanh, dùng trong CI, nhưng **không có đáp án**.
- **NA12878:** mẫu chuẩn quốc tế, đã có bộ chuẩn vàng GIAB.
- **Hộp vàng:** không tải cả tệp CRAM hàng chục GB; dùng chỉ mục để đọc từ xa đúng 5 Mb, rồi đổi lại thành FASTQ để chạy từ read thô.

## 6. Kiến trúc (60 giây)

Đi theo 6 ô từ trái sang phải. Nhánh xanh dương (tham chiếu) chạy song song với nhánh mẫu. Ô đỏ nét đứt là bước mới, đối chuẩn bằng `rtg vcfeval`, chỉ bật bằng `-profile giab`. "Cả pipeline chạy bằng **một lệnh** và có 4 cấu hình chạy."

## 7. Bốn quyết định kỹ thuật (60 giây)

- `-K 100000000`: chạy 4 luồng hay 16 luồng vẫn ra cùng BAM.
- `norm -m -any`: mỗi dòng VCF chỉ một biến thể, nhờ vậy mới so được với đáp án.
- Lọc cứng: "Hãy nhớ quyết định số 3, nó sẽ quay lại ở phần kết quả."
- Provenance: mỗi kết quả mang theo phiên bản phần mềm và mã băm đầu vào.

## 8. Tầng 1, kiểm chứng kỹ thuật (50 giây)

Nêu ba con số: 96/96 tiêu chí, SHA-256 trùng 100%, CI xanh ở mỗi Pull Request. Hộp đỏ: hai mẫu chỉ ánh xạ 1,9% vì read lấy từ vùng rộng hơn đoạn tham chiếu 40 kb. Đây là đặc điểm của dữ liệu, không phải lỗi; "nhóm kiểm tra rồi mới kết luận".

## 9. NA12878, chất lượng (40 giây)

Đọc 5 ô số. Ts/Tv 2,05 là dấu hiệu gián tiếp tốt. Cả 9 biến thể có tác động HIGH/MODERATE đều là biến thể thật theo GIAB.

## 10. Phương pháp đối chuẩn (60 giây)

- Giải thích sơ đồ Venn: TP, FP, FN; Precision hỏi "gọi ra có đúng không", Recall hỏi "có bỏ sót không".
- vcfeval so theo haplotype: cùng một Indel viết hai cách vẫn tính là khớp.
- Chỉ chấm trong vùng tin cậy cao.
- Tự kiểm tra bước chấm: lấy chính VCF làm đáp án cho nó thì ra đúng 100%.

## 11. Tầng 2, kết quả (50 giây)

"F1 đạt **99,45%** cho SNP và **99,35%** cho Indel." Chỉ vào hộp vàng: "F1 của SNP **giảm** sau khi lọc. Bộ lọc đang làm hại nhiều hơn làm lợi?" Câu hỏi này dẫn sang slide sau.

## 12. Lọc cứng, được gì mất gì (60 giây)

Thanh đỏ dài nhất: `SOR > 3` loại 25 SNP đúng nhưng chỉ bỏ được 8 SNP sai. Ngưỡng GATK là "mặc định an toàn" cho mọi loại dữ liệu, nên quá chặt với NovaSeq độ phủ cao. Thông điệp chính: **ngưỡng lọc là lựa chọn đánh đổi; có bộ chuẩn vàng mới đo được cái giá của nó.**

## 13. Phân tích 8 dương tính giả (60 giây)

- 4/8 thực ra là biến thể thật nhưng sai kiểu gen.
- 6/8 nằm trong vùng lặp ngắn như poly-A hay (AAAG)n, đúng các nguồn sai số đã học ở Bài 12.
- Chỉ vào ảnh IGV: read có mất đoạn, GIAB ghi hai alen, pipeline chỉ gọi được một.
- 63 SNP bị sót: hơn một nửa là do bộ lọc.

## 14. Dashboard (40 giây, hoặc demo 1 phút)

Giao diện theo theme slide bài giảng. Có 8 mục. Thao tác chính: lọc FP rồi bấm một dòng để xem read, VCF và đáp án cạnh nhau. "Từ con số thống kê đi ngược về từng read."

## 15. Giới hạn (40 giây)

Đọc hộp đỏ, rồi hộp xanh. Câu chốt: "Con số đo trên dữ liệu nào thì chỉ nói về dữ liệu đó."

## 16. Checkpoint (60 giây)

Hỏi từng câu, chờ lớp trả lời, rồi bấm sang để hiện đáp án.

1. Sót nhiều hơn (63 FN so với 3 FP).
2. Sai, vì vcfeval so cả kiểu gen.
3. Để mọi khác biệt chỉ đến từ dữ liệu hoặc tham số.

## 17. Tổng kết (30 giây)

Đọc 5 dòng tổng kết. Quay lại câu hỏi mở đầu: "Đúng hơn 99% trong vùng đã đo, và giờ ta biết sai ở đâu, vì sao." Cảm ơn và mời đặt câu hỏi.

---

## Câu hỏi có thể gặp

- **Vì sao không dùng VQSR?** VQSR cần nhiều mẫu hoặc toàn hệ gen để học mô hình; với 1 mẫu và 5 Mb thì lọc cứng là lựa chọn của GATK Best Practices.
- **Vì sao chỉ 5 Mb?** Để pipeline chạy trong khoảng 3 phút trên laptop mà vẫn có hơn 7.000 biến thể chuẩn để chấm. Script cho phép đổi vùng qua `GIAB_START` và `GIAB_END`.
- **F1 99% có cao bất thường không?** Không. Đây là vùng tin cậy cao, tức phần "dễ" của hệ gen, và kết quả tương đương mức thường được báo cáo cho GATK ở độ phủ khoảng 30×. Vùng khó sẽ thấp hơn (xem slide 15).
- **Tái lập đúng từng byte bằng cách nào?** Docker ghim phiên bản, `-K` cố định cho BWA, sắp xếp ổn định, và bỏ các dòng `##` chứa thời gian khi so sánh.
