# GAME DESIGN — Hell Gate

## 1. Tóm tắt GĐ0 — Vertical Technical Test

GĐ0 không làm nội dung game hoàn chỉnh, chỉ dựng một màn test dọc (`MainTest.tscn`) để kiểm chứng cảm giác điều khiển, ánh sáng và luồng đưa VFX `pixelfx` vào Godot `4.7.2`:
- **Di chuyển nhân vật (Player):**
  - Chạy trái / phải mượt trên sàn gạch nhà tù.
  - Nhảy (`JUMP`) và nhảy đôi (`double jump` — 1 lần nhảy thêm trên không).
  - Rơi (`FALL`).
  - Lăn né (`DODGE`) có thời lượng cố định và hồi chiêu / khóa điều hướng ngắn.
  - Chém **1 nhát** (`ATTACK`) — bản test cơ bản cho wind-up → hit → recovery.
- **Không gian & ánh sáng nhà tù (GĐ0):**
  - Nền `ParallaxBackground` 2 lớp tạo chiều sâu tối giản.
  - Địa hình `TileMapLayer` đá nhà tù (sàn, tường, bục nhảy thử nghiệm).
  - Ánh sáng: môi trường tối (`CanvasModulate`), đuốc lập lòe (`PointLight2D`) và tia sáng xiên / god ray qua chấn song (`PointLight2D` + `LightOccluder2D`).
- **Hiệu ứng `pixelfx`:**
  - Xuất ít nhất 1 hiệu ứng từ `tools/pixelfx/` (sprite sheet PNG + JSON) vào `godot/fx/` và phát được trong scene test.

## 2. Art Direction & Palette (GĐ0)

- **Hướng mỹ thuật:** Pixel-art Gothic Prison (viewport `480x270`, stretch `viewport`, filter `Nearest` 1:1), 100% tài sản GĐ0 tự tạo qua script deterministic [`tools/generate_gd0_art.mjs`](../tools/generate_gd0_art.mjs) (chi tiết đầy đủ xem [`docs/DESIGN.md`](DESIGN.md)).
- **Bảng màu nền đá tối lạnh:** Deep Abyss `#070910`, Void/Mortar `#0e121c`, Bg Brick `#161c2a`, Mid Slate `#222a3d`, Lit Stone `#2f3a52`, Cold Rim `#455678`, Cold Mist `#6b84ad`, Damp Moss `#1f3d38` / `#2c5950`.
- **Điểm sáng nóng & tương phản gameplay:** Lửa đuốc cam (`#ffc23d`, `#ff8a2a`, `#c9281f`), Máu/Khăn đỏ (`#6e121b`, `#9e1b24`, `#e03c3c`), Phép/Mắt xanh ngọc (`#1aa89e`, `#5ef2d6`), Kiếm rỉ & Sắt (`#111520`, `#283145`, `#8c3b20`, `#9ab0c4`, `#f2f6fa`).
- **Ánh sáng môi trường:** `CanvasModulate` `#3a4663`, đuốc `PointLight2D` `#ff9642` (`scripts/torch_flicker.gd`), god ray qua cửa sổ chấn song `#9cbcff` (hoặc nắng xiên `#ffdca8`) kèm `LightOccluder2D`.
- **Asset GĐ0 đã quy chuẩn trong `godot/art/`:** `player_sheet.png` (`48x48`/frame, lưới `6×6`: `idle` 4f, `run` 6f, `jump` 2f, `fall` 2f, `dodge` 4f, `attack` 4f; pivot `(24, 46)`), `prison_tileset.png` (`16x16`/tile, lưới `8×4`), `barred_window.png` (`48x64`), `bg_parallax_far.png` & `bg_parallax_mid.png` (`480x270` seamless ngang), `soft_shadow.png` (`24x8`), `light_radial.png` (`128x128`), `god_ray.png` (`128x256`), kèm scene kiểm chứng ánh sáng [`scenes/test_lighting.tscn`](../godot/scenes/test_lighting.tscn).

## 3. Combat Acting & Timing (pixelfx)

### Thông số Sprite Sheet đã xuất (`godot/fx/`)

| Hiệu ứng | ID `pixelfx` | Frame size (`w × h`) | Sheet size | Grid | Số frame | FPS | Frame duration | Effect duration | Loop | Pivot / Origin `[x, y]` | Ghi chú xuất |
|---|---|---:|---:|---|---:|---:|---:|---:|---|---|---|
| `torch` | `fire/torch` | `72 × 120` px | `720 × 720` px | `10 cols × 6 rows` | `60` (`0..59`) | `30` | `33 ms` | `2.0 s` | `true` | `[36, 94]` | `node tools/render.mjs fire/torch --sheet` |
| `sword-slash` | `melee/sword-slash` | `136 × 104` px | `680 × 520` px | `5 cols × 5 rows` | `24` (`0..23`) | `30` | `33 ms` | `0.75 s` | `false` | `[44, 92]` | `node tools/render.mjs melee/sword-slash --sheet --no-actor` (chỉ vệt chém, không dính actor mẫu) |

### Bảng Timing Acting (`melee/sword-slash`: wind-up → hit-stop → recovery)

Nguồn: `tools/pixelfx/src/fx/melee/sword-slash.js` và `meta.pixelfx.act` trong `godot/fx/sword-slash.json`. Quy ước: hiệu ứng vệt chém bắt đầu phát tại `t = 0.00 s`.

