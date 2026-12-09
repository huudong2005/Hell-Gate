# COPY-GD5 — Hell Gate (Nội dung & Văn bản GĐ5: Kiếm Gác Ngục, Kỹ Năng & Kinh Nguyện)

> **Phạm vi:** Giai đoạn 5 — Chuyển đổi lối chơi sang **1 Kiếm duy nhất (*Kiếm Gác Ngục*) + Hệ thống Kỹ năng & Kinh nguyện** (8 Kỹ năng Kiếm, 3 Lời Cầu Nguyện, 8 Hạt Chuỗi Kinh thay Đột Biến cũ, 3 Tim Kiếm, Bình Huyết Lộ, HUD / Shop / Đền / Combat Callouts).  
> **Văn phong:** Gothic cổ điển, u ám, trang nghiêm, đồng bộ với *Kiếm Gác Ngục*, *Ngục Tối*, *Hầm Mộ Tro Tàn*, *Thánh Điện Lò Ngục*; câu chữ cô đọng để đọc rõ trên font pixel `480×270`.  
> **Quy ước:** Giữ nguyên mọi thông số đã chốt từ yêu cầu thiết kế; không tự bịa giá mở khóa Cells, số ô trang bị hoặc thông số phụ chưa xác nhận — các mục chưa chốt được đánh dấu `[CẦN XÁC MINH]`. Không nhắc tới đa vũ khí hay chuyển vũ khí.

---

## 1. 8 Kỹ Năng Kiếm (*Kiếm Gác Ngục* — 4 Nhánh × 2 Tầng)

> **Nhãn nhóm nhánh trên Đền Kỹ Năng:**
> - **Nhánh 1 — Tích Lực:** `TỤ KHÍ` *(Trọng Trảm Tụ Hồn)*
> - **Nhánh 2 — Bổ Nhào:** `THIÊN GIÁNG` *(Kiếm Giáng Vực Sâu)*
> - **Nhánh 3 — Lao Né:** `ẢNH BỘ` *(Lao Kiếm Xuyên Sương)*
> - **Nhánh 4 — Đạn Máu:** `HUYẾT ẤN` *(Huyết Tiễn Đoạt Mệnh)*

| ID | Nhánh / Tầng | Tên tiếng Việt | Phụ đề *(tùy chọn)* | Mô tả ngắn (480×270) | Giá mở khóa |
|---|---|---|---|---|---|
| `charged_slash_t1` | Nhánh 1 · Tầng 1 | **Trọng Trảm Tụ Khí** | *Charged Slash I* | Giữ tấn công để tụ lực, tung nhát chém nặng ×1.5 sát thương. | `[CẦN XÁC MINH]` |
| `charged_slash_t2` | Nhánh 1 · Tầng 2 | **Quang Kiếm Phá Ám** | *Charged Slash II* | Tụ lực nhanh hơn; khi đầy khí phóng tia sáng từ lưỡi kiếm. | `[CẦN XÁC MINH]` |
| `plunge_attack_t1` | Nhánh 2 · Tầng 1 | **Kiếm Giáng Vực Sâu** | *Plunge Strike I* | Đâm thẳng xuống khi đang rơi; rơi càng cao, sát thương càng lớn. | `[CẦN XÁC MINH]` |
| `plunge_attack_t2` | Nhánh 2 · Tầng 2 | **Chấn Địa Tàn Tro** | *Plunge Strike II* | Chạm đất phát nổ xung kích, hất văng mọi kẻ địch xung quanh. | `[CẦN XÁC MINH]` |
| `dash_strike_t1` | Nhánh 3 · Tầng 1 | **Lao Kiếm Xuyên Sương** | *Dash Thrust I* | Tấn công trong lúc trượt né để đâm lướt xa về phía trước. | `[CẦN XÁC MINH]` |
| `dash_strike_t2` | Nhánh 3 · Tầng 2 | **Song Ba Trảm Ảnh** | *Dash Thrust II* | Đòn lao né tung ra luồng sóng kiếm quét cả tầng trên và dưới. | `[CẦN XÁC MINH]` |
| `blood_proj_t1` | Nhánh 4 · Tầng 1 | **Huyết Tiễn Nguyền** | *Blood Rite I* | Tiêu hao 20 Nhiệt Huyết để phóng luồng đạn máu từ lưỡi kiếm. | `[CẦN XÁC MINH]` |
| `blood_proj_t2` | Nhánh 4 · Tầng 2 | **Huyết Luân Hồi Quy** | *Blood Rite II* | Đạn máu bay hết tầm sẽ quay ngược trở về như luân hồi. | `[CẦN XÁC MINH]` |

