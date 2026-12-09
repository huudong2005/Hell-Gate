# COPY-GD3 — Hell Gate (Nội dung & Văn bản GĐ3: Thánh Điện Lò Ngục & 3-Biome Run)

> **Phạm vi:** Giai đoạn 3 — Biome 3 (**Thánh Điện Lò Ngục**), Boss cuối toàn run (**Vua Nguyền Azrael**), màn thắng trọn vẹn 3-Biome Run, Bia đá Lore *(nếu tích hợp)*, và nhãn tiếng Việt cho UI Debug Mode (`F1`) / Settings nhạc nền.  
> **Văn phong:** Gothic tối, lạnh, sắc gọn, không sáo rỗng, đọc tức thì trên viewport pixel `480×270` (nhất quán với `docs/COPY-GD1.md` & `docs/COPY-GD2.md`).  
> **Quy ước:** Khớp tên riêng và cấu trúc từ `docs/GAME-DESIGN.md` (§18–§20) và `docs/GD3-PLAN.md`. Các thông số cân bằng hoặc tùy chọn UI chưa chốt được gắn `[CẦN XÁC MINH]`.

---

## 1. Biome 3 — *Thánh Điện Lò Ngục*

- **Tên tiếng Việt (`biome3_title`):** `THÁNH ĐIỆN LÒ NGỤC` *(dạng thường: **Thánh Điện Lò Ngục**)*
- **Phụ đề tiếng Anh *(tùy chọn)* (`biome3_subtitle`):** `THE INFERNAL SANCTUM` *(dạng thường: *The Infernal Sanctum*)*
- **Banner chuyển tầng (`BiomeTransition`):**
  - **Dòng tầng (`floor_label`):** `TẦNG 3`
  - **Tiêu đề chính (`title_label`):** `THÁNH ĐIỆN LÒ NGỤC`
  - **Dòng gộp *(nếu hiển thị 1 dòng trên HUD)*:** `TẦNG 3 — THÁNH ĐIỆN LÒ NGỤC`
  - **Phụ đề (`subtitle_label`):** `THE INFERNAL SANCTUM`
- **Prompt tại Cổng ra cuối Biome 2 sang Biome 3 (`biome3_exit_prompt`):**
  - `[E] Bước xuống Thánh Điện Lò Ngục`
  - **Mô tả thông báo khi hạ *Thẩm Phán Tro Tàn* *(nếu cập nhật từ GĐ2)* `[CẦN XÁC MINH]`:** `Lối xuống Thánh Điện Lò Ngục đã rộng mở.`
- **Lore mở màn khi bước vào Biome 3 (`biome3_intro` — 2–3 câu ngắn):**
  > *Nơi đây nằm sát vết nứt Cổng Địa Ngục, giữa gạch hắc diện ám muội và xiềng sắt nung đỏ. Bóng tối không chỉ ẩn mình—nó rình rập để rút cạn ngọn đuốc trên tay ngươi. Giữ vững ánh lửa cho đến tận ngai vàng cuối cùng.*
- **Phương án rút gọn *(1 câu — nếu banner HUD hẹp)* (`biome3_intro_short`):**
  > *Dưới đáy thánh điện hắc diện này, bóng tối rình rập rút cạn ngọn lửa cuối cùng của ngươi.*

### 1.1. Lore Bia Đá trong Biome 3 (`LoreTablet` — `[CẦN XÁC MINH]` phạm vi triển khai)

*(Mỗi bia đá chỉ `2–3` câu ngắn để đọc gọn trên panel `480×270`, lưu theo ID vào `discovered_lore` trong `GD3-PLAN.md` §2.4):*

