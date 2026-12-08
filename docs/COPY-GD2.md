# COPY-GD2 — Hell Gate (Nội dung & Văn bản GĐ2: Lõi Roguelike)

> **Phạm vi:** Giai đoạn 2 — Lõi Roguelike (Boss cuối Biome 1, Biome 2, Shop & Blueprint đầu tiên, 3 Mutation, UI Pause/Settings, Cửa khóa/Rune, Phòng bí mật).  
> **Văn phong:** Gothic tối, lạnh, sắc gọn, dễ đọc trên viewport pixel `480×270` (nhất quán với `docs/COPY-GD1.md`).  
> **Trạng thái đồng bộ:** Đã đồng bộ toàn bộ tên riêng và khóa `GameData.COPY` theo `docs/GAME-DESIGN.md` (§11–§17) và `godot/scripts/run/game_data.gd`. Các thông số cân bằng chờ QA playtest GĐ2 và tùy chọn UI chưa chốt vẫn giữ đánh dấu `[CẦN XÁC MINH]`.

---

## 1. Boss cuối Biome 1: Ngục Tối

- **Tên tiếng Việt:** **Đại Cai Ngục Malakor** (`boss_malakor_title`: `ĐẠI CAI NGỤC MALAKOR`)
- **Phụ đề tiếng Anh *(tùy chọn)*:** *Malakor, The Undying Gaoler* (`boss_malakor_subtitle`: `MALAKOR, THE UNDYING GAOLER`)
- **Cấu trúc pha *(đã chốt `GAME-DESIGN.md §12` & `GameData.BOSSES`)*:** `3` pha (`>65%`, `<=65%`, `<=30%` HP).
- **Lời dẫn khi bước vào phòng Boss:**
  - *Phương án chính (2 câu — khuyên dùng):*
    > *Kẻ cai ngục bất tử vẫn sừng sững đứng canh trước cánh cửa tầng sâu. Ngọn lửa trên tay ngươi sắp đối mặt với Đại Cai Ngục Malakor.*
  - *Phương án rút gọn (1 câu — nếu banner HUD hẹp):*
    > *Không tù nhân nào từng vượt qua xiềng xích của Đại Cai Ngục Malakor.*
- **Câu thoại ngắn chuyển pha (hiển thị nhanh trên `BossBarBox` / đầu Boss):**
  - **Pha 1 (`100% .. 66%` HP — *Xiềng Xích Áp Chế*):**
    > *Ánh lửa nhỏ nhoi... cũng dám bước vào ngục giam của ta sao?*
  - **Pha 2 (`65% .. 31%` HP — *Ngọn Đuốc Huyết Tế*):**
    > *Xiềng xích đã nứt — hãy nếm lửa tro của kẻ bất tử!*
  - **Pha 3 (`30% .. 0%` HP — *Huyết Nguyệt Phán Xử*):**
    > *Ngọn đuốc chưa tắt... thì tro tàn này sẽ nuốt chửng ngươi!*
  - **Khi gục (Boss bị hạ):**
    > *Xiềng xích... đã đứt. Lối xuống tầng sâu... mở cho ngươi.*
- **Thông báo mở lối sang Biome 2 (sau khi Boss gục):**
  - **Tiêu đề (`boss_malakor_defeated_title`):** `ĐẠI CAI NGỤC MALAKOR ĐÃ GỤC NGÃ`
  - **Mô tả (`boss_malakor_defeated_body`):** `Lối xuống Hầm Mộ Tro Tàn đã rộng mở.`
  - **Prompt tại cửa ra (`biome2_exit_prompt`):** `[E] Bước xuống Hầm Mộ Tro Tàn`

---

## 2. Biome 2 — *Hầm Mộ Tro Tàn*

- **Tên tiếng Việt:** **Hầm Mộ Tro Tàn** (`biome2_title`: `HẦM MỘ TRO TÀN`)
- **Phụ đề tiếng Anh *(tùy chọn)*:** *The Ashen Catacombs* (`biome2_subtitle`: `THE ASHEN CATACOMBS`)
- **Lời dẫn intro khi bước vào Biome 2:**
  - *Phương án chính (`biome2_intro` trong `GameData.COPY`):*
    > *Hơi nóng âm ỉ bốc lên từ tầng hầm mộ cổ, nơi tro tàn kẻ bị nguyền chưa bao giờ nguội. Giữ vững ánh đuốc giữa bóng tối tầng sâu.*
  - *Phương án rút gọn (1 câu — nếu banner HUD hẹp):*
    > *Dưới tầng hầm mộ tro tàn này, ngay cả bóng tối cũng mang theo hơi nóng của lời nguyền.*

