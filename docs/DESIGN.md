# DESIGN — Hell Gate (GĐ0: Art Direction & Asset Spec)

> **Trạng thái:** GĐ0 (Vertical Technical Test)  
> **Độ phân giải mục tiêu:** Viewport `480x270`, stretch mode `viewport`, aspect `keep`, texture filter `Nearest` (upscale `pixelated` 1:1).  
> **Nguồn tài sản GĐ0:** **100% tự tạo cho dự án Hell Gate** (KHÔNG dùng asset lấy từ game khác).  
> **Phương thức tạo PNG:** Đã kiểm tra môi trường chạy — Pixelorama không có CLI chạy headless để agent tự vẽ qua GUI; do đó toàn bộ 8 texture placeholder GĐ0 được thiết kế dưới dạng pixel matrix xác định (deterministic) và xuất trực tiếp ra PNG sắc nét 1:1 bằng script Node.js thuần [`tools/generate_gd0_art.mjs`](../tools/generate_gd0_art.mjs) (chỉ dùng `fs`, `path`, `zlib`).

---

## 1. Nguyên lý Thiết kế & Chuyển động (GĐ0)

Áp dụng nguyên tắc từ `/apple-design` và `/emil-design-eng`, **ưu tiên tuyệt đối bản sắc Gothic Prison trong `BRIEF.md`** (không lấy phong cách trong suốt/material của Apple đè lên bảng màu tối của game):

1. **Phân cấp tương phản (Focal Contrast Hierarchy):** Môi trường đá nhà tù giữ ở dải tối lạnh (độ bão hòa thấp, độ sáng 6%–28%) để nhân vật chính (áo choàng tối + viền sáng lạnh + mắt phát sáng + khăn đỏ sẫm) và điểm sáng nóng (đuốc cam, vệt chém, phép) nổi bật ngay trong 1 cái nhìn.
2. **Độ sắc nét Pixel 1:1 (`Nearest` Fidelity):** Không dùng blur, không scale sprite theo số thập phân gây vỡ lưới pixel; bóng đổ mềm và ánh sáng chỉ dùng làm lớp khí quyển (`PointLight2D` / `soft_shadow.png`).
3. **Phản hồi tức thì (Pointer-down Immediacy):** Khi người chơi bấm `jump`, `dodge`, hoặc `attack`, sprite chuyển ngay vào frame đầu tiên của pose (`launch`, `crouch`, `windup`) ở ngay khung hình nhận input — không trễ pha chờ.
4. **Ngắt chuyển động sạch (Interruptible State Transitions):** Chuyển đổi giữa `IDLE / RUN / JUMP / FALL` sang `DODGE` hoặc `ATTACK` diễn ra dứt khoát tại thời điểm nhận lệnh, không đợi hết chu kỳ loop trước đó.
5. **Diễn xuất 3 pha có trọng lượng (`Wind-up -> Cut -> Recovery`):** Đòn chém 1 nhát ở GĐ0 không di chuyển đều đặn: frame 0 (`windup`) kéo kiếm ra sau tích lực + mắt lóe cam; frame 1 (`cut`) bung tới kèm vệt chém sáng; frame 2–3 (`down -> recovery`) hãm lực và thu kiếm về thế thủ.
6. **Tiết chế chuyển động (Motion Restraint):** Chỉ những nguồn có lý do vật lý (lửa đuốc dao động nhẹ, khăn choàng bay khi chạy/rơi) mới chuyển động; nền tường gạch và cấu trúc đá giữ tĩnh để người chơi tập trung đọc đòn và địa hình.
7. **Baseline & Pivot cố định:** Mọi frame `48x48` của nhân vật đặt đế giày ở `y = 46` (pivot chuẩn `(24, 46)`), tileset cố định `16x16` px, giúp `frontend` gắn collider, `soft_shadow.png`, và VFX `pixelfx` khớp chính xác tuyệt đối.

---

## 2. Bảng màu Gothic Prison (GĐ0)

### 2.1. Nền đá tối lạnh (Cold Dark Stone & Abyss)

| Vai trò | Tên token | Mã Hex | Ghi chú sử dụng |
|---|---|---|---|
| Deepest Abyss / Sky | `bg_abyss` | `#070910` | Lớp nền xa nhất (`bg_parallax_far`), khe tối sâu |
| Deep Shadow / Mortar | `stone_void` | `#0e121c` | Khe vữa gạch, viền tối silhouette, lỗ tối |
| Dark Slate (Bg Brick) | `stone_bg_dark` | `#161c2a` | Tường gạch nền sau (giảm tương phản để tách tiền cảnh) |
| Mid Slate Stone | `stone_mid` | `#222a3d` | Thân khối đá tường, cột đá giữa |
| Lit Slate Block | `stone_lit` | `#2f3a52` | Mặt đá bắt sáng, gờ trên sàn va chạm |
| Cold Rim Highlight | `stone_rim` | `#455678` | Highlight rìa đá hắt ánh trăng / mép trên sàn `y = 0` |
| Cold Mist / Moon Tint | `mist_cold` | `#6b84ad` | Sương mờ nền xa, ánh trăng dither |
| Damp Prison Moss | `moss_dark` / `moss_lit` | `#1f3d38` / `#2c5950` | Điểm nhấn rêu ẩm thưa thớt trên biến thể gạch nứt |

### 2.2. Điểm sáng nóng & Tương tác (Hot Accents & Gameplay Readability)

| Nhóm | Tên token | Mã Hex | Ghi chú sử dụng |
|---|---|---|---|
| **Lửa đuốc cam** | `torch_core` / `torch_mid` / `torch_ember` | `#ffc23d` / `#ff8a2a` / `#c9281f` | Lõi lửa vàng cam, quầng cam nóng, tàn lửa đỏ |
| **Máu đỏ / Khăn** | `blood_deep` / `blood_mid` / `blood_bright` | `#6e121b` / `#9e1b24` / `#e03c3c` | Khăn choàng rách của nhân vật, vệt máu / cảnh báo |
| **Phép xanh ngọc** | `jade_deep` / `jade_bright` | `#1aa89e` / `#5ef2d6` | Mắt linh hồn phát sáng (idle/run/jump), vệt lướt khi `dodge` |
| **Kim loại & Rỉ sét** | `iron_dark` / `iron_mid` / `rust_accent` / `steel_edge` | `#111520` / `#283145` / `#8c3b20` / `#9ab0c4` | Song sắt cửa sổ, xích treo, lưỡi kiếm rỉ sét |
| **Lóe chém (Attack)** | `slash_peak` / `slash_ember` | `#f2f6fa` / `#ff8a2a` | Tia chém cực đại ở frame `cut` + mắt đổi sang `#ffc23d` |

### 2.3. Cấu hình Ánh sáng Môi trường (Lighting & God Ray)

- **`CanvasModulate`:** `#3a4663` (kéo độ sáng môi trường xuống tông xanh lam lạnh để đuốc và tia sáng bật tương phản).
- **Đuốc (`PointLight2D`):** màu `#ff9642`, `energy = 1.35` (dao động mượt `1.20 .. 1.50` qua `torch_flicker.gd`).
- **God Ray qua cửa sổ chấn song (`PointLight2D`, `shadow_enabled = true`):**
  - Phương án mặc định GĐ0 (ánh trăng lạnh tương phản đuốc cam): `#9cbcff`, `energy = 1.55`.
  - Biến thể nắng xiên ấm (nếu đổi mood phòng): `#ffdca8`, `energy = 1.45`.
- **Motif lặp lại xuyên suốt:** Vòm nhọn Gothic + Chấn song sắt dọc + Đuốc ấm đối lập ánh trăng lạnh.

---

## 3. Typography & Quy chuẩn UI Tối giản (Chuẩn bị GĐ1)

> **Lưu ý:** Theo `docs/ARCHITECTURE.md`, GĐ0 **không** xây dựng HUD/menu phức tạp; phần dưới đây chốt trước quy chuẩn để giữ nhất quán khi bước vào GĐ1 hoặc đặt label debug.

- **Font khuyến nghị (hỗ trợ tiếng Việt):**
  - Debug / HUD số: `JetBrains Mono` (hỗ trợ đầy đủ tiếng Việt) — `[CẦN XÁC MINH BẢN QUYỀN & SUBSET KHI NHÚNG FILE TTF VÀO REPO]`.
  - Tiêu đề Gothic / Pixel hỗ trợ tiếng Việt (GĐ1): `Chakra Petch` hoặc `Pixelify Sans` — `[CẦN XÁC MINH BỘ DẤU TIẾNG VIỆT & BẢN QUYỀN FONT TRƯỚC KHI ĐÓNG GÓI]`.
  - Ở GĐ0: dùng font mặc định của Godot nếu chỉ hiện debug text nội bộ.