- **Wind-up (`windup`):** `0.55 s` (`t = -0.55 s → 0.00 s`) — nhân vật lấy đà trước khi spawn hiệu ứng chém.
- **Active FX:** `0.75 s` (`t = 0.00 s → 0.75 s`) — vệt chém chính (`sweep = 0.06 s`, `hold = 0.06 s`, `trail = 0.24 s`) + vệt echo (`t0 = 0.017 s`, `hold = 0.03 s`, `trail = 0.20 s`) + tia lửa/glint.
- **Hit & Hit-stop (`hits[0]`):**
  - Thời điểm chạm đòn (`t`): `0.06 s` (tại frame cuối pha `sweep`).
  - **Hit-stop (`stop` / `freeze`):** `0.14 s` (đóng băng cập nhật nhân vật, mục tiêu và FX trong `0.14 s`).
  - **Rung màn hình (`shake` / `amp`):** `0.18 s`, biên độ `2 px`.
  - **Đẩy lùi (`push`):** `2.8` (khoảng cách `target.x = 58 px`, `straw = 18`, bụi chân `dust` tại `t = 0.06 s`: `x = 16, n = 7, dir = 1` và `x = -11, n = 4, dir = -1`).
- **Recovery (`recovery`):** `0.11 s` (`0.10999999999999999` trong JSON, tính từ lúc FX kết thúc `0.75 s` đến pose cuối `0.86 s`).
- **Tổng chu kỳ:** `1.41 s` trên timeline (`0.55 + 0.75 + 0.11`), cộng `0.14 s` hit-stop = `1.55 s` thời gian thực.

| Giai đoạn | `t` (s) | Kiểu chuyển (`how`) | Pose / Sự kiện (`sword-slash.js` / `sword-slash.json`) | Cách áp dụng trong Godot |
|---|---:|---|---|---|
| **Wind-up** | `-0.55` | `smooth` | `GUARD` (`x: -8, crouch: 3, fx: 12, fy: -21, sa: -0.85`) | Bắt đầu animation gồng kiếm trước khi phát FX `0.55 s` |
| **Wind-up** | `-0.30` | `smooth` | `WIND` (`x: -8, crouch: 4, lean: -4, fx: -7, fy: -35, sa: -2.65, armsFront: true`) | Kéo kiếm ra sau đầu |
| **Wind-up (Hold)** | `-0.08` | `smooth` | `WIND` nén sâu (`x: -8, crouch: 5, lean: -5, fx: -7, fy: -35, sa: -2.65`) | Giữ thế nén trước khi vung |
| **Active (FX Start)** | `0.00` | `snap` | `CUT` (`x: 0, crouch: 2, lean: 3, fx: 16, fy: -37, sa: -1.45, ghost: 1`) | Spawn sprite `sword-slash` tại pivot `[44, 92]`, bật hitbox |
| **Hit + Hit-stop** | `0.06` | `snap` | `DOWN` (`x: 2, crouch: 5, lean: 5, fx: 20, fy: -21, sa: 0.62, toeB: true`) | Trúng đòn: đóng băng **hit-stop `0.14 s`**, rung `2 px` trong `0.18 s`, đẩy lùi `2.8` |
| **Follow-through** | `0.30` | `smooth` | Giữ `DOWN` (`x: 3, crouch: 6, lean: 5, fx: 20, fy: -21, sa: 0.62`) | Hạ trọng tâm theo đà chém |
| **Recovery** | `0.58` | `smooth` | Thu tay về (`x: 1, crouch: 3, fx: 15, fy: -21, sa: 0.10`) | Bắt đầu thu kiếm về tư thế thủ |
| **Recovery End** | `0.86` | `smooth` | Trở lại `GUARD` (`x: -8, crouch: 3, fx: 12, fy: -21, sa: -0.85`) | Kết thúc recovery (`0.11 s` sau khi FX kết thúc ở `0.75 s`) |

## 4. Phạm vi GĐ1–GĐ2 đã khóa (theo `docs/BRIEF.md` & `docs/Hell-Gate-Game-Plan.md`)

### GĐ1 — Vertical Slice (chơi được 1 màn: Biome 1 "Ngục Tối")
- **Biome:** Biome 1 — **Ngục Tối** (*The Forsaken Gaol*), nhà tù đá tối tông xanh lạnh + đuốc cam.
- **Nhân vật chính:** **Người gác ngục cuối cùng bị nguyền rủa** (linh hồn bất tử trong thân xác bị nguyền, giữ ngọn đuốc làm nguồn sáng sinh tồn).
- **Điểm đặc trưng cốt lõi:** **Đuốc vừa là ánh sáng vừa là tài nguyên** — ánh sáng làm suy yếu quái bóng tối, đuốc tắt dần theo thời gian và phải đốt lại ở các đài lửa trong màn.
- **Di chuyển & chiến đấu:** chạy, nhảy, nhảy đôi, lăn né (có i-frames), combo cận chiến (kiếm 3 nhát, song đao, rìu), 1 vũ khí tầm xa (nỏ).
- **Vũ khí (4 loại):** *Kiếm Gác Ngục*, *Nỏ Xương Đen*, *Song Đao Bóng Tối*, *Rìu Phán Xử*.
- **Kẻ địch (3 quái thường + 1 Elite):** *Tù Nhân Xiềng Sắt* (đi bộ), *Dơi Huyết Đêm* (bay), *Phù Thủy Tro Tàn* (bắn xa), và Elite *Cai Ngục Vô Diện*. *(Không có Boss ở GĐ1 — Boss dời sang GĐ2).*
- **Combat feel:** wind-up → hit-stop (`0.14 s` cho đòn nặng / kết combo, hoặc theo timing `pixelfx`) → recovery, số sát thương, rung màn hình, particle máu/lửa.
- **Vòng lặp GĐ1:** vào màn → chiến đấu & giữ đuốc → hạ Elite / bước qua Cửa Ra thoát ngục (thắng) hoặc hết HP (chết) → về điểm xuất phát → chơi lại. *(Không làm cells, shop, blueprint, mutation, hay hệ thống save đầy đủ ở GĐ1 — tất cả dời sang GĐ2).*