### 2.1. Quái mới & Elite Biome 2

| Vai trò | Tên tiếng Việt | Phụ đề tiếng Anh *(tùy chọn)* | Mô tả ngắn (1 dòng) |
|---|---|---|---|
| **Cận chiến tầm trung** | **Bộ Xương Cầm Giáo** | *Crypt Spearman* | Bộ xương canh mộ vung giáo sắt lao đâm thẳng về phía trước, luôn giữ khoảng cách tầm trung. |
| **Bay lơ lửng / Bắn kép** | **Hồn Ma Lồng Đèn** | *Lantern Wraith* | Linh hồn lơ lửng xuyên bục đá, giơ lồng đèn xanh ngọc phóng hai cầu linh hỏa cùng lúc. |
| **Quái nặng / Sóng âm** | **Kẻ Đập Chuông Nguyền** | *Cursed Bell-Bearer* | Gã khổng lồ vác chuông đồng nguyền rủa, nện mạnh xuống nền tạo sóng âm lan rộng hai bên. |
| **Elite Biome 2** | **Thẩm Phán Tro Tàn** | *The Ashen Inquisitor* | Kẻ phán xử khoác áo choàng tro, tung song trảm lưỡi hái, bước tro ám kích sau lưng và gọi mưa tàn hỏa khi cuồng bạo. |

### 2.2. Sự kiện hạ Elite Biome 2 (`Thẩm Phán Tro Tàn`)

> **Trạng thái đồng bộ `GameData.COPY` (`game_data.gd` & `run_manager.gd`):** Hai khóa cho sự kiện hạ `ashen_inquisitor` tại Biome 2 khớp cặp `elite_defeated_title` / `elite_defeated_body` của Biome 1.

- **Tiêu đề (`elite_biome2_defeated_title`):** `THẨM PHÁN TRO TÀN ĐÃ NGÃ XUỐNG` *(dạng câu: `Thẩm Phán Tro Tàn đã ngã xuống`)*
- **Mô tả (`elite_biome2_defeated_body`):** `Phong ấn Cổng Thoát Ngục đã được giải trừ.`
- **Cảnh báo nếu cửa ra còn khóa *(tùy chọn tham khảo)*:** `Cánh cổng vẫn bị phong ấn — hãy hạ Thẩm Phán Tro Tàn.`
- **Prompt tại Cổng Địa Ngục:** `[E] Bước qua Cổng Địa Ngục`

### 2.3. Thông báo thắng Run (hoàn tất Biome 2)

- **Tiêu đề (`biome2_victory_title`):** `VƯỢT QUA CỔNG ĐỊA NGỤC`
- **Phụ đề *(tùy chọn)* (`biome2_victory_subtitle`):** `HELL GATE CONQUERED`
- **Mô tả ngắn (`biome2_victory_body`):**
  > *Ngươi bước ra khỏi tầng tro tàn với ngọn đuốc vẫn cháy—lời nguyền đã bị bẻ gãy qua cả hai tầng ngục.*
- **CTA chính:** `CHƠI LẠI`

---

## 3. Shop, Lò Luyện Hồn & Blueprint đầu tiên

### 3.1. NPC / Bệ giao dịch trong Run & Trạm Nâng Cấp

- **Tên NPC / Shop trong run:** **Người Buôn Tro Tàn** (*Ashen Merchant* — `shop_title`: `NGƯỜI BUÔN TRO TÀN`)
- **Tên trạm mở khóa vĩnh viễn:** **Lò Luyện Hồn** (*Soul Forge*)
- **Lời chào / Dòng trạng thái khi mở Shop:**
  - *Phương án A (hộp thoại đầy đủ):*
    > *Ta không thấy mặt ngươi, nhưng nghe rõ tiếng lửa cháy trên tay. Đưa tinh chất ra đây—ta trao thứ giúp ngươi sống sót.*
  - *Phương án B (đang dùng mặc định trên `ShopOverlay`):*
    > *Tinh chất đổi lấy thép và lửa.*
- **Prompt tương tác tại bệ Shop:** `[E] Người Buôn Tro Tàn` *(phương án đầy đủ: `[E] Giao dịch với Người Buôn Tro Tàn`)*