| ID gợi ý | Vị trí gợi ý | Tiêu đề bia đá | Nội dung bia đá (2–3 câu ngắn) |
|---|---|---|---|
| `lore_b3_sanctum` | Phòng `START` | `Bia Khắc Hắc Diện` | *Trước khi trở thành Vua Nguyền, Azrael từng là người canh giữ cánh cổng này. Hắn tự rèn xiềng sắt khóa linh hồn mình vào lò ngục, để không kẻ bị nguyền nào thoát ra.* |
| `lore_b3_grates` | Phòng `RUNE_LOCK` / `COMBAT` | `Di Chúc Kẻ Thắp Lửa` | *Lưới than dưới sàn vẫn rực cháy qua hàng thế kỷ như hơi thở của địa ngục. Kẻ khôn ngoan biết dẫn bước xác tù qua ngọn lửa ấy thay vì bỏ mạng trên sắt nung.* |
| `lore_b3_azrael` | Phòng `SECRET` | `Ấn Ký Nhật Thực` | *Ánh sáng không thể giết chết một chúa tể bất tử, nhưng đủ sức làm rạn vỡ lớp giáp bóng đêm quanh hắn. Đừng bước vào điện thờ với ngọn đuốc đã tàn.* |

---

## 2. Kẻ Địch Biome 3 (4 Quái Thường + 1 Elite)

*(Khớp tên gọi và hành vi trong `docs/GAME-DESIGN.md` §19.2–§19.3):*

| Vai trò | Tên tiếng Việt | Phụ đề tiếng Anh *(tùy chọn)* | Mô tả ngắn (1 dòng — khớp UI/Bestiary) |
|---|---|---|---|
| **Cận chiến có khiên** | **Hắc Kỵ Sĩ Xiềng Lửa** | *Cinder Knight* | Kỵ sĩ hắc diện giơ khiên sắt chắn đòn mặt trước; chỉ vỡ thế thủ dưới ánh đuốc sáng hoặc đòn nặng sau lưng. |
| **Quái bay hút lửa** | **Ác Linh Hút Đuốc** | *Wick-Leech Imp* | Sinh vật cánh tối lao vút từ trên cao để cào xé và rút bớt lửa đuốc, nhưng sẽ trả lại ánh sáng khi bị hạ trong vùng lửa. |
| **Bắn xa / Bẫy ấn** | **Tế Tư Huyết Ấn** | *Blood-Sigil Acolyte* | Kẻ tế lễ phóng tia máu từ xa và khắc huyết ấn phát nổ ngay dưới chân kẻ xâm nhập. |
| **Quái nặng / Kéo xích** | **Cự Khối Tro Sắt** | *Obsidian Goliath* | Khối giáp hắc diện nặng nề quăng xích sắt kéo con mồi vào tầm giáng tạ nghiền nát. |
| **Elite Biome 3** | **Kẻ Gác Cổng Hắc Diện** | *Obsidian Gatekeeper* | Hộ vệ cuối cùng trước Điện Thờ; tung tam liên trảm, nhảy nện hố lửa và quét xiềng hút sáng khi cuồng bạo. |

### 2.1. Sự kiện hạ Elite Biome 3 (*Kẻ Gác Cổng Hắc Diện*)

- **Tiêu đề (`elite_biome3_defeated_title`):** `KẺ GÁC CỔNG HẮC DIỆN ĐÃ NGÃ XUỐNG`
- **Mô tả (`elite_biome3_defeated_body`):** `Phong ấn Điện Thờ Vua Nguyền Azrael đã được giải trừ.`
- **Cảnh báo nếu cửa đấu trường/điện thờ còn khóa:** `Lối vào điện thờ vẫn bị phong ấn — hãy hạ Kẻ Gác Cổng Hắc Diện.`

---

## 3. Boss Cuối Toàn Run (Boss 2) — *Vua Nguyền Azrael*

- **Tên tiếng Việt (`boss_azrael_title`):** `VUA NGUYỀN AZRAEL` *(dạng thường: **Vua Nguyền Azrael**)*
- **Phụ đề tiếng Anh *(tùy chọn)* (`boss_azrael_subtitle`):** `AZRAEL, SOVEREIGN OF THE HELL GATE` *(dạng thường: *Azrael, Sovereign of the Hell Gate*)*
- **Cấu trúc pha *(theo `GAME-DESIGN.md §20.1` `[CẦN XÁC MINH]` qua playtest GĐ3)*:** `3` pha (`>70%`, `<=70%`, `<=35%` HP).
  - **Pha 1 (`100% .. 71%` HP):** *Kiếm Khí Hắc Ám*
  - **Pha 2 (`70% .. 36%` HP):** *Ngục Hỏa Trỗi Dậy*
  - **Pha 3 (`35% .. 0%` HP):** *Chúa Tể Nhật Thực*