### GĐ2 — Lõi Roguelike (không mở rộng ngoài `BRIEF.md` cho tới khi GĐ2 xong)
- Map sinh theo mẫu (phòng nối nhau), 2 biome, cửa khóa/rune, phòng bí mật.
- Hệ thống `cells` + shop + blueprint đầu tiên + 3 mutation.
- Boss cuối Biome 1 (2–3 pha, pattern rõ ràng).
- Save/load đầy đủ, menu chính, pause, settings.
- **Ràng buộc khóa phạm vi:** không thêm tính năng ngoài `docs/BRIEF.md` cho tới khi GĐ2 xong; không dùng asset từ game khác.

---

## 5. Vòng lặp chơi chính & Thông số Nhân vật (GĐ1)

### 5.1. Vòng lặp chơi chính (Core Loop GĐ1)

```text
[Màn hình chính: BƯỚC VÀO NGỤC]
        │
        ▼
[Khởi đầu Biome 1: Ngục Tối] (HP = 100, Đuốc = 100%, cầm sẵn vũ khí)
        │
        ▼
[Khám phá & Chiến đấu qua các khu vực]
  ├── Đuốc tắt dần (2.5%/s) -> Quái bóng tối yếu khi ở trong vùng sáng mạnh
  ├── Tìm & bấm [E] tại Đài Lửa -> Nạp Đuốc về 100%
  └── Đổi linh hoạt 4 vũ khí theo tình huống (cận chiến / tầm xa / phá thế / chí mạng)
        │
        ├──► [Hết HP (0 HP)] ──► Màn hình Chết ("ÁNH LỬA ĐÃ TẮT")
        │                              └──► [THỨC TỈNH LẠI] -> Về điểm xuất phát
        │
        └──► [Hạ Elite "Cai Ngục Vô Diện" & qua Cửa Ra]
                                   ──► Màn hình Thắng ("VƯỢT QUA NGỤC TỐI")
                                       └──► [CHƠI LẠI] -> Bắt đầu run mới
```

> **Ghi chú phạm vi nâng cấp vĩnh viễn ở GĐ1 `[CẦN XÁC MINH]`:** Để không phình scope sang `cells / shop / blueprint / mutation / save` của GĐ2, đề xuất ở GĐ1 mở sẵn cả 4 vũ khí cho người chơi đổi trực tiếp (hoặc chỉ giữ 1 mốc thưởng trong phiên chơi sau khi chết/thắng lần đầu như `+10 HP tối đa` cho lượt sau, lưu tạm trong bộ nhớ phiên). Cần Commander & anh Đông chốt giữ đơn giản mở sẵn 4 vũ khí hay thêm 1 mốc chỉ số giữ lại trong phiên GĐ1.

### 5.2. Thông số Nhân vật (Player)

Các thông số vật lý di chuyển kế thừa trực tiếp từ `godot/scripts/player_state_machine.gd` (đã nghiệm thu GĐ0); các thông số sinh tồn/chiến đấu GĐ1 ghi kèm bên dưới *(số liệu cân bằng GĐ1 đánh dấu `[CẦN XÁC MINH]` qua QA playtest)*:

| Nhóm | Thông số | Giá trị | Nguồn / Ghi chú |
|---|---|---:|---|
| **Sinh tồn** | **HP tối đa** | `100 HP` | `[CẦN XÁC MINH]` qua playtest GĐ1 |
| **Sinh tồn** | Hồi máu khi châm Đài Lửa lần đầu | `+20 HP` *(1 lần/đài)* | `[CẦN XÁC MINH]` có hồi HP tại đài lửa hay thuần hồi đuốc |
| **Di chuyển** *(GĐ0)* | Tốc độ chạy tối đa (`max_run_speed`) | `135 px/s` | `player_state_machine.gd` |
| **Di chuyển** *(GĐ0)* | Nhảy đơn (`jump_velocity`) | `-275 px/s` *(cao ~`48.5 px` ≈ `3 tile`)* | `player_state_machine.gd` (`gravity_up = 780`) |
| **Di chuyển** *(GĐ0)* | Nhảy đôi (`double_jump_velocity`) | `-250 px/s` *(tổng cao ~`88.5 px` ≈ `5.5 tile`)* | `player_state_machine.gd` (`air_jumps_max = 1`) |
| **Di chuyển** *(GĐ0)* | Coyote time / Jump buffer | `0.10 s` / `0.10 s` | `player_state_machine.gd` |
| **Lăn né** *(GĐ0)* | Tốc độ / Thời lượng / Cooldown | `260 px/s` / `0.25 s` *(~`65 px`)* / `0.45 s` | `player_state_machine.gd` |
| **Bất tử (i-frames)** | i-frames khi **Lăn né (`DODGE`)** | `0.22 s` đầu *(trong `0.25 s` lăn)* | Miễn sát thương đòn đánh & đạn bay; không miễn rơi hố `[CẦN XÁC MINH]` |
| **Bất tử (i-frames)** | i-frames khi **Trúng đòn (`HURT`)** | `0.65 s` | Nhấp nháy sprite + đẩy lùi `110 px/s` trong `0.12 s` `[CẦN XÁC MINH]` |
| **Hurtbox** | Kích thước va chạm nhận sát thương | `14 × 34 px` *(tâm chân `(0, -17)`)* | Khớp silhouette nhân vật trong `48×48` px |

### 5.3. Bảng Phím Điều Khiển (Input Map GĐ1)