- **Nút chính / Nút phụ (khi lên UI GĐ1):**
  - **Nút chính:** Nền `#161c2a`, viền `1px` `#ff8a2a`, chữ `#ffc23d`, bo góc `0px` (cạnh vuông pixel gothic). Hover: nền `#222a3d`, viền sáng `#ffc23d`. Nhấn (pointer-down): dịch xuống `+1px` trục Y tức thì, nền `#0e121c`.
  - **Nút phụ:** Nền `#0e121c`, viền `1px` `#455678`, chữ `#9ab0c4`. Hover: viền `#6b84ad`, chữ `#f2f6fa`. Nhấn: dịch `+1px` trục Y, nền `#070910`.

---

## 4. Quy cách Chi tiết các Asset GĐ0 (`godot/art/`)

Tất cả file dưới đây được tạo bởi `node tools/generate_gd0_art.mjs` (0 dependency ngoài Node.js built-in).

### 4.1. `art/player_sheet.png`
- **Tổng kích thước:** `288x288` px (lưới **6 cột × 6 hàng**).
- **Kích thước mỗi frame:** **`48x48` px** cố định (hướng mặc định: quay mặt sang **PHẢI `+X`**; lật trái bằng `flip_h = true`).
- **Pivot / Baseline:** Đế giày đặt tại `y = 46` trong mỗi cell `48x48`.
  - Nếu `AnimatedSprite2D.centered = true`: đặt `offset = Vector2(0, -23)` (tâm nhân vật nằm ngay trên mặt sàn `y = 0` của node `Player`).
  - Nếu `AnimatedSprite2D.centered = false`: đặt `offset = Vector2(-24, -47)`.
- **Thiết kế nhân vật:** Linh hồn trùm mũ áo choàng tối (`#1b2234` / `#27324a` / `#3c4d70`), khăn choàng đỏ rách bay phía sau (`#9e1b24` / `#e03c3c`), mắt phát sáng xanh ngọc (`#5ef2d6`, chuyển sang cam vàng `#ffc23d` lúc tung chiêu `attack`), cầm kiếm sắt rỉ sét (`#9ab0c4` / `#8c3b20`), viền ngoài silhouette `1px` tối `#090c14`.

| Hàng (`row`) | Tên Animation | Số frame (`col`) | Thời lượng gợi ý / FPS | Mô tả từng frame |
|---|---|---|---|---|
| **0** | `idle` | `4` (`0..3`) | `8 FPS` (loop) | Thở nhẹ 1px, khăn bay nhẹ, kiếm giữ thế thấp phía trước |
| **1** | `run` | `6` (`0..5`) | `12 FPS` (loop) | Nghiêng người tới, 6 pha sải chân rõ, áo choàng & khăn lượn sóng ngang, kiếm hướng ra sau |
| **2** | `jump` | `2` (`0..1`) | `10 FPS` (no loop) | `f0`: bật nhảy co gối sau; `f1`: vươn người bay lên, áo choàng xuôi xuống |
| **3** | `fall` | `2` (`0..1`) | `10 FPS` (loop) | `f0`: áo choàng & khăn phất ngược lên trên; `f1`: hạ chân chuẩn bị tiếp đất |
| **4** | `dodge` | `4` (`0..3`) | `16 FPS` (no loop) | `f0`: chùng thấp nén người; `f1`: cuộn tròn lướt nhanh + vệt xanh ngọc; `f2`: lao ngang sát đất; `f3`: bật dậy thu thế |
| **5** | `attack` | `4` (`0..3`) | Theo timing `pixelfx` (no loop) | `f0 (windup)`: ngả sau giơ kiếm cao + mắt lóe cam `#ffc23d`; `f1 (cut)`: lao tới chém vòng cung sáng `#f2f6fa`/`#ff8a2a`; `f2 (down)`: hạ kiếm theo đà; `f3 (recovery)`: kéo kiếm về thế thủ |

### 4.2. `art/prison_tileset.png`
- **Tổng kích thước:** `128x64` px (lưới **8 cột × 4 hàng**, mỗi tile **`16x16` px**).
- **Atlas coordinates (`col, row`) để `frontend` cấu hình `TileSetAtlasSource`:**

| Hàng | `col 0` | `col 1` | `col 2` | `col 3` | `col 4` | `col 5` | `col 6` | `col 7` |
|---|---|---|---|---|---|---|---|---|
| **Row 0** *(Sàn đi được & Bục)* | Sàn góc trái (`Floor_Top_L`) | Sàn giữa A (`Floor_Top_A`) | Sàn giữa B (`Floor_Top_B`) | Sàn góc phải (`Floor_Top_R`) | Sàn nứt / rêu (`Floor_Top_Moss`) | Bục gỗ nhảy lên trái (`Plat_L`, 1-way) | Bục gỗ nhảy lên giữa (`Plat_Mid`, 1-way) | Bục gỗ nhảy lên phải (`Plat_R`, 1-way) |
| **Row 1** *(Đá đặc & Tường va chạm)* | Tường đá mép trái (`Wall_L`) | Đá đặc A (`Solid_A`) | Đá đặc B (`Solid_B`) | Tường đá mép phải (`Wall_R`) | Đá đặc nứt ẩm (`Solid_Crack`) | Mép trần / gờ dưới (`Ceiling_Trim`) | Song sắt sàn / cống (`Grate`) | Lõi đá tối sâu (`Void_Rock`) |
| **Row 2** *(Tường nền & Xích - không va chạm)* | Gạch nền sau A (`Bg_Brick_A`) | Gạch nền sau B (`Bg_Brick_B`) | Gạch nền nứt (`Bg_Brick_Crack`) | Gạch nền rêu (`Bg_Brick_Moss`) | Chân vòm trái (`Arch_Base_L`) | Chân vòm phải (`Arch_Base_R`) | Xích treo đầu móc (`Chain_Top`) | Xích treo thân dọc (`Chain_Mid`) |
| **Row 3** *(Cột đá & Chi tiết)* | Đầu cột đá (`Pillar_Cap`) | Thân cột đá (`Pillar_Shaft`) | Chân cột đá (`Pillar_Base`) | Giá sắt gắn tường (`Sconce`) | Đầu xích đứt (`Chain_End`) | Đá vụn trang trí (`Rubble`) | Song sắt trang trí (`Bar_Post`) | Trống trong suốt (`Empty`) |

> **Ghi chú collision cho `frontend`:**  
> - Hàng `0` (`col 0..4`) và Hàng `1` (`col 0..7`): Physics Layer 1 full box `16x16`.  
> - Hàng `0` (`col 5..7` — Bục gỗ `Plat_*`): hình vẽ nằm ở nửa trên (`y = 0..6`), Physics Layer 1 đặt `one_way = true` với polygon `y = 0..6`.  
> - Hàng `2` & Hàng `3`: chỉ dùng trang trí hoặc tạo lớp nền sau (`z_index` thấp hơn Player).

### 4.3. `art/barred_window.png`
- **Kích thước:** `48x64` px (vòm gothic nhọn có khung đá + chấn song sắt).
- **Tọa độ pixel chuẩn để đặt `LightOccluder2D`:**
  - Khung cửa sổ ngoài: `48x64` (`0..47`, `0..63`).
  - Lỗ sáng bên trong: `x = 10..37`, đáy bậu cửa `y = 55`, đỉnh vòm nhọn `y = 8`.
  - **3 thanh chấn song dọc (`2px` rộng):**
    - Thanh 1: `x = 15..17`, `y = 10..55`
    - Thanh 2: `x = 23..25`, `y = 10..55`
    - Thanh 3: `x = 31..33`, `y = 10..55`
  - **2 thanh ngang (`2px` cao):** `y = 26..28` và `y = 41..43`.

### 4.4. `art/bg_parallax_far.png`
- **Kích thước:** `480x270` px — **seamless ngang (`x = 0` khớp tuyệt đối `x = 480`)**.
- **Nội dung:** Bầu trời ngục tối sâu `#070910`, ánh trăng mờ dither `#6b84ad`, dãy 6 vòm gothic xa lặp chu kỳ `80px`, sương lạnh dưới đáy.

### 4.5. `art/bg_parallax_mid.png`
- **Kích thước:** `480x270` px — **seamless ngang (`x = 0` khớp tuyệt đối `x = 480`)**, nền trong suốt (`alpha = 0`).
- **Nội dung:** 4 cột đá gothic chu kỳ `120px` (`x = 20, 140, 260, 380`), vòm sườn trần, dây xích treo giữa các cột với viền sáng lạnh nhẹ `#2f3a52`.

### 4.6. `art/soft_shadow.png`
- **Kích thước:** `24x8` px (nền trong suốt).
- **Nội dung:** Hình elip bóng đổ mềm màu `#05070d`, alpha cao nhất `165` ở tâm `(12, 4)` và giảm mượt về `0` ở biên — đặt dưới chân nhân vật (`z_index` ngay trên sàn, dưới `AnimatedSprite2D`).

### 4.7. `art/light_radial.png`
- **Kích thước:** `128x128` px (RGB trắng `#ffffff`, alpha gradient tròn mượt).
- **Nội dung:** Tâm `(64, 64)` alpha `255`, suy giảm mượt về `0` trước bán kính `61px` (không bao giờ chạm cạnh vuông của texture khi gắn vào `PointLight2D`).