### 3.1. Mô tả ngắn & Lời dẫn vào Đấu trường

- **Mô tả ngắn Boss:**
  > *Chúa tể bị xiềng vĩnh viễn bên vết nứt Cổng Địa Ngục, điều khiển hắc hỏa và nhật thực để dập tắt mọi ánh sáng dám bước tới.*
- **Lời dẫn khi vào đấu trường (2 câu — khuyên dùng):**
  > *Sau lớp tro đỏ là ngai vàng nứt vỡ trước Cổng Địa Ngục. Ngọn đuốc cuối cùng trên tay ngươi sắp đối diện Vua Nguyền Azrael.*
- **Phương án rút gọn *(1 câu — nếu banner hẹp)*:**
  > *Vua Nguyền Azrael đứng chờ trước Cổng Địa Ngục—nơi mọi ánh lửa đều từng lụi tàn.*

### 3.2. Thoại Boss Cuối trên HUD (đọc kịp trong `2–3 giây`)

| Thời điểm | Câu thoại hiển thị trên HUD / đầu Boss | Độ dài |
|---|---|---|
| **Mở màn (khi vào đấu trường)** | `Ánh lửa nhỏ nhoi... tới nộp mạng trước ngai tro sao?` | 11 từ (~2s đọc) |
| **Chuyển Pha 2 (`<= 70%` HP)** `[CẦN XÁC MINH]` | `Lửa phàm vô dụng—bóng tối sẽ nuốt cạn đuốc của ngươi!` | 11 từ (~2s đọc) |
| **Chuyển Pha 3 (`<= 35%` HP)** `[CẦN XÁC MINH]` | `Nhật thực đã buông! Quỳ xuống trước Cổng Địa Ngục!` | 10 từ (~2s đọc) |
| **Khi bị hạ gục (`0 HP`)** | `Ngọn đuốc ấy... đã thiêu đứt xiềng nguyền. Cổng Địa Ngục... mở cho ngươi.` | 13 từ (~2.5s đọc) |

### 3.3. Thông báo sau khi hạ *Vua Nguyền Azrael*

- **Tiêu đề (`boss_azrael_defeated_title`):** `VUA NGUYỀN AZRAEL ĐÃ BỊ HẠ GỤC`
- **Mô tả (`boss_azrael_defeated_body`):** `Cổng Địa Ngục đã rộng mở phía trước.`
- **Prompt tại Cổng Địa Ngục cuối run (`biome3_final_exit_prompt`):** `[E] Bước qua Cổng Địa Ngục`

---

## 4. Màn Thắng Cuối (3-Biome Victory) & UI Hệ thống GĐ3

### 4.1. Màn Thắng Cuối (`VictoryScreen` khi `biome_id >= 3`) `[ĐÃ CHỐT]`

> **Chốt tiêu đề màn thắng cuối:** Dùng **`PHÁ TAN CỔNG ĐỊA NGỤC`** (`biome3_victory_title`) thay cho phương án còn lại `"VƯỢT QUA CỔNG ĐỊA NGỤC"` (vốn là `biome2_victory_title` cho trạng thái thắng tạm cuối Biome 2 trong `COPY-GD2.md`). Ở GĐ3, khi hạ *Vua Nguyền Azrael* và hoàn thành cả 3 tầng, dùng bộ key `biome3_victory_*` để khẳng định thắng trọn vẹn toàn bộ run.