### 3.2. Danh sách 5 món hàng trong Shop *(giá `Cells` & chỉ số `[CẦN XÁC MINH]` qua playtest GĐ2)*

| Tên món hàng | Phụ đề *(tùy chọn)* | Mô tả ngắn gọn (`GameData.SHOP_ITEMS`) | Giá gợi ý `[CẦN XÁC MINH]` |
|---|---|---|---|
| **Bình Máu Nhỏ** | *Crimson Vial* | Hồi ngay `+40 HP` (không vượt quá Max HP). | `20 Cells` |
| **Dầu Đuốc Vĩnh Cửu** | *Sacred Oil* | Nạp `100%` Đuốc ngay và giảm `-25%` tốc độ tắt đuốc suốt run. | `25 Cells` |
| **Bùa Sinh Mệnh** | *Vitality Charm* | Tăng `+25 HP` tối đa và hồi ngay `25 HP` suốt run hiện tại. | `30 Cells` |
| **Đá Mài Hồn** | *Soul Whetstone* | Tăng `+15%` sát thương mọi vũ khí trong run (tối đa `2` lần). | `35 Cells` |
| **Bình Máu Đầy** | *Elixir of Ember* | Hồi đầy `100% HP` (chỉ bán ở Shop Biome 2). | `40 Cells` |

- **Nhãn UI trong Shop (`ShopOverlay` & `GameData.COPY`):**
  - **Tiền tệ:** `CELLS` *(hiển thị trên UI: `[X] Cells (Kho: [Y])`)*
  - **Nút mua (CTA chính):** `MUA`
  - **Nút đóng:** `RỜI ĐI`
  - **Trạng thái đã mua:** `ĐÃ MUA`
  - **Trạng thái khóa theo tầng (`Bình Máu Đầy` ở Biome 1):** `TẦNG 2`
  - **Nhãn nút khi thiếu tiền:** `Không đủ Cells`
  - **Thông báo lỗi khi thiếu tiền (`shop_insufficient_cells`):** `Không đủ Cells.`
  - **Thông báo lỗi khi mua sai tầng:** `Chỉ bán ở Tầng 2: Hầm Mộ Tro Tàn.`
  - **Thông báo mua thành công (`shop_purchased`):** `Giao dịch hoàn tất.`

### 3.3. Blueprint đầu tiên — Vũ khí #5: *Đại Kiếm Lửa Ngục*

- **Tên Blueprint / Vũ khí mở khóa:** **Đại Kiếm Lửa Ngục** (*Hellfire Greatsword*)
- **Mô tả ngắn gọn (`GameData.BLUEPRINTS`):**
  > *Cự kiếm quét vòng cung cực rộng; nhát thứ 2 gây Thiêu Đốt và hiệu ứng Chói Sáng.*
- **Nhãn thông báo khi nhặt Blueprint trong màn (`GameData.COPY`):**
  - **Tiêu đề (`blueprint_found_title`):** `NHẶT ĐƯỢC BẢN VẼ`
  - **Nội dung (`blueprint_found_body`):** `Bản vẽ: Đại Kiếm Lửa Ngục — mở khóa vĩnh viễn với 60 Cells tại Lò Luyện Hồn.` `[CẦN XÁC MINH giá 60 Cells]`
- **Nhãn giao diện góp / mở khóa tại Shop / Lò Luyện Hồn (`ShopOverlay`):**
  - **Tiêu đề mục Blueprint:** `Bản vẽ: Đại Kiếm Lửa Ngục (60 Cells)`
  - **Dòng tiến độ góp từng phần:** `Đã góp: [X] / 60 Cells (còn [Y])`
  - **Nút góp từng phần:** `GÓP ([X] C)`
  - **Nút mở khóa phần còn lại (CTA):** `MUA ([X] C)`
  - **Thông báo khi góp từng phần:** `Đã góp [X] Cells ([P]/60).`
  - **Thông báo mở khóa thành công:** `ĐÃ MỞ KHÓA VŨ KHÍ MỚI: ĐẠI KIẾM LỬA NGỤC!`
  - **Trạng thái đã mở vĩnh viễn:** `Đã mở khóa vĩnh viễn (Phím 5).`

---

## 4. 3 Mutation (Đột Biến Bị Động)

> **Lưu ý:** Giá mở khóa và thông số cân bằng (`Cells`, `%`, giây, HP) đánh dấu `[CẦN XÁC MINH]` theo `GAME-DESIGN.md §15.2 & §17.2` để QA playtest GĐ2 chốt.