### 4.8. `art/god_ray.png`
- **Kích thước:** `128x256` px (RGB trắng `#ffffff`, nền trong suốt).
- **Nội dung:** Tia sáng xiên hướng xuống-phải (từ vùng `(28, 8)` mở rộng tới `(96, 250)`), biên mờ mượt, có 3 vệt tia mờ bên trong để tạo cảm giác volumetric khi ghép `CanvasItemMaterial (Add + Unshaded)` hoặc `PointLight2D`.

---

## 5. Scene Test Ánh sáng Độc lập (`scenes/test_lighting.tscn`)

- **File đã tạo:**
  - [`godot/scripts/torch_flicker.gd`](../godot/scripts/torch_flicker.gd): script nhẹ gắn trên `PointLight2D` tạo dao động `energy`, `texture_scale`, và rung vị trí cực nhỏ (`0.6px`) mượt bằng tổng sóng `sin` tần số bất đối xứng.
  - [`godot/scenes/test_lighting.tscn`](../godot/scenes/test_lighting.tscn): scene kiểm chứng nhanh ánh sáng GĐ0 gồm:
    - `CanvasModulate` (`#3a4663`)
    - Phông nền `bg_parallax_far.png` + tường & sàn trích từ `prison_tileset.png`
    - `BarredWindow` (`barred_window.png`) kèm `LightOccluder2D` tại 3 thanh chấn song + khung đá
    - `GodRayLight` (`PointLight2D`, `shadow_enabled = true`) chiếu xiên qua chấn song tạo bóng đổ thật + `GodRayHaze` (`Sprite2D` additive dịu mắt)
    - `WallTorch` sử dụng `res://fx/torch.png` (`10x6`, 60 frames, `AnimationPlayer` loop 30 FPS) + `TorchLight` (`PointLight2D` gắn `torch_flicker.gd` màu cam ấm `#ff9642`).

---

## 6. Sửa BUG-01 — Khắc phục Rò Sáng Góc Trên-Trái `BarredWindow`

- **Nguyên nhân:** Khe hở hình chữ nhật `local x ∈ [-24, 10], y ∈ [-28, 55]` giữa `OccluderApertureTop` và `OccluderApertureLeft` quanh `GodRayLight` (`local (-16, -22)`) khiến `light_radial.png` chiếu sáng trực tiếp mảng tường và cột đá phía trên-trái cửa sổ.
- **Giải pháp triệt để (đã áp dụng vào `godot/scenes/test_lighting.tscn`):**
  1. Tạo texture nón định hướng **`res://art/light_godray_cone.png`** (`256x256` trong `tools/generate_gd1_art.mjs`): tâm `(128, 128)` đặt tại `local (-16, -22)` với **`texture_scale = 2.0`**. Toàn bộ vùng trước cửa sổ (`dx < 23` hoặc `dy < 28`) và ngoài góc nón (`0.56 .. 1.28 rad`) có `alpha = 0` tuyệt đối.
  2. Xóa `OccluderApertureTop` và `OccluderApertureLeft`; thay bằng **`OccluderFrameTop`** (`occluder_light_mask = 2`, polygon `(2, 0), (46, 0), (46, 22), (38, 22), (24, 8), (10, 22), (2, 22)`) ôm đúng vòm đá phía trên cửa sổ.
  3. Giữ nguyên `OccluderBar1`, `OccluderBar2`, `OccluderBar3`, `OccluderFrameLeft`, `OccluderFrameRight` để bóng 3 chấn song vẫn đổ thật xuống sàn và lên nhân vật.
- **Cách áp dụng cho `MainTest.tscn` và `Biome1.tscn`:**
  - Trên mỗi `BarredWindow*`: xóa `OccluderApertureTop` & `OccluderApertureLeft`, thêm `OccluderFrameTop` với polygon trên và `occluder_light_mask = 2`.
  - Trên mỗi `GodRayLight*` tương ứng (vị trí `BarredWindow.position + Vector2(-16, -22)`): đổi `texture` sang `res://art/light_godray_cone.png` và đặt `texture_scale = 2.0`.

---

## 7. Quy cách Asset GĐ1 — Biome 1 "Ngục Tối" (`tools/generate_gd1_art.mjs`)

> **Phương thức tạo PNG:** Chạy `node tools/generate_gd1_art.mjs` (0 dependency ngoài Node.js built-in) để xuất toàn bộ PNG 1:1 sắc nét vào `godot/art/`. Tất cả là tài sản gốc 100% thiết kế riêng cho Hell Gate.

### 7.1. Môi trường, Đài lửa & Cổng Thoát Ngục

| File (`godot/art/`) | Kích thước | Grid / Frame | Pivot / Ghi chú sử dụng |
|---|---|---|---|
| `light_godray_cone.png` | `256×256` | `1×1` | Texture cho `GodRayLight` (`texture_scale = 2.0`), sửa BUG-01 |
| `prison_props.png` | `128×64` | `8×4` (`16×16`/tile) | Row 0: Vòm Gothic (`L/Key/R`), Cột nặng (`Cap/Shaft/Base`), Tường nứt, Tường rêu; Row 1: Cổng sắt khóa Đấu trường (`Top/Mid/Bot`), Cổng mở (`Top/Bot`), Giá đuốc, Đống xương, Hốc sọ; Row 2: Sàn vấy máu (`A/B`), Cống sàn, Gai sắt, Xích tường, Gạch rune (`A/B`); Row 3: Bệ đá (`L/Mid/R`) |
| `brazier.png` | `24×32` | `1×1` | Đài lửa đá-sắt có than hồng (pivot chân `(12, 31)`), ghép cùng `res://fx/torch.png` |
| `brazier_states.png` | `48×32` | `2×1` (`24×32`/frame) | `f0`: tắt âm ỉ; `f1`: cháy sáng (nếu scene đổi trạng thái đài lửa) |
| `hell_gate_portal.png` | `48×64` | `1×1` | Cổng Thoát Ngục Gothic mở sáng ngọc-hổ phách (pivot chân `(24, 62)`) |
| `hell_gate_portal_sheet.png` | `192×64` | `4×1` (`48×64`/frame) | `f0`: khóa song sắt (khi Elite chưa chết); `f1..f3`: xoáy cổng mở (6 FPS loop) |

### 7.2. Kẻ địch Biome 1 (3 Quái thường + 1 Elite) & Đạn

| File (`godot/art/`) | Kích thước tổng | Cell (`w×h`) | Grid (`cols×rows`) | Mapping từng hàng (`row`) | Pivot / Baseline |
|---|---:|---:|---|---|---|
| `enemy_shackled_husk.png` | `192×192` | `48×48` | `4×4` | `r0`: `idle` (4f, 6 FPS, loop)<br>`r1`: `move` (4f, 8 FPS, loop)<br>`r2`: `attack` (4f: windup, swipe, follow, recover)<br>`r3`: `hurt` (2f) | Đế chân `y = 46`, `offset = (0, -23)` |
| `enemy_nightblood_bat.png` | `128×128` | `32×32` | `4×4` | `r0`: `idle` (4f, 8 FPS, loop)<br>`r1`: `move` (4f, 12 FPS, loop)<br>`r2`: `attack` (4f: telegraph, dive×2, recover)<br>`r3`: `hurt` (2f) | Tâm thân `(16, 16)`, `offset = (0, 0)` |
| `enemy_ashen_cultist.png` | `192×192` | `48×48` | `4×4` | `r0`: `idle` (4f, 6 FPS, loop)<br>`r1`: `move` (4f, 8 FPS, loop)<br>`r2`: `attack` (4f: tụ phép×2, bắn, thu tay)<br>`r3`: `hurt` (2f) | Đế chân `y = 46`, `offset = (0, -23)` |
| `projectile_ember.png` | `64×16` | `16×16` | `4×1` | `r0`: cầu tàn hỏa bay sang `+X` (4f, 12 FPS, loop) | Tâm cầu `(10, 8)` |
| `enemy_faceless_warden.png` | `384×320` | `64×64` | `6×5` | `r0`: `idle` (4f, 6 FPS, loop)<br>`r1`: `move` (4f, 8 FPS, loop)<br>`r2`: `attack` Bổ Đại Phủ (6f: windup×2, slam, kẹt, gỡ×2)<br>`r3`: `charge` Lao Càn (4f: nén, lao×2, hãm)<br>`r4`: `hurt` (`c0..1`) + `frenzy_roar` (`c2..3`) | Đế chân `y = 62`, `offset = (0, -31)` |
| `projectile_shockwave.png` | `48×16` | `16×16` | `3×1` | `r0`: Sóng Chấn Ngục bò sát sàn (3f, 10 FPS, loop) | Đế chân `(8, 15)` |

### 7.3. Vũ khí (4 loại), Đạn & VFX Bổ trợ