| Hành động | Action Name (`InputMap`) | Phím mặc định (GĐ0 + GĐ1) | Ghi chú |
|---|---|---|---|
| Di chuyển Trái / Phải | `move_left` / `move_right` | `A` / `D` hoặc `←` / `→` | Đã có trong `godot/project.godot` |
| Nhảy / Nhảy đôi | `jump` | `Space` / `W` / `↑` | Đã có trong `godot/project.godot` |
| Lăn né | `dodge` | `Shift` / `K` | Đã có trong `godot/project.godot` |
| Tấn công (vũ khí đang cầm) | `attack` | `J` / `Z` / `Chuột trái` | Đã có trong `godot/project.godot` |
| Chọn nhanh Vũ khí 1–4 | `weapon_1` .. `weapon_4` | `1`, `2`, `3`, `4` | `1`: Kiếm, `2`: Nỏ, `3`: Song Đao, `4`: Rìu `[CẦN XÁC MINH]` |
| Đổi vũ khí xoay vòng | `weapon_prev` / `weapon_next` | `Q` / `Tab` *(hoặc `R`)* | `[CẦN XÁC MINH]` chốt cùng `gameplay` & `frontend` |
| Tương tác (Đốt đuốc / Qua cổng) | `interact` | `E` *(dự phòng `F`)* | Khớp `[E] Châm lại đuốc` trong `docs/COPY-GD1.md` `[CẦN XÁC MINH]` |

---

## 6. Cơ chế Đuốc — Ánh sáng & Tài nguyên Sinh tồn

Đuốc là trục gameplay riêng của **Hell Gate**: người chơi phải cân bằng giữa tốc độ càn quét và việc giữ ngọn lửa sống sót.

### 6.1. Thông số Tài nguyên Đuốc

| Thông số | Giá trị | Ghi chú |
|---|---|---|
| **Khoảng giá trị** | `0% .. 100%` | Khởi đầu mỗi run tại `100%` |
| **Tốc độ tắt dần** | `2.5% / giây` | Tắt hoàn toàn từ `100%` → `0%` sau **`40 giây`** nếu không châm lại `[CẦN XÁC MINH]` |
| **Khi đứng trong vùng Đài Lửa đã thắp** | Tạm ngưng tắt (`0%/s`), tự hồi `+25%/s` | Vùng ảnh hưởng bán kính `48 px` quanh đài lửa |
| **Khi bấm `[E]` tại Đài Lửa** | Nạp tức thì về **`100%`** | Kèm thông báo HUD: `Ngọn lửa bùng sáng trở lại.` |

### 6.2. Các Ngưỡng Ánh sáng & Tác động Gameplay

| Mức Đuốc | Trạng thái | Thông số Ánh sáng Player (`PointLight2D`) | Tác động lên Quái Bóng Tối | Phản hồi HUD (`docs/COPY-GD1.md`) |
|---|---|---|---|---|
| **`50% .. 100%`** | **Sáng mạnh** | Bán kính `112 px` (`texture_scale = 1.75`), `energy = 1.35`, màu `#ff9642` | Quái bóng tối trong bán kính `112 px` bị **Chói Sáng**: nhận **`+25%` sát thương** từ Player; tốc độ hành động/đạn giảm **`-15%`**; Elite nhận **`+20%` sát thương** và không vào Cuồng Bạo sớm | Thanh đuốc sáng cam `#ffc23d` ổn định |
| **`1% .. 49%`** | **Ánh sáng mờ** *(cảnh báo ở `< 30%`)* | Bán kính thu hẹp tuyến tính `88 px → 48 px`, `energy = 1.15 → 0.55`, nhấp nháy gắt hơn | Không còn debuff làm yếu quái (`+0%` sát thương, tốc độ quái `100%`) | Ở `< 30%`: hiện `Ánh đuốc đang lụi tàn...` |
| **`0%`** | **Đuốc tắt hẳn** | `energy = 0.0` (chỉ giữ quầng mắt xanh ngọc yếu `18 px` định vị Player) | **Bóng Tối Trỗi Dậy:** mọi quái bóng tối nhận **`+25%` sát thương** gây ra, **`+20%` tốc độ** di chuyển/ra đòn, **`+30%` tầm phát hiện**; Elite **Cai Ngục Vô Diện** kích hoạt **Cuồng Bạo ngay lập tức** | Hiện cảnh báo `Đuốc đã tắt — bóng tối trỗi dậy!` |

### 6.3. Đài Lửa trong Màn (Brazier)
- **Tài nguyên hiển thị:** Dùng `prison_tileset.png` bệ đá + VFX `res://fx/torch.png` (`pixelfx fire/torch`, 60 frame @ 30 FPS) + `PointLight2D` (`energy = 1.40`, bán kính `96 px`).
- **Tương tác:** Bán kính nhận lệnh `[E]` là **`40 px`** tính từ tâm đài lửa.
- **Tái sử dụng:** Khi đã thắp sáng, Đài Lửa giữ cháy vĩnh viễn trong run đó và có thể dùng lại không giới hạn số lần để nạp Đuốc về `100%` (tránh kẹt màn khi người chơi quay lại). Lần thắp đầu tiên của mỗi đài có thể hồi `+20 HP` `[CẦN XÁC MINH]`.

---

## 7. Layout Biome 1 — "Ngục Tối" (`16×16` px/tile)

### 7.1. Kích thước Tổng thể & Quy chuẩn Tile
- **Kích thước màn Biome 1:** **`160 × 20 tiles` = `2560 × 320 px`** (viewport `480 × 270`, camera `limit_left = 0`, `limit_right = 2560`, `limit_top = 0`, `limit_bottom = 320`).
- **Cao độ chuẩn (gốc `y = 0` trên đỉnh trần):**
  - Trần đá: `row 0..1` (`y = 0..32 px`)
  - Sàn chính: `row 16` (`y = 256 px`); phần đá nền dưới: `row 17..19` (`y = 272..320 px`)
  - Bục gỗ 1-way tầng trung (`Plat_*`): `row 13` (`y = 208 px`, cách sàn chính `48 px` = `3 tiles` → nhảy đơn `~48.5 px` tới được)
  - Bục gỗ 1-way tầng cao (`Plat_*`): `row 10` (`y = 160 px`, cách sàn chính `96 px` hoặc tầng trung `48 px` → dùng nhảy đôi từ sàn hoặc nhảy từ bục tầng trung)
