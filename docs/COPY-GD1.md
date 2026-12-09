# COPY-GD1 — Hell Gate (Nội dung & Văn bản GĐ1: Ngục Tối)

> **Phạm vi:** Giai đoạn 1 — Biome 1 (**Ngục Tối**).  
> **Văn phong:** Gothic tối, lạnh, sắc gọn, dễ đọc trên viewport pixel `480×270`.  
> **Quy ước:** Không tự bịa số liệu cân bằng game (sát thương, giây, %); các điểm phụ thuộc cấu hình UI hoặc cần duyệt từ chủ dự án được đánh dấu `[CẦN XÁC MINH]`.

---

## 1. Bối cảnh cốt lõi (tham chiếu giọng điệu)

- **Nhân vật chính:** Người gác ngục cuối cùng bị nguyền rủa.
- **Mục tiêu 1 run:** Giữ ánh đuốc sống sót và thoát qua cổng sau 3 biome *(GĐ1 chơi hết Biome 1: Ngục Tối)*.
- **Cơ chế đuốc:** Ánh sáng làm suy yếu quái bóng tối; đuốc tắt dần theo thời gian và phải châm lại ở các đài lửa trong màn.

---

## 2. Quái Biome 1: Ngục Tối (3 quái thường + 1 Elite)

| Vai trò | Tên tiếng Việt | Tên phụ tiếng Anh *(tùy chọn)* | Mô tả ngắn (1 dòng) |
|---|---|---|---|
| **Quái đi bộ** | **Tù Nhân Xiềng Sắt** | *Shackled Husk* | Xác tù mục rữa lê xiềng xích trong màn tối, lao vào cào xé bất cứ ai còn hơi ấm. |
| **Quái bay** | **Dơi Huyết Đêm** | *Nightblood Bat* | Sinh vật mù lòa treo mình nơi vòm đá, lần theo tiếng bước chân mà bổ nhào từ bóng tối. |
| **Quái bắn xa** | **Phù Thủy Tro Tàn** | *Ashen Cultist* | Kẻ dị giáo ẩn mình sau áo choàng rách, phóng tàn hỏa nguyền rủa từ rìa bóng đêm. |
| **Elite** | **Cai Ngục Vô Diện** | *Faceless Warden* | Bóng ma kẻ gác ngục cũ vác đại phủ đẫm máu, trở nên cuồng bạo khi ngọn đuốc của ngươi lụi tàn. |

---

## 3. Vũ khí (4 loại)

| Loại / Vai trò | Tên tiếng Việt | Tên phụ tiếng Anh *(tùy chọn)* | Mô tả ngắn |
|---|---|---|---|
| **Kiếm combo 3 nhát** | **Kiếm Gác Ngục** | *Warden’s Rusted Blade* | Thanh trường kiếm rỉ sét của kẻ gác ngục bị nguyền. Chém liên hoàn ba nhịp gọn ghẽ, dứt khoát ở nhát cuối. |
| **Vũ khí tầm xa** | **Nỏ Xương Đen** | *Blackbone Crossbow* | Cây nỏ nhẹ đẽo từ xương và sắt nguội, phóng mũi tên xuyên màn tối để hạ mục tiêu từ xa. |
| **Dao găm đôi (nhanh, chí mạng)** | **Song Đao Bóng Tối** | *Twin Shadowfangs* | Cặp đoản đao mảnh nhẹ, ra đòn chớp nhoáng và dễ tung nhát chí mạng vào điểm yếu kẻ địch. |
| **Rìu chiến (nặng, hất văng)** | **Rìu Phán Xử** | *Executioner’s Cleaver* | Lưỡi rìu đao phủ nặng trịch; vung chậm nhưng giáng xuống đủ lực hất văng kẻ địch lùi xa. |

---

## 4. Lời dẫn khi bước vào Biome 1: "Ngục Tối"

- **Tiêu đề khu vực:** `NGỤC TỐI` *(phụ đề tùy chọn: `THE FORSAKEN GAOL`)*
- **Lời dẫn chính (2 câu — khuyên dùng, `biome1_intro`):**
  > *Không còn ai sống sót dưới đáy ngục, ngoại trừ lời nguyền đang chảy trong huyết quản. Giữ ngọn đuốc sáng để tìm lối thoát.*