- **Tiêu đề màn hình chọn (`mutation_title`):** `CHỌN BIẾN DỊ` *(phụ đề tùy chọn: `MUTATION`)*
- **Lời dẫn ngắn (`MutationOverlay`):** `Lời nguyền biến đổi theo dòng máu ngươi — tối đa 3 ô trong run.`
- **Trạng thái nhắc mặc định:** `Chọn hoặc mở khóa biến dị cho run.`
- **Nút hành động (CTA):** `MỞ KHÓA ([X] C)` / `CHỌN` / `ĐÃ CHỌN` / `ĐỦ 3 SLOT`

| STT | Tên Mutation | Phụ đề *(tùy chọn)* | Mô tả ngắn gọn (`GameData.MUTATIONS`) | Giá mở khóa `[CẦN XÁC MINH]` |
|---|---|---|---|---:|
| **1** | **Ngọn Lửa Không Tắt** | *Unquenchable Ember* | Giảm `-30%` tốc độ tắt đuốc; hạ quái cận chiến hồi `+4%` Đuốc (`+20%` với Elite/Boss). | `35 Cells` |
| **2** | **Huyết Tế Bóng Tối** | *Bloodlust Pact* | Khi Chí Mạng hoặc hạ địch trong `2.0s` sau `DODGE`: hồi `+4 HP` và `+15%` tốc độ chạy trong `2.0s`. | `40 Cells` |
| **3** | **Phản Đòn Tro Tàn** | *Ashen Retaliation* | Né chuẩn trong i-frames kích nổ vòng tro lửa (`18 dmg`, choáng `0.40s`) và đòn kế gây `+35% dmg`. | `45 Cells` |

- **Thông báo phản hồi (`MutationOverlay`):**
  - **Khi trang bị vào run:** `Biến dị đã khắc vào máu.`
  - **Khi mở khóa vĩnh viễn:** `Đã mở khóa biến dị: [Tên Mutation]`
  - **Khi đã đủ 3 ô:** `Đã đạt tối đa 3 slot biến dị.`

---

## 5. UI Pause / Settings / Cửa khóa / Phòng bí mật

### 5.1. Màn hình Tạm Dừng (Pause Menu)

- **Tiêu đề (`pause_title`):** `TẠM DỪNG` *(phụ đề: `PAUSED`)*
- **Dòng trạng thái run:** `Tầng [1/2]: [Tên Biome]  |  [MM:SS]  |  [X] Cells`
- **Nhãn nút hiện hành (`PauseMenu.tscn`):**
  - **CTA chính:** `TIẾP TỤC`
  - **Nút phụ 1:** `CÀI ĐẶT`
  - **Nút phụ 2:** `VỀ MÀN HÌNH CHÍNH`
  - **Nút phụ 3:** `THOÁT`
- **Phương án mở rộng theo `GAME-DESIGN.md §16.2` `[CẦN XÁC MINH có thêm nút CHƠI LẠI hay giữ 4 nút]`:**
  - **Nút bổ sung:** `CHƠI LẠI RUN MỚI`
  - **Hộp thoại xác nhận:** `Tiến trình trong lượt chơi này sẽ mất. Ngươi chắc chắn chứ?` (`XÁC NHẬN` / `HỦY`)

### 5.2. Màn hình Cài Đặt (Settings)

- **Tiêu đề (`settings_title`):** `CÀI ĐẶT` *(phụ đề: `SETTINGS`)*
- **Các nhãn tùy chỉnh hiện hành (`SettingsMenu.tscn`, vừa màn `480×270`):**
  - `Âm lượng tổng` (`0% .. 100%`)
  - `Âm lượng hiệu ứng` (`0% .. 100%`)
  - `Toàn màn hình` (`BẬT` / `TẮT`)
  - **Nút đáy màn hình:** `QUAY LẠI`
- **Nhãn bảng phím điều khiển *(nếu hiển thị ở màn hướng dẫn / Settings mở rộng)*:**
  - `DI CHUYỂN`: `A / D` hoặc `← / →`
  - `NHẢY / NHẢY ĐÔI`: `SPACE / W / ↑`
  - `LĂN NÉ`: `SHIFT / K`
  - `TẤN CÔNG`: `J / Z / CHUỘT TRÁI`
  - `ĐỔI VŨ KHÍ`: `1–5 / Q / TAB / R`
  - `TƯƠNG TÁC`: `E`
  - `TẠM DỪNG`: `ESC`