- **Cửa sổ chấn song (`barred_window.png`, `48×64 px`):** Đặt tại `y = 112..176 px` trên lớp tường nền sau, hắt `GodRayLight` (`#9cbcff`, `LightOccluder2D` 3 thanh dọc) tạo nhịp sáng lạnh xen giữa các khu vực tối.

### 7.2. Sơ đồ 5 Phân khu Liên tiếp (Trái → Phải)

```text
[x: 0..480]        [x: 480..1152]         [x: 1152..1856]          [x: 1856..2368]         [x: 2368..2560]
Khu 1: Xà Lim  ->  Khu 2: Hành Lang   ->  Khu 3: Sảnh Giam     ->  Khu 4: Đấu Trường   ->  Khu 5: Cổng Ra
Khởi Đầu           Xiềng Xích             Tầng Sâu                 Cai Ngục                Thoát Ngục
(Đài Lửa #1)       (Đài Lửa #2)           (Đài Lửa #3)             (Elite — Không đài lửa) (Mở sau khi hạ Elite)
```

| Phân khu | Tọa độ X (`px` / `tile`) | Cấu trúc Địa hình & Ánh sáng | Bố trí Quái & Tương tác |
|---|---|---|---|
| **1. Xà Lim Khởi Đầu** | `0 .. 480 px` (`tile 0..30`) | - Điểm spawn Player: `x = 80, y = 256`<br>- Cửa sổ chấn song #1: `x = 160` (god ray lạnh)<br>- 1 bục 1-way thấp tại `x = 320..384, y = 208` | - **Đài Lửa #1** tại `x = 240, y = 256` (cháy âm ỉ sẵn để người chơi thử `[E]` nạp đuốc)<br>- **1 Tù Nhân Xiềng Sắt** tại `x = 400, y = 256` (mục tiêu làm quen đòn đánh & ánh sáng) |
| **2. Hành Lang Xiềng Xích** | `480 .. 1152 px` (`tile 30..72`) | - Chuỗi 2 bục 1-way (`x = 576..656, y = 208` và `x = 752..832, y = 160`)<br>- Bục cao bắn xa bên phải (`x = 976..1072, y = 176`)<br>- Cửa sổ chấn song #2 (`x = 624`), #3 (`x = 944`) | - **2 Tù Nhân Xiềng Sắt** (`x = 608`, `x = 864`) tuần tra sàn chính<br>- **2 Dơi Huyết Đêm** (`x = 704, y = 80`; `x = 928, y = 80`) treo trần<br>- **1 Phù Thủy Tro Tàn** (`x = 1024, y = 176`) đứng bục cao<br>- **Đài Lửa #2** tại `x = 1120, y = 256` (hốc an toàn cuối hành lang) |
| **3. Sảnh Giam Tầng Sâu** | `1152 .. 1856 px` (`tile 72..116`) | - Sàn giữa trũng xuống `1 tile` (`x = 1280..1728, y = 272`)<br>- 2 cụm bục 2 tầng đối xứng (`y = 208` và `y = 144`) dẫn lên gác<br>- Cửa sổ chấn song #4 (`x = 1344`), #5 (`x = 1632`) | - **2 Tù Nhân Xiềng Sắt** (`x = 1360`, `x = 1584`) giữ lòng trũng<br>- **2 Dơi Huyết Đêm** (`x = 1456, y = 72`; `x = 1680, y = 72`)<br>- **2 Phù Thủy Tro Tàn** (`x = 1264, y = 144`; `x = 1712, y = 144`)<br>- **Đài Lửa #3** tại `x = 1824, y = 256` (điểm hồi đuốc bắt buộc trước cửa Elite) |
| **4. Đấu Trường Cai Ngục** | `1856 .. 2368 px` (`tile 116..148`) | - Khi Player qua `x >= 1904`: cửa chấn song sắt khóa 2 đầu (`x = 1872` và `x = 2352`)<br>- Sàn phẳng rộng `512 px`, **2 bục 1-way** (`x = 1968..2032` và `x = 2208..2272`, `y = 192`) để nhảy né sóng chấn<br>- Cửa sổ chấn song lớn #6 chính giữa (`x = 2112`) | - **Elite: Cai Ngục Vô Diện** đứng chờ tại `x = 2224, y = 256`<br>- **Không đặt Đài Lửa bên trong** *(chủ đích thiết kế)*: tạo áp lực `40 giây` từ Đài Lửa #3 để hạ Elite trước khi Đuốc tắt và hắn hóa Cuồng Bạo `[CẦN XÁC MINH]` |
| **5. Cổng Thoát Ngục** | `2368 .. 2560 px` (`tile 148..160`) | - Cửa chấn song phải mở khóa khi Elite chết<br>- Bậc thềm đá cao dẫn tới Cổng Thoát Ngục (`x = 2480, y = 256`), chiếu god ray mạnh | - Tương tác `[E]` *(hoặc chạm vùng cổng)* tại `x = 2480` → kích hoạt Màn Hình Thắng GĐ1 (`VƯỢT QUA NGỤC TỐI`) |

---

## 8. Kẻ Địch Biome 1 — "Ngục Tối" (3 Quái Thường + 1 Elite)

*(Tên gọi cố định theo `docs/COPY-GD1.md`. Mọi chỉ số HP/sát thương/tốc độ là thông số khởi điểm GĐ1 `[CẦN XÁC MINH]` qua QA playtest).*

### 8.1. Bảng Tổng hợp Số liệu Kẻ địch