- **Phương án rút gọn (1 câu — nếu banner HUD hẹp):**
  > *Giữ lửa trên tay, kẻ gác ngục cuối cùng—bóng tối dưới đáy ngục chỉ chực nuốt chửng ngươi.*

---

## 5. Văn bản các màn hình

### 5.1. Màn hình chính (Title Screen)

- **Tên game:** `HELL GATE`
- **Tagline (chọn 1):**
  - *Phương án A (khuyên dùng):* **Giữ ngọn lửa. Phá lời nguyền. Thoát khỏi cổng địa ngục.**
  - *Phương án B (ngắn hơn):* **Đừng để ánh đuốc tắt giữa bóng đêm.**
- **CTA chính:** `BƯỚC VÀO NGỤC` *(hoặc `CHƠI NGAY`)*
- **Nút phụ** `[CẦN XÁC MINH có hiển thị ở GĐ1 hay không]`: `CÀI ĐẶT` / `THOÁT`

### 5.2. Màn hình chết (Death Screen)

- **Tiêu đề:** `ÁNH LỬA ĐÃ TẮT` *(phụ đề tùy chọn: `FALLEN IN THE DARK`)*
- **1 câu ngắn:**
  > *Bóng tối nuốt lấy thân xác bị nguyền, nhưng lời nguyền lại kéo ngươi về điểm khởi đầu.*
- **Nút chơi lại (CTA chính):** `THỨC TỈNH LẠI` *(hoặc `CHƠI LẠI`)*

### 5.3. Màn hình thắng (Victory Screen — hoàn tất GĐ1)

- **Tiêu đề:** `VƯỢT QUA NGỤC TỐI` *(phụ đề tùy chọn: `GATE UNSEALED`)*
- **1 câu ngắn:**
  > *Ngươi thoát khỏi tầng ngục đầu tiên với ngọn đuốc còn cháy—nhưng phía sau cánh cổng vẫn là vực sâu chờ đợi.*
- **Nút chơi lại (CTA chính):** `CHƠI LẠI` *(hoặc `TIẾP TỤC THỬ THÁCH`)*

---

## 6. Thông báo HUD (Cơ chế Đuốc)

| Trạng thái | Nội dung hiển thị (ngắn) | Ghi chú |
|---|---|---|
| **Đuốc sắp tắt** | `Ánh đuốc đang lụi tàn...` | Hiện cảnh báo nhẹ khi mức lửa xuống thấp |
| **Đuốc tắt hẳn** | `Đuốc đã tắt — bóng tối trỗi dậy!` | Báo hiệu quái bóng tối không còn bị làm yếu |
| **Gợi ý tại đài lửa** | `[E] Châm lại đuốc` | `[CẦN XÁC MINH]` phím tương tác chính xác theo input map của frontend |
| **Đốt lại đuốc thành công** | `Ngọn lửa bùng sáng trở lại.` | Fade-out sau 1–2 giây |

---

## 7. Danh sách mục `[CẦN XÁC MINH]` (chờ chủ dự án / thiết kế chốt)

1. **Tên phụ tiếng Anh:** Có hiển thị song ngữ (tên tiếng Anh nhỏ dưới tên tiếng Việt) trên HUD / card vũ khí hay chỉ dùng thuần tiếng Việt? — *Cần anh Đông & Designer chốt.*
2. **Phím tương tác châm đuốc:** Dùng `[E]`, `[F]`, hay nút gamepad? — *Cần Frontend xác nhận input map GĐ1.*
3. **Nút phụ ở Màn hình chính / Màn hình chết:** GĐ1 có giữ nút `CÀI ĐẶT` / `THOÁT` hay chỉ để 1 nút chơi chính? — *Cần Designer / Frontend chốt.*
4. **Duyệt tên riêng:** Chốt 4 tên quái, 4 tên vũ khí và 1 trong 2 phương án tagline / lời dẫn cho GĐ1. — *Cần anh Đông duyệt.*