| File (`godot/art/`) | Kích thước tổng | Cell (`w×h`) | Grid | Mô tả |
|---|---:|---:|---|---|
| `weapons_icons.png` | `64×16` | `16×16` | `4×1` | Icon HUD theo thứ tự `col 0..3`: `0` Kiếm Gác Ngục, `1` Nỏ Xương Đen, `2` Song Đao Bóng Tối, `3` Rìu Phán Xử |
| `weapons_sprites.png` | `128×32` | `32×32` | `4×1` | Sprite chi tiết 4 vũ khí (dùng cho preview/drop/hình minh họa) |
| `projectile_bolt.png` | `32×8` | `16×8` | `2×1` | Mũi tên Nỏ Xương Đen bay hướng `+X` (`12×6` px thân đạn) |
| `fx_dagger_slash.png` | `192×48` | `48×48` | `4×1` | Vệt chém chữ X xanh ngọc-trắng tốc độ cao cho *Song Đao Bóng Tối* (pivot `(12, 24)`) |
| `fx_axe_cleave.png` | `320×64` | `64×64` | `5×1` | Vệt bổ rộng đỏ-cam-trắng kèm tia lửa va sàn cho *Rìu Phán Xử* (pivot `(16, 48)`) |

*(Lưu ý: `res://fx/sword-slash.png` vẫn là VFX chuẩn cho nhát kết combo của Kiếm Gác Ngục).*

---

## 8. Cơ chế Ánh sáng Đuốc 3 Ngưỡng (`godot/scripts/torch_flicker.gd`)

Script `torch_flicker.gd` giữ tương thích ngược hoàn toàn cho `WallTorch` tĩnh (khi `use_resource_thresholds = false`) và hỗ trợ đủ 3 ngưỡng khi gọi `set_torch_percent(pct)` trên đèn của Player:

| Ngưỡng | % Đuốc | `texture_scale` (trên `light_radial` 128×128) | `energy` | Tốc độ lập lòe & Rung | Màu `CanvasModulate` |
|---|---|---|---|---|---|
| **Sáng mạnh (`STRONG`)** | `50% .. 100%` | `1.75` (`~112 px`) | `1.35` | Mượt (`7.5`, biên độ `±0.14`) | `#3a4663` |
| **Ánh sáng mờ (`DIM`)** | `1% .. 49%` | Tuyến tính `0.75 → 1.375` (`48 → 88 px`) | `0.55 → 1.15` | Gắt & sụt nhịp (`12.0 → 15.0`, biên độ `±0.22..0.32`) | `#262e42 → #323c56` |
| **Đuốc tắt hẳn (`OUT`)** | `0%` | `0.0` (`enabled = false` khi chuyển mượt về `0`) | `0.0` | Tắt lửa hoàn toàn (chỉ giữ `eye_glow_light` xanh ngọc `18 px` nếu gắn) | `#141926` *(tối hẳn)* |

---

## 9. Layout HUD & Các Màn hình UI GĐ1 (Viewport `480×270`)

### 9.1. In-Game HUD (`HUD.tscn`)
- **Góc trên-trái (`margin 8px`):**
  - **Thanh HP (`104×8 px`):** Nền `#0e121c`, viền `1px #455678`, fill `#9e1b24` (highlight trên `#e03c3c`), chữ số `100/100` bên phải.
  - **Thanh Đuốc (`96×6 px`, ngay dưới HP `3px`):** Nền `#0e121c`, viền `1px #455678`, fill `#ffc23d` (chuyển `#ff8a2a` khi `1..49%`, nhấp nháy `#e03c3c` khi `< 30%`, rỗng tối `#161c2a` khi `0%`). Kèm text `%` nhỏ.
- **Góc dưới-trái (`margin 8px`):**
  - **4 Ô Vũ Khí (`20×20 px` mỗi ô, cách nhau `3px`):** Dùng `AtlasTexture` cắt từ `weapons_icons.png` (`16×16` căn giữa), số phím `1..4` góc trên-trái mỗi ô. Ô đang chọn: viền `#ffc23d` nền `#222a3d` nâng nhẹ `-2px` theo trục Y; ô chưa chọn: viền `#455678` nền `#0e121c`.
- **Giữa trên (`y = 20px`) & Ngữ cảnh tương tác:**
  - Cảnh báo đuốc (`Ánh đuốc đang lụi tàn...` màu `#ff8a2a` / `Đuốc đã tắt — bóng tối trỗi dậy!` màu `#e03c3c`), giữ chiều rộng tối đa `320px`, căn giữa.
  - Prompt `[E] Châm lại đuốc` / `[E] Bước vào Cổng Thoát Ngục`: hộp chữ nhật vuông `0px` radius, nền `#0e121ccc`, viền `1px #ffc23d`, chữ `#f2f6fa` đặt ngay phía trên Đài Lửa / Cổng (`-42px` so với mặt đất).
- **Thanh máu Elite (`Cai Ngục Vô Diện`):** Chỉ hiện ở mép dưới giữa (`y = 244px`, rộng `220×8 px`) khi Player vào Khu 4 (`Đấu Trường`), tên `CAI NGỤC VÔ DIỆN` phía trên thanh máu.

### 9.2. Màn hình Chính / Chết / Thắng (theo `docs/COPY-GD1.md`)
- **Dùng 1 kiểu nút duy nhất (cạnh vuông `0px`, không bo góc):**
  - **Nút chính:** Nền `#161c2a`, viền `1px #ff8a2a`, chữ `#ffc23d`. Hover: nền `#222a3d`, viền `#ffc23d`. Nhấn (pointer-down): dịch `+1px` trục Y tức thì, nền `#0e121c`.
  - **Nút phụ:** Nền `#0e121c`, viền `1px #455678`, chữ `#9ab0c4`. Hover: viền `#6b84ad`, chữ `#f2f6fa`. Nhấn: dịch `+1px` trục Y, nền `#070910`.
- **Title Screen:** Nền `bg_parallax_far.png` + lớp tối mờ `#070910cc`, tiêu đề lớn `HELL GATE` (`#f2f6fa`, bóng đổ `#6e121b`), tagline `Giữ ngọn lửa. Phá lời nguyền. Thoát khỏi cổng địa ngục.`, CTA chính `BƯỚC VÀO NGỤC`, nút phụ `THOÁT` (`[CẦN XÁC MINH]` giữ `CÀI ĐẶT` hay chỉ `THOÁT` ở GĐ1).
- **Death Screen:** Overlay `#070910d9`, tiêu đề `ÁNH LỬA ĐÃ TẮT` (`#e03c3c`), 1 câu mô tả `#9ab0c4`, CTA chính `THỨC TỈNH LẠI`.
- **Victory Screen:** Overlay `#070910cc`, tiêu đề `VƯỢT QUA NGỤC TỐI` (`#ffc23d`), 1 câu mô tả `#f2f6fa`, CTA chính `CHƠI LẠI`.

---

## 10. Quy cách Asset, Bảng màu & UI GĐ2 — Boss Malakor, Biome 2 & Lõi Roguelike

> **Phương thức tạo PNG GĐ2:** Chạy `node tools/generate_gd2_art.mjs` (0 dependency ngoài Node.js built-in) để xuất toàn bộ PNG 1:1 sắc nét vào `godot/art/`, và chạy `tools/pixelfx/tools/render.mjs <id> --sheet --no-actor` để xuất VFX vào `godot/fx/`. Tất cả là tài sản gốc 100% thiết kế riêng cho **Hell Gate**.

### 10.1. Bảng màu Biome 2 — *Hầm Mộ Tro Tàn* (*The Ashen Catacombs*)

| Vai trò | Tên token | Mã Hex | Ghi chú sử dụng |
|---|---|---|---|
| Deepest Abyss | `b2_abyss` | `#0a0812` | Nền trời/vòm sâu nhất (`bg_biome2_far`), khe tối |
| Deep Mortar / Void | `b2_void` | `#110e1b` | Khe vữa đá, viền tối silhouette, lỗ tối |
| Catacomb Dark Stone | `b2_stone_dark` | `#181523` | Tường gạch nền sau (`bg_dark`), cột hậu cảnh |
| Catacomb Mid Stone | `b2_stone_mid` | `#292438` | Thân khối đá hầm mộ, cột giữa |
| Catacomb Lit Stone | `b2_stone_lit` | `#39324d` | Mặt đá bắt sáng, gờ trên sàn va chạm |
| Cold Violet Rim | `b2_stone_rim` | `#4c4363` | Highlight rìa đá, tro phủ, mép trên sàn `y = 0` |
| Ash Mist | `b2_ash_mist` | `#6d6385` | Sương tro lơ lửng, dither tầng thấp |
| Pale Violet God Ray | `b2_moon_ray` | `#b2a6ff` | God ray trăng tím nhạt qua khe trần hầm mộ |
| **`CanvasModulate`** | `b2_ambient` | `#38314d` | Tông môi trường tối tro tím (giảm xuống `#1c1218` khi Đuốc `0%`) |
| **Điểm nhấn giữ nguyên** | `torch_*`, `jade_*`, `blood_*` | `#ffc23d`, `#ff8a2a`, `#5ef2d6`, `#e03c3c` | Giữ nguyên tương phản nóng từ GĐ0/GĐ1 để đọc đòn & đuốc đồng nhất |