| Tên kẻ địch | Vai trò | HP | Tốc độ (Thường / Tắt đuốc `0%`) | Sát thương (Thường / Tắt đuốc `0%`) | Tầm phát hiện | Tầm tấn công | Điểm yếu Ánh sáng (Đuốc `50–100%`) |
|---|---|---:|---|---|---|---|---|
| **Tù Nhân Xiềng Sắt** (*Shackled Husk*) | Quái đi bộ | `45` | Tuần tra `38` / Truy `68` (`82` px/s) | `15` (`19` HP) | `150 px` (`195 px`) | `28 px` | Nhận `+25%` dmg; `WINDUP` chậm `0.42s → 0.50s` |
| **Dơi Huyết Đêm** (*Nightblood Bat*) | Quái bay | `28` | Bay `75` / Bổ `210` (`250` px/s) | `12` (`15` HP) | `180 px` (`235 px`) | Bổ nhào `120 px` | Nhận `+25%` dmg; tốc độ bổ `-15%`; `TELEGRAPH` `0.38s → 0.48s` |
| **Phù Thủy Tro Tàn** (*Ashen Cultist*) | Quái bắn xa | `38` | Đi bộ `42 px/s` *(tốc độ đạn `155`)* | `18` (`22` HP) | `240 px` (`300 px`) | Bắn `220 px` *(né lùi `< 56 px`)* | Nhận `+25%` dmg; tốc độ đạn `-15%`; tụ phép `0.65s → 0.78s` |
| **Cai Ngục Vô Diện** (*Faceless Warden*) | **Elite** | `260` | Thường `52` / Cuồng Bạo `76 px/s` | Bổ `24` (`30`) · Càn `20` (`25`) · Sóng `18` | Cả Đấu trường (`x >= 1904`) | Cận chiến `52 px` / Càn `160 px` | Nhận `+20%` dmg; không hóa Cuồng Bạo sớm khi Đuốc còn `50–100%` (chỉ Cuồng Bạo khi HP `< 40%` hoặc Đuốc `0%`) |

### 8.2. Hành vi Chi tiết (AI State Machine & Pattern)

1. **Tù Nhân Xiềng Sắt (`Shackled Husk`)**
   - **`PATROL`:** Đi qua lại trên đoạn sàn hiện tại (`38 px/s`), tự đảo hướng khi gặp tường hoặc raycast mép vực (`không tự rơi khỏi bục`).
   - **`CHASE`:** Thấy Player trong tầm `150 px` (`195 px` khi đuốc `0%`) → lao tới `68 px/s`.
   - **`WINDUP` (`0.42 s`):** Co tay xiềng ra sau, mắt lóe đỏ `#e03c3c`.
   - **`ATTACK` (`0.15 s` active + `0.45 s` recovery):** Vung xiềng cào phía trước (`hitbox 28 × 28 px`), nhích tới `16 px`.
   - **`STAGGER` (`0.22 s`):** Giật lùi khi trúng đòn; đòn nặng của *Rìu Phán Xử* hoặc nhát kết combo ngắt ngay `WINDUP`.

2. **Dơi Huyết Đêm (`Nightblood Bat`)**
   - **`IDLE / HANG`:** Treo ngược dưới trần hoặc bay lượn hình sin biên độ `±8 px`.
   - **`AGGRO_HOVER`:** Khi phát hiện Player (`180 px`), giữ vị trí chéo phía trên đầu Player (`cao hơn 64–88 px`, lệch ngang `48–80 px`).
   - **`TELEGRAPH` (`0.38 s`):** Khựng lại tại chỗ, viền cánh phát sáng đỏ `#e03c3c`, khóa vector lao thẳng về vị trí của Player lúc bắt đầu `TELEGRAPH`.
   - **`DIVE` (`0.40 s`):** Lao thẳng tốc độ `210 px/s` theo vector đã khóa *(không tự bẻ lái — Player lăn né hoặc nhảy né sạch sẽ)*.
   - **`RECOVER` (`0.60 s`):** Vỗ cánh bay vọt lên cao độ cũ trước khi chọn pha tiếp theo.

3. **Phù Thủy Tro Tàn (`Ashen Cultist`)**
   - **`IDLE / GUARD`:** Đứng giữ vị trí chiến thuật trên bục cao hoặc cuối hành lang, tự quay mặt hướng về Player.
   - **`CAST_WINDUP` (`0.65 s`):** Giơ tay tụ cầu tàn hỏa đỏ-tím, vẽ tia ngắm mảnh báo hướng bắn.
   - **`SHOOT` (`0.10 s` + `1.10 s` cooldown):** Bắn 1 quả cầu tàn hỏa (`hitbox 10 × 10 px`, tốc độ `155 px/s`, tầm tối đa `280 px`, vỡ khi chạm tường).
   - **`RETREAT` (cooldown `2.5 s`):** Nếu Player áp sát `< 56 px`, lùi nhanh `48 px` trong `0.25 s` (dừng lại nếu sau lưng là mép vực/tường). Bị ngắt `CAST_WINDUP` ngay lập tức bởi bất kỳ đòn đánh nào.