- **Ghi chú hiển thị trên cây kỹ năng:**
  - **Trạng thái chưa mở Tầng 1:** `Cần mở khóa Tầng 1 trước.`
  - **Trạng thái đã tinh thông:** `ĐÃ KHẮC ẤN`

---

## 2. 3 Prayers (Lời Cầu Nguyện)

| ID | Tên tiếng Việt | Phụ đề *(tùy chọn)* | Mô tả ngắn (480×270) | Giá Shop / Mở khóa | Tiêu hao |
|---|---|---|---|---:|---:|
| `prayer_pillar` | **Thánh Trụ Quang Minh** | *Pillar of Light* | Triệu hồi cột sáng thiêng giáng xuống thiêu đốt kẻ thù. | `120 Cells` | `50 Nhiệt Huyết` |
| `prayer_lightning` | **Song Lôi Phán Quyết** | *Twin Lightning* | Gọi hai luồng sét xé màn đêm đánh dạt về cả hai phía. | `150 Cells` | `60 Nhiệt Huyết` |
| `prayer_aegis` | **Thánh Giáp Hộ Thân** | *Aegis of Dawn* | Khấn nguyện ánh sáng che chở, bất tử trước mọi đòn đánh trong 3s. | `180 Cells` | `80 Nhiệt Huyết` |

- **Nhãn thông số ngắn trên thẻ Prayer:**
  - `Tiêu hao: [X] Nhiệt Huyết`
  - `Trạng thái đang trang bị:` `ĐANG KHẤN` *(hoặc `ĐANG DÙNG`)*

---

## 3. 8 Rosary Beads (Hạt Chuỗi Kinh — Thay Mutations Cũ)

| ID | Tên tiếng Việt | Phụ đề *(tùy chọn)* | Mô tả ngắn (480×270) | Giá mở khóa |
|---|---|---|---|---:|
| `bead_damage` | **Hạt Huyết Sắt** | *Bead of Iron Blood* | Khắc lời thề chiến trận, tăng +10% sát thương kiếm. | `[CẦN XÁC MINH]` |
| `bead_max_hp` | **Hạt Sinh Mệnh Cổ** | *Bead of Old Vitality* | Gìn giữ tàn hồn trong xác thịt, tăng +20 máu tối đa. | `[CẦN XÁC MINH]` |
| `bead_fervour` | **Hạt Tụng Nhiệt Huyết** | *Bead of Fervour* | Khuếch đại Nhiệt Huyết tích tụ từ đòn đánh thêm +25%. | `[CẦN XÁC MINH]` |
| `bead_cells` | **Hạt Lệ Tro Tàn** | *Bead of Ashen Tears* | Hút thêm tinh chất từ xác gục ngã, tăng +20% Cells rơi. | `[CẦN XÁC MINH]` |
| `bead_fire_res` | **Hạt Tro Nguội** | *Bead of Cold Ash* | Phủ tro lạnh lên giáp sắt, tăng 25% kháng sát thương lửa. | `[CẦN XÁC MINH]` |
| `bead_dark_res` | **Hạt Quang Minh** | *Bead of Pale Light* | Đẩy lùi tà khí ngục sâu, tăng 25% kháng sát thương bóng tối. | `[CẦN XÁC MINH]` |
| `bead_speed` | **Hạt Phong Hành** | *Bead of Swift Vigil* | Làm nhẹ bước chân gác ngục, tăng +10% tốc độ di chuyển. | `[CẦN XÁC MINH]` |
| `bead_exec_heal` | **Hạt Huyết Lễ Kết Liễu** | *Bead of Execution* | Thâu tóm sinh khí khi KẾT LIỄU kẻ địch, hồi ngay +5 HP. | `[CẦN XÁC MINH]` |

---

## 4. 3 Sword Hearts (Tim Kiếm)

> *Lời dẫn nhóm Tim Kiếm:* `Chỉ một trái tim được rèn vào chuôi Kiếm Gác Ngục—mỗi ban phước đều đòi một cái giá.`

| ID | Tên tiếng Việt | Phụ đề *(tùy chọn)* | Mô tả ngắn (480×270) | Giá mở khóa |
|---|---|---|---|---:|
| `heart_hellfire` | **Tim Lửa Ngục** | *Heart of Hellfire* | Ngọn lửa hung tàn rèn vào lưỡi kiếm: +25% sát thương, -20% máu tối đa. | `[CẦN XÁC MINH]` |
| `heart_blood` | **Tim Huyết Tế** | *Heart of Blood Rite* | Lưỡi kiếm khát máu hiến dâng linh lực: +50% Nhiệt Huyết, -10% sát thương. | `[CẦN XÁC MINH]` |
| `heart_stone` | **Tim Đá Hắc Diện** | *Heart of Obsidian* | Thân kiếm nặng tựa bia mộ cổ: +20% phòng thủ, -10% tốc độ di chuyển. | `[CẦN XÁC MINH]` |