### 10.2. Tileset & Parallax Biome 2 (`godot/art/`)

| File (`godot/art/`) | Kích thước | Grid / Atlas | Ghi chú kỹ thuật cho `gameplay` |
|---|---:|---|---|
| `catacombs_tileset.png` | `128×64` | `8×4` (`16×16`/tile) | Khớp **100% tọa độ atlas** của `prison_tileset.png`: Row 0 `col 0..4` sàn đá + `col 5..7` bục xương/sắt 1-way (`y = 0..6`); Row 1 tường/đá đặc; Row 2 gạch nền & xích; Row 3 cột, giá đèn lồng, cọc sắt, đống tro |
| `bg_biome2_far.png` | `480×270` | `1×1` | Seamless ngang (6 khoang `80px`), chuyển sắc Bayer 4×4 `#0a0812 → #6d6385`, vòm mộ & tro bay |
| `bg_biome2_mid.png` | `480×270` | `1×1` | Seamless ngang (4 khoang `120px`, nền trong suốt `alpha = 0`), cột bazan khắc xương & lư hương treo |

### 10.3. Sprite Boss & Quái Biome 2 (`godot/art/`)

| File (`godot/art/`) | Kích thước tổng | Cell (`w×h`) | Grid (`cols×rows`) | Mapping từng hàng (`row`) | Pivot / Offset |
|---|---:|---:|---|---|---|
| `boss_malakor_sheet.png` | `576×864` | `96×96` | `6×9` | `r0`: `idle` (4f, 6 FPS, loop)<br>`r1`: `walk` (4f, 8 FPS, loop)<br>`r2`: `windup` (4f: 2f giơ cao + 2f kéo sau)<br>`r3`: `cleave` (5f)<br>`r4`: `slam` (5f)<br>`r5`: `chain` (5f)<br>`r6`: `phase` (4f: chuyển pha gầm rú dập lửa)<br>`r7`: `hurt` (2f)<br>`r8`: `death` (6f) | Đế chân `y = 92`, `offset = (0, -46)` |
| `bone_spearman_sheet.png` | `192×240` | `48×48` | `4×5` | `r0`: `idle` (4f, 6 FPS)<br>`r1`: `move` (4f, 8 FPS)<br>`r2`: `attack` (4f: windup, lunge thrust, extend, recover)<br>`r3`: `hurt` (2f)<br>`r4`: `death` (4f) | Đế chân `y = 46`, `offset = (0, -23)` |
| `lantern_wraith_sheet.png` | `192×192` | `48×48` | `4×4` | `r0`: `idle` / `hover` (4f, 8 FPS)<br>`r1`: `attack` (4f: tụ phép, bắn kép, đẩy sóng, thu)<br>`r2`: `phase_drift` (`c0..1`) + `hurt` (`c2..3`)<br>`r3`: `death` (4f) | Tâm thân `(24, 24)`, `offset = (0, 0)` |
| `bell_cursed_sheet.png` | `256×320` | `64×64` | `4×5` | `r0`: `idle` (4f, 5 FPS)<br>`r1`: `move` (4f, 6 FPS)<br>`r2`: `attack` `bell_slam` (4f)<br>`r3`: `hurt` (2f)<br>`r4`: `death` (4f) | Đế chân `y = 62`, `offset = (0, -31)` |
| `ashen_judge_sheet.png` | `384×448` | `64×64` | `6×7` | `r0`: `idle` (4f, 6 FPS)<br>`r1`: `move` (4f, 8 FPS)<br>`r2`: `cleave_combo` (6f: 2 nhát nối tiếp)<br>`r3`: `shadow_step` (4f: tan tro → ám kích)<br>`r4`: `ash_rain` (4f: giơ lưỡi hái triệu hồi)<br>`r5`: `hurt` (2f)<br>`r6`: `death` (4f) | Đế chân `y = 62`, `offset = (0, -31)` |

### 10.4. Props Tương tác, Cells, Blueprint #1 & 3 Mutation (`godot/art/`)

| File (`godot/art/`) | Kích thước tổng | Cell (`w×h`) | Grid | Mô tả & Trạng thái |
|---|---:|---:|---|---|
| `shop_altar.png` | `48×48` | `48×48` | `1×1` | Bệ đá Người Buôn Tro Tàn / Lò Luyện Hồn (bình máu, đèn hồn lam, bát cells); pivot chân `(24, 46)` |
| `cell_orb.png` | `64×16` | `16×16` | `4×1` | Hạt Hồn Lam (`Cells`) nhấp nháy 4f (`10 FPS` loop), tâm `(8, 8)` |
| `rune_door.png` | `96×64` | `32×64` | `3×1` | Cửa phong ấn Rune: `f0` khóa kín (`#5ef2d6`), `f1` đang giải ấn (`#ffc23d`), `f2` đã mở; pivot chân `(16, 62)` |
| `rune_switch.png` | `48×24` | `24×24` | `2×1` | Công tắc Rune: `f0` chưa kích hoạt, `f1` đã kích hoạt; pivot chân `(12, 23)` |
| `secret_wall_crack.png` | `48×48` | `16×48` | `3×1` | Tường bí mật cao 3 tiles: `f0` nứt mảnh, `f1` lóe rune xanh ngọc khi Đuốc `>= 50%`, `f2` nứt vỡ một nửa |
| `icon_greatsword.png` | `16×16` | `16×16` | `1×1` | Icon Blueprint #1 / Vũ khí #5 *Đại Kiếm Lửa Ngục* (khớp ô HUD `20×20` & thẻ Shop) |
| `icon_mut_flame.png` | `16×16` | `16×16` | `1×1` | Icon Mutation 1: *Ngọn Lửa Không Tắt* |
| `icon_mut_blood.png` | `16×16` | `16×16` | `1×1` | Icon Mutation 2: *Huyết Tế Bóng Tối* |
| `icon_mut_ash.png` | `16×16` | `16×16` | `1×1` | Icon Mutation 3: *Phản Đòn Tro Tàn* |

### 10.5. VFX Boss Malakor & Đại Kiếm Lửa Ngục (`godot/fx/`, xuất từ `tools/pixelfx`)

| Hiệu ứng (`godot/fx/`) | ID `pixelfx` | Frame size (`w×h`) | Sheet size | Grid (`cols×rows`) | Số frame | FPS | Loop | Pivot `[x, y]` | Mục đích sử dụng |
|---|---|---:|---:|---|---:|---:|---|---|---|
| `heavy-cleave.png` / `.json` | `melee/heavy-cleave` | `208 × 116` | `1248 × 1160` | `6 × 10` | `58` | `30` | `false` | `[68, 96]` | Đòn chém nặng *Đại Kiếm Lửa Ngục* (Nhát 2) & *Malakor* (`CHAIN_SWEEP` / `CLEAVE`) |
| `ground-slam.png` / `.json` | `impacts/ground-slam` | `288 × 208` | `2592 × 2288` | `9 × 11` | `97` | `30` | `false` | `[144, 164]` | *Boss Malakor* (`GROUND_SLAM` — Giậm Sàn Nảy Gai) & *Kẻ Đập Chuông Nguyền* (`BELL_SLAM`) |
| `fire-ring.png` / `.json` | `fire/fire-ring` | `224 × 128` | `2016 × 1792` | `9 × 14` | `118` | `30` | `false` | `[112, 92]` | *Malakor* chuyển pha (`Gầm Rú Dập Lửa` / `Phá Giáp Huyết Nguyệt`) & Mutation *Phản Đòn Tro Tàn* |

Lệnh xuất chuẩn từ thư mục `tools/pixelfx/`:
```bash
node tools/render.mjs melee/heavy-cleave --sheet --no-actor
node tools/render.mjs impacts/ground-slam --sheet --no-actor
node tools/render.mjs fire/fire-ring --sheet --no-actor
```
*(Sau đó chép cặp `<name>.png` và `<name>.json` trong `tools/pixelfx/records/<id>/` vào `godot/fx/`).*

### 10.6. Quy chuẩn UI Mở rộng GĐ2 (`480×270`, dùng chung `GothicUITheme`)

- **Nút bấm & Panel:** Giữ tuyệt đối 1 kiểu nút duy nhất của `gothic_ui_theme.gd` (bo góc `0px`, viền `1px`, pointer-down dịch `+1px` trục Y tức thì, `anti_aliasing = false`).
- **HUD mở rộng:**
  - Góc trên-phải (`margin 8px`): `Cells` counter (`cell_orb.png` `f0` + số `#5ef2d6`) và nhãn tầng `BIOME 1: NGỤC TỐI` / `BIOME 2: HẦM MỘ TRO TÀN` (`#9ab0c4`).
  - Dưới thanh Đuốc: `ActiveMutationsRow` tối đa 3 ô `16×16` hiển thị `icon_mut_*.png`.
  - Góc dưới-trái: mở rộng từ 4 lên **5 ô vũ khí** (`1..5`) khi Blueprint #1 *Đại Kiếm Lửa Ngục* (`icon_greatsword.png`) đã mở khóa.
  - Đáy màn hình (`BossBarBox` `260×10 px`): hiện tên Boss (`ĐẠI CAI NGỤC MALAKOR`), thanh máu `#9e1b24`, 2 vạch chia pha tại **`65%`** & **`30%`** (`#ffc23d`), nhãn `PHA I / II / III`.