4. **Elite: Cai Ngục Vô Diện (`Faceless Warden`) — Thiết kế theo Pha & Pattern**
   - **Kháng choáng (Poise):** Không bị ngắt đòn bởi nhát thường của Kiếm/Song Đao/Nỏ; chỉ bị khựng ngắn (`0.30 s`) khi tích đủ `2` đòn nặng của *Rìu Phán Xử* hoặc `2` nhát kết combo liên tiếp.
   - **`STALK`:** Sải bước nặng tiến về phía Player (`52 px/s`).
   - **Pattern A — Bổ Đại Phủ (`CLEAVE`, ưu tiên khi khoảng cách `<= 58 px`):**
     - `Wind-up (0.55 s)`: vác đại phủ lên quá đầu, đất rung nhẹ, lóe đỏ cam báo hiệu.
     - `Active (0.15 s)`: bổ mạnh xuống sàn (`hitbox 52 × 36 px` phía trước), gây `24 HP`, đẩy lùi mạnh.
     - `Recovery (0.55 s)`: lưỡi phủ cắm kẹt xuống nền đá → **cửa sổ phản công an toàn cho Player**.
   - **Pattern B — Lao Càn (`CHARGE`, ưu tiên khi khoảng cách `90 .. 160 px`, cooldown `3.5 s`):**
     - `Wind-up (0.50 s)`: khom người kéo xiềng xích trên mặt đất.
     - `Active (0.45 s)`: lao thẳng ngang sàn `220 px/s` (chỉ dừng khi hết thời lượng hoặc đụng tường đấu trường).
     - `Recovery (0.50 s)`: khựng thở dốc nếu hụt hoặc choáng nhẹ `0.70 s` nếu đâm sầm vào tường.
   - **Trạng thái Cuồng Bạo (`FRENZY`, kích hoạt khi `Đuốc == 0%` HOẶC `HP < 40%`):**
     - Toàn thân tỏa tàn tối, tốc độ `76 px/s`, mọi `wind-up` rút ngắn `20%` (`Bổ` còn `0.44 s`, `Lao` còn `0.40 s`), cooldown giữa các đòn giảm còn `0.40 s`.
     - **Pattern C — Sóng Chấn Ngục (chỉ tung kèm sau Pattern A khi Cuồng Bạo):** Ngay khi đại phủ chạm sàn, tỏa ra **2 sóng chấn động tầm thấp** (`rộng 14 × cao 14 px`, chạy sát mặt sàn sang trái & phải với tốc độ `160 px/s`, tầm `180 px`, sát thương `18 HP`) — buộc Player nhảy đơn hoặc nhảy lên bục 1-way `y = 192` để né.

---

## 9. Thiết kế 4 Vũ Khí GĐ1

*(Tên gọi theo `docs/COPY-GD1.md`. Timing kết combo và đòn nặng giữ `hit-stop = 0.14 s` và tham chiếu trực tiếp cấu trúc `act` của `tools/pixelfx/`).*

### 9.1. Bảng So sánh Nhanh 4 Vũ khí

| Vũ khí | Phím | Kiểu đánh & Combo | Sát thương từng đòn | Tầm / Hitbox | Hit-stop kết/nặng | Điểm khác biệt (Cảm giác tay) |
|---|---|---|---|---|---:|---|
| **Kiếm Gác Ngục** (*Warden’s Rusted Blade*) | `1` | Cận chiến combo 3 nhát cân bằng | `14` → `16` → `26` *(Tổng `56`)* | `44 × 32 px` *(nhát 3: `54 × 36 px`)* | `0.14 s` | Nhịp mượt 3 nhịp, nhát 3 tiến bước & đẩy lùi mạnh |
| **Nỏ Xương Đen** (*Blackbone Crossbow*) | `2` | Tầm xa bắn đạn đơn | `22` / mũi tên | Tốc độ `380 px/s`, tầm `360 px`, đạn `12 × 6 px` | `0.04 s` *(chỉ target)* | Bắn xuyên không gian tối, hạ Dơi & Phù Thủy an toàn |
| **Song Đao Bóng Tối** (*Twin Shadowfangs*) | `3` | Cận chiến combo 4 nhát siêu nhanh | `8` → `8` → `10` → `18` *(Chí mạng `×1.75`)* | `30 × 24 px` *(nhát 4: `38 × 28 px`)* | `0.14 s` | Ra đòn chớp nhoáng, **Chí Mạng `×1.75`** sau lưng / sau lăn né / nhát 4 |
| **Rìu Phán Xử** (*Executioner’s Cleaver*) | `4` | Cận chiến combo 2 nhát nặng | `28` → `44` *(Tổng `72`)* | `56 × 40 px` *(nhát 2: `60 × 44 px`)* | `0.14 s` *(hoặc `0.20 s`)* | Chém nặng tay, **Hất văng** xa & **Phá wind-up/choáng** mạnh nhất |

### 9.2. Timing Chi tiết & Tham chiếu `pixelfx`

1. **Kiếm Gác Ngục** *(tham chiếu `tools/pixelfx/src/fx/melee/sword-slash.js` & `godot/fx/sword-slash.json`)*
   - **Nhát 1 (Chém chéo xuống):** `Wind-up 0.10 s` → `Active 0.08 s` → `Recovery 0.14 s` | `Hit-stop 0.05 s` | `Shake 1 px (0.08 s)` | `Push 1.2`.
   - **Nhát 2 (Chém hất lên):** `Wind-up 0.10 s` → `Active 0.08 s` → `Recovery 0.16 s` | `Hit-stop 0.06 s` | `Shake 1 px (0.10 s)` | `Push 1.4`.
   - **Nhát 3 (Chém dứt điểm — khớp phần kết `sword-slash` `pixelfx`):** `Wind-up 0.22 s` *(GĐ0 test đơn lẻ dùng `0.55 s` cho 1 nhát đứng lẻ; vào combo 3 nhát GĐ1 rút wind-up còn `0.22 s` để giữ nhịp hành động kiểu Dead Cells `[CẦN XÁC MINH]`)* → `Active 0.10 s` *(FX `0.75 s`)* → `Recovery 0.24 s` | **`Hit-stop 0.14 s`** | `Shake 2 px (0.18 s)` | `Push 2.8` (`~28 px`).
   - **Cửa sổ nối combo:** Bấm `attack` trong lúc đang `Active`/`Recovery` (hạn `0.30 s` sau khi kết thúc Active) để chuyển tiếp ngay sang nhát kế mà không chờ hết Recovery.
   - **Lao người nhẹ:** Nhát 1–2 nhích `45 px/s`, Nhát 3 nhích `65 px/s` trong pha Active.