---

## 5. Bình Máu (*Bình Huyết Lộ*)

- **Tên chính thức (`flask_name`):** **Bình Huyết Lộ** *(phụ đề tùy chọn: `Crimson Bile Flask`)*
- **Tên rút gọn trên HUD (`flask_hud_label`):** `HUYẾT LỘ`
- **Mô tả (`flask_desc`):**
  > `Uống một ngụm huyết lộ để hồi ngay 30 HP. Tự động nạp đầy khi dừng chân tại Đài Lửa.`
- **Thông báo khi nạp lại bình tại Đài Lửa:**
  - **Callout ngắn (`callout_flask_refilled`):** `ĐÃ NẠP BÌNH MÁU`
  - **Dòng thông báo đầy đủ (`brazier_flask_refilled`):** `Bình Huyết Lộ đã được nạp đầy tại Đài Lửa.`
- **Thông báo khi nhận `+1 Bình tối đa` (`flask_upgrade_notice`):**
  - **Banner / Callout ngắn:** `+1 BÌNH HUYẾT LỘ TỐI ĐA`
  - **Câu đầy đủ:** `Nhận +1 Bình Huyết Lộ tối đa.`

---

## 6. Text HUD, Shop, Đền & Combat Callouts (GĐ5)

### 6.1. Nhãn HUD ngắn (tối ưu font pixel `480×270`)

| Thành phần HUD | Nhãn chính | Nhãn siêu ngắn *(nếu khung hẹp)* | Ghi chú hiển thị |
|---|---|---|---|
| **Fervour** | `NHIỆT HUYẾT` | `HUYẾT` | Thanh linh lực dưới thanh HP |
| **Prayer** | `CẦU NGUYỆN` | `KHẤN` | Ô kỹ năng Lời Cầu Nguyện đang mang |
| **Sword Heart** | `TIM KIẾM` | `TIM` | Biểu tượng Tim Kiếm gắn trên chuôi |
| **Rosary Beads** | `CHUỖI KINH` | `KINH` | Hàng hạt chuỗi kinh đang xâu |
| **Bình máu** | `HUYẾT LỘ` | `BÌNH` | Số bình còn lại / tối đa (`[X]/[Y]`) |

### 6.2. Màn hình Đền Kỹ Năng & Shop (Không nhắc vũ khí / chuyển vũ khí)

#### A. Đền Kỹ Năng Kiếm (`SkillShrineOverlay`)
- **Prompt tương tác (`skill_shrine_prompt`):** `[E] Khấn Đền Rèn Kiếm`
- **Tiêu đề (`skill_shrine_title`):** `ĐỀN RÈN KIẾM GÁC NGỤC`
- **Phụ đề (`skill_shrine_subtitle`):** `SANCTUARY OF THE WARDEN’S BLADE`
- **Lời dẫn ngắn (`skill_shrine_intro`):**
  > `Dùng tinh chất Cells khắc sâu bốn nhánh kiếm pháp cổ vào thanh Kiếm Gác Ngục.`
- **Nhãn nút hành động (CTA):**
  - **Mở khóa kỹ năng (CTA chính):** `KHẮC ẤN ([X] C)` *(hoặc `MỞ KHÓA ([X] C)`)*
  - **Đã mở:** `ĐÃ KHẮC`
  - **Đóng màn hình:** `RỜI ĐI`
- **Phản hồi:**
  - **Mở thành công:** `Kiếm pháp mới đã khắc vào lưỡi kiếm.`
  - **Thiếu Cells:** `Không đủ Cells.`
  - **Chưa mở tầng 1:** `Phải khắc tầng 1 của nhánh này trước.`

#### B. Shop — *Người Buôn Tro Tàn* (`ShopOverlay` cập nhật GĐ5)
- **Tiêu đề (`shop_title`):** `NGƯỜI BUÔN TRO TÀN`
- **Phụ đề (`shop_subtitle`):** `ASHEN MERCHANT`
- **Lời chào GĐ5 (`shop_greeting_gd5` — bỏ hoàn toàn nhắc đổi vũ khí):**
  > `Tinh chất đổi lấy kinh nguyện, tim kiếm và huyết lộ.`
- **Ghi chú tương thích GĐ5:**
  - Gỡ bỏ hoàn toàn các chuỗi nhắc đa vũ khí / đổi vũ khí cũ (như `ĐỔI VŨ KHÍ`, `Phím 5`, `ĐẠI KIẾM LỬA NGỤC`, hay bản vẽ vũ khí thứ 5).