- **Tiêu đề (`biome3_victory_title`):** `PHÁ TAN CỔNG ĐỊA NGỤC`
- **Phụ đề *(tùy chọn)* (`biome3_victory_subtitle`):** `CURSE BROKEN — HELL GATE UNSEALED`
- **Lời kết ngắn (`biome3_victory_body`):**
  > *Vua Nguyền Azrael đã gục ngã giữa tro tàn thánh điện. Ngọn đuốc bất tử soi bước ngươi vượt qua cả ba tầng địa ngục, chấm dứt vĩnh viễn lời nguyền.*
- **CTA chính:** `CHƠI LẠI`
- **CTA phụ:** `VỀ MÀN HÌNH CHÍNH`

### 4.2. Chú thích & Nhãn Tiếng Việt cho UI Debug Mode (`F1`) và Settings GĐ3

*(Khớp các nút quy định tại `docs/GD3-PLAN.md` §3.2 — chỉ hoạt động trong bản debug/test, tắt hoàn toàn khi release; độ dài rút gọn để vừa card `220×230 px` trên viewport `480×270`):*

- **Tiêu đề overlay Debug (`F1`):** `GỠ LỖI QA [F1]` *(Chú thích phụ: `Chỉ dùng khi kiểm thử — tự ẩn ở bản phát hành`)*
- **Nhóm chuyển Tầng / Phòng:**
  - `Tầng`: `T1` · `T2` · `T3`
  - `Phòng`: `Đầu` · `Đánh 0/1/2` · `Cổ Tự` · `Shop` · `Bí Mật` · `Boss/Elite` · `Cổng`
- **Nhóm Tài nguyên & Sinh tồn:**
  - `Đuốc`: `Đuốc 100%` · `Đuốc 0%` · `[x] Đóng băng Đuốc`
  - `HP & Bất tử`: `Đầy HP` · `1 HP` · `[x] Bất tử (God)`
  - `Cells`: `+100 Run` · `+100 Kho` · `0 Cells`
- **Nhóm Tiện ích QA:**
  - `Dọn phòng / Hạ Boss`
  - `Đặt lại Debug`
- **Bổ sung Settings GĐ3 (`SettingsMenu`):**
  - `Âm lượng nhạc` (`0% .. 100%`, ứng với Audio Bus `Music` trong `GD3-PLAN.md` §6).

---

## 5. Trạng thái Chốt, `[CẦN XÁC MINH]` & Bàn giao

### 5.1. Đã chốt
1. **Tiêu đề màn thắng cuối (`[ĐÃ CHỐT]`):** Chốt dùng **`PHÁ TAN CỔNG ĐỊA NGỤC`** (`biome3_victory_title`), thay cho phương án còn lại `"VƯỢT QUA CỔNG ĐỊA NGỤC"`.
2. **Số lượng vũ khí (`[ĐÃ CHỐT]`):** Ghi nhận giữ nguyên **`5` vũ khí** (`4` vũ khí gốc: *Kiếm Gác Ngục*, *Nỏ Xương Đen*, *Song Đao Bóng Tối*, *Rìu Phán Xử* + `1` Blueprint: *Đại Kiếm Lửa Ngục*), không mở rộng lên `10+` trong GĐ3.

### 5.2. Danh mục `[CẦN XÁC MINH]` còn mở
1. **Chốt ngữ cảnh ngưỡng pha Boss *Azrael* (`<= 70%` / `<= 35%`):** Câu thoại Pha 2 và Pha 3 gắn theo ngưỡng từ `GAME-DESIGN.md §20`, chờ QA playtest GĐ3 kiểm tra thời gian hiển thị thực tế (`2–3s`) trên `BossBarBox`.
2. **Phạm vi Lore Bia Đá (`lore_b3_*`):** Đã chuẩn bị 3 bia đá ngắn khớp `GD3-PLAN.md §2.4`; nếu GĐ3 chưa mở `LoreTablet` thì chỉ cần giữ `biome3_intro` + `biome3_intro_short`.
3. **Hành vi `God Mode` & nhãn Debug (`F1`):** Ngắn gọn cho card `220×230 px`; *cần `frontend` / `backend` xác nhận độ dài nhãn nút không bị tràn chữ trên font pixel.*