2. **Nỏ Xương Đen** *(tham chiếu `tools/pixelfx/src/fx/projectiles/arrow.js`)*
   - **Timing bắn:** `Wind-up (giương nỏ) 0.16 s` → `Active (phóng tên) 0.04 s` → `Recovery 0.20 s` | **Cooldown bắn lại: `0.55 s`** (~`1.3 phát/giây`).
   - **Hit-stop:** `0.04 s` chỉ đóng băng/nháy trắng mục tiêu trúng tên (Player không bị đứng hình để giữ nhịp né tránh tầm xa). `Shake 1 px (0.08 s)`.
   - **Đạn bay (`Projectile`):** Bắn theo hướng `facing` với tốc độ `380 px/s`, không chịu trọng lực, tầm bay `360 px`. Khi bắn trên không, Player khựng trọng lực `0.08 s` tạo cảm giác giật cò sắc nét. Không giới hạn tên ở GĐ1 `[CẦN XÁC MINH]`.

3. **Song Đao Bóng Tối** *(tham chiếu `tools/pixelfx/src/fx/melee/dagger-flurry.js` & `double-slash.js`)*
   - **Nhát 1, 2, 3 (Chém liên hoàn):** mỗi nhát `Wind-up 0.05 s` → `Active 0.05 s` → `Recovery 0.07 s` | `Hit-stop 0.02 s` | `Shake 0.5 px` | `Push 0.4`. *(Khớp nhịp mỗi nhát `~0.055 s` trong `dagger-flurry.js`)*.
   - **Nhát 4 (Chém chéo kép kết combo — tham chiếu `double-slash.js`):** `Wind-up 0.12 s` → `Active 0.08 s` → `Recovery 0.18 s` | **`Hit-stop 0.14 s`** | `Shake 2 px (0.16 s)` | `Push 2.0`.
   - **Cơ chế Chí Mạng (`×1.75` sát thương):**
     - **Điều kiện 1 (Đánh lén):** Đòn đánh vào lưng mục tiêu (hướng đối nghịch `facing` của quái).
     - **Điều kiện 2 (Ảo ảnh sau lăn né):** Trong `0.60 s` sau khi kết thúc `DODGE`, đòn kế tiếp của Song Đao chắc chắn chí mạng.
     - **Điều kiện 3 (Nhát 4 kết combo):** Tự động chí mạng (`18 × 1.75 = 31` sát thương) nếu nhát 1–3 trước đó có ít nhất 1 nhát trúng địch.

4. **Rìu Phán Xử** *(tham chiếu `tools/pixelfx/src/fx/melee/heavy-cleave.js`)*
   - **Nhát 1 (Vung ngang nặng):** `Wind-up 0.26 s` → `Active 0.10 s` → `Recovery 0.22 s` | **`Hit-stop 0.14 s`** | `Shake 2.5 px (0.20 s)` | `Push 3.0` (`~32 px`).
   - **Nhát 2 (Bổ Phán Xử xuống sàn):** `Wind-up 0.36 s` → `Active 0.12 s` → `Recovery 0.34 s` | **`Hit-stop 0.14 s`** *(nguyên bản `heavy-cleave.js` trong `pixelfx` đặt `stop: 0.20 s`, `shake: 0.34 s`, `amp: 3`, `push: 3.2` — `[CẦN XÁC MINH]` giữ `0.14 s` đồng bộ đòn nặng hay dùng `0.20 s` riêng cho nhát 2)* | `Shake 3 px (0.28 s)` | `Push 3.6` (`~44 px` + nảy nhẹ `-70 px/s`).
   - **Hiệu ứng đặc biệt (Hất văng & Phá thế):** Hất lùi mọi quái thường ra xa khỏi tầm cận chiến, ngắt ngay đòn `WINDUP` của *Tù Nhân Xiềng Sắt* và *Phù Thủy Tro Tàn*, và gây `2×` điểm tích lũy choáng lên *Cai Ngục Vô Diện*.

---

## 10. Danh mục `[CẦN XÁC MINH]` cần chốt trước / trong khi code GĐ1

1. **Nâng cấp vĩnh viễn tối giản GĐ1:** GĐ1 mở sẵn cả 4 vũ khí ngay từ đầu để test combat, hay có 1 mốc thưởng giữ lại trong phiên (vd: `+10 HP tối đa` sau lần chết/thắng đầu tiên)? *(Chưa làm `cells/shop/blueprint/mutation/save` đầy đủ — thuộc GĐ2).*
2. **Phím đổi vũ khí & tương tác:** Chốt `1–4` + `Q/Tab` cho đổi vũ khí và `E` làm phím tương tác duy nhất (`[E] Châm lại đuốc` / Cổng Ra), không trùng `InputMap`.
3. **Đài lửa & hồi máu:** Đài lửa chỉ nạp `100%` Đuốc hay kèm hồi `+20 HP` một lần ở lần thắp đầu tiên?
4. **Đấu trường Elite (Khu 4):** Giữ thiết kế **không có Đài Lửa bên trong** (áp lực `40 giây` từ Đài Lửa #3 trước khi *Cai Ngục Vô Diện* hóa Cuồng Bạo) hay đặt thêm 1 đài lửa dự phòng?
5. **Số liệu cân bằng qua QA Playtest:** Toàn bộ bảng HP, sát thương, tốc độ tắt đuốc `2.5%/s`, i-frames (`0.22 s` lăn / `0.65 s` trúng đòn), và tùy chọn `hit-stop` `0.14 s` vs `0.20 s` của *Rìu Phán Xử* cần `qa` kiểm chứng cảm giác thực tế sau khi `gameplay` dựng xong.