- **Shop Overlay (`320×190`), Mutation Overlay (`360×180`), Pause & Settings (`220×160` / `260×170`):** Nền `#070910cc`, thẻ `#161c2a` viền `1px #455678` (thẻ đang focus/chọn viền `#ffc23d`). Khi mở Shop/Mutation/Pause, khóa input gameplay và tạm dừng đếm ngược Đuốc.


---

## 11. GĐ3 — Art Pass (Player, Quái GĐ1–GĐ2) & Bộ Asset Biome 3 (*Thánh Điện Lò Ngục*)

> **Phương thức tạo PNG & JSON metadata:** Chạy `node tools/generate_gd3_art.mjs` (0 dependency ngoài Node.js built-in) để xuất toàn bộ PNG 1:1 sắc nét kèm file `.json` cho `SpriteSheetLoader` vào `godot/art/`, và chạy `tools/pixelfx/tools/render.mjs` cho VFX Boss Azrael vào `godot/fx/`. Toàn bộ 100% tài sản gốc tự dựng cho **Hell Gate** (không lấy sprite từ game khác).

### 11.1. Nguyên lý Motion & Polish Áp dụng GĐ3 (`/apple-design` + `/emil-design-eng`, giữ nguyên Brand `BRIEF.md`)

1. **Phản hồi ngay frame 0 (Pointer-down Immediacy):** Nhấn `jump` phát ngay `jump_anticipation` `f0` (`18 FPS`, `~55 ms`/frame) + squash `(0.84, 1.18)` trên `VisualPivot`; nhấn `attack` phát ngay `attack_windup` `f0` + mắt chuyển `#ffc23d`.
2. **Ngắt chuyển động sạch (Interruptible Transitions):** `land` (`2f`) và `attack_recovery` (`2f`) có thể bị ngắt ngay tức thì khi người chơi bấm `run`, `dodge`, hoặc `jump`, không khóa input chờ hết anim.
3. **Tách Collider khỏi Squash/Stretch (`VisualPivot`):** Mọi scale squash/stretch (`lerp(Vector2.ONE, delta * 14.0)`) và secondary motion (khăn đỏ, tàn lửa đuốc) chỉ chạy trên `VisualPivot` tại gốc chân `(0, 0)`, **tuyệt đối không** đụng vào `CollisionShape2D` (`14×30`), `PlayerHurtbox` (`14×34`), hay `SlashFxSprite`.
4. **Colored Dark Outline & Cluster Shading (3–4 nấc):** Cấm `#000000` kịt; dùng `#090c14` (Player/Biome 1), `#120b1a` (Biome 2), `#17080c` (Biome 3/Azrael) kèm selective rim trên đỉnh đầu/vai để giữ rõ khối ở `480×270 Nearest`.
5. **Tương phản 2.5× Điểm sáng nóng (Readability):** Khăn đỏ `#d92638`, mắt linh hồn `#2ee6c5`/`#7efce3`, lửa đuốc `#ff7b29`/`#ffc23d`, thép `#9ab0c4`/`#f2f6fa` luôn nổi bật trên nền đá tối cả 3 Biome.
6. **Tiết chế & Chuyển động Có Lý Do (Motion Restraint):** Kiến trúc nền giữ tĩnh; chỉ lửa, khăn, bụi tiếp đất và telegraph đòn đánh của quái (`attack_windup` lóe `#d92638` / `#ffc23d`) chuyển động rõ ràng.

### 11.2. Art Pass — Nhân vật Chính (`player_sheet_artpass` & `player_sheet`)

| File (`godot/art/`) | Kích thước tổng | Cell (`w×h`) | Grid (`cols×rows`) | Pivot / Offset | Ghi chú tương thích & QA |
|---|---:|---:|---|---|---|
| `player_sheet_artpass.png` / `.json` | `288×576` | `48×48` | `6×12` | `(24, 46)` / `(0, -23)` | Đủ 12 state Art Bible: `r0: idle (4f)`, `r1: run (6f)`, `r2: jump_anticipation (2f)`, `r3: jump_up (2f)`, `r4: fall (2f)`, `r5: land (2f)`, `r6: dodge (4f)`, `r7: attack_windup (2f)`, `r8: attack_strike (2f)`, `r9: attack_recovery (2f)`, `r10: hurt (2f)`, `r11: death (6f)` |
| `player_sheet.png` / `.json` | `288×288` | `48×48` | `6×6` | `(24, 46)` / `(0, -23)` | Bản nâng cấp Art Pass giữ nguyên 6 hàng GĐ0–GĐ2 (`idle`, `run`, `jump`, `fall`, `dodge`, `attack`) để không vỡ scene cũ trước khi nối `SpriteSheetLoader` |
| `player_sheet_gd0_backup.png` | `288×288` | `48×48` | `6×6` | `(24, 46)` | Bản sao lưu sprite GĐ0 trước Art Pass để QA đối chiếu |
| `player_artpass_compare.png` | `1168×576` | — | `2×` Zoom | — | Ảnh so sánh trực tiếp GĐ0 (trái) vs Art Pass GĐ3 (phải) |

### 11.3. Art Pass — Quái GĐ1 & GĐ2 (`godot/art/*.png` + `.json`)

| File (`godot/art/`) | Kích thước | Cell | Grid | Mapping hàng (`row`) & Tương thích |
|---|---:|---:|---|---|
| `enemy_shackled_husk.png` / `.json` | `288×432` | `48×48` | `6×9` | Giữ `r0: idle(4f)`, `r1: move(4f)`, `r2: attack(4f)`, `r3: hurt(2f)`; bổ sung `r4: run(6f)`, `r5: attack_windup(2f)`, `r6: attack_strike(2f)`, `r7: attack_recovery(2f)`, `r8: death(4f)` |
| `enemy_nightblood_bat.png` / `.json` | `128×256` | `32×32` | `4×8` | Giữ `r0..r3`; bổ sung `r4: attack_windup(2f)`, `r5: attack_strike(2f)`, `r6: attack_recovery(2f)`, `r7: death(4f)` |
| `enemy_ashen_cultist.png` / `.json` | `192×384` | `48×48` | `4×8` | Giữ `r0..r3`; bổ sung `r4: attack_windup(2f)`, `r5: attack_strike(2f)`, `r6: attack_recovery(2f)`, `r7: death(4f)` |
| `enemy_faceless_warden.png` / `.json` | `384×448` | `64×64` | `6×7` | Giữ `r0..r4` (`idle`, `move`, `cleave`, `charge`, `hurt+frenzy_roar`); bổ sung `r5: frenzy_roar(4f)`, `r6: death(6f)` |
| `bone_spearman_sheet.png` / `.json` | `192×240` | `48×48` | `4×5` | Nâng cấp colored outline `#120b1a` & cluster shading; đủ `idle`, `move`, `attack`, `hurt`, `death` |
| `lantern_wraith_sheet.png` / `.json` | `192×192` | `48×48` | `4×4` | Nâng cấp lồng đèn & vạt ma; đủ `idle/move`, `attack`, `phase_drift`, `hurt`, `death` |
| `bell_cursed_sheet.png` / `.json` | `256×320` | `64×64` | `4×5` | Nâng cấp chuông đồng & sóng âm; đủ `idle`, `move`, `attack`, `hurt`, `death` |
| `ashen_judge_sheet.png` / `.json` | `384×448` | `64×64` | `6×7` | Nâng cấp lưỡi hái & áo choàng; đủ `idle`, `move`, `cleave_combo`, `shadow_step`, `ash_rain`, `hurt`, `death` |
| `boss_malakor_sheet.json` | `576×864` | `96×96` | `6×9` | Metadata JSON cho `boss_malakor_sheet.png` |

### 11.4. Bộ Asset Mới Biome 3 — *Thánh Điện Lò Ngục* (`godot/art/` & `godot/fx/`)

#### A. Bảng màu Biome 3 (Obsidian Đỏ Đen + Ngọc Xanh Tương Phản)
- **Môi trường:** Abyss `#0c0608`, Void `#14090d`, Bg `#1a0d12`, Mid `#2d141a`, Lit `#451d24`, Rim `#632b31`, Mist `#7a3b38`, Sắt nung `#8c3b20`, `CanvasModulate` `#422026` (tối xuống `#1c0b10`), God Ray `#ff9e66`.
- **Outline Biome 3 & Boss Azrael:** `#17080c` (selective rim `#2f1219`).