### 5.3. Cửa khóa & Cửa Rune

- **Tên chìa khóa / Cổ tự đã chốt:** **Ấn Ký Lửa Ngục** (*Hellfire Sigil*)
- **Prompt tương tác khi đứng gần cửa / công tắc Rune:** `[E] Kích hoạt cổ tự` *(hoặc `[E] Mở cửa`)*
- **Thông báo khi gặp cửa khóa thường (chưa hạ Elite / Boss):**
  - Biome 1 (`exit_locked`): `Cánh cổng vẫn bị phong ấn — hãy hạ Cai Ngục Vô Diện.`
  - Biome 2 *(gợi ý bổ sung)*: `Cánh cổng vẫn bị phong ấn — hãy hạ Thẩm Phán Tro Tàn.`
- **Thông báo khi gặp cửa Rune khóa (`rune_door_locked`):**
  > `Cổ tự phong ấn lối đi — cần Ấn Ký Lửa Ngục để mở.`
- **Thông báo khi mở khóa thành công:**
  > `Cổ tự tan rã — cánh cửa đã mở.` *(hoặc `Cánh cửa sắt bật mở.`)*

### 5.4. Phòng bí mật

- **Thông báo khi phát hiện phòng bí mật (`secret_room_title`):**
  - **Banner ngắn:** `PHÁT HIỆN PHÒNG BÍ MẬT`
  - **Dòng phụ (1 câu):** `Một căn phòng bị lãng quên ẩn sau lớp đá rạn nứt.`
- **Prompt tương tác rương (**Rương Tro Tàn**):** `[E] Mở rương`
- **Thông báo nhặt phần thưởng:** `Tìm thấy kho báu bị chôn vùi.`

---

## 6. Danh mục `[CẦN XÁC MINH]` & Bàn giao

### 6.1. Đã chốt & đồng bộ từ `GAME-DESIGN.md` / `GameData`
- Tên chính thức: **Đại Cai Ngục Malakor** (*Malakor, The Undying Gaoler*, `3` pha), **Hầm Mộ Tro Tàn** (*The Ashen Catacombs*), **Bộ Xương Cầm Giáo**, **Hồn Ma Lồng Đèn**, **Kẻ Đập Chuông Nguyền**, **Thẩm Phán Tro Tàn** (*The Ashen Inquisitor*), **Người Buôn Tro Tàn** (*Ashen Merchant*), **Lò Luyện Hồn** (*Soul Forge*), **Đại Kiếm Lửa Ngục** (*Hellfire Greatsword*), **Ấn Ký Lửa Ngục** (*Hellfire Sigil*), 5 món Shop, 3 Mutation (*Ngọn Lửa Không Tắt*, *Huyết Tế Bóng Tối*, *Phản Đòn Tro Tàn*), và đơn vị tiền tệ **`Cells`**.

### 6.2. Mục `[CẦN XÁC MINH]` còn mở (theo `GAME-DESIGN.md §17.2`)
1. **Thông số cân bằng gắn liền trong copy (`Cells`, `HP`, `%`, giây):** Giá `60 Cells` của *Đại Kiếm Lửa Ngục*, giá Shop (`20–40 Cells`), giá/chỉ số 3 Mutation (`35–45 Cells`, `+4%`/`+20%` Đuốc, `+4 HP`, `18 dmg`/`+35%`) chờ QA playtest GĐ2 chốt trước khi đóng băng bản phát hành.
2. **Nút `CHƠI LẠI RUN MỚI` + hộp thoại xác nhận trong `PauseMenu`:** Chốt theo `PauseMenu` 4 nút hiện tại hay bổ sung nút thứ 5 theo `GAME-DESIGN.md §16.2` (`frontend` & chủ dự án).
3. **Hiển thị phụ đề tiếng Anh trên UI GĐ2:** Đồng bộ quy ước hiện/ẩn phụ đề tiếng Anh trên viewport `480×270` (`frontend` & `designer`).
4. **Khóa `GameData.COPY` cho Elite Biome 2 (`game_data.gd` + `run_manager.gd`):** Đã đồng bộ 2 key `elite_biome2_defeated_title` (`THẨM PHÁN TRO TÀN ĐÃ NGÃ XUỐNG` — *Thẩm Phán Tro Tàn đã ngã xuống*) và `elite_biome2_defeated_body` (`Phong ấn Cổng Thoát Ngục đã được giải trừ.`).