### 6.3. Màn hình Đền Chuỗi Kinh (`BeadAltarOverlay` — Thay Đền Biến Dị cũ)

- **Prompt tương tác (`bead_altar_prompt`):** `[E] Đền Chuỗi Kinh`
- **Tiêu đề (`bead_altar_title`):** `CHUỖI KINH CẦU NGUYỆN`
- **Phụ đề (`bead_altar_subtitle`):** `ROSARY OF PENANCE`
- **Lời dẫn ngắn (`bead_altar_intro`):**
  > `Xâu từng hạt kinh thánh vào chuỗi—mang sức mạnh hộ thân suốt hành trình.` *(Giới hạn số ô `[CẦN XÁC MINH]`)*
- **Nhãn nút hành động (CTA):**
  - **Mở khóa hạt mới (CTA):** `MỞ KHÓA ([X] C)`
  - **Xâu vào chuỗi:** `XÂU HẠT`
  - **Tháo khỏi chuỗi:** `THÁO RA`
  - **Trạng thái đang xâu:** `ĐÃ XÂU`
  - **Khi đầy ô:** `CHUỖI ĐÃ ĐẦY`
  - **Đóng màn hình:** `RỜI ĐI`
- **Phản hồi:**
  - **Xâu thành công:** `Hạt kinh đã nhập vào chuỗi.`
  - **Mở khóa thành công:** `Đã mở khóa hạt kinh: [Tên Hạt]`
  - **Đầy ô:** `Chuỗi kinh đã đủ số hạt tối đa.`

### 6.4. Combat Callouts & Thông báo Hoàn Cells Bản Vẽ Cũ

| Mã khóa gợi ý | Nội dung hiển thị | Ngữ cảnh xuất hiện |
|---|---|---|
| `callout_parry` | `PHẢN ĐÒN!` | Đánh bật / đỡ chuẩn đòn kẻ địch |
| `callout_execution` | `KẾT LIỄU!` | Ra đòn kết liễu kẻ địch choáng / thấp máu |
| `callout_flask_refilled` | `ĐÃ NẠP BÌNH MÁU` | Nghỉ / châm Đài Lửa nạp đầy Bình Huyết Lộ |
| `callout_no_fervour` | `KHÔNG ĐỦ NHIỆT HUYẾT` | Bấm Đạn Máu hoặc Cầu Nguyện khi thiếu Nhiệt Huyết |
| `callout_flask_max_up` | `+1 BÌNH HUYẾT LỘ TỐI ĐA` | Nhặt hoặc mua nâng cấp tăng sức chứa bình máu |
| `blueprint_refund_title` | `HOÀN TRẢ BẢN VẼ CŨ` | Thông báo chuyển đổi dữ liệu save từ bản vẽ vũ khí cũ |
| `blueprint_refund_body` | `Kiếm Gác Ngục nay là lưỡi kiếm duy nhất — hoàn trả +60 Cells từ bản vẽ cũ.` | Hiển thị 1 lần khi nhận bồi hoàn `+60 Cells` |
| `blueprint_refund_short` | `HOÀN +60 CELLS TỪ BẢN VẼ CŨ` | Callout / toast ngắn trên HUD |

---

## 7. Danh mục `[CẦN XÁC MINH]` & Bàn giao

1. **Giá mở khóa (`Cells`) của 8 Kỹ năng Kiếm, 8 Hạt Chuỗi Kinh và 3 Tim Kiếm:** Chưa có số liệu cân bằng trong yêu cầu — *cần `designer` / `backend` chốt bảng giá Cells trước khi đưa vào `GameData`.*
2. **Giới hạn số ô trang bị đồng thời cho Chuỗi Kinh (`Beads`) và Tim Kiếm (`Sword Heart`):** Giữ mặc định `1` Tim Kiếm và số ô Hạt Chuỗi Kinh (`3` hay mở rộng theo tiến trình) — *cần `designer` xác nhận để chốt câu `CHUỖI ĐÃ ĐẦY` và lời dẫn `bead_altar_intro`.*
3. **Thông số chi tiết của 2 Prayers tấn công (`prayer_pillar`, `prayer_lightning`):** Đã giữ mô tả sát công năng cốt lõi mà không tự bịa sát thương hay bán kính — *cần `frontend` / `designer` xác nhận nếu muốn ghi thêm số sát thương lên thẻ Shop.*
4. **Độ dài chuỗi trên viewport `480×270`:** Đã chuẩn bị song song nhãn chính và nhãn siêu ngắn cho HUD (`NHIỆT HUYẾT` / `HUYẾT`, `HUYẾT LỘ` / `BÌNH`) — *cần `frontend` & `qa` kiểm tra thực tế trên font pixel khi ghép UI.*