#### B. Tileset, Parallax & Props Biome 3

| File (`godot/art/`) | Kích thước | Cell / Grid | Pivot / Offset | Ghi chú kỹ thuật |
|---|---:|---|---|---|
| `infernal_tileset.png` | `128×64` | `16×16` (`8×4`) | — | Khớp **100% tọa độ atlas** `prison_tileset.png` & `catacombs_tileset.png` |
| `bg_biome3_far.png` | `480×270` | `1×1` | — | Seamless ngang, nhật thực đỏ giữa nền, vòm đá hắc diện & tàn lửa bay |
| `bg_biome3_mid.png` | `480×270` | `1×1` | — | Seamless ngang nền trong suốt, 4 trụ cột 120px, xích sắt nung & lư hương |
| `ember_grate_sheet.png` / `.json` | `96×40` | `16×40` (`6×1`) | `(8, 24)` / `(0, -4)` | Sàn Lưới Than Hấp Nhiệt: `idle (0..1)`, `warning (2..3)` `#ffc23d`, `erupt (4..5)` cột lửa cao `24px` |
| `hell_gate_final_sheet.png` / `.json` | `256×80` | `64×80` (`4×1`) | `(32, 78)` / `(0, -38)` | Cổng Địa Ngục cuối: `locked (f0)`, `open (f1..3)` xoáy ngọc-vàng |
| `lore_tablet.png` / `.json` | `48×32` | `24×32` (`2×1`) | `(12, 31)` / `(0, -15)` | Bia Cổ Tự tương tác `[E]`: `unread (f0)`, `read (f1)` |

#### C. Quái, Elite, Boss Cuối Azrael & Đạn Biome 3

| File (`godot/art/`) | Kích thước | Cell (`w×h`) | Grid | Pivot / Offset | Animation Mapping (`row`) |
|---|---:|---:|---|---|---|
| `cinder_knight_sheet.png` / `.json` | `288×384` | `48×48` | `6×8` | `(24, 46)` / `(0, -23)` | `r0: idle(4f)`, `r1: move(6f)`, `r2: shield_stance(2f)`, `r3: shield_break(2f)`, `r4: attack_bash(4f)`, `r5: attack_slash(6f)`, `r6: hurt(2f)`, `r7: death(4f)` |
| `wick_leech_sheet.png` / `.json` | `192×288` | `48×48` | `4×6` | `(24, 24)` / `(0, 0)` | `r0: idle(4f)`, `r1: move(4f)`, `r2: attack_windup(2f)`, `r3: attack_strike(4f)`, `r4: hurt(2f)`, `r5: death(4f)` |
| `blood_acolyte_sheet.png` / `.json` | `192×336` | `48×48` | `4×7` | `(24, 46)` / `(0, -23)` | `r0: idle(4f)`, `r1: move(4f)`, `r2: cast_bolt(4f)`, `r3: cast_sigil(4f)`, `r4: retreat(2f)`, `r5: hurt(2f)`, `r6: death(4f)` |
| `obsidian_goliath_sheet.png` / `.json` | `384×448` | `64×64` | `6×7` | `(32, 62)` / `(0, -31)` | `r0: idle(4f)`, `r1: move(4f)`, `r2: mace_slam(6f)`, `r3: chain_pull(4f)`, `r4: poise_stun(2f)`, `r5: hurt(2f)`, `r6: death(4f)` |
| `obsidian_gatekeeper_sheet.png` / `.json` | `384×512` | `64×64` | `6×8` | `(32, 62)` / `(0, -31)` | `r0: idle(4f)`, `r1: move(4f)`, `r2: triple_cleave(6f)`, `r3: leap_slam(6f)`, `r4: drain_sweep(4f)`, `r5: frenzy_roar(4f)`, `r6: hurt(2f)`, `r7: death(4f)` |
| `boss_azrael_sheet.png` / `.json` | `576×1056` | `96×96` | `6×11` | `(48, 92)` / `(0, -46)` | `r0: idle(4f)`, `r1: walk(4f)`, `r2: dual_blade_combo(6f)`, `r3: eclipse_crescent(4f)`, `r4: abyssal_lunge(4f)`, `r5: infernal_pillars(4f)`, `r6: apocalypse_slam(6f)`, `r7: eclipse_beam(4f)`, `r8: phase_roar(4f)`, `r9: hurt(2f)`, `r10: death(6f)` |
| `projectile_blood_bolt.png` / `.json` | `64×16` | `16×16` | `4×1` | `(10, 8)` / `(-2, 0)` | `r0: fly(4f)` — Tia máu *Tế Tư Huyết Ấn* (`10×10` hitbox) |
| `fx_blood_sigil.png` / `.json` | `192×24` | `48×24` | `4×1` | `(24, 22)` / `(0, -10)` | `r0: warning(0..1)` → `burst(2..3)` — Ấn nổ dưới chân *Tế Tư* |
| `projectile_eclipse_crescent.png` / `.json` | `128×48` | `32×48` | `4×1` | `(16, 24)` / `(0, 0)` | `r0: fly(4f)` — Sóng kiếm *Lưỡi Liềm Hắc Ám* của *Azrael* (`20×44` hitbox) |
| `projectile_shadow_orb.png` / `.json` | `64×16` | `16×16` | `4×1` | `(8, 8)` / `(0, 0)` | `r0: fly(4f)` — Cầu *Hắc Tinh Đuổi Bắt* của *Azrael* (`12×12` hitbox) |

#### D. VFX `pixelfx` cho Boss *Vua Nguyền Azrael* (`godot/fx/`)
Xuất từ thư mục `tools/pixelfx/` rồi chép cặp `.png` + `.json` vào `godot/fx/`:
```bash
node tools/render.mjs fire/flame-pillar --sheet --no-actor
node tools/render.mjs melee/double-slash --sheet --no-actor
node tools/render.mjs melee/scythe-reap --sheet --no-actor
```
- `flame-pillar.png` / `.json` (`fire/flame-pillar`, `184×256`, origin `[92, 232]`): dùng cho Pattern 2A *Giáng Trụ Hỏa Ngục* (`INFERNAL_PILLARS`) và *Kẻ Gác Cổng Hắc Diện* (`LEAP_SLAM`).
- `double-slash.png` / `.json` (`melee/double-slash`, `164×108`, origin `[44, 92]`): dùng cho Pattern 1A *Song Trảm Huyết Kiếm* (`DUAL_BLADE_COMBO`).
- `scythe-reap.png` / `.json` (`melee/scythe-reap`, `184×116`, origin `[84, 98]`): dùng cho Pattern 1B / Chuyển pha *Nhật Thực Cổng Địa Ngục*.

---

## 12. Art Bible GĐ5/GĐ6 — Phong cách Blasphemous (*Dark Gothic Penitence*)

> **Phạm vi áp dụng:** GĐ5 bổ sung 8 animation moveset mới cho Hiệp sĩ Áo choàng đỏ và chốt chuẩn thẩm mỹ *Dark Gothic Penitence* (lấy cảm hứng tinh thần từ *Blasphemous*, **100% tài sản gốc tự dựng cho Hell Gate**). GĐ6 sẽ dựa trực tiếp vào mục này để vẽ lại đồng bộ 3 Biome và toàn bộ quái vật/boss.

### 12.1. Bản sắc Nhân vật Chính (Bất biến qua mọi GĐ)

- **Hình tượng:** **Hiệp sĩ Áo choàng đỏ** — giữ nguyên tuyệt đối bộ nhận diện đang dùng trong `godot/art/knight/`:
  - **Mũ trụ sắt kín mặt bo tròn** có sống mũ nhỏ — **KHÔNG** copy mũ *capirote* nhọn của *Penitent One*.
  - **Giáp thép lạnh:** `#13131B` (outline/bóng sâu) → `#2A253A` → `#3F4256` → `#4F5568`, rim lạnh `#8E98AB` và specular `#C6CEE0`.
  - **Áo choàng đỏ sẫm rách mép:** `#360A15` → `#581222` → `#8A2036` → `#B82D44` (có tà rách răng cưa phía đuôi áo và đai thắt lưng đỏ).
  - **Đèn lồng hông:** **KHÔNG vẽ lên sprite nhân vật** — luôn gắn tách rời qua node `VisualPivot/LanternSprite` để kiểm soát ánh sáng và độ lắc vật lý độc lập.
- **Quy chuẩn kỹ thuật sprite `godot/art/knight/`:**
  - Lưới chuẩn: **`frame_size: [104, 64]`**, **`pivot: [52, 59]`**, **`offset: [0, -27]`**.
  - **Alpha nhị phân tuyệt đối (`0` hoặc `255`):** `0` pixel bán trong suốt (`1..254`), `0` frame rỗng, `0` frame chạm/cắt mép khung `104×64`.

### 12.2. Bộ 8 Moveset Mới GĐ5 (`godot/art/knight/` & `knight_red_cape.json` — tổng 33 keys)

Giữ nguyên 25 animation keys cũ trong `knight_red_cape.json` và bổ sung 8 sheet/key mới:

| Key / File (`godot/art/knight/`) | Kích thước | Frames | FPS | Loop | Mô tả diễn xuất & Readability |
|---|---:|---:|---:|---|---|
| `slide` (`slide.png`) | `624×64` | `6` | `14` | `false` | Trượt thấp rạp sát sàn (chiều cao hạ thấp rõ rệt), chân trước duỗi trượt, áo choàng đỏ bay kéo dài phía sau, bụi tro nhẹ dưới gót |
| `plunge` (`plunge.png`) | `416×64` | `4` | `12` | `true` | Bổ nhào thẳng đứng trên không, hai tay cầm kiếm đâm thẳng mũi xuống dưới, áo choàng đỏ dựng bay ngược lên trên kèm vệt gió |
| `parry` (`parry.png`) | `416×64` | `4` | `14` | `false` | Đứng trụ rộng vững, dựng kiếm chéo chắn trước ngực, tia lóe thép trắng-vàng sắc nét + tia lửa ở frame `1–2` |
| `execution` (`execution.png`) | `624×64` | `6` | `13` | `false` | Riposte / Execution: bước tới đâm xuyên & chém dứt khoát cực mạnh, vệt sáng đỏ-vàng rực rỡ (`#8A2036 → #FF8C24 → #FFFFF5`) ở đỉnh đòn frame `2–4` |
| `charge` (`charge.png`) | `416×64` | `4` | `10` | `true` | Tích lực: hạ trọng tâm kéo kiếm ra sau hông, lưỡi kiếm sáng dần ánh đỏ-vàng kèm hạt lửa bốc lên báo hiệu đang gồng |
| `ledge_grab` (`ledge_grab.png`) | `312×64` | `3` | `10` | `false` | Bám mép: hai tay bám mép tường phía trước (`+X`), thân treo gọn rồi kéo người lên |
| `wall_climb` (`wall_climb.png`) | `416×64` | `4` | `10` | `true` | Leo tường: thân áp sát tường phía trước (`+X`), kiếm cắm bám tường đá và nhịp chân leo luân phiên rõ ràng |
| `prayer_cast` (`prayer_cast.png`) | `416×64` | `4` | `10` | `false` | Niệm Prayer: giơ kiếm thẳng đứng trước mặt, đầu hơi cúi trang nghiêm, quầng sáng vàng-máu nhỏ quanh mũi kiếm |

### 12.3. Bảng Màu Trầm Chủ Đạo *Dark Gothic Penitence* (Chuẩn GĐ6)

Thay thế tông xanh lạnh thuần túy của GĐ0–GĐ2 bằng dải màu trầm, khô, cổ kính giàu chất liệu đá-sắt-đồng-sáp để giữ không khí sám hối nặng nề mà vẫn bảo đảm tương phản gameplay ở `480×270 Nearest`:

| Nhóm vật liệu | Vai trò | Mã Hex chuẩn | Ứng dụng trong GĐ6 |
|---|---|---|---|
| **Nền bóng sâu** | Deep Shadow / Abyss / Outline | `#0F0B10` | Nền sâu nhất, khe vữa gạch, outline màu tối (cấm `#000000` kịt) |
| **Đá vôi tro lạnh** | Kiến trúc nền, sàn, cột, tượng | `#262228`, `#443C46`, `#6A6068` | Khối đá chính, vòm nhà thờ, tượng cầu nguyện nứt vỡ |
| **Gỉ sắt** | Kim loại cũ, song sắt, xích, vũ khí quái | `#4A352D`, `#704A38` | Chấn song, xích treo lư hương, gai sắt, giáp mục của quái |
| **Đất son cháy** | Gạch nung cổ, tường thánh điện, đất khô | `#6B2E1E`, `#8F3F28` | Mảng tường ấm tối, mái vòm cháy xém, bậc đá Biome 3 |
| **Đỏ khô huyết cổ** | Vải rách, cờ rủ, vết huyết cũ, aura Prayer | `#5C141E`, `#8A2036` | Khăn/cờ lễ rách, dấu ấn máu khô, đồng điệu với áo choàng đỏ Player |
| **Vàng máu / Đồng cổ** | Thánh tích, chuông đồng, nến, telegraph | `#C89232`, `#E6B84C` | Hòm thánh tích, chuông đồng rạn, ánh nến sáp, điểm nhấn Parry/Prayer/Telegraph |

> **Nguyên tắc tương phản 2.5×:** Nền tường hậu cảnh khóa ở dải tối (`#0F0B10`–`#262228`–`#4A352D`), sàn và mép va chạm nhấn bằng đá vôi sáng hơn (`#443C46`–`#6A6068`), còn nhân vật chính (thép rim `#8E98AB` + áo choàng `#8A2036`/`#B82D44`) và điểm sáng nóng (`#E6B84C`, `#FF8C24`) luôn nổi bật tức thì.

### 12.4. 6 Motif Gothic Biểu Tượng (Cho GĐ6 Vẽ Lại Môi Trường & Quái)

Mọi phòng chơi ở GĐ6 phải có ít nhất 2–3 motif dưới đây ở lớp tiền cảnh/trung cảnh để tạo dấu ấn thị giác thống nhất:

1. **Nến sáp chảy chồng tầng:** Cột sáp trắng-vàng bẩn chảy dài thành tầng trên bệ đá, bậc thang và bàn thờ; ngọn lửa nhỏ ấm `#E6B84C` dùng thay/bổ trợ đuốc tường.
2. **Dây gai sắt & Hoa hồng gai:** Cuốn quanh cột đá, khung cửa vòm, và bệ chắn; dùng tông gỉ sắt `#4A352D`/`#704A38` điểm nụ đỏ khô `#5C141E`.
3. **Tượng đá nứt bịt mắt / cầu nguyện:** Tượng bán thân hoặc toàn thân cao `48–80 px` đặt trong hốc tường nền (`#262228`/`#443C46`), mặt bịt băng vải rách, vết nứt chạy dọc vai.
4. **Quan tài đá & Hòm thánh tích:** Quan tài khắc phù điêu đặt dưới nền hầm mộ, nắp hé mở hoặc nứt; hòm thánh tích bọc đồng cổ `#C89232` cho bàn thờ/shop/điểm nâng cấp.
5. **Chuông đồng lớn rạn nứt:** Chuông khổng lồ treo dưới vòm trần hoặc đặt vỡ trên sàn (`#704A38`/`#C89232`), vết nứt đen sắc nét, gợi âm vang nặng nề.
6. **Lư hương treo xích:** Lư hương đồng-sắt treo lơ lửng bằng dây xích dài từ trần, tỏa vệt khói tro mảnh (`#6A6068`) và đốm than đỏ mờ.

### 12.5. Định Hướng Áp Dụng cho 3 Biome & Quái Vật ở GĐ6

| Khu vực / Nhóm | Trọng tâm Palette | Motif chủ đạo & Khí quyển |
|---|---|---|
| **Biome 1 — *Ngục Tối*** *(The Sorrowful Gaol)* | Đá vôi tro lạnh `#262228`/`#443C46` + Gỉ sắt `#4A352D`/`#704A38` + Đỏ khô `#5C141E` | Phòng giam vòm nhọn, chấn song gỉ, cụm nến sáp chảy dọc lối đi, lư hương treo xích thả khói tro, tượng cầu nguyện bịt mắt trong hốc tường. |
| **Biome 2 — *Hầm Mộ Tro Tàn*** *(The Ashen Ossuary)* | Nền bóng sâu `#0F0B10` + Đá vôi `#443C46`/`#6A6068` + Đồng cổ `#C89232` | Dãy quan tài đá chồng tầng, hòm thánh tích bọc đồng cổ, chuông đồng lớn rạn nứt, dây gai sắt leo trên cột mộ, sương tro trầm. |
| **Biome 3 — *Thánh Điện Lò Ngục*** *(The Cinder Basilica)* | Đất son cháy `#6B2E1E`/`#8F3F28` + Đỏ khô huyết cổ `#5C141E`/`#8A2036` + Vàng máu `#C89232`/`#E6B84C` | Đại giáo đường sụp đổ, cột đá cháy xém quấn gai sắt, lư hương khổng lồ, hàng nến sáp tầng cao, hòm thánh tích & chuông vỡ rực ánh đồng-máu. |
| **Quái vật & Boss (GĐ6)** | Thân/áo trầm `#0F0B10`/`#262228`/`#4A352D`/`#5C141E`; vũ khí/phụ kiện đồng cổ `#C89232` | Thiết kế lại silhouette theo chủ đề *Sám Hối & Trừng Phạt*: mang xiềng xích, chuông đồng, tượng đá vỡ, mũ sắt rỉ, gai sắt, lư hương. Mọi đòn đánh bắt buộc có pha `windup` lóe `#E6B84C` / `#FF8C24` (đòn thường có thể Parry) hoặc `#8A2036` / `#D44422` (đòn nặng không thể Parry) để ăn khớp hệ thống Parry/Riposte GĐ5. |
