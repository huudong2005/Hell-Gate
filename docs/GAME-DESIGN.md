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

> **Ghi chú phạm vi nâng cấp vĩnh viễn ở GĐ1 `[ĐÃ CHỐT GĐ1]`:** Đã mở sẵn cả 4 vũ khí ngay từ đầu để người chơi đổi trực tiếp bằng phím `1–4` / `Q` / `Tab` (`game_data.gd`, `run_manager.gd`); không làm `cells / shop / blueprint / mutation / save` ở GĐ1 — toàn bộ hệ thống tiến bộ vĩnh viễn chuyển sang GĐ2 (§11–§16).

### 5.2. Thông số Nhân vật (Player)

Các thông số vật lý di chuyển kế thừa trực tiếp từ `godot/scripts/player_state_machine.gd` (đã nghiệm thu GĐ0); các thông số sinh tồn/chiến đấu GĐ1 đã được kiểm chứng thực tế qua code (`godot/scripts/run/game_data.gd`) và báo cáo QA (`docs/QA-REPORT-GD1.md`):

| Nhóm | Thông số | Giá trị | Nguồn / Ghi chú |
|---|---|---:|---|
| **Sinh tồn** | **HP tối đa** | `100 HP` | Đã chốt & kiểm chứng GĐ1 (`game_data.gd`, `QA-REPORT-GD1.md`) |
| **Sinh tồn** | Hồi máu khi châm Đài Lửa lần đầu | `+20 HP` *(1 lần/đài)* | Đã chốt & kiểm chứng GĐ1 (`BRAZIER_FIRST_LIGHT_HEAL = 20`) |
| **Di chuyển** *(GĐ0)* | Tốc độ chạy tối đa (`max_run_speed`) | `135 px/s` | `player_state_machine.gd` |
| **Di chuyển** *(GĐ0)* | Nhảy đơn (`jump_velocity`) | `-275 px/s` *(cao ~`48.5 px` ≈ `3 tile`)* | `player_state_machine.gd` (`gravity_up = 780`) |
| **Di chuyển** *(GĐ0)* | Nhảy đôi (`double_jump_velocity`) | `-250 px/s` *(tổng cao ~`88.5 px` ≈ `5.5 tile`)* | `player_state_machine.gd` (`air_jumps_max = 1`) |
| **Di chuyển** *(GĐ0)* | Coyote time / Jump buffer | `0.10 s` / `0.10 s` | `player_state_machine.gd` |
| **Lăn né** *(GĐ0)* | Tốc độ / Thời lượng / Cooldown | `260 px/s` / `0.25 s` *(~`65 px`)* / `0.45 s` | `player_state_machine.gd` |
| **Bất tử (i-frames)** | i-frames khi **Lăn né (`DODGE`)** | `0.22 s` đầu *(trong `0.25 s` lăn)* | Đã chốt GĐ1 (`PLAYER_DODGE_IFRAMES = 0.22`); không miễn rơi hố |
| **Bất tử (i-frames)** | i-frames khi **Trúng đòn (`HURT`)** | `0.65 s` | Đã chốt GĐ1 (`PLAYER_HURT_IFRAMES = 0.65`); nhấp nháy + đẩy lùi `110 px/s` trong `0.12 s` |
| **Hurtbox** | Kích thước va chạm nhận sát thương | `14 × 34 px` *(tâm chân `(0, -17)`)* | Khớp silhouette nhân vật trong `48×48` px (`PLAYER_HURTBOX_SIZE`) |

### 5.3. Bảng Phím Điều Khiển (Input Map GĐ1)

| Hành động | Action Name (`InputMap`) | Phím mặc định (GĐ0 + GĐ1) | Ghi chú |
|---|---|---|---|
| Di chuyển Trái / Phải | `move_left` / `move_right` | `A` / `D` hoặc `←` / `→` | Đã có trong `godot/project.godot` |
| Nhảy / Nhảy đôi | `jump` | `Space` / `W` / `↑` | Đã có trong `godot/project.godot` |
| Lăn né | `dodge` | `Shift` / `K` | Đã có trong `godot/project.godot` |
| Tấn công (vũ khí đang cầm) | `attack` | `J` / `Z` / `Chuột trái` | Đã có trong `godot/project.godot` |
| Chọn nhanh Vũ khí 1–4 | `weapon_1` .. `weapon_4` | `1`, `2`, `3`, `4` | Đã chốt GĐ1 (`1`: Kiếm, `2`: Nỏ, `3`: Song Đao, `4`: Rìu) |
| Đổi vũ khí xoay vòng | `weapon_next` | `Q` / `Tab` | Đã chốt GĐ1 trong `godot/project.godot` |
| Tương tác (Đốt đuốc / Qua cổng) | `interact` | `E` | Đã chốt GĐ1 (`[E] Châm lại đuốc`) |

---

## 6. Cơ chế Đuốc — Ánh sáng & Tài nguyên Sinh tồn

Đuốc là trục gameplay riêng của **Hell Gate**: người chơi phải cân bằng giữa tốc độ càn quét và việc giữ ngọn lửa sống sót.

### 6.1. Thông số Tài nguyên Đuốc

| Thông số | Giá trị | Ghi chú |
|---|---|---|
| **Khoảng giá trị** | `0% .. 100%` | Khởi đầu mỗi run tại `100%` |
| **Tốc độ tắt dần** | `2.5% / giây` | Tắt hoàn toàn từ `100%` → `0%` sau **`40 giây`** nếu không châm lại *(đã kiểm chứng GĐ1: `2.50%/s`)* |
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
- **Tái sử dụng:** Khi đã thắp sáng, Đài Lửa giữ cháy vĩnh viễn trong run đó và có thể dùng lại không giới hạn số lần để nạp Đuốc về `100%` (tránh kẹt màn khi người chơi quay lại). Lần thắp đầu tiên của mỗi đài hồi **`+20 HP`** *(đã chốt & kiểm chứng GĐ1)*.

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
| **4. Đấu Trường Cai Ngục** | `1856 .. 2368 px` (`tile 116..148`) | - Khi Player qua `x >= 1904`: cửa chấn song sắt khóa 2 đầu (`x = 1872` và `x = 2352`)<br>- Sàn phẳng rộng `512 px`, **2 bục 1-way** (`x = 1968..2032` và `x = 2208..2272`, `y = 192`) để nhảy né sóng chấn<br>- Cửa sổ chấn song lớn #6 chính giữa (`x = 2112`) | - **Elite: Cai Ngục Vô Diện** đứng chờ tại `x = 2224, y = 256`<br>- **Không đặt Đài Lửa bên trong** *(đã chốt GĐ1)*: tạo áp lực `40 giây` từ Đài Lửa #3 để hạ Elite trước khi Đuốc tắt và hắn hóa Cuồng Bạo |
| **5. Cổng Thoát Ngục** | `2368 .. 2560 px` (`tile 148..160`) | - Cửa chấn song phải mở khóa khi Elite chết<br>- Bậc thềm đá cao dẫn tới Cổng Thoát Ngục (`x = 2480, y = 256`), chiếu god ray mạnh | - Tương tác `[E]` *(hoặc chạm vùng cổng)* tại `x = 2480` → kích hoạt Màn Hình Thắng GĐ1 (`VƯỢT QUA NGỤC TỐI`) |

---

## 8. Kẻ Địch Biome 1 — "Ngục Tối" (3 Quái Thường + 1 Elite)

*(Tên gọi cố định theo `docs/COPY-GD1.md`. Chỉ số HP/sát thương/tốc độ đã chốt trong `godot/scripts/run/game_data.gd` và nghiệm thu GĐ1 tại `docs/QA-REPORT-GD1.md`).*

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
| **Kiếm Gác Ngục** (*Warden’s Rusted Blade*, `warden_blade`) | `1` | Cận chiến combo 3 nhát cân bằng *(GĐ1 cũ; bản nâng cấp 6 đòn xem **§23**)* | `14` → `16` → `26` *(Tổng `56`)* | `44 × 32 px` *(nhát 3: `54 × 36 px`)* | `0.14 s` | Nhịp mượt 3 nhịp, nhát 3 tiến bước & đẩy lùi mạnh |
| **Nỏ Xương Đen** (*Blackbone Crossbow*) | `2` | Tầm xa bắn đạn đơn | `22` / mũi tên | Tốc độ `380 px/s`, tầm `360 px`, đạn `12 × 6 px` | `0.04 s` *(chỉ target)* | Bắn xuyên không gian tối, hạ Dơi & Phù Thủy an toàn |
| **Song Đao Bóng Tối** (*Twin Shadowfangs*) | `3` | Cận chiến combo 4 nhát siêu nhanh | `8` → `8` → `10` → `18` *(Chí mạng `×1.75`)* | `30 × 24 px` *(nhát 4: `38 × 28 px`)* | `0.14 s` | Ra đòn chớp nhoáng, **Chí Mạng `×1.75`** sau lưng / sau lăn né / nhát 4 |
| **Rìu Phán Xử** (*Executioner’s Cleaver*) | `4` | Cận chiến combo 2 nhát nặng | `28` → `44` *(Tổng `72`)* | `56 × 40 px` *(nhát 2: `60 × 44 px`)* | `0.14 s` | Chém nặng tay, **Hất văng** xa & **Phá wind-up/choáng** mạnh nhất |

### 9.2. Timing Chi tiết & Tham chiếu `pixelfx`

1. **Kiếm Gác Ngục** *(tham chiếu `tools/pixelfx/src/fx/melee/sword-slash.js` & `godot/fx/sword-slash.json`; số liệu GĐ1 3 nhát bên dưới giữ nguyên làm lịch sử — thiết kế chuỗi combo **6 đòn mới** xem **§23**)*
   - **Nhát 1 (Chém chéo xuống):** `Wind-up 0.10 s` → `Active 0.08 s` → `Recovery 0.14 s` | `Hit-stop 0.05 s` | `Shake 1 px (0.08 s)` | `Push 1.2`.
   - **Nhát 2 (Chém hất lên):** `Wind-up 0.10 s` → `Active 0.08 s` → `Recovery 0.16 s` | `Hit-stop 0.06 s` | `Shake 1 px (0.10 s)` | `Push 1.4`.
   - **Nhát 3 (Chém dứt điểm — khớp phần kết `sword-slash` `pixelfx`):** `Wind-up 0.22 s` *(đã chốt GĐ1 trong `game_data.gd`; GĐ0 test đơn lẻ dùng `0.55 s`)* → `Active 0.10 s` *(FX `0.75 s`)* → `Recovery 0.24 s` | **`Hit-stop 0.14 s`** | `Shake 2 px (0.18 s)` | `Push 2.8` (`~28 px`).
   - **Cửa sổ nối combo:** Bấm `attack` trong lúc đang `Active`/`Recovery` (hạn `0.30 s` sau khi kết thúc Active) để chuyển tiếp ngay sang nhát kế mà không chờ hết Recovery.
   - **Lao người nhẹ:** Nhát 1–2 nhích `45 px/s`, Nhát 3 nhích `65 px/s` trong pha Active.

2. **Nỏ Xương Đen** *(tham chiếu `tools/pixelfx/src/fx/projectiles/arrow.js`)*
   - **Timing bắn:** `Wind-up (giương nỏ) 0.16 s` → `Active (phóng tên) 0.04 s` → `Recovery 0.20 s` | **Cooldown bắn lại: `0.55 s`** (~`1.3 phát/giây`).
   - **Hit-stop:** `0.04 s` chỉ đóng băng/nháy trắng mục tiêu trúng tên (Player không bị đứng hình để giữ nhịp né tránh tầm xa). `Shake 1 px (0.08 s)`.
   - **Đạn bay (`Projectile`):** Bắn theo hướng `facing` với tốc độ `380 px/s`, không chịu trọng lực, tầm bay `360 px`. Khi bắn trên không, Player khựng trọng lực `0.08 s` tạo cảm giác giật cò sắc nét. Không giới hạn tên *(đã chốt GĐ1)*.

3. **Song Đao Bóng Tối** *(tham chiếu `tools/pixelfx/src/fx/melee/dagger-flurry.js` & `double-slash.js`)*
   - **Nhát 1, 2, 3 (Chém liên hoàn):** mỗi nhát `Wind-up 0.05 s` → `Active 0.05 s` → `Recovery 0.07 s` | `Hit-stop 0.02 s` | `Shake 0.5 px` | `Push 0.4`. *(Khớp nhịp mỗi nhát `~0.055 s` trong `dagger-flurry.js`)*.
   - **Nhát 4 (Chém chéo kép kết combo — tham chiếu `double-slash.js`):** `Wind-up 0.12 s` → `Active 0.08 s` → `Recovery 0.18 s` | **`Hit-stop 0.14 s`** | `Shake 2 px (0.16 s)` | `Push 2.0`.
   - **Cơ chế Chí Mạng (`×1.75` sát thương):**
     - **Điều kiện 1 (Đánh lén):** Đòn đánh vào lưng mục tiêu (hướng đối nghịch `facing` của quái).
     - **Điều kiện 2 (Ảo ảnh sau lăn né):** Trong `0.60 s` sau khi kết thúc `DODGE`, đòn kế tiếp của Song Đao chắc chắn chí mạng.
     - **Điều kiện 3 (Nhát 4 kết combo):** Tự động chí mạng (`18 × 1.75 = 31` sát thương) nếu nhát 1–3 trước đó có ít nhất 1 nhát trúng địch.

4. **Rìu Phán Xử** *(tham chiếu `tools/pixelfx/src/fx/melee/heavy-cleave.js`)*
   - **Nhát 1 (Vung ngang nặng):** `Wind-up 0.26 s` → `Active 0.10 s` → `Recovery 0.22 s` | **`Hit-stop 0.14 s`** | `Shake 2.5 px (0.20 s)` | `Push 3.0` (`~32 px`).
   - **Nhát 2 (Bổ Phán Xử xuống sàn):** `Wind-up 0.36 s` → `Active 0.12 s` → `Recovery 0.34 s` | **`Hit-stop 0.14 s`** *(đã chốt đồng bộ `0.14 s` trong `game_data.gd`, giữ nguyên qua GĐ1 QA)* | `Shake 3 px (0.28 s)` | `Push 3.6` (`~44 px` + nảy nhẹ `-70 px/s`).
   - **Hiệu ứng đặc biệt (Hất văng & Phá thế):** Hất lùi mọi quái thường ra xa khỏi tầm cận chiến, ngắt ngay đòn `WINDUP` của *Tù Nhân Xiềng Sắt* và *Phù Thủy Tro Tàn*, và gây `2×` điểm tích lũy choáng lên *Cai Ngục Vô Diện*.

---

## 10. Tổng kết các Mục Đã Chốt từ GĐ1 (Đã xác minh qua Code & QA)

1. **`[ĐÃ CHỐT GĐ1]` Mở sẵn 4 vũ khí ngay từ đầu:** GĐ1 mở sẵn cả 4 vũ khí (`Kiếm Gác Ngục`, `Nỏ Xương Đen`, `Song Đao Bóng Tối`, `Rìu Phán Xử`) ngay khi bắt đầu run (`game_data.gd`). Sang GĐ2 giữ nguyên 4 vũ khí này và bổ sung vũ khí thứ 5 mở bằng Blueprint (§15).
2. **`[ĐÃ CHỐT GĐ1]` Phím đổi vũ khí & tương tác:** `1–4` (`weapon_1..weapon_4`), `Q`/`Tab` (`weapon_next`), và `E` (`interact` — `[E] Châm lại đuốc` / qua cổng), đã đồng bộ trong `godot/project.godot`.
3. **`[ĐÃ CHỐT GĐ1]` Đài lửa hồi `+20 HP`:** Lần thắp đầu tiên của mỗi Đài Lửa hồi `+20 HP` (`BRAZIER_FIRST_LIGHT_HEAL = 20`), các lần tương tác sau nạp Đuốc về `100%` (`QA-REPORT-GD1.md` xác nhận `55 -> 75/100`).
4. **`[ĐÃ CHỐT GĐ1]` Đấu trường Elite (Khu 4):** Giữ thiết kế **không có Đài Lửa bên trong** Khu 4 Biome 1 (áp lực `40 giây` từ Đài Lửa #3).
5. **`[ĐÃ CHỐT GĐ1]` Thông số cân bằng & cảm giác đánh:** HP tối đa `100 HP`, i-frames lăn né `0.22 s` / trúng đòn `0.65 s`, tốc độ tắt đuốc `2.5%/s` (`2.50%/s` đo thực tế), và **hit-stop Rìu Phán Xử chốt `0.14 s`** cho cả 2 nhát (`game_data.gd`), toàn bộ đã đạt nghiệm thu `PASS` ở `docs/QA-REPORT-GD1.md`.


---

## 11. GĐ2 — Vòng lặp Chơi Chính & Cấu trúc Run (Lõi Roguelike)

> **Phạm vi GĐ2 (khóa theo `docs/BRIEF.md` & §4):** 2 Biome (*Ngục Tối* → *Hầm Mộ Tro Tàn*), map sinh theo mẫu phòng nối nhau (kèm cửa khóa/rune & phòng bí mật), Boss cuối Biome 1, hệ thống `Cells` + `Shop` + `Blueprint đầu tiên` + `3 Mutation`, Save/Load đầy đủ, Menu chính / Pause / Settings. **Không làm Biome 3 hay tính năng ngoài `BRIEF.md`.**

### 11.1. Vòng lặp Chơi Chính (Core Loop GĐ2)

```text
[Menu Chính: TIẾP TỤC / CHƠI MỚI / CÀI ĐẶT / THOÁT]
        │  (Nạp Save Meta: Blueprint đã mở, Mutation đã mở, Run tốt nhất)
        ▼
[Bắt đầu Run — Phòng Khởi Đầu Biome 1: Ngục Tối]
  ├── Mang sẵn 4 vũ khí cơ bản (+ Vũ khí #5 nếu đã mở Blueprint)
  ├── Chọn tối đa 1 Mutation mở sẵn (nếu đã mở khóa ở Meta)
  └── HP = 100 | Đuốc = 100% | Cells mang theo = 0
        │
        ▼
[Vượt chuỗi Phòng sinh theo mẫu — Biome 1: Ngục Tối]
  ├── Đánh quái & Elite -> Nhặt Cells + tìm Ấn Ký Chìa Khóa (Rune)
  ├── Cửa Phong Ấn Rune -> Mở Phòng Bí Mật (Rương Cells + hồi Đuốc/HP)
  ├── Ghé Phòng Shop ("Người Buôn Tro Tàn") -> Tiêu Cells mua đồ trong run
  └── Bước vào Đấu Trường Boss Cuối Biome 1: "Đại Cai Ngục Malakor"
        │
        ├──► [Hết HP (0 HP) ở bất kỳ đâu]
        │         └──► Màn hình Chết ("ÁNH LỬA ĐÃ TẮT")
        │              ├── Mất toàn bộ: tiến trình run, đồ Shop, Cells chưa nộp trên người
        │              └── Giữ lại (Save Meta): Blueprint, Mutation đã mở, Settings, Kỷ lục
        │
        └──► [Hạ Boss Malakor] ──► Nhận 45 Cells + rơi Blueprint #1 (lần đầu)
                                        │
                                        ▼
                       [Trạm Nghỉ Giữa Tầng — Lò Luyện Hồn]
                         ├── Nộp Cells mở Blueprint #1 / mở Mutation vĩnh viễn
                         ├── Trang bị / đổi tối đa 3 Mutation cho nửa sau run
                         └── Tự hồi +40% HP tối đa & nạp 100% Đuốc
                                        │
                                        ▼
                       [Biome 2: Hầm Mộ Tro Tàn (The Ashen Catacombs)]
                         ├── Chuỗi phòng nối mẫu + quái mới + Elite "Thẩm Phán Tro Tàn"
                         ├── Phòng Bí Mật + Phòng Shop Biome 2
                         └── Hạ Elite & bước qua Cổng Địa Ngục GĐ2 (Thoát Run)
                                        │
                                        ▼
                       [Màn hình Thắng Run ("VƯỢT QUA CỔNG ĐỊA NGỤC")]
                         ├── Tự quy đổi Cells còn dư hoặc cho phép nộp vào Meta trước khi kết thúc
                         └── Cập nhật Kỷ lục (Run nhanh nhất, Tổng thắng) -> Chơi lại
```

### 11.2. Cấu trúc Map Sinh theo Mẫu, Cửa Khóa / Rune & Phòng Bí Mật

Mỗi run lắp ghép màn chơi từ các **Room Template** dựng sẵn (cùng quy chuẩn tile `16×16 px`, nối theo chiều ngang Trái → Phải có phân nhánh lên/xuống nhỏ) để mỗi run đổi bố cục mà vẫn đảm bảo nhảy tới được và không kẹt đường:

| Thành phần Map | Biome 1: *Ngục Tối* | Biome 2: *Hầm Mộ Tro Tàn* | Quy tắc sinh & Gameplay `[CẦN XÁC MINH]` |
|---|---|---|---|
| **Phòng Khởi Đầu (`StartRoom`)** | 1 phòng cố định | 1 phòng cố định (kèm Trạm Nghỉ / Lò Luyện Hồn ở lối vào) | Có Đài Lửa #1 đốt sẵn, khu vực an toàn |
| **Phòng Chiến Đấu (`CombatRoom`)** | Chọn ngẫu nhiên `3` từ `5–6` mẫu | Chọn ngẫu nhiên `3–4` từ `5–6` mẫu | Mỗi phòng có `1` Đài Lửa (hoặc cách 1 phòng mới có 1 Đài Lửa ở Biome 2) |
| **Phòng Elite (`EliteRoom`)** | `1` phòng (rơi *Ấn Ký Mở Khóa*) | `1` phòng (khóa Cổng Thoát cuối Biome 2) | Cửa 2 đầu đóng lại khi vào giao chiến; hạ Elite mở khóa cổng và thưởng Cells |
| **Cửa Khóa / Rune (`RuneDoor`)** | `1` cửa phong ấn nằm ở nhánh phụ | `1` cửa phong ấn nằm ở nhánh phụ | Cần **Ấn Ký Lửa Ngục** (*Hellfire Sigil*, nhặt tại phòng Elite hoặc bệ ẩn trong Biome 1; mở khóa xong giữ suốt run) |
| **Phòng Bí Mật (`SecretRoom`)** | `1` phòng sau tường nứt / `RuneDoor` | `1` phòng sau tường nứt / `RuneDoor` | Chứa **Rương Tro Tàn** (`15–25 Cells`) + 1 Đài Lửa hồi `100% Đuốc` & `+20 HP` |
| **Phòng Shop (`ShopRoom`)** | `1` phòng trước Boss Arena | `1` phòng trước Phòng Elite cuối | Vùng an toàn không quái, có NPC *Người Buôn Tro Tàn* + 1 Đài Lửa miễn phí |
| **Phòng Boss / Cổng Ra** | Đấu trường Boss *Đại Cai Ngục Malakor* | Cổng Thoát GĐ2 (mở sau khi hạ Elite Biome 2) | Kết thúc Biome 1 chuyển sang Trạm Nghỉ; kết thúc Biome 2 hoàn thành run GĐ2 |

---

## 12. Boss Cuối Biome 1 — *Đại Cai Ngục Malakor* (*Malakor, The Undying Gaoler*)

### 12.1. Thông số Tổng quan & Đấu trường Boss

| Thuộc tính | Giá trị `[CẦN XÁC MINH]` | Ghi chú thiết kế |
|---|---|---|
| **HP tối đa** | `650 HP` | Thanh máu Boss lớn cố định ở đáy HUD, hiện vạch chia pha tại **`65%`** (`422 HP`) và **`30%`** (`195 HP`) |
| **Kích thước đấu trường** | Rộng `576 px` (`36 tiles`), có `2` bục 1-way (`y = 192 px`) | Khóa 2 đầu khi Player bước vào vùng Boss (`x_arena`) |
| **Đài Lửa trong Đấu trường** | `2` Đài Lửa đặt ở rìa Trái & Phải *(bắt đầu ở trạng thái tắt hoặc tự tắt mỗi lần Boss chuyển pha)* | Người chơi chủ động chạy ra rìa châm lại đuốc giữa các nhịp nghỉ của Boss (không hồi HP thêm sau lần thắp đầu tiên của mỗi đài) |
| **Kháng choáng (Poise)** | Ngưỡng `3` điểm Poise (`Rìu Phán Xử` = `1` điểm, nhát kết combo = `1` điểm) | Đủ `3` điểm làm Boss khựng `0.45 s` (không ngắt đòn khi đang chuyển pha) |
| **Tương tác Ánh sáng Đuốc** | - Đuốc `50–100%`: Boss nhận **`+15%`** sát thương trong bán kính `112 px`<br>- Đuốc `0%`: Boss gây **`+20%`** sát thương và rút ngắn `15%` thời gian `Wind-up` | Thưởng cho người chơi biết kiểm soát 2 Đài Lửa rìa đấu trường |
| **Phần thưởng khi hạ** | **`45 Cells`** + **`100%` rơi Blueprint #1** (lần đầu tiên) | Mở Cổng chuyển sang Trạm Nghỉ → Biome 2 |

### 12.2. Thiết kế 3 Pha & Pattern (Wind-up / Active / Recovery)

| Pha & Điều kiện | Pattern | Timing (`Wind-up` / `Active` / `Recovery`) | Sát thương & Hitbox `[CẦN XÁC MINH]` | Cách né / Cửa sổ phản công |
|---|---|---|---|---|
| **Pha 1 (`100% .. 66%` HP)**<br>*Xiềng Xích Áp Chế* | **1A. Quét Xiềng Tầm Trung** (`CHAIN_SWEEP`, tầm `<= 96 px`) | `W: 0.55 s` → `A: 0.16 s` → `R: 0.55 s` | `22 HP`, hitbox ngang `96 × 34 px` phía trước | Lăn né xuyên qua lưng Boss trong `0.22 s` i-frames hoặc nhảy lùi; chém `2–3` nhát lúc `Recovery` |
| **Pha 1** | **1B. Giậm Sàn Nảy Gai** (`GROUND_SLAM`, tầm `<= 64 px`) | `W: 0.60 s` → `A: 0.15 s` → `R: 0.60 s` | Đòn giậm `26 HP` (`56 × 40 px`) + **2 sóng chấn động** sát sàn 2 phía (`16 HP`, `170 px/s`, cao `14 px`) | Nhảy đơn / nhảy lên bục 1-way né sóng sàn, đáp xuống sau lưng Boss phản công |
| **Pha 1** | **1C. Ném Móc Xích** (`HOOK_THROW`, tầm `120–260 px`, CD `4.0 s`) | `W: 0.50 s` *(tia ngắm đỏ)* → `A: 0.25 s` → `R: 0.50 s` | Móc bay ngang `280 px/s` (`14 × 10 px`), gây `18 HP` và kéo Player lại `64 px` nếu trúng | Ngồi/nhảy qua hoặc lăn né theo tia ngắm đỏ báo trước |
| **Chuyển Pha 1 → 2 (`<= 65%` HP)** | **Gầm Rú Dập Lửa** | Bất tử `1.0 s` (`W: 0.60 s` → `A: 0.40 s`) | Đẩy lùi bán kính `120 px` *(không gây dmg hoặc `10 HP` nếu đứng sát — cảnh báo vòng tròn trước `0.60 s`)*; **dập tắt cả 2 Đài Lửa đấu trường** | Lui ra rìa, chuẩn bị châm lại Đài Lửa khi có cơ hội |
| **Pha 2 (`65% .. 31%` HP)**<br>*Ngọn Đuốc Huyết Tế* | *(Giữ 1A/1B/1C với CD giảm `15%`)* + **2A. Lao Búa Rực Lửa** (`FIERY_DASH`, CD `4.5 s`) | `W: 0.55 s` → `A: 0.50 s` → `R: 0.55 s` *(choáng `0.75 s` nếu đâm tường)* | Lao ngang `260 px/s`, va chạm `22 HP`; để lại **3 vệt tàn lửa** trên sàn tồn tại `2.0 s` (`8 HP` khi chạm) | Nhảy lên bục 1-way tránh đường lao & né vệt tàn lửa; dụ Boss đâm tường để lấy `0.75 s` choáng |
| **Pha 2** | **2B. Triệu Hồi Tàn Hồn** (`EMBER_VOLLEY`, CD `6.0 s`) | `W: 0.65 s` → `A: 0.20 s` → `R: 0.45 s` | Bắn `4` cầu tàn lửa vòng cung; điểm rơi hiện vòng báo đỏ `0.55 s` trước khi nổ (`18 HP`, bán kính `22 px`) | Vừa di chuyển né vòng báo đỏ trên sàn vừa chạy ra rìa châm lại Đài Lửa |
| **Chuyển Pha 2 → 3 (`<= 30%` HP)** | **Phá Giáp Huyết Nguyệt** | Bất tử `1.2 s` | Sóng xung kích đẩy lùi toàn đấu trường (`0` dmg nếu đứng trên bục 1-way); **dập tắt 2 Đài Lửa lần nữa** | Nhảy lên bục 1-way, kiểm tra HP/Đuốc cho pha nước rút |
| **Pha 3 (`30% .. 0%` HP)**<br>*Huyết Nguyệt Phán Xử* | **3A. Song Bổ & Sóng Kép** *(nâng cấp 1A + 1B)* | `Wind-up` toàn bộ đòn rút `15%` *(tối thiểu `>= 0.40 s`)* | *Quét Xiềng* (`22 HP`) nối liền *Giậm Sàn* (`26 HP` + sóng sàn `200 px/s` gây `18 HP`) | Không tham đánh sau nhát Quét 1; nhảy né xong đợt Giậm mới vào xả combo |
| **Pha 3** | **3B. Xích Địa Ngục Từ Trần** (`CEILING_CHAINS`, CD `5.5 s`) | `W: 0.70 s` → cảnh báo `0.65 s` → `A: 0.25 s` → `R: 0.50 s` | `3` cột tia sáng dọc trên sàn -> xích đâm từ trần xuống (`24 HP`, rộng `20 px`/cột) | Di chuyển vào khoảng trống giữa 3 cột sáng hoặc leo bục 1-way tránh góc hẹp |

---

## 13. Biome 2 — *Hầm Mộ Tro Tàn* (*The Ashen Catacombs*)

### 13.1. Chủ đề, Palette & Tileset

- **Chủ đề & Bối cảnh:** Khu hầm mộ đá sâu bên dưới Ngục Tối, nơi chôn xác các cai ngục và dị giáo bị thiêu rụi trong tro tàn.
- **Palette Biome 2 (tiếp nối GĐ0/GĐ1):**
  - **Nền đá & bóng tối tro tím:** Vực Sâu `#0a0812`, Đá Hầm Mộ `#181523`, Đá Trung `#292438`, Viền Sáng Lạnh `#4c4363`, Sương Tro `#6d6385`, `CanvasModulate` `#38314d`.
  - **Điểm sáng nóng tương phản:** Lửa Than Hồng / Đuốc `#ff8a2a` & `#ffc23d`, Hồn Ma Xanh Ngọc `#1aa89e` & `#5ef2d6`, Máu Sẫm `#9e1b24`, God Ray Trăng Tím Nhạt `#b2a6ff`.
- **Tileset & Đặc trưng Môi trường:**
  - Gạch đá khắc phù điêu xương, cột đá nứt, quan tài đá, bục xương 1-way (`row` cao độ tương đồng Biome 1 để tái sử dụng vật lý nhảy đơn/nhảy đôi), cửa sổ vòm gothic đổ nát hắt god ray.
  - **Đài Lửa:** Đặt thưa hơn nhẹ so với Biome 1 (cách nhau `1–1.5` phòng) để tăng giá trị của *Dầu Đuốc* trong Shop và Mutation *Ngọn Lửa Không Tắt*.
- **Lối ra Biome 2:** Sau phòng Elite cuối (*Thẩm Phán Tro Tàn*), cửa phong ấn mở dẫn tới **Cổng Địa Ngục GĐ2** (tương tác `[E]` hoàn thành run GĐ2).

### 13.2. Kẻ địch Biome 2 (3 Quái Mới + 1 Elite Mới)

*(Tất cả chỉ số khởi điểm GĐ2 bên dưới gắn nhãn `[CẦN XÁC MINH]` qua QA playtest GĐ2).*

| Tên kẻ địch | Vai trò | HP | Tốc độ (Thường / Đuốc `0%`) | Sát thương (Thường / Đuốc `0%`) | Tầm phát hiện | Tầm tấn công | Điểm yếu Ánh sáng (Đuốc `50–100%`) |
|---|---|---|---|---|---|---|---|
| **Bộ Xương Cầm Giáo** (*Crypt Spearman*) | Cận chiến tầm trung | `60` | Tuần `44` / Truy `78` (`94` px/s) | Đâm giáo `18` (`23` HP) | `170 px` (`220 px`) | Đâm `48 px` | Nhận `+25%` dmg; `WINDUP` chậm `0.45 s → 0.55 s` |
| **Hồn Ma Lồng Đèn** (*Lantern Wraith*) | Bay lơ lửng / Bắn kép | `42` | Bay `65` (`78` px/s) · Đạn `140 px/s` | Đạn `16` (`20` HP) · Chạm `12` | `220 px` (`285 px`) | Bắn `180 px` *(giữ cự ly `90–140 px`)* | Nhận `+25%` dmg; tốc độ đạn `-15%`; tụ phép `0.60 s → 0.72 s` |
| **Kẻ Đập Chuông Nguyền** (*Cursed Bell-Bearer*) | Quái nặng / Sóng âm | `85` | Tuần `36` / Truy `52` (`62` px/s) | Nện `24` (`30`) · Sóng âm `14` (`18`) | `160 px` (`210 px`) | Nện `46 px` · Sóng `72 px` | Nhận `+25%` dmg; `WINDUP` chậm `0.65 s → 0.78 s` |
| **Thẩm Phán Tro Tàn** (*The Ashen Inquisitor*) | **Elite Biome 2** | `360` | Thường `58` / Cuồng Bạo `82 px/s` | Chém 1 `22` · Chém 2 `26` · Ám kích `24` · Tàn hỏa `18` | Cả đấu trường | Cận `64 px` · Dịch chuyển `100–200 px` | Nhận `+20%` dmg; không vào Cuồng Bạo sớm khi Đuốc `50–100%` (chỉ Cuồng Bạo khi `HP < 45%` hoặc Đuốc `0%`) |

### 13.3. Hành vi Chi tiết Quái & Elite Biome 2

1. **Bộ Xương Cầm Giáo (`Crypt Spearman`)**
   - **`PATROL / CHASE`:** Tuần tra `44 px/s` (không tự rơi vực); thấy Player trong `170 px` thì áp sát tới khoảng `44–56 px`.
   - **`WINDUP` (`0.45 s`):** Hạ thấp thân, kéo mũi giáo sắt ra sau, lóe đỏ đầu mũi giáo.
   - **`LUNGE_THRUST` (`0.14 s` active + `0.50 s` recovery):** Lao thẳng về trước `24 px`, tạo hitbox dài `46 × 18 px` phía trước. Nếu Player áp sát `< 20 px`, có xu hướng nhảy lùi `32 px` sau khi kết thúc recovery.
   - **`STAGGER`:** Giật lùi bởi đòn kết combo hoặc *Rìu Phán Xử*.

2. **Hồn Ma Lồng Đèn (`Lantern Wraith`)**
   - **`HOVER_DRIFT`:** Bay xuyên bục 1-way, giữ khoảng cách chéo phía trên Player (`lệch ngang 90–140 px, cao hơn 32–56 px`).
   - **`CAST_WINDUP` (`0.60 s`):** Lồng đèn bùng sáng xanh ngọc-đỏ, hiện 2 tia ngắm tách góc `±14°`.
   - **`DOUBLE_SHOT` (`0.10 s` + `1.35 s` cooldown):** Bắn đồng thời **2 cầu linh hỏa** (`hitbox 10 × 10 px`, tốc độ `140 px/s`, bay tối đa `260 px`).
   - **`PHASE_DRIFT` (`0.80 s`):** Lướt đổi vị trí sang phía bên kia Player nếu Player áp sát `< 48 px`. Bị ngắt `CAST_WINDUP` nếu trúng đòn bất kỳ (kể cả *Nỏ Xương Đen*).

3. **Kẻ Đập Chuông Nguyền (`Cursed Bell-Bearer`)**
   - **`ADVANCE`:** Bước nặng chậm rãi (`52 px/s`), **kháng choáng với nhát thường** của *Song Đao* / *Kiếm* nhát 1–2 (chỉ khựng bởi đòn kết combo, *Rìu Phán Xử*, hoặc bị đánh sau lưng).
   - **`BELL_SLAM` (`Wind-up 0.65 s` → `Active 0.18 s` → `Recovery 0.65 s`):** Vác chuông đồng quá đầu rồi nện mạnh xuống nền (`hitbox 48 × 36 px`, gây `24 HP`), đồng thời phát ra **sóng âm tầm ngắn** lan 2 bên sàn (`72 px`, cao `16 px`, gây `14 HP`) — buộc Player nhảy qua hoặc lăn né qua lưng trong `Recovery`.

4. **Elite Biome 2: Thẩm Phán Tro Tàn (`The Ashen Inquisitor`)**
   - **Kháng choáng (Poise):** Ngưỡng `2` điểm Poise (tương tự *Cai Ngục Vô Diện*).
   - **Pattern A — Song Trảm Lưỡi Hái (`CLEAVE_COMBO`, tầm `<= 64 px`):**
     - Nhát 1: `Wind-up 0.48 s` → `Active 0.12 s` (`22 HP`, hitbox `60 × 34 px`).
     - Nối nhát 2 ngay sau `0.30 s` `Wind-up` → `Active 0.14 s` (`26 HP`, nhích tới `20 px`) → `Recovery 0.65 s`.
   - **Pattern B — Bước Tro Ám Kích (`SHADOW_STEP`, tầm `100 .. 200 px`, cooldown `4.0 s`):**
     - `Wind-up (0.55 s)`: Khoác áo choàng, tan biến thành đám tro.
     - `Teleport`: Xuất hiện phía sau lưng Player cách `42 px` (quay mặt vào Player) → `Wind-up ngắn 0.35 s` (lóe tia lửa cảnh báo) → `Active 0.12 s` chém xuống `24 HP` → `Recovery 0.55 s`.
   - **Pattern C — Mưa Tàn Hỏa (`ASH_RAIN`, chỉ dùng khi Cuồng Bạo: `HP < 45%` hoặc `Đuốc == 0%`, cooldown `5.0 s`):**
     - Giơ lưỡi hái lên trời (`0.50 s`), bắn `3` cầu tàn hỏa rơi xuống 3 vị trí báo vòng đỏ trước `0.55 s` (`18 HP`/cầu).

---

## 14. Kinh tế Cells & Hệ thống Shop

### 14.1. Quy tắc Rơi, Nhặt & Mất Cells

- **Cách nhặt:** Khi quái thường, Elite, Boss chết hoặc khi mở Rương Phòng Bí Mật, **Hạt Hồn Lam (*Cells*)** văng ra trên sàn. Khi Player bước vào bán kính hút **`48 px`**, hạt tự bay vào người và cộng ngay vào bộ đếm `Cells` trên HUD.
- **Số lượng Cells rơi theo nguồn (`[CẦN XÁC MINH]` qua playtest GĐ2):**

| Nguồn rơi Cells | Số lượng rơi | Trung bình / nguồn | Ghi chú |
|---|---:|---:|---|
| Quái thường Biome 1 (*Tù Nhân*, *Dơi*, *Phù Thủy*) | `2 .. 4` | `3 Cells` | Tổng Biome 1 (~12 quái thường) ≈ `36 Cells` |
| Elite Biome 1 (*Cai Ngục Vô Diện*) | `15 .. 20` | `18 Cells` | Rơi 1 lần khi hạ |
| Boss Biome 1 (*Đại Cai Ngục Malakor*) | `45` | `45 Cells` | Cộng thêm `15–25 Cells` nếu mở Phòng Bí Mật Biome 1 |
| Quái thường Biome 2 (*Xương Giáo*, *Hồn Ma*, *Đập Chuông*) | `4 .. 7` | `5 Cells` | Tổng Biome 2 (~12–14 quái) ≈ `65 Cells` |
| Elite Biome 2 (*Thẩm Phán Tro Tàn*) | `22 .. 28` | `25 Cells` | Rơi trước Cổng Thoát Biome 2 |
| Rương Phòng Bí Mật | `15 .. 25` | `20 Cells` | Mỗi Biome có `1` Phòng Bí Mật |

- **Ước lượng kinh tế 1 Run:**
  - Hết Biome 1 + Boss (chưa tính bí mật): **`~85–105 Cells`** (có bí mật: **`~105–125 Cells`**).
  - Hết cả Biome 2: tổng tích lũy **`~180–245 Cells`** / run thắng.
- **Quy tắc Mất / Giữ Cells (rủi ro roguelike):**
  - `Cells` nhặt trong màn là **Cells trên người (chưa nộp)**.
  - **Chết giữa run = mất toàn bộ Cells chưa tiêu/chưa nộp** (không giữ lại qua cái chết — tạo áp lực quyết định mua đồ Shop để sống sót hay để dành nộp vào Lò Luyện Hồn!).
  - Người chơi tiêu/nộp `Cells` tại **Shop trong run** (nâng sức mạnh tức thời trong run) hoặc tại **Lò Luyện Hồn** (*Soul Forge* — ở Trạm Nghỉ sau Boss Biome 1 và tại Trạm Kết Thúc Run khi thắng Biome 2) để **mở Blueprint & Mutation vĩnh viễn**.

### 14.2. Shop Trong Run — *Người Buôn Tro Tàn* (*Ashen Merchant*)

Mỗi Biome có **1 Phòng Shop an toàn** (có sẵn `1` Đài Lửa miễn phí). Người chơi bấm `[E]` mở giao diện Shop (tạm dừng quái/thời gian tắt đuốc trong lúc mua), chọn vật phẩm bằng phím/chuột. Danh sách cố định/xoay vòng từ 5 món sau (`[CẦN XÁC MINH]`):

| # | Vật phẩm Shop | Hiệu ứng trong Run | Giá Cells | Giới hạn mua |
|---|---|---|---:|---|
| **1** | **Bình Máu Nhỏ** (*Crimson Vial*) | Hồi ngay **`+40 HP`** (không vượt quá Max HP) | `20` | `1` lần / Shop |
| **2** | **Dầu Đuốc Vĩnh Cửu** (*Sacred Oil*) | Nạp **`100%` Đuốc** ngay + giảm **`-25%`** tốc độ tắt đuốc (`2.5%/s → 1.875%/s`) suốt run hiện tại | `25` | `1` lần / run |
| **3** | **Bùa Sinh Mệnh** (*Vitality Charm*) | Tăng **`+25 HP tối đa`** và hồi ngay `25 HP` suốt run hiện tại | `30` | `1` lần / Shop |
| **4** | **Đá Mài Hồn** (*Soul Whetstone*) | Tăng **`+15%` sát thương** cho mọi vũ khí trong run hiện tại *(cộng dồn tối đa 2 lần = `+30%`)* | `35` | `1` lần / Shop *(tối đa 2/run)* |
| **5** | **Bình Máu Đầy** (*Elixir of Ember*) | Hồi đầy **`100% HP`** *(chỉ bán ở Shop Biome 2)* | `40` | `1` lần / run |

---

## 15. Blueprint Đầu Tiên & 3 Mutation

### 15.1. Blueprint Đầu Tiên — Vũ khí #5: *Đại Kiếm Lửa Ngục* (*Hellfire Greatsword*)

- **Điều kiện nhận Blueprint:** Rơi chắc chắn **`100%`** ở lần đầu tiên hạ **Boss Biome 1 (*Đại Cai Ngục Malakor*)** (hoặc trong Phòng Bí Mật Biome 2 nếu lỡ bỏ qua). Khi nhặt Blueprint trong run, trạng thái "đã tìm thấy công thức" được ghi nhận ngay để mang tới Lò Luyện Hồn; nếu chết trước khi tới Lò Luyện Hồn vẫn giữ trạng thái đã nhặt công thức hay phải nhặt lại `[CẦN XÁC MINH]` *(đề xuất: **giữ trạng thái đã tìm thấy Blueprint** khi Boss rơi để tránh ức chế nếu chết ngay sau Boss, chỉ mất Cells chưa nộp)*.
- **Chi phí mở khóa vĩnh viễn tại Lò Luyện Hồn:** **`60 Cells`** *(cho phép **góp từng phần**, ví dụ run 1 góp `35 Cells`, run 2 góp `25 Cells` còn lại là mở vĩnh viễn)*.
- **Sau khi mở khóa:** Giữ **vĩnh viễn qua mọi run**, xuất hiện ngay trong kho vũ khí khởi đầu (gắn phím `5` hoặc chọn trong bộ vũ khí mang theo).
- **Thông số chiến đấu (`[CẦN XÁC MINH]`):**

| Thuộc tính | Giá trị | Ghi chú cảm giác tay & Synergy Đuốc |
|---|---|---|
| **Kiểu đánh** | Cận chiến combo **2 nhát** cự kiếm quét vòng cung cực rộng | Nhịp nặng nhưng tầm bao phủ rộng nhất game, bổ trợ cho *Rìu Phán Xử* |
| **Nhát 1 (Quét ngang lửa đen)** | `32 dmg` · `W: 0.24 s` / `A: 0.10 s` / `R: 0.22 s` · `Hitbox 64 × 38 px` · `Hit-stop 0.10 s` · `Shake 2 px` | Hất nhẹ `22 px`, chém trúng nhiều mục tiêu cùng lúc |
| **Nhát 2 (Chém Xé Tro Ngục)** | `48 dmg` · `W: 0.34 s` / `A: 0.12 s` / `R: 0.30 s` · `Hitbox 68 × 44 px` · `Hit-stop 0.14 s` · `Shake 3 px` | Gây **Thiêu Đốt (`4 dmg/s` trong `3.0 s`)**; kẻ địch đang cháy tự phát sáng nhẹ và nhận hiệu ứng **Chói Sáng (`+25%` dmg từ Player)** trong `2.0 s` kể cả khi Đuốc ở mức `1–49%` |

### 15.2. 3 Mutation (Đột Biến Bị Động)

- **Quy tắc mở khóa & trang bị:**
  - Mỗi Mutation cần **mở khóa vĩnh viễn 1 lần bằng Cells** tại Lò Luyện Hồn (có thể góp từng phần).
  - Sau khi đã mở khóa, ở mỗi run người chơi được trang bị **miễn phí tối đa `3` Mutation**: trang bị tối đa `1` Mutation ở Phòng Khởi Đầu Biome 1 (nếu đã mở), và trang bị thêm / đổi tại **Trạm Nghỉ giữa Biome 1 → Biome 2** (tổng tối đa `3` ô Mutation đang kích hoạt trong 1 run).
  - Khi chết, các ô Mutation đang gắn trong run được dọn trống cho run mới, nhưng **trạng thái đã mở khóa vĩnh viễn vẫn giữ nguyên**.

| # | Tên Mutation | Giá mở khóa vĩnh viễn `[CẦN XÁC MINH]` | Hiệu ứng Gameplay cụ thể trong Run `[CẦN XÁC MINH]` | Lối chơi / Synergy |
|---|---|---:|---|---|
| **1** | **Ngọn Lửa Không Tắt** (*Unquenchable Ember*) | `35 Cells` | - Giảm **`-30%`** tốc độ tắt đuốc (`2.5%/s → 1.75%/s`, cộng dồn nhân với *Dầu Đuốc*).<br>- Mỗi lần hạ quái thường bằng cận chiến hồi **`+4%` nhiên liệu Đuốc** (hạ Elite/Boss hồi **`+20%`**). | Hợp lối chơi càn lướt hổ báo, giữ trạng thái Đuốc Sáng Mạnh (`50–100%`) lâu hơn giữa các Đài Lửa |
| **2** | **Huyết Tế Bóng Tối** (*Bloodlust Pact*) | `40 Cells` | - Khi tung **Chí Mạng** hoặc **hạ kẻ địch trong vòng `2.0 s` sau `DODGE`**, hồi **`+4 HP`** *(hồi tối đa `1` lần mỗi `1.5 s`)* và nhận **`+15%` tốc độ chạy** trong `2.0 s`. | Hợp *Song Đao Bóng Tối* & lối chơi né-áp sát hồi phục bền bỉ qua Biome 2 |
| **3** | **Phản Đòn Tro Tàn** (*Ashen Retaliation*) | `45 Cells` | - Khi **lăn né (`DODGE`) trúng đòn đánh/đạn của địch trong khung i-frames (`0.22 s`)** ("né chuẩn"), kích nổ vòng tro lửa quanh Player (bán kính `44 px`, gây `18 dmg` + choáng quái thường `0.40 s`), và **đòn đánh kế tiếp trong `1.5 s` gây `+35%` sát thương** *(cooldown `3.0 s`)*. | Thưởng kỹ năng né chuẩn trước Boss *Malakor* và Elite *Thẩm Phán Tro Tàn* |

---

## 16. Quy tắc Save / Load & Giao diện Hệ thống (GĐ2)

### 16.1. Bảng Phân tách Dữ liệu Save Meta vs Run State

| Nhóm dữ liệu | Lưu trữ trong Save (`user://hell_gate_save.json`)? | Khi chết / Kết thúc Run | Chi tiết trường dữ liệu |
|---|---|---|---|
| **Tiến bộ Meta Vĩnh viễn** | **CÓ (tự động lưu)** | **GIỮ LẠI** | - `blueprints`: trạng thái tìm thấy, số Cells đã góp, `unlocked: bool` (`hellfire_greatsword`)<br>- `mutations_unlocked`: danh sách ID Mutation đã mở + số Cells đang góp<br>- `best_run`: `victories`, `deaths`, `best_clear_time`, `total_kills`, `furthest_biome` (`1` hoặc `2`) |
| **Cài đặt (`Settings`)** | **CÓ (tự động lưu)** | **GIỮ LẠI** | - `fullscreen: bool`, `master_volume: float`, `sfx_volume: float`, `music_volume: float`, `show_damage_numbers: bool`, `screen_shake_scale: float` |
| **Tiến trình Run Hiện Tại** | **KHÔNG** *(hoặc xóa ngay khi chết / thoát hẳn — `[CẦN XÁC MINH]`)* | **MẤT HẾT KHI CHẾT** | - `player_hp`, `max_hp` tạm thời, `torch_fuel`, `carried_cells` (Cells chưa nộp), `shop_upgrades` (*Dầu Đuốc*, *Đá Mài*, *Bùa Sinh Mệnh*), `active_mutations`, `has_rune`, vị trí phòng & trạng thái quái/Đài Lửa |

### 16.2. Giao diện Hệ thống GĐ2 (Menu Chính, Pause, Settings, Lò Luyện Hồn)

- **Menu Chính (`MainMenu.tscn`):** Thêm mục **Thống kê / Tiến bộ Meta** (hiển thị số lần thắng/chết, thời gian nhanh nhất, Blueprint/Mutation đã mở), nút **CÀI ĐẶT** (`Settings`), **BƯỚC VÀO NGỤC** (`Play`), **THOÁT**.
- **Menu Tạm Dừng (`PauseMenu`, phím `Esc`):** Tạm dừng vật lý, timer run và tốc độ tắt đuốc; gồm các nút: **TIẾP TỤC** (`Resume`), **CÀI ĐẶT** (`Settings`), **CHƠI LẠI RUN MỚI** (`Restart Run`), **VỀ MENU CHÍNH** (`Main Menu` — cảnh báo rõ nếu bỏ giữa run sẽ mất tiến trình run & Cells chưa nộp).
- **Bảng Shop & Lò Luyện Hồn:** Tương tác bằng `[E]`, tạm dừng đếm ngược Đuốc khi mở bảng để người chơi đọc mô tả & so sánh chỉ số thoải mái.

---

## 17. Danh mục `[CẦN XÁC MINH]` cho GĐ2 & Ràng buộc Phạm vi

### 17.1. Ràng buộc Phạm vi Tuyệt đối
- **Không làm Biome 3** ở GĐ2 (thuộc GĐ3 theo `docs/Hell-Gate-Game-Plan.md`).
- **Không thêm tính năng ngoài `docs/BRIEF.md`** (không multiplayer, không thêm cây kỹ năng phức tạp ngoài 1 Blueprint + 3 Mutation + Shop, không thêm loại tiền tệ thứ hai ngoài `Cells`).
- **Không lấy asset từ game khác:** Toàn bộ sprite/tileset Biome 2, Boss *Malakor*, Vũ khí #5 và UI GĐ2 phải tự dựng hoặc xuất từ `pixelfx` (MIT).

### 17.2. Danh sách Mục `[CẦN XÁC MINH]` cần QA Playtest & Chủ Dự án Chốt ở GĐ2

1. **Độ dài map sinh theo mẫu:** Số lượng phòng chiến đấu mỗi Biome (`3` phòng ở Biome 1, `3–4` phòng ở Biome 2) có tạo nhịp `6–12 phút`/run hợp lý hay cần chỉnh `2–3` phòng?
2. **Cân bằng Boss *Malakor* (`650 HP`):** Ngưỡng chuyển pha `65%` / `30%`, việc Boss dập tắt 2 Đài Lửa mỗi lần chuyển pha, và lượng `Cells` rơi (`45 Cells`) cần playtest thực tế xem có quá gắt với người chơi mới không.
3. **Kinh tế Cells & Giá Shop / Blueprint / Mutation:** Tổng thu `~85–105 Cells` hết Biome 1 và giá Blueprint #1 (`60 Cells`, góp từng phần) / Mutation (`35–45 Cells`) / Shop (`20–40 Cells`) cần QA đo thực tế qua `3–5` run thử.
4. **Quy tắc giữ công thức Blueprint khi chết:** Chốt giữ trạng thái "đã nhặt công thức" ngay khi Boss rơi Blueprint (chỉ mất Cells chưa nộp), hay bắt buộc phải sống tới Lò Luyện Hồn mới giữ được công thức.
5. **Save giữa run khi thoát game (`Alt+F4` / Quit):** Chốt **chỉ lưu Meta** (thoát giữa chừng = mất run như chết) hay lưu checkpoint đầu mỗi Biome.
6. **Cân bằng quái Biome 2 & 3 Mutation:** Toàn bộ HP, sát thương, cooldown của *Bộ Xương Cầm Giáo*, *Hồn Ma Lồng Đèn*, *Kẻ Đập Chuông Nguyền*, Elite *Thẩm Phán Tro Tàn*, *Đại Kiếm Lửa Ngục*, và 3 Mutation cần QA playtest GĐ2 kiểm chứng.

---

## 18. GĐ3 — Vòng lặp Chơi Chính 3-Biome & Tái Cân Bằng Đuốc

> **Phạm vi GĐ3 (theo `docs/BRIEF.md` & `docs/Hell-Gate-Game-Plan.md`):** Hoàn chỉnh cấu trúc **3 Biome liên tiếp** (*Ngục Tối* → *Hầm Mộ Tro Tàn* → *Thánh Điện Lò Ngục*), bổ sung **Boss cuối toàn run (Boss 2)** tại Biome 3, **tái cân bằng tốc độ hao Đuốc & mật độ Đài Lửa** dựa trên benchmark QA GĐ2, và **Art Bible** chuẩn hóa cho Art Pass vẽ tay trong Pixelorama. Giữ nguyên ràng buộc `BRIEF.md`: không thêm tiền tệ ngoài `Cells`, không thêm multiplayer hay cây kỹ năng phức tạp ngoài khung shop/blueprint/mutation hiện có.

### 18.1. Vòng lặp Chơi Chính 3-Biome Run (Core Loop GĐ3)

```text
[Menu Chính: TIẾP TỤC / CHƠI MỚI / CÀI ĐẶT / THOÁT]
        │  (Nạp Save Meta: Blueprint, Mutation, Best Run, Settings)
        ▼
[Biome 1: Ngục Tối] ──► [Boss 1: Đại Cai Ngục Malakor] ──► [Trạm Nghỉ 1: Lò Luyện Hồn]
        │                                                       │ (Hồi +40% Max HP, 100% Đuốc,
        │                                                       │  Nộp Cells, Chọn tối đa 3 Mutation)
        │                                                       ▼
        │                                      [Biome 2: Hầm Mộ Tro Tàn]
        │                                        ├── Chuỗi phòng + Shop + Secret + RuneDoor
        │                                        └── [Elite: Thẩm Phán Tro Tàn] -> Cổng Xuống Tầng 3
        │                                                       │
        │                                                       ▼
        │                                      [Trạm Nghỉ 2: Lò Luyện Hồn Sâu]
        │                                        ├── Nộp Cells trước chặng cuối (tránh mất trắng ở Biome 3)
        │                                        ├── Đổi tối đa 3 Mutation, hồi +40% Max HP, 100% Đuốc
        │                                        ▼
        │                                      [Biome 3: Thánh Điện Lò Ngục (The Infernal Sanctum)]
        │                                        ├── Chuỗi phòng + Sàn Lưới Than + Shop + Secret + RuneDoor
        │                                        ├── [Elite: Kẻ Gác Cổng Hắc Diện] -> Mở ấn vào Điện Thờ
        │                                        └── [BOSS CUỐI: Vua Nguyền Azrael] -> Mở Cổng Địa Ngục
        │
        ├──► [Hết HP (0 HP) ở bất kỳ Biome nào] ──► Màn hình Chết ("ÁNH LỬA ĐÃ TẮT")
        │                                              └── Mất tiến trình run & Cells chưa nộp;
        │                                                  Giữ Meta (Blueprint, Mutation, Kỷ lục)
        │
        └──► [Hạ Vua Nguyền Azrael & bước qua Cổng Địa Ngục]
                                                   ──► Màn hình Thắng ("PHÁ TAN CỔNG ĐỊA NGỤC")
                                                       └── Tự quy đổi Cells dư vào Meta + Lưu Kỷ lục -> Chơi lại
```

> **Thay đổi luồng chuyển tầng so với GĐ2:** Trong GĐ3, sau khi hạ Elite *Thẩm Phán Tro Tàn* ở cuối Biome 2, `ExitGate` không còn kết thúc run tại `VictoryScreen` mà đưa người chơi qua **Trạm Nghỉ 2 (Lò Luyện Hồn)** rồi tiến xuống **Biome 3 (*Thánh Điện Lò Ngục*)**; chỉ khi hạ **Boss Cuối *Vua Nguyền Azrael*** và bước qua Cổng Địa Ngục mới hoàn thành toàn bộ 3-Biome Run.

### 18.2. Tái Cân Bằng Đuốc (Căn cứ Benchmark QA GĐ2)

- **Bằng chứng thực tế từ `docs/QA-REPORT-GD2.md` §2:**
  - Với mức cũ `TORCH_DRAIN_PER_SEC = 2.5%/s` (`100% → 0%` = **`40.0 s`**, ngưỡng `STRONG >= 50%` chỉ kéo dài **`20.0 s`**):
    - Đi thẳng Khu 1–2 (`Biome1.tscn` tĩnh) mất `26.88 s` đã rớt xuống `43.2%` (`DIM`), không đủ đi thông Khu 1–3 nếu bỏ qua Đài Lửa.
    - Trên map procedural `Biome1.tscn` GĐ2: `room_combat_0` mất `9.88 s` (tụt `99.6% → 74.9%`), qua tiếp `room_combat_1` mất `25.57 s` (tụt `74.6% → 10.7%`, cộng dồn `35.71 s` — chỉ còn `~4.3 s` trước khi tắt hẳn ở `0%`).
  - Đối chiếu `godot/scripts/map/map_generator.gd`:
    - Các template có `hosts_secret == true` bỏ qua Đài Lửa trong phòng (`if b_col > 0 and not hosts_secret`), phòng `RUNE_LOCK` không có Đài Lửa, và 2/5 template Biome 2 (`b2_combat_ash_pit`, `b2_combat_catwalk`) có `brazier_col = -1`. Nếu seed rơi vào chuỗi `RUNE_LOCK` nối `COMBAT` không Đài Lửa, tổng thời gian vượt `40 s` khiến người chơi bị tắt đuốc ngoài ý muốn dù không cố tình bỏ qua lửa.

- **Thông số Tái Cân Bằng Đuốc GĐ3:**

| Thông số | GĐ1–GĐ2 (Cũ) | Đề xuất GĐ3 `[CẦN XÁC MINH]` | Hiệu quả kỳ vọng |
|---|---:|---:|---|
| **Tốc độ tắt đuốc cơ bản (`TORCH_DRAIN_PER_SEC`)** | `2.5%/s` (`40.0 s`) | **`1.8%/s`** (`55.6 s`) | Ngưỡng `STRONG >= 50%` kéo dài **`27.8 s`** (tăng `+39%`), đủ vượt trọn `1` phòng chiến đấu chuẩn (`10–25 s`) vẫn giữ buff `STRONG`, và nếu lỡ bỏ qua `1` Đài Lửa vẫn còn `~35%` (`~19 s`) thay vì tụt sát `0%` |
| **Cộng dồn *Dầu Đuốc Vĩnh Cửu* (`×0.75`)** | `1.875%/s` (`53.3 s`) | **`1.35%/s`** (`74.1 s`) | Giữ giá trị rõ rệt ở Shop mà không triệt tiêu áp lực Đuốc |
| **Cộng dồn Mutation *Ngọn Lửa Không Tắt* (`×0.70`)** | `1.75%/s` (`57.1 s`) | **`1.26%/s`** (`79.4 s`) | Cộng thêm `+4%` mỗi kill cận chiến / `+20%` Elite-Boss |
| **Cộng dồn tối đa (*Dầu Đuốc* + *Ngọn Lửa Không Tắt*)** | `1.31%/s` (`76.2 s`) | **`0.945%/s`** (`105.8 s`) | Vẫn tắt sau `~1.75 phút` nếu không châm Đài Lửa — giữ nguyên bản sắc tài nguyên sinh tồn |
| **Quy tắc đặt Đài Lửa trong `MapGenerator`** | Bỏ qua khi `hosts_secret == true`; Biome 2 có template `brazier_col = -1` | **1) Biome 1:** Mọi phòng `COMBAT` (`3/3`) **bắt buộc có 1 Đài Lửa** (kể cả phòng `hosts_secret`: đặt tại bệ hoặc đầu/cuối sàn chính trước cầu trên).<br>**2) Biome 2 & 3:** Không sinh **2 phòng liên tiếp** thiếu Đài Lửa; mọi phòng trước `ELITE`/`BOSS` (hoặc `SHOP`) luôn có Đài Lửa nạp `100%` ngay trước cửa đấu trường. | Chơi full-clear có châm Đài Lửa đúng nhịp **không bị tắt đuốc vô lý**, nhưng bỏ qua liên tiếp `2+` phòng hoặc đánh Boss lâu không châm Đài Lửa rìa sân vẫn bị `DIM` / `OUT` |

---

## 19. GĐ3 — Biome 3: *Thánh Điện Lò Ngục* (*The Infernal Sanctum*)

### 19.1. Chủ đề, Palette, Tileset & Cơ chế Riêng Biome 3

- **Chủ đề & Bối cảnh:** Tầng sâu nhất nằm sát vết nứt **Cổng Địa Ngục** — nơi gạch hắc diện thạch ám muội, xiềng sắt nung đỏ và những bệ tế đàn huyết hỏa giam giữ Chúa Tể lời nguyền.
- **Palette Biome 3 (Đỏ Đen Hắc Diện đối lập Phép Xanh Ngọc):**
  - **Nền đá & bóng tối hỏa ngục:** Vực Sâu Obsidian `#0c0608`, Khe Vữa Đỏ-Đen `#14090d`, Tường Hậu Cảnh `#1a0d12`, Đá Trung `#2d141a`, Đá Bắt Sáng `#451d24`, Viền Sắt Nung / Tro Đỏ `#632b31`, Sương Khói Lưu Huỳnh `#7a3b38`, `CanvasModulate` `#422026` *(tối xuống `#1c0b10` khi Đuốc `0%`)*.
  - **Điểm sáng nóng & tương phản gameplay:** Đuốc Cam `#ff7b29` / `#ffc23d`, Phép/Mắt Xanh Ngọc `#2ee6c5` *(tạo tương phản lạnh cực sắc trên nền đỏ sẫm Biome 3)*, Máu Đỏ `#d92638`, God Ray Lò Hỏa Ngục `#ff9e66` / `#ff5a36`.
- **Tileset & Parallax:**
  - `infernal_tileset.png` (`128×64 px`, lưới `8×4` `16×16`/tile, **khớp 100% tọa độ atlas** `prison_tileset.png` & `catacombs_tileset.png`, bổ sung tile **Sàn Lưới Than Hấp Nhiệt** ở slot trang trí/hazard tương ứng).
  - `bg_biome3_far.png` & `bg_biome3_mid.png` (`480×270` seamless ngang): trụ cổng Địa Ngục khổng lồ xa xa, vầng nhật thực đỏ, xích sắt nung treo lơ lửng.
- **Cơ chế Riêng của Biome 3 (2 Cơ chế Đọc Được):**
  1. **Sàn Lưới Than Hấp Nhiệt (*Ember Grates*, `[CẦN XÁC MINH]`):**
     - Một số đoạn sàn rộng `3–4 tiles` (`48–64 px`) trên lối đi chính có lưới sắt đỏ âm ỉ.
     - **Chu kỳ `3.20 s` dễ đọc:** Nghỉ nguội `1.80 s` → **Cảnh báo nhấp nháy rực cam `#ffc23d` `0.80 s`** → **Phụt cột lửa cao `24 px` trong `0.60 s`** (gây **`14 HP`** cho Player nếu đứng trên lưới; có thể nhảy qua bằng nhảy đơn/nhảy đôi hoặc đứng trên bục 1-way phía trên).
     - **Tương tác chiến thuật:** Quái đi bộ bị dụ bước qua lưới than lúc phun lửa nhận **`10 dmg`** + hiệu ứng thiêu đốt nhẹ `1.5 s`!
  2. **Gió Vực Hút Lửa (*Abyssal Draft*):**
     - Không làm tăng tốc độ tụt Đuốc thụ động (giữ chuẩn `1.8%/s` để không gây ức chế), nhưng **các đòn nguyền đặc thù của Biome 3** (*Ác Linh Hút Đuốc*, đòn Cuồng Bạo của Elite *Kẻ Gác Cổng Hắc Diện*, và *Hắc Tinh* của Boss *Azrael*) có thể **rút trực tiếp nhiên liệu Đuốc (`-6% .. -10%`) khi đánh trúng Player** — buộc người chơi ưu tiên lăn né đúng nhịp và tận dụng cơ chế hồi Đuốc khi hạ *Ác Linh Hút Đuốc*.
- **Cấu trúc Chuỗi Phòng Biome 3 (`MapGenerator`):**
  - `START` (có Đài Lửa #1 + không lặp `MutationAltar` nếu đã dùng ở Trạm Nghỉ 2) → `COMBAT_0` → `RUNE_LOCK` → `COMBAT_1` → `SHOP` *(bán đủ `Bình Máu Đầy`, `Đá Mài Hồn`, `Dầu Đuốc`, `Bùa Sinh Mệnh`)* → `COMBAT_2` *(kèm 1 `SECRET` ẩn trên đường đi)* → `ELITE` (*Kẻ Gác Cổng Hắc Diện*, có Đài Lửa ở cuối phòng trước đó) → `BOSS` (*Vua Nguyền Azrael*) → `EXIT` (**Cổng Địa Ngục**).

### 19.2. Kẻ Địch Biome 3 (4 Quái Mới + 1 Elite Mới)

*(Toàn bộ số liệu Biome 3 gắn nhãn `[CẦN XÁC MINH]` cho đến khi QA playtest GĐ3 kiểm chứng thực tế).*

| Tên kẻ địch | Vai trò | HP | Tốc độ (Thường / Đuốc `0%`) | Sát thương (Thường / Đuốc `0%`) | Tầm phát hiện | Tầm tấn công | Điểm yếu Ánh sáng (Đuốc `50–100%`) | Cells rơi |
|---|---|---:|---|---|---|---|---|---:|
| **Hắc Kỵ Sĩ Xiềng Lửa** (*Cinder Knight*) | Cận chiến có khiên | `105` | Tuần `46` / Truy `84` (`102` px/s) | Chém `24` (`30`) · Húc khiên `18` (`22`) | `180 px` (`235 px`) | `44 px` | Nhận **`+25%` dmg**; **vỡ thế thủ khiên** (không giảm `40%` dmg mặt trước); `W: 0.48s → 0.58s` | `7..10` *(avg `8`)* |
| **Ác Linh Hút Đuốc** (*Wick-Leech Imp*) | Quái bay hút lửa | `54` | Bay `82` / Lướt `230` (`275` px/s) | Cào `16` (`20` HP) + **hút `-8%` Đuốc** | `210 px` (`270 px`) | Lao `135 px` | Nhận **`+30%` dmg**; tốc độ lao `-15%`; `W: 0.42s → 0.52s`; **chết trong vùng `112 px` trả `+10%` Đuốc** | `6..9` *(avg `7`)* |
| **Tế Tư Huyết Ấn** (*Blood-Sigil Acolyte*) | Bắn xa / Bẫy ấn | `64` | Đi bộ `44 px/s` · Đạn `165 px/s` | Tia máu `22` (`27`) · Ấn nổ `20` (`25`) | `250 px` (`310 px`) | `230 px` *(né lùi `< 58 px`)* | Nhận **`+25%` dmg**; tụ phép `0.65s → 0.78s`; bán kính ấn nổ co lại `28 px → 20 px` | `7..10` *(avg `8`)* |
| **Cự Khối Tro Sắt** (*Obsidian Goliath*) | Quái nặng / Kéo xích | `135` | Tuần `32` / Truy `50` (`60` px/s) | Giáng tạ `30` (`37`) · Quăng xích `20` (`25`) | `170 px` (`220 px`) | Cận `52 px` · Xích `115 px` | Nhận **`+25%` dmg**; `WINDUP` chậm `0.70s → 0.84s` | `9..12` *(avg `10`)* |
| **Kẻ Gác Cổng Hắc Diện** (*Obsidian Gatekeeper*) | **Elite Biome 3** | `480` | Thường `62` / Cuồng Bạo `88 px/s` | Tam trảm `24/24/30` · Nện `28` · Quét `24` | Cả đấu trường | Cận `64 px` · Nhảy nện `150 px` | Nhận **`+20%` dmg**; không vào Cuồng Bạo sớm khi Đuốc `50–100%` (chỉ Cuồng Bạo khi `HP < 45%` hoặc Đuốc `0%`) | `30..38` *(avg `34`)* |

### 19.3. Hành vi Chi tiết Quái & Elite Biome 3

1. **Hắc Kỵ Sĩ Xiềng Lửa (`Cinder Knight`)**
   - **`SHIELD_STANCE`:** Khi đối mặt Player ngoài vùng sáng Đuốc mạnh (`Đuốc < 50%` hoặc xa hơn `112 px`), đòn đánh trực diện vào mặt trước bị giảm `40%` sát thương; **đánh sau lưng, dùng *Rìu Phán Xử* / *Đại Kiếm Lửa Ngục*, hoặc đứng trong ánh sáng `50–100%` sẽ phá thế khiên hoàn toàn**.
   - **Pattern A — Húc Khiên (`SHIELD_BASH`, khi Player đứng quá gần `< 28 px`):** `W: 0.38 s` → `A: 0.12 s` (`18 HP`, đẩy lùi nhẹ) → `R: 0.45 s`.
   - **Pattern B — Chém Xiềng Lửa (`CINDER_SLASH`, tầm `<= 44 px`):** `W: 0.48 s` (lóe cam mũi kiếm) → `A: 0.14 s` (`hitbox 44 × 28 px`, `24 HP`) → `R: 0.52 s` (cửa sổ phản công rõ ràng).

2. **Ác Linh Hút Đuốc (`Wick-Leech Imp`)**
   - **`HOVER_ORBIT`:** Bay lượn nhanh ngang tầm đầu Player (`cao hơn 40–72 px`), liên tục đảo bên sau khi lướt.
   - **`TELEGRAPH` (`0.42 s`) → `LEECH_SWOOP` (`0.36 s`):** Thân lóe tím-đỏ rồi lao vút theo đường thẳng `230 px/s`; nếu trúng Player gây `16 HP` và **hút `-8%` Đuốc** (chuyển thành quầng lửa quanh người nó).
   - **Phần thưởng rủi ro:** Hạ *Ác Linh Hút Đuốc* trong bán kính `112 px` khi Đuốc còn `> 0%` sẽ giải phóng quầng lửa hồi ngay **`+10%` Đuốc** cho Player.

3. **Tế Tư Huyết Ấn (`Blood-Sigil Acolyte`)**
   - **Luân phiên 2 đòn tầm xa (`CD: 1.50 s`):**
     - **Tia Máu (`BLOOD_BOLT`):** `W: 0.65 s` (tia ngắm đỏ mảnh) → bắn `1` tia máu tốc độ `165 px/s` (`10 × 10 px`, `22 HP`).
     - **Huyết Ấn Dưới Chân (`BLOOD_SIGIL`, CD `4.2 s`):** Chỉ định vị trí sàn ngay dưới chân Player, hiện vòng tròn rune đỏ cảnh báo `0.65 s` (bán kính `28 px`, co còn `20 px` nếu Player giữ Đuốc `50–100%`) rồi kích nổ (`20 HP`), buộc Player chạy/lăn khỏi vị trí đứng yên.
   - **`RETREAT`:** Lùi nhanh `52 px` nếu Player áp sát `< 58 px`; bị ngắt `CAST_WINDUP` khi trúng đòn.

4. **Cự Khối Tro Sắt (`Obsidian Goliath`)**
   - **Poise `2`:** Không khựng bởi nhát thường của Kiếm/Song Đao/Nỏ; chỉ khựng `0.35 s` bởi `2` đòn nặng (*Rìu* / *Đại Kiếm* / kết combo).
   - **Pattern A — Giáng Tạ Xích (`MACE_SLAM`, tầm `<= 52 px`):** `W: 0.70 s` → `A: 0.18 s` (`30 HP`, `hitbox 54 × 38 px`) → `R: 0.70 s`.
   - **Pattern B — Quăng Xích Kéo (`CHAIN_PULL`, tầm `64 .. 115 px`, CD `4.0 s`):** `W: 0.55 s` → bắn đầu xích ngang (`240 px/s`, `20 HP`, kéo Player lại `48 px` nếu không lăn né hoặc nhảy qua).

5. **Elite Biome 3: Kẻ Gác Cổng Hắc Diện (`Obsidian Gatekeeper`)**
   - **Đấu trường Elite:** Rộng `544 px`, **không có Đài Lửa bên trong** (giống *Cai Ngục Vô Diện* & *Thẩm Phán Tro Tàn*), Poise ngưỡng `3`.
   - **Pattern A — Tam Liên Trảm Hắc Đao (`TRIPLE_CLEAVE`, tầm `<= 64 px`):** `W: 0.45 s` → 3 nhát chém liên tiếp tiến bước nhẹ mỗi nhát `0.12 s` cách nhau `0.22 s` (`24` → `24` → `30 HP`) → `R: 0.65 s`.
   - **Pattern B — Nhảy Nện Hố Lửa (`LEAP_SLAM`, tầm `80 .. 150 px`, CD `4.5 s`):** `W: 0.55 s` → nhảy vọt tới vị trí khóa của Player (`A: 0.35 s`) giáng xuống (`28 HP`, bán kính `44 px`) kèm `2` cột lửa phụt cạnh 2 bên (`cao 36 px`, tồn tại `0.80 s`, `16 HP`) → `R: 0.65 s`.
   - **Pattern C — Xiềng Quét Hút Sáng (`DRAIN_SWEEP`, chỉ dùng khi Cuồng Bạo: `HP < 45%` hoặc `Đuốc == 0%`, CD `5.5 s`):** `W: 0.55 s` → quét xích rộng `110 px` ngang tầm người (`24 HP` + **hút `-10%` Đuốc** nếu trúng; né bằng nhảy lên bục 1-way hoặc lăn i-frames).

### 19.4. Bổ sung Kinh tế Cells cho 3-Biome Run (GĐ3)

| Nguồn rơi Cells (GĐ3) | Số lượng rơi `[CẦN XÁC MINH]` | Trung bình / nguồn | Tổng ước lượng |
|---|---:|---:|---|
| Quái thường Biome 3 (*Hắc Kỵ Sĩ*, *Ác Linh*, *Tế Tư*, *Cự Khối*) | `6 .. 12` *(theo loại)* | `~8 Cells` | ~12–15 quái ≈ `100–120 Cells` |
| Elite Biome 3 (*Kẻ Gác Cổng Hắc Diện*) | `30 .. 38` | `34 Cells` | Rơi trước ngưỡng Boss cuối |
| Rương Phòng Bí Mật Biome 3 | `25 .. 35` | `30 Cells` | `1` phòng bí mật |
| Boss Cuối Biome 3 (*Vua Nguyền Azrael*) | `80` | `80 Cells` | Thưởng khi hoàn tất 3-Biome Run |
| **Tổng ước lượng 1 Run thắng 3 Biome** | — | — | **`~340 .. 480 Cells`** *(đủ mua đồ Shop qua 3 tầng và mở khóa Blueprint/Mutation tại 2 Trạm Nghỉ)* |

---

## 20. GĐ3 — Boss Cuối Toàn Run (Boss 2): *Vua Nguyền Azrael* (*Azrael, Sovereign of the Hell Gate*)

### 20.1. Thông số Tổng quan & Đấu trường Boss Cuối

| Thuộc tính | Giá trị `[CẦN XÁC MINH]` | Ghi chú thiết kế |
|---|---|---|
| **HP tối đa** | **`950 HP`** | Thanh máu Boss ở đáy HUD có 2 vạch chia pha rõ ràng tại **`70%`** (`665 HP`) và **`35%`** (`332 HP`) |
| **Kích thước đấu trường** | Rộng `640 px` (`40 tiles`), có **`2` bục 1-way tầm trung (`y = 192 px`)** + **`1` bục 1-way cao giữa sân (`y = 144 px`)** | Đủ không gian cho nhảy né sóng lửa, đứng tránh trụ hỏa ngục và chạy ra 2 rìa châm lửa |
| **Đài Lửa trong Đấu trường** | **`2` Đài Lửa** đặt ở rìa Trái & Phải *(bắt đầu ở trạng thái cháy, tự tắt mỗi lần Azrael chuyển pha)* | **Cơ chế Phá Giáp Ánh Sáng:** Khi **cả 2 Đài Lửa cùng đang cháy**, Azrael nhận thêm **`+10%` sát thương toàn sân** và `wind-up` đòn bóng tối chậm đi `15%` |
| **Kháng choáng (Poise)** | Ngưỡng `3` điểm Poise (`Rìu` / `Đại Kiếm` / kết combo = `1` điểm) | Đủ `3` điểm làm Azrael khựng `0.50 s` *(và ngắt được đòn 3B Tia Quét Nhật Thực nếu Đuốc `>= 50%`)* |
| **Tương tác Ánh sáng Đuốc** | - Đuốc `50–100%`: Azrael nhận **`+15%` sát thương** trong bán kính `112 px` *(cộng dồn thành `+25%` nếu cả 2 Đài Lửa đều sáng!)*<br>- Đuốc `0%`: Azrael gây **`+20%` sát thương** và rút ngắn `15%` `wind-up` | Đẩy mạnh vòng lặp "giữ lửa — né đòn — tranh thủ châm đài" ở trận đánh cuối |
| **Phần thưởng khi hạ** | **`80 Cells`** + Mở **Cổng Địa Ngục** kết thúc 3-Biome Run | Chạm `[E]` vào Cổng Địa Ngục để vào `VictoryScreen` & nộp toàn bộ `Cells` vào Meta |

### 20.2. Thiết kế 3 Pha & Pattern (Đọc được, Công bằng, Có Tương tác Đuốc)

| Pha & Điều kiện | Pattern | Timing (`Wind-up` / `Active` / `Recovery`) | Sát thương & Hitbox `[CẦN XÁC MINH]` | Cách né & Tương tác Đuốc |
|---|---|---|---|---|
| **Pha 1 (`100% .. 71%` HP)**<br>*Kiếm Khí Hắc Ám* | **1A. Song Trảm Huyết Kiếm** (`DUAL_BLADE_COMBO`, tầm `<= 88 px`) | `W: 0.50 s` → `A1: 0.12 s` → `W2: 0.25 s` → `A2: 0.14 s` → `R: 0.55 s` | Nhát 1: `26 HP` (`72 × 34 px`); Nhát 2 (lướt `40 px`): `28 HP` (`84 × 34 px`) | Lăn né qua lưng ở nhát 1, nhảy lùi hoặc lăn tiếp nhát 2; xả combo lúc `R: 0.55 s` |
| **Pha 1** | **1B. Phóng Lưỡi Liềm Hắc Ám** (`ECLIPSE_CRESCENT`, tầm `100–320 px`, CD `3.8 s`) | `W: 0.55 s` *(lưỡi kiếm lóe tím-đỏ)* → `A: 0.12 s` → `R: 0.45 s` | Bắn `1` sóng kiếm dọc (`20 × 44 px`, bay ngang `230 px/s`), gây `22 HP` | Nhảy lên bục 1-way `y = 192` hoặc lăn xuyên qua bằng `0.22 s` i-frames |
| **Pha 1** | **1C. Lao Đâm Cận Chiến** (`ABYSSAL_LUNGE`, tầm `90–220 px`, CD `4.5 s`) | `W: 0.52 s` → `A: 0.40 s` → `R: 0.60 s` | Lao ngang sàn `280 px/s` (`30 × 44 px`), gây `24 HP` | Nhảy qua đầu Azrael và đánh xuống lưng trong `R: 0.60 s` |
| **Chuyển Pha 1 → 2 (`<= 70%` HP)** | **Bão Tro Dập Lửa** | Bất tử `1.1 s` (`W: 0.60 s` → `A: 0.50 s`) | Sóng đẩy lùi bán kính `140 px` (`0 dmg` trên bục); **dập tắt 2 Đài Lửa đấu trường** | Lên bục tránh đẩy lùi, canh nhịp chạy ra rìa châm lại Đài Lửa |
| **Pha 2 (`70% .. 36%` HP)**<br>*Ngục Hỏa Trỗi Dậy* | *(Giữ `1A`/`1B` với CD giảm `15%`)* + **2A. Giáng Trụ Hỏa Ngục** (`INFERNAL_PILLARS`, CD `5.0 s`) | `W: 0.65 s` → cảnh báo `0.60 s` → `A: 0.35 s` → `R: 0.50 s` | Hiện **`4` cột báo đỏ** cách đều nhau trên sàn → phụt cột lửa (`28 × 110 px`), gây `26 HP` | Đứng vào khoảng trống giữa các cột hoặc nhảy lên bục cao `y = 144` |
| **Pha 2** | **2B. Hắc Tinh Đuổi Bắt** (`SHADOW_ORBS`, CD `6.0 s`) | `W: 0.60 s` → `A: 0.25 s` → `R: 0.45 s` | Tạo `3` cầu tối (`12 × 12 px`) bắn tuần tự về vị trí Player (`175 px/s`), `18 HP` + **hút `-6%` Đuốc** nếu trúng | Di chuyển vòng né, hoặc **chém vỡ cầu bằng đòn cận chiến khi Đuốc `50–100%`**! |
| **Chuyển Pha 2 → 3 (`<= 35%` HP)** | **Nhật Thực Cổng Địa Ngục** | Bất tử `1.3 s` | Sóng xung kích toàn sàn (`0 dmg` trên bục cao `y = 144`); **dập tắt 2 Đài Lửa lần 2** | Nhảy lên bục cao, chuẩn bị cho pha quyết chiến cuối |
| **Pha 3 (`35% .. 0%` HP)**<br>*Chúa Tể Nhật Thực* | **3A. Bổ Thiên Địa & Sóng Lửa Kép** (`APOCALYPSE_SLAM`, CD `4.8 s`) | `W: 0.65 s` *(bay lơ lửng giữa sân)* → `A: 0.20 s` → `R: 0.75 s` | Giáng xuống sàn (`64 × 44 px`, `32 HP`) + **2 sóng lửa** chạy 2 phía (`210 px/s`, `20 HP`, cao `16 px`) | Đứng trên bục 1-way né sóng lửa, sau đó đáp xuống xả combo trong `R: 0.75 s` |
| **Pha 3** | **3B. Tia Quét Nhật Thực** (`ECLIPSE_BEAM`, CD `6.5 s`) | `W: 0.80 s` *(tia laser mảnh báo góc quét)* → `A: 0.55 s` → `R: 0.65 s` | Tia năng lượng quét góc `45°` ngang sàn (`24 HP`) | Nhảy lên bục cao né tia thấp hoặc đứng sát dưới bục né tia cao |
| **Pha 3 (Cơ chế Phản Đòn Ánh Sáng)** | **3C. Phản Quang Choáng** *(khi Player giữ Đuốc `50–100%`)* | Kích hoạt ngay trong lúc Azrael đang `W: 0.80 s` của `3B` | Nếu Player đứng `<= 80 px` đánh đủ Poise (`3` điểm hoặc `1` nhát *Rìu* / *Đại Kiếm*): Azrael bị **Phản Quang Choáng `0.65 s`** | Ngắt ngay *Tia Quét Nhật Thực* và mở cửa sổ dồn sát thương kết liễu Boss |

---

## 21. Art Bible cho Art Pass (Pixelorama — Phong cách Dead Cells)

> **Mục đích:** Bộ quy chuẩn thống nhất để `designer` vẽ lại bằng tay toàn bộ nhân vật chính, quái, Boss và tileset trong **Pixelorama**, thay thế sprite placeholder sinh tự động từ GĐ0–GĐ2. Nghiêm cấm lấy/sao chép trực tiếp sprite hoặc asset từ Dead Cells hay bất kỳ game nào khác.

### 21.1. Nguyên tắc Nền tảng & Pixel Grid

1. **Pixel Size 1:1 Native:** Vẽ ở độ phân giải gốc **`1×1` pixel** khớp viewport **`480×270`** (`stretch = viewport`, `aspect = keep`, filter **`Nearest`**). Không vẽ trộn 2 kích thước pixel (mixels), không xoay sprite góc lẻ bằng engine gây răng cưa vỡ hạt trên nhân vật chính/quái (chỉ VFX đạn/vệt chém dùng rotation có kiểm soát nếu cần).
2. **Đọc Tức Thì Trên Nền Tối (Readability First):** Ở viewport `480×270`, nhân vật và quái chiếm tỷ lệ nhỏ trên màn hình — ưu tiên **silhouette rõ ràng, tương phản giá trị (value contrast) mạnh giữa tiền cảnh và hậu cảnh**, và dùng **điểm sáng nóng** cho các bộ phận dẫn mắt (mắt linh hồn, mũi vũ khí, khăn choàng, lồng đèn).
3. **Diễn xuất 3 Nhịp Rõ Trọng Lượng:** Mọi đòn đánh phải tách bạch `Wind-up` (kéo sâu, nén dáng) → `Strike` (vươn hết biên độ + smear/flash `1` frame) → `Recovery` (hãm đà, thu vũ khí).

### 21.2. Quy chuẩn Canvas, Tỉ lệ Nhân vật & Khớp Collider Godot

- **Tỉ lệ Nhân vật Chính (trên canvas `48×48 px/frame`, baseline đế chân tại `y = 46`, pivot `(24, 46)`, `offset = Vector2(0, -23)`):**
  - **Chiều cao dáng đứng (`idle`):** **`28 px`** (`y = 18 .. 46`, nằm gọn trong khoảng `26–30 px`, khớp chính xác với collider `CollisionShape2D` **`14 × 30 px`** và `PlayerHurtbox` **`14 × 34 px`** trong `godot/scenes/Player.tscn`).
  - **Bề rộng thân đứng:** `12–14 px` (không tính phần khăn choàng bay ra sau hoặc mũi kiếm vươn phía trước).
  - **Phân bổ giải phẫu gothic-heroic (kiểu mũ trùm / áo choàng Dead Cells):**
    - **Đầu + Mũ trùm (`7–8 px`, ~`27%` chiều cao):** Mũ trùm nhọn rủ về sau, hốc tối dưới vành mũ làm nền cho **đôi mắt phát sáng `#2ee6c5`** (`2×1` hoặc `2×2 px`, chuyển sang `#ffc23d` lúc tung đòn).
    - **Thân + Áo choàng + Khăn đỏ (`10–11 px`, ~`38%` chiều cao):** Vai rõ khối, áo choàng tối ôm thân, **khăn choàng đỏ rách (`#d92638`)** tách 2–3 dải bay ngược hướng di chuyển để nhấn mạnh vận tốc khi `run`, `jump_up`, `fall`, `dodge`.
    - **Chân + Giày (`9–10 px`, ~`35%` chiều cao):** Hai chân tách biệt rõ ràng bằng sắc độ (chân sau tối hơn chân trước 1 nấc màu) để bước chạy `run` đọc mạch lạc từng sải chân.
    - **Vùng đệm trong `48×48`:** Giữ `16–18 px` khoảng trống phía trên & phía trước bên trong frame `48×48` cho mũ tung lên khi nhảy, vung vũ khí khi `attack_windup`/`attack_strike`, và vệt áo choàng không bao giờ bị cắt mép frame.

- **Bảng Quy chuẩn Canvas & Collider Toàn Game (Đồng bộ `.tscn` hiện có + GĐ3):**

| Đối tượng | Canvas (`w×h` px) | Chiều cao dáng đứng | Collider / Hurtbox (`godot/scenes/`) | Baseline / Pivot |
|---|---:|---:|---|---|
| **Nhân vật chính (Player)** | `48×48` | `28 px` (`26–30 px`) | Body `14×30` · Hurtbox `14×34` | Đế chân `y = 46`, `offset = (0, -23)` |
| **Quái đi bộ / bắn xa chuẩn** (*Tù Nhân*, *Phù Thủy*, *Bộ Xương Giáo*, *Hắc Kỵ Sĩ*, *Tế Tư*) | `48×48` | `26–32 px` | Body `14×30` · Hurtbox `18×32` | Đế chân `y = 46`, `offset = (0, -23)` |
| **Quái bay nhỏ** (*Dơi Huyết Đêm*) | `32×32` | `16–20 px` *(sải cánh `26 px`)* | Body `r=8` · Hurtbox `r=12` | Tâm thân `(16, 16)`, `offset = (0, 0)` |
| **Quái bay vừa** (*Hồn Ma Lồng Đèn*, *Ác Linh Hút Đuốc*) | `48×48` | `24–30 px` | Body `r=9..10` · Hurtbox `r=13..14` | Tâm thân `(24, 24)`, `offset = (0, 0)` |
| **Quái nặng & Elite** (*Kẻ Đập Chuông*, *Cự Khối*, *Cai Ngục Vô Diện*, *Thẩm Phán Tro Tàn*, *Kẻ Gác Cổng*) | `64×64` | `36–48 px` | Heavy `18×34` / Elite `22×46` (`Hurtbox 28×48`) | Đế chân `y = 62`, `offset = (0, -31)` |
| **Boss Lớn** (*Đại Cai Ngục Malakor*, *Vua Nguyền Azrael*) | `96×96` | `54–66 px` | Body `26×54` · Hurtbox `32×56` | Đế chân `y = 92`, `offset = (0, -46)` |

### 21.3. Palette Thống nhất 3 Biome + Điểm Sáng Nóng (Master Color Ramp)

#### A. Bảng Điểm Sáng Nóng Dùng Chung Toàn Game (Hot Accents — Luôn nổi trên mọi Biome)

| Nhóm Accent | Highlight (Cực sáng) | Midtone (Màu chính) | Shadow (Tối ấm/lạnh) | Ứng dụng bắt buộc |
|---|---|---|---|---|
| **Lửa Đuốc Cam** | `#ffc23d` *(Lõi vàng)* | **`#ff7b29`** *(Lửa cam chuẩn)* | `#c9281f` *(Tàn đỏ)* | Đuốc trên tay Player, Đài Lửa, tia lửa `hit`, mắt Player khi `attack`, rìa sáng nóng |
| **Máu Đỏ & Nguy hiểm** | `#ff5263` *(Lóe cảnh báo)* | **`#d92638`** *(Đỏ máu chuẩn)* | `#6e121b` *(Đỏ thẫm)* | Khăn choàng Player, mắt/telegraph đòn đánh quái, thanh HP, vệt máu |
| **Phép Xanh Ngọc** | `#7efce3` *(Lõi phép)* | **`#2ee6c5`** *(Ngọc sáng chuẩn)* | `#1aa89e` / `#0e5c57` | Mắt linh hồn Player (`idle/run/dodge`), vệt lướt `dodge`, `Cells`, Rune mở cửa, đạn/lồng đèn hồn ma |
| **Kim loại & Xương** | `#f2f6fa` *(Lóe thép)* | `#9ab0c4` *(Thép/Xương sáng)* | `#455678` / `#283145` | Lưỡi kiếm, giáo, khiên, xích sắt, khung xương |

#### B. Bảng Tông Môi trường & Ánh sáng theo Từng Biome

| Biome | Vai trò | Abyss / Void | Tường Sau (`Bg`) | Đá Tiền Cảnh (`Mid → Lit`) | Rim / Sương | `CanvasModulate` | God Ray |
|---|---|---|---|---|---|---|---|
| **Biome 1: Ngục Tối** *(Xanh lạnh)* | Nhà tù đá ẩm | `#070910` / `#0e121c` | `#161c2a` | `#222a3d` → `#2f3a52` *(rêu `#1f3d38`)* | `#455678` / `#6b84ad` | `#3a4663` | `#9cbcff` |
| **Biome 2: Hầm Mộ Tro Tàn** *(Tím tro)* | Hầm mộ tro xương | `#0a0812` / `#110e1b` | `#181523` | `#292438` → `#39324d` | `#4c4363` / `#6d6385` | `#38314d` | `#b2a6ff` |
| **Biome 3: Thánh Điện Lò Ngục** *(Đỏ đen hắc diện)* | Đền thờ hỏa ngục | `#0c0608` / `#14090d` | `#1a0d12` | `#2d141a` → `#451d24` *(sắt nung `#8c3b20`)* | `#632b31` / `#7a3b38` | `#422026` | `#ff9e66` |

> **Quy tắc kiểm tra tương phản:** Khi ghép nhân vật/quái lên nền bất kỳ Biome nào ở `480×270`, độ chênh độ sáng (luminance) giữa **điểm nhấn nhân vật (`#2ee6c5`, `#ff7b29`, `#d92638`, `#9ab0c4`)** và tường gạch nền sau (`Bg`) phải đạt tối thiểu `2.5×`, tuyệt đối không dùng màu nền tường `Bg` làm màu thân chính của quái!

### 21.4. Quy tắc Outline, Shading & Rim Light (Pixelorama)

1. **Colored Dark Outline (CẤM đen kịt `#000000`):**
   - Mọi viền ngoài silhouette `1 px` phải là màu tối có sắc độ (tinted dark):
     - Nhân vật chính & Quái Biome 1: `#090c14` (xanh-đen lạnh).
     - Quái Biome 2: `#120b1a` (tím-đen tro).
     - Quái Biome 3 & Boss Azrael: `#17080c` (đỏ-đen than).
   - **Selective Outline:** Ở phần đỉnh đầu, vai trên, sống mũi kiếm nơi ánh sáng chiếu vào, có thể hạ độ tối viền lên nấc trung tính (`#1b2234` hoặc `#283145`) để không làm bệt khối nhỏ `28 px`.
2. **Cluster Shading (3–4 nấc rõ khối, không Pillow-shading):**
   - Ánh sáng giả định từ **trên-trước (nghiêng `45°` theo hướng mặt)** kết hợp nguồn sáng phụ từ ngọn đuốc.
   - Gộp pixel thành mảng (clusters) sạch sẽ; **cấm** viền sáng đều quanh cả 4 cạnh (pillow-shading) và **cấm** checkerboard dithering nhiễu trên sprite nhỏ `<= 48 px` (chỉ dùng dithering có chủ đích trên nền parallax `480×270` hoặc làn khói/sương).
3. **Rim Light Nóng & Tách Lớp Áo Choàng:**
   - Nhân vật chính & quái mang vũ khí cháy/lửa luôn có **rim light nóng `1 px` (`#ff7b29` / `#ffc23d`)** ở viền tay cầm đuốc, gờ mũ trùm hoặc cạnh lưỡi vũ khí khi gồng chiêu (`attack_windup`).
   - Trên nền tối Biome 1–3, phần lưng áo choàng nhận **rim lạnh mỏng `1 px`** (`#455678` ở B1, `#6d6385` ở B2, `#632b31` ở B3) để lưng nhân vật không chìm vào tường nền.
   - **Mắt & Accent đọc đòn:** Mắt nhân vật chính luôn nằm lớp trên cùng, không bị tóc/mũ che mất ở frame `idle`/`run`/`attack_windup`.

### 21.5. Danh sách Animation Bắt buộc (12 State Chuẩn Art Pass)

#### A. Bảng 12 Animation của Nhân vật Chính (`player_sheet_artpass.png` — `48×48`/frame, hướng mặc định `+X`)

| Row | Tên Animation | Số Frame | FPS | Loop | Quy tắc Keyframe & Acting (Kiểu Dead Cells) |
|---:|---|---:|---:|---|---|
| **0** | `idle` | `4` (`0..3`) | `7 FPS` | `true` | Thở nhẹ `1 px` lên-xuống theo nhịp `0 - 1 - 1 - 0`, khăn đỏ `#d92638` phất nhẹ sau lưng, mắt `#2ee6c5` sáng ổn định, thế kiếm thủ thấp |
| **1** | `run` | `6` (`0..5`) | `12 FPS` | `true` | Nghiêng người về trước `~15°`, `2` pha sải chân rộng (`f1`, `f4`) + `2` pha chéo chân (`f0`, `f3`) tách màu chân trước/sau, khăn đỏ & vạt áo choàng lượn sóng ngang liên tục |
| **2** | `jump_anticipation` | `2` (`0..1`) | `18 FPS` | `false` | `f0`: chùng gối nén trọng tâm xuống `2–3 px`; `f1`: bung mũi chân rời đất *(tổng `~0.11 s`, phát tức thì frame 0 ngay khi nhấn `jump`)* |
| **3** | `jump_up` | `2` (`0..1`) | `10 FPS` | `false` | `f0`: vươn người bay lên, gối trước co cao; `f1`: đỉnh vòng cung, áo choàng kéo xuôi xuống dưới |
| **4** | `fall` | `2` (`0..1`) | `10 FPS` | `true` | Áo choàng & khăn đỏ phất ngược lên trên, chân duỗi nhẹ chuẩn bị chạm sàn |
| **5** | `land` | `2` (`0..1`) | `16 FPS` | `false` | `f0`: nén gối thấp `2 px` khi chạm sàn kèm bụi chân; `f1`: đứng thẳng về thế `idle` *(có thể ngắt ngay bằng `run`/`attack`/`dodge`)* |
| **6** | `dodge` | `4` (`0..3`) | `16 FPS` | `false` | `f0`: lao thấp chúi người; `f1–f2`: cuộn lướt sát đất + vệt mờ xanh ngọc `#2ee6c5`; `f3`: bật dậy thu thế |
| **7** | `attack_windup` | `2` (`0..1`) | Theo weapon | `false` | `f0`: bắt đầu xoay vai; `f1`: kéo vũ khí ra sau đầu hết cỡ, người ngả nén lực, **mắt chuyển cam `#ffc23d`**, rim light nóng bật sáng |
| **8** | `attack_strike` | `2` (`0..1`) | Theo weapon | `false` | `f0`: **smear frame** bung người lao tới chém vút; `f1`: duỗi hết tay theo đà chạm mục tiêu *(khớp pha `Active` & `hit-stop`)* |
| **9** | `attack_recovery` | `2` (`0..1`) | Theo weapon | `false` | `f0`: hạ trọng tâm giữ thế kết đòn (`follow-through`); `f1`: thu vũ khí về thế thủ `idle` |
| **10** | `hurt` | `2` (`0..1`) | `12 FPS` | `false` | `f0`: giật ngửa đầu/vai ra sau (`flash` sáng đỏ-trắng `1` frame đầu); `f1`: gượng người hồi phục |
| **11** | `death` | `6` (`0..5`) | `10 FPS` | `false` | `f0–f1`: khuỵu gối buông vũ khí; `f2–f3`: ngã sấp/ngửa chạm sàn; `f4–f5`: thân xác tan dần thành tro & tia lửa đuốc tắt lịm |

> **Ghi chú tích hợp Godot GĐ3:** Sheet `48×48` gồm `12` hàng × tối đa `6` cột (`288×576 px`). Trong code GĐ3 (`player.gd`), `PlayerStateMachine` đã có đủ 3 pha `windup` / `active` / `recovery` và sự kiện tiếp đất `is_on_floor()`, nên `gameplay` chỉ cần nối 12 animation từ `SpriteFrames` mới mà không thay đổi collider `14×30` hay timing `GameData`.

#### B. Áp dụng 12 State cho Quái & Boss trong Art Pass

- **Quái đi bộ / nặng / Elite / Boss** (*Tù Nhân*, *Phù Thủy*, *Bộ Xương Giáo*, *Kẻ Đập Chuông*, *Hắc Kỵ Sĩ*, *Tế Tư*, *Cự Khối*, và các Elite/Boss):
  - Bắt buộc đủ: `idle` (`4f`), `run`/`walk` (`4–6f`), `attack_windup` (`2–3f` — **phải kéo vũ khí rõ ràng & lóe đỏ `#d92638` để người chơi đọc đòn**), `attack_strike` (`2–3f`), `attack_recovery` (`2f`), `hurt` (`2f`), `death` (`4–6f`).
  - Các state bổ sung theo hành vi riêng: `dodge` / `retreat` (cho *Phù Thủy*, *Tế Tư*, *Thẩm Phán Tro Tàn* bước tro), `jump_up` + `fall` + `land` (cho *Kẻ Gác Cổng Hắc Diện* nhảy nện, *Vua Nguyền Azrael* pha 3), và `phase_roar` (`4f`, cho *Malakor* & *Azrael*).
- **Quái bay** (*Dơi Huyết Đêm*, *Hồn Ma Lồng Đèn*, *Ác Linh Hút Đuốc*):
  - Thay `run`/`jump_*`/`land` bằng `idle` (`hover` `4f` vỗ cánh/lơ lửng), `move` (`4f`), `dodge`/`phase_drift` (`2–3f` cho *Hồn Ma Lồng Đèn*), `attack_windup` (`2f` tụ lực/telegraph), `attack_strike` (`2f` bổ nhào/bắn), `attack_recovery` (`2f`), `hurt` (`2f`), `death` (`4f`).

---

## 22. Danh mục `[CẦN XÁC MINH]` cho GĐ3 & Ràng buộc Phạm vi

### 22.1. Ràng buộc Phạm vi GĐ3
- **Giữ đúng linh hồn `docs/BRIEF.md`:** 3 Biome hoàn chỉnh nối tiếp (*Ngục Tối* → *Hầm Mộ Tro Tàn* → *Thánh Điện Lò Ngục*), Đuốc là tài nguyên sinh tồn xuyên suốt, 1 hệ thống tiền tệ (`Cells`), Shop + Blueprint + 3 Mutation hiện có (chỉ mở rộng thêm nội dung GĐ3 khi có lệnh riêng của chủ dự án).
- **100% Art tự vẽ tay / tự tạo:** Không lấy sprite, tileset hay âm thanh từ Dead Cells hoặc game thương mại khác.

### 22.2. Các Mục `[CẦN XÁC MINH]` cần QA Playtest & Duyệt ở GĐ3
1. **Tốc độ tắt đuốc mới (`1.8%/s` ≈ `55.6 s`):** QA đo lại full-clear Biome 1–3 với quy tắc bắt buộc Đài Lửa ở mọi `COMBAT` Biome 1 và tối đa 1 phòng thiếu Đài Lửa liên tiếp ở Biome 2–3.
2. **Độ khó Biome 3 & Sàn Lưới Than (`14 HP`, chu kỳ `3.2 s`):** Kiểm tra xem mật độ quái Biome 3 (`105–135 HP`) và đòn hút Đuốc (`-8%` của *Ác Linh Hút Đuốc*) có công bằng với người chơi cầm vũ khí GĐ1–GĐ2 hay không.
3. **Cân bằng Boss Cuối *Vua Nguyền Azrael* (`950 HP`, pha `70%` / `35%`):** Playtest cảm giác đọc đòn *Tia Quét Nhật Thực*, *Hắc Tinh Đuổi Bắt* (chém vỡ được khi Đuốc `>= 50%`), và cơ chế *Phản Quang Choáng* khi cả 2 Đài Lửa đấu trường cùng sáng.
4. **Nghiệm thu Art Pass Pixelorama:** Kiểm tra toàn bộ sprite `48×48` / `64×64` / `96×96` sau khi vẽ tay khớp pivot `offset`, không bị cắt mép frame khi `attack_strike`, và giữ đúng độ tương phản trên cả 3 Biome ở `480×270 Nearest`.

---

## 23. Thiết kế Chuỗi Combo 6 Đòn Mới cho Kiếm Gác Ngục / Kiếm Rỉ (`warden_blade`)

> **Phạm vi & Quy ước định danh:** Nâng cấp chuỗi combo của vũ khí kiếm mặc định slot `1` (`id: "warden_blade"`, `name_vi: "Kiếm Gác Ngục"`, `name_en: "Warden’s Rusted Blade"` — thường gọi ngắn là **Kiếm Rỉ** theo `BRIEF.md`) từ **3 đòn** (GĐ1) lên **6 đòn** có nhịp điệu và quỹ đạo đa dạng. **Giữ nguyên hoàn toàn 4 vũ khí còn lại** (*Nỏ Xương Đen*, *Song Đao Bóng Tối*, *Rìu Phán Xử*, *Đại Kiếm Lửa Ngục*) — không thêm vũ khí hay kỹ năng mới.
>
> **Trạng thái số liệu:** Đòn 1 kế thừa `windup = 0.10 s`, `active = 0.08 s`, `damage = 14` từ `game_data.gd`; đòn 6 kế thừa `hit_stop = 0.14 s` từ `sword-slash.json`. Toàn bộ bảng chuỗi 6 đòn mở rộng dưới đây gắn nhãn **`[CẦN XÁC MINH]`** qua QA playtest thực tế.

### 23.1. Nhịp điệu Tổng thể & Bảng Số liệu 6 Đòn (`[CẦN XÁC MINH]`)

- **Cấu trúc nhịp 6 đòn:** `Nhanh (1–2)` → `Đâm lướt tầm xa (3)` → `Bổ dọc (4)` → `Nén nặng (5)` → `Kết liễu toàn lực (6)`.
- **Độ dài chuỗi & Cửa sổ nối combo:**
  - `combo_count`: **`6`**
  - `combo_window`: **`0.32 s`** sau khi kết thúc `recovery` của các đòn `1..5` (ngoài ra vẫn hỗ trợ bấm đệm `combo_queued` từ `40%` pha `windup` để nối đòn tức thì ngay khi kết thúc `active`, theo `PlayerStateMachine._step_gd1_attack`). Đòn `6` kết thúc chuỗi (`combo_window = 0.00 s`, tự reset về `combo1`).
  - Tổng thời gian nối liền mạch 6 đòn (không tính hit-stop): `0.18 + 0.16 + 0.16 + 0.19 + 0.23 + 0.58 = 1.50 s` (cộng `0.42 s` hit-stop nếu cả 6 đòn đều trúng = `1.92 s` thời gian thực).
- **Tổng sát thương & Tăng tiến:** `14 + 15 + 17 + 19 + 22 + 28 = 115 dmg` (đòn cuối đạt đúng **`2.00×`** sát thương đòn đầu).

| Đòn | Tên & Động tác | Animation key (`designer`) | Hệ số dmg | Sát thương (`damages`) | `windup` (s) | `active` (s) | `recovery` (s) | `hitstop` (s) | `knockback` (`push` / `px`) | `lunge_vx` (`px/s`) | `combo_window` (s) | Hitbox (`w × h` px) | Screen shake (`amp` / `dur`) | Poise / Ngắt đòn |
|---:|---|---|---:|---:|---:|---:|---:|---:|---|---:|---:|---|---|---|
| **1** | **Hoành Trảm** *(Chém ngang từ ngoài vào)* | `combo1` | `1.00×` | **`14`** | `0.10` | `0.08` | `0.14` | `0.04` | `1.0` / `10 px` | `45` | `0.32` | `44 × 30` | `0.8 px` / `0.07 s` | `0` / Không |
| **2** | **Nghịch Thăng** *(Chém ngược chéo từ dưới lên)* | `combo2` | `1.10×` | **`15`** | `0.09` | `0.07` | `0.14` | `0.05` | `1.2` / `12 px` | `50` | `0.32` | `46 × 34` | `1.0 px` / `0.08 s` | `0` / Không |
| **3** | **Tật Đột** *(Đâm thẳng mũi kiếm về trước, lướt nhanh)* | `combo3` | `1.20×` | **`17`** | `0.08` | `0.08` | `0.15` | `0.05` | `1.4` / `14 px` | **`95`** | `0.32` | **`54 × 22`** | `1.2 px` / `0.09 s` | `0` / Không |
| **4** | **Trực Phách** *(Chém dọc từ trên đầu bổ thẳng xuống)* | `combo4` | `1.35×` | **`19`** | `0.11` | `0.08` | `0.16` | `0.06` | `1.6` / `16 px` | `45` | `0.32` | **`44 × 42`** | `1.5 px` / `0.11 s` | `0` / Không |
| **5** | **Tà Liệt** *(Vặn hông bổ chéo nặng từ vai xuống)* | `combo5` | `1.55×` | **`22`** | `0.14` | `0.09` | `0.18` | `0.08` | `2.2` / `22 px` | `60` | `0.32` | `52 × 36` | `2.0 px` / `0.14 s` | `0` / Không |
| **6** | **Tuyệt Mệnh Trảm** *(Bước dài vung kiếm toàn lực kết liễu)* | `combo6` | **`2.00×`** | **`28`** | `0.22` | `0.10` | `0.26` | **`0.14`** | **`3.4` / `34 px`** | **`85`** | `0.00` *(kết chuỗi)* | **`62 × 40`** | **`3.0 px` / `0.22 s`** | **`1` Poise + Ngắt `WINDUP`** |

> **Lưu ý không kích trên không (`air_attack`):** Khi `!is_on_floor()`, `player.gd` giữ nguyên animation `air_attack` cho đòn trên không để bảo toàn cảm giác nhảy chém và tương thích test GĐ3.

### 23.2. Hiệu ứng Thị giác, Cảm giác Đánh & Hướng dẫn Vẽ (`combo1`..`combo6`)

| Đòn (`anim_key`) | Hướng dẫn acting cho `designer` (`104×64` hoặc `48×48` theo sheet hiện hành) | VFX `sword-slash` & Phản hồi (`gameplay`) |
|---|---|---|
| **`combo1`** | Chân trước bước nhẹ, kiếm vung ngang từ hông sau ra trước ngang ngực | `scale (0.80, 0.80)`, `speed_scale 2.5`, `flip_v = false`, tia lửa thường |
| **`combo2`** | Xoay cổ tay kéo mũi kiếm từ thấp hất chéo lên quá vai | `scale (0.84, 0.84)`, `speed_scale 2.5`, **`flip_v = true`** (vệt chém ngược lên) |
| **`combo3`** | Hạ thấp trọng tâm, lao người về trước, tay duỗi thẳng đâm mũi kiếm | `scale (0.92, 0.58)` (vệt thu hẹp kéo dài theo chiều ngang), `speed_scale 2.6`, bụi chân bật ra sau |
| **`combo4`** | Nhấc kiếm thẳng qua đầu (`windup`), chém dọc từ trên xuống sát mũi chân | `scale (0.88, 1.05)`, `speed_scale 2.2`, cắt tốt quái bay thấp (*Dơi*, *Ác Linh*) |
| **`combo5`** | Vặn vai nén sâu (`0.14 s`), bổ chéo mạnh góc `45°` đầy uy lực | `scale (0.96, 0.96)`, `speed_scale 1.8`, vệt cam sáng nhẹ (`#ffd2a6`) báo sắp tới đòn kết |
| **`combo6`** *(Đòn kết liễu)* | Kéo kiếm hết cỡ ra sau (`0.22 s`, mắt lóe cam `#ffc23d`), bước dài (`85 px/s`) xoay hông vung vòng cung rộng hết biên độ | - **Vệt chém lớn nhất:** `scale (1.22, 1.22)`, `speed_scale 0.95`, `modulate` rực cam-trắng (`#ffcf86`)<br>- **Hit-stop dài nhất:** **`0.14 s`** đóng băng khung hình + pause animation/FX<br>- **Screen shake mạnh nhất:** **`3.0 px` trong `0.22 s`**<br>- **Đẩy lùi & Sparks:** Hất lùi `34 px`, bật `HitSparks` lửa/thép dày hơn (`count ×1.5`), ngắt `WINDUP` quái thường & gây `1` Poise lên Elite/Boss |

### 23.3. Kiểm chứng Cân bằng qua GĐ1 / GĐ2 / GĐ3 (`[CẦN XÁC MINH]`)

- **Quái thường Biome 1 (*Dơi* `28 HP`, *Phù Thủy* `38 HP`, *Tù Nhân* `45 HP`):**
  - 2 nhát đầu (`14 + 15 = 29`) hạ gọn *Dơi Huyết Đêm* (`28 HP`) giống bản 3 đòn cũ (`14 + 16 = 30`).
  - 3 nhát đầu (`14 + 15 + 17 = 46`) hạ được *Phù Thủy Tro Tàn* (`38 HP`) và *Tù Nhân Xiềng Sắt* (`45 HP`) — giữ nguyên nhịp tiêu diệt 3-nhát ở Biome 1, trong khi đòn 3 là cú đâm lướt `95 px/s` giúp đuổi theo *Phù Thủy* khi vừa áp sát!
- **Quái Biome 2 (`42 / 60 / 85 HP`) & Biome 3 (`54 / 64 / 105 / 135 HP`):**
  - 4 nhát (`65 dmg`) đủ hạ *Bộ Xương Cầm Giáo* (`60 HP`) và *Tế Tư Huyết Ấn* (`64 HP`); trọn 6 nhát (`115 dmg`) hạ đẹp *Hắc Kỵ Sĩ Xiềng Lửa* (`105 HP`) trong 1 chuỗi nếu giữ được Đuốc sáng hoặc đứng góc an toàn.
- **Boss *Malakor* (`650 HP`) & *Vua Nguyền Azrael* (`950 HP`):**
  - Cửa sổ `Recovery` của Boss dài `0.50–0.75 s`: người chơi thường tung an toàn `2–3` nhát (`29–46 dmg`), hoặc mạo hiểm nối tới nhát `5–6` (`22 + 28 = 50 dmg` + `1` Poise) khi Boss bị choáng/đâm tường (`0.70–0.75 s`).
  - Không lấn át vai trò của 4 vũ khí còn lại: *Song Đao* vẫn dẫn đầu sát thương dồn nhanh & chí mạng (`0.68 s` / chuỗi), *Rìu Phán Xử* vẫn mạnh nhất về phá giáp/Poise (`2×` Poise mọi đòn) & hất văng, *Đại Kiếm Lửa Ngục* vẫn có tầm quét rộng nhất (`68×44 px`) + Thiêu Đốt/Chói Sáng, còn *Nỏ Xương Đen* giữ vai trò tầm xa an toàn.

### 23.4. Ghi chú Tương thích Code & Test cho `gameplay` (Không phá test cũ)

1. **Giữ nguyên ID & Tên trong `game_data.gd`:** Giữ `"id": "warden_blade"` và `"name_vi": "Kiếm Gác Ngục"` (`"name_en": "Warden’s Rusted Blade"`). Không đổi sang `"rusted_sword"` vì `test_gd1_seams.gd` (dòng 89–90, 299) và `test_gd1_frontend.gd` (dòng 100) đang assert trực tiếp `"warden_blade"` và `"Kiếm Gác Ngục"`.
2. **Giữ nguyên Seam 1 (`PlayerStateMachine`) & GĐ0 (`test_seams.gd`):** `PlayerStateMachine._step_gd1_attack()` đã hỗ trợ động mảng `weapon_steps` có độ dài bất kỳ; nhánh GĐ0 (`weapon_steps.is_empty()`) giữ nguyên nên `test_seams.gd` không bị ảnh hưởng.
3. **Tương thích `test_gd1_gameplay.gd` (dòng 77–108):** Test này nạp `GameData.get_weapon(0)`, chạy step 0 qua `0.10 s` windup và `0.08 s` active rồi kiểm tra `attack_step_index == 1`. Vì **Đòn 1** trong thiết kế mới giữ nguyên `windup = 0.10 s` và `active = 0.08 s`, test Seam 1 này **vẫn PASS tự động**.
4. **Điểm cần cập nhật có kiểm soát ở `test_gd1_seams.gd` & `player.gd` / `knight_red_cape.json`:**
   - `test_gd1_seams.gd` (dòng 91) đang assert cứng `w0.get("damages", []) == [14, 16, 26]` → khi `gameplay` áp dụng chuỗi 6 đòn vào `game_data.gd`, cần cập nhật assertion này sang `[14, 15, 17, 19, 22, 28]` (và `combo_count == 6`).
   - `player.gd` (`_resolve_attack_anim_name`, dòng 929) hiện chỉ map `["combo1", "combo2", "combo3"]` → cần mở rộng sang `["combo1", "combo2", "combo3", "combo4", "combo5", "combo6"]`, **với fallback an toàn** về `combo3` / `combo1` nếu `SpriteFrames` chưa có frame `combo4..6` để `test_gd3_gameplay.gd` (dòng 260, 309, 314–316) không fail trước khi `designer` vẽ xong `combo4..6`.

---

## 24. GĐ4 — Dark Fantasy Art Bible & Atmosphere

> **Phạm vi & Ràng buộc GĐ4:** Mục này chốt **Art Bible Dark Fantasy** và **bản đồ không khí / VFX** cho toàn bộ 3 biome, đồng bộ trực tiếp với tạo hình hiệp sĩ áo choàng đỏ (`godot/art/knight/idle.png`, `knight_red_cape.json`). **Tuyệt đối KHÔNG thay đổi** luật chơi, số liệu cân bằng (`HP`, sát thương, tốc độ, cooldown, Poise, kinh tế Cells), độ khó, số vũ khí (`5` vũ khí), không thêm biome hay quái mới. Các mục §1–§23 trước đó được giữ nguyên lịch sử.

### 24.1. Quy tắc Chung Dark Fantasy (Đồng bộ `knight_red_cape`)

Tham chiếu trực tiếp từ sprite chuẩn nhân vật chính (`knight_red_cape`, canvas `104×64`, pivot `(52, 59)`, offset `(0, -27)`):
- **Ngôn ngữ hình thể & chất liệu chủ đạo:** Giáp sắt tối ánh tím-xám (`#13131B` → `#282A38` → `#4F5568` → highlight thép `#8E98AB`), tỷ lệ sắc nét, chân bọc giáp thanh gọn, áo choàng vải dày rách tà đỏ thẫm (`#360A15` → `#5C1324` → `#8A2036`), cùng đèn/đuốc hông tỏa ánh cam vàng ấm (`#FFB84D` / `#FF7A1A`).
- **4 Quy tắc Bắt buộc trên Toàn Game:**
  1. **Nền tối lạnh có chiều sâu (Anti-Flatness):** Mọi phòng chơi đều dựng đủ `3` lớp chiều sâu (`Far Parallax` mờ sương → `Mid Parallax` kiến trúc trụ/vòm/xích → `Tileset + Props` tiền cảnh), thêm gradient tối dần ở rìa trần/vực. Không để mảng tường phẳng trơn hoặc khoảng nền trống kéo dài.
  2. **Tách Silhouette bằng Rim Light & Colored Outline:**
     - Tuyệt đối không dùng đen kịt `#000000` làm viền hay đổ bóng; dùng colored dark outline theo tông từng biome (`#0D1219` B1, `#120F1A` B2, `#100914` B3).
     - Nhân vật chính và toàn bộ `15` quái/boss phải có **rim light mỏng `1 px`** ở đỉnh đầu, cầu vai, mũi vũ khí hoặc sống lưng để tách rõ silhouette khỏi tường nền tối.
  3. **Ánh sáng Đuốc Ấm Làm Điểm Neo Thị Giác:** Đèn lồng/đuốc của nhân vật, Đài Lửa và nến cháy luôn giữ tông vàng-cam ấm **`#FFB84D`** (lõi sáng) / **`#FF7A1A`** (quầng lửa) làm điểm neo dẫn mắt giữa màn sương mù lạnh của cả 3 biome.
  4. **Cấm Màu Neon Chói Lạc Tông:** Mọi yếu tố phát sáng (rêu sáng `#4BE3B0`, lửa ma trơi `#5CE1E6`, dung nham `#FF9A2E`) phải giữ sắc độ Dark Fantasy dịu mắt, có chuyển nấc tối dần ra rìa; không dùng màu RGB bão hòa `100%` kiểu sci-fi/cyberpunk.

---

### 24.2. Bảng màu & Không khí 3 Biome (Palette & Atmosphere)

| Thành phần màu | Biome 1 — Ngục Tối (*The Sunken Prison*) | Biome 2 — Hầm Mộ Tro Tàn (*The Ashen Catacombs*) | Biome 3 — Thánh Điện Lò Ngục (*The Infernal Sanctum*) |
|---|---|---|---|
| **Sâu tối / Vực (`Abyss`)** | `#0D1117` | `#100E16` | `#0A070D` |
| **Tường & Đá chính (`Mid → Lit`)** | **`#1B222C` – `#3A4656`** *(viền sáng đá `#4B596D`)* | **`#1C1924` – `#463E52`** *(tím-xám cổ mộ)* | **`#140E18` – `#322338`** *(hắc diện thạch đen-tím, cạnh đá `#493452`)* |
| **Chất liệu đặc trưng** | Rêu tối **`#1E3A2F`**; rêu phát sáng lục-ngọc dịu **`#4BE3B0`** | Tro lạnh **`#7C7685`**; xương vàng cũ **`#C7BBA4`** *(bóng `#7A705E`)* | Khe dung nham / than hồng **`#C93B1E` – `#FF9A2E`** *(lõi nóng `#FFD180`)* |
| **Ánh sáng phụ & Sương mù** | Sương mù lạnh **`#6B8299`**; tia sáng chấn song dịu | Lửa ma trơi / hồn ma ngọc lam **`#5CE1E6`** *(trầm `#2A8B94`)* | Sương tro nóng `#3B232B`; vòng rune & tàn lửa bay `#FF9A2E` |
| **Ánh sáng neo thị giác (Đuốc)** | **`#FFB84D`** / **`#FF7A1A`** | **`#FFB84D`** / **`#FF7A1A`** | **`#FFB84D`** / **`#FF7A1A`** |
| **Outline tối chuẩn** | `#0D1219` | `#120F1A` | `#100914` |

#### Định hướng Không khí từng Biome
1. **Biome 1 — Ngục Tối (*The Sunken Prison*):** Không khí nhà tù đá ngầm ẩm thấp, lạnh lẽo và mục ruỗng. Tường đá xanh-xám rỉ nước, xen song sắt gỉ, xiềng xích gắn tường, rêu ẩm phủ chân cột, rêu phát sáng `#4BE3B0` mọc thành cụm nhỏ ở khe ẩm, vũng nước dưới sàn phản chiếu ánh đuốc `#FFB84D` và ánh rêu dịu, sương mù `#6B8299` trôi sát mặt sàn, xương tù nhân rải ở góc khuất.
2. **Biome 2 — Hầm Mộ Tro Tàn (*The Ashen Catacombs*):** Không khí cổ mộ sâu thẳm u ám, tĩnh mịch và đầy hài cốt. Tông tím-xám `#1C1924`–`#463E52` phủ bụi tro `#7C7685`, hốc tường đặt hài cốt và bình tro cốt, bia đá nứt nghiêng, mạng nhện dày chằng chịt ở góc vòm, nến tàn chảy sáp xen cụm lửa ma trơi `#5CE1E6`, tro lạnh bay lơ lửng cùng bóng dơi/hồn ma nhỏ ở lớp hậu cảnh.
3. **Biome 3 — Thánh Điện Lò Ngục (*The Infernal Sanctum*):** Không khí thánh đường hắc ám cận kề Địa Ngục, áp bức và nóng rực tương phản cực mạnh. Đá hắc diện thạch đen-tím sắc cạnh `#140E18`–`#322338` nứt toác để lộ các khe dung nham và than hồng `#C93B1E`–`#FF9A2E`, dây xích sắt khổng lồ treo từ trần vòm, cột đá nứt ám vết cháy xém, tàn lửa bay lên trong lớp sương tro nóng, vòng rune cổ phát sáng dẫn tới **Cổng Địa Ngục**.

---

### 24.3. Danh sách Props từng Biome (Cho Tileset & Prop Sheet `16×16` / `32×32`)

*(Toàn bộ props đặt ở lớp trang trí trước/sau sàn & tường — không làm thay đổi hitbox nền, bục 1-way hay vị trí gameplay đã chốt).*

| Biome | Danh sách Props bắt buộc (`tileset` / `prop_sheet`) | Quy chuẩn vẽ & vị trí đặt |
|---|---|---|
| **Biome 1: Ngục Tối** | 1. **Rong rêu tối (`#1E3A2F`)** bám chân tường & mép bục<br>2. **Rêu phát sáng lục-ngọc dịu (`#4BE3B0`)** cụm nhỏ ở khe đá ẩm<br>3. **Dây leo rủ từ trần** (`2`–`3` biến thể dài `16–40 px`)<br>4. **Vết nứt đá** trên tường nền & sàn<br>5. **Mạng nhện góc tường / góc trần** (`16×16` & `32×32`)<br>6. **Vũng nước phản chiếu** trên sàn phẳng (bắt ánh rêu/đuốc)<br>7. **Đống xương / sọ tù nhân** ở góc xà lim<br>8. **Gạch vỡ rải sàn** & **song sắt / xiềng tường gỉ** | Đặt xen kẽ mỗi `3–6 tiles` để phá lặp gạch; vũng nước kết hợp `water/drip` + `water/ripples`; rêu sáng chỉ phát sáng nhẹ, không át ánh Đuốc Player |
| **Biome 2: Hầm Mộ Tro Tàn** | 1. **Bình tro cốt** (nguyên & vỡ đổ tro `#7C7685`)<br>2. **Nến tàn chảy sáp** (cụm `1–3` cây trên bệ đá/bia)<br>3. **Bia mộ nứt** khắc cổ tự (`24×32`, `16×24`)<br>4. **Mạng nhện dày** phủ vòm cửa & góc cột<br>5. **Gạch vỡ cổ mộ** & mảnh phù điêu sụt lở<br>6. **Đống hài cốt / xương vàng cũ (`#C7BBA4`)** & hốc sọ tường<br>7. **Lư / cụm lửa ma trơi (`#5CE1E6`)** sát quan tài đá | Xương giữ tông vàng ngà cổ `#C7BBA4` (tránh trắng tinh); bia mộ và bình tro đặt dọc hành lang phòng `COMBAT`/`SECRET`; nến gắn `fire/candle` |
| **Biome 3: Thánh Điện Lò Ngục** | 1. **Xích sắt treo** từ trần (`16×48` / `16×64`, biến thể thẳng & đứt)<br>2. **Khe dung nham / than hồng (`#C93B1E`–`#FF9A2E`)** nứt dọc sàn/tường nền<br>3. **Cột hắc diện vỡ** (`24×48` / `32×64`, lộ cạnh sắc `#493452`)<br>4. **Vết cháy xém ám muội** quanh bệ tường & lưới than (`Ember Grates`)<br>5. **Gạch vỡ hắc diện** & mảnh sắt nung<br>6. **Vòng rune cổ khắc sàn** (trang trí nền khu tế đàn & trước Cổng Địa Ngục) | Cạnh đá hắc diện cắt góc sắc, phản sáng nhẹ từ khe dung nham bên dưới; khe dung nham nền tách biệt rõ rệt với hazard `Ember Grates` để người chơi không nhầm vùng gây sát thương |

---

### 24.4. Định hướng Tạo hình Dark Fantasy cho Toàn bộ 15 Quái & Boss

*(Khớp **100% danh sách 15 quái/boss hiện có** trong game — giữ nguyên kích thước canvas, pivot, collider/hurtbox, chỉ số và AI state machine tại §8, §12, §13, §19, §20. Không thêm quái mới).*

| # | Biome | Tên Quái / Boss (File sheet hiện có) | Canvas | Định hướng Tạo hình Dark Fantasy (Khớp `knight_red_cape`) | Silhouette & Đọc đòn trong bóng tối |
|---:|---|---|---:|---|---|
| **1** | **B1** | **Shackled Husk** (*Tù Nhân Xiềng Sắt*)<br>`enemy_shackled_husk` | `48×48` | Xác tù nhân gầy gò lưng gù, quần áo tù rách bươm màu xám tro, còng sắt nặng ở cổ tay nối đoạn xích kéo lê dưới sàn, da tái xanh-xám lạnh | Dáng khom rõ khác dáng thẳng của Player; mắt lóe đỏ `#D92638` + gồng xiềng ra sau khi `WINDUP` |
| **2** | **B1** | **Nightblood Bat** (*Dơi Huyết Đêm*)<br>`enemy_nightblood_bat` | `32×32` | Dơi ngục tối sải cánh rách sắc nhọn, màng cánh tím-đen pha vệt máu thẫm, tai nhọn dài, nanh trắng sắc | Viền cánh bắt rim lạnh `#6B8299` tách khỏi trần tối; khi `TELEGRAPH` viền cánh & mắt lóe đỏ rõ rệt |
| **3** | **B1** | **Ashen Cultist** (*Phù Thủy Tro Tàn*)<br>`enemy_ashen_cultist` | `48×48` | Tín đồ mặc áo choàng mũ trùm rách màu chàm-tro phủ bụi, mặt nạ xương/che kín, tay cầm trượng sắt đầu nứt âm ỉ tàn hỏa | Mũ trùm cao + gậy trượng tạo silhouette chữ T/I dễ nhận; quả cầu tàn đỏ-cam tụ ở đầu trượng khi `CAST_WINDUP` |
| **4** | **B1** | **Faceless Warden** (*Cai Ngục Vô Diện* — **Elite**) <br>`enemy_faceless_warden` | `64×64` | Thân hình đồ sộ, giáp sắt rỉ nặng nề, mặt nạ sắt trơn vô diện có khe hở tối, vai quấn xích sắt lớn, vác đại phủ ngục tối to bản | Lưỡi đại phủ rộng tạo silhouette nặng nề áp đảo; khe mặt nạ & lưỡi rìu lóe đỏ-cam `#FF7A1A` khi `CLEAVE`/`CHARGE`; Cuồng Bạo tỏa tàn lửa |
| **5** | **B1** | **Malakor** (*Đại Cai Ngục Malakor* — **Boss B1**)<br>`boss_malakor_sheet` | `96×96` | Cai ngục bất tử khổng lồ: mũ giáp sừng gãy, áo choàng da rách tả tơi, ngực hở lộ lồng xương rực than hồng, tay cầm búa xiềng khổng lồ & móc xích | Khối vai rộng + búa xích dài, rim sáng thép/đồng lạnh; pha 2–3 lồng ngực & đầu búa rực `#FF7A1A`/`#C93B1E` cực dễ đọc |
| **6** | **B2** | **Bone Spearman** (*Bộ Xương Cầm Giáo* — *Crypt Spearman*)<br>`bone_spearman_sheet` | `48×48` | Chiến binh xương vàng cũ (`#C7BBA4`), đội mũ sắt cổ mộ vỡ nửa, khoác mảnh giáp ngực rỉ, cầm trường giáo sắt dài mũi sắc | Mũi giáo vươn dài tách khỏi thân xương mảnh; đầu mũi giáo lóe đỏ + kéo giáo lùi sâu khi `WINDUP` |
| **7** | **B2** | **Cursed Bell-Bearer** (*Kẻ Đập Chuông Nguyền*)<br>`bell_cursed_sheet` | `64×64` | Gã khổng lồ gù lưng mặc áo tế cổ mộ rách nát phủ tro `#7C7685`, mang **quả chuông đồng nứt khổng lồ** khắc phù văn trên vai/hai tay | Quả chuông đồng xám-xanh rêu kích thước lớn tạo khối tròn đặc trưng ngay cả trong bóng tối; thân chuông rung và lóe sóng ngọc-đỏ khi `BELL_SLAM` |
| **8** | **B2** | **Lantern Wraith** (*Hồn Ma Lồng Đèn*)<br>`lantern_wraith_sheet` | `48×48` | Bóng ma không chân mặc khâm liệm rách trôi lơ lửng, đầu trùm kín tối sẫm, tay nâng **lồng đèn sắt rèn cháy lửa ma trơi `#5CE1E6`** | Vạt áo liệm xé tà dưới + điểm sáng lồng đèn `#5CE1E6` neo thị giác; lúc tụ bắn kép lồng đèn chớp ngọc-đỏ phát `2` tia ngắm |
| **9** | **B2** | **Ashen Inquisitor / Judge** (*Thẩm Phán Tro Tàn* — **Elite B2**)<br>`ashen_judge_sheet` | `64×64` | Dáng cao thanh mảnh đầy uy nghi kiểu hiệp sĩ tối: mũ giáp mặt nạ khâu/song sắt, áo choàng dài màu tro-tím xé tà, cầm **lưỡi hái hai đầu / trường liêm cổ mộ** | Đường cong lưỡi hái rộng + áo choàng bay tạo silhouette sắc bén; khi `SHADOW_STEP` tan thành đám tro `#7C7685` rồi lóe tia cảnh báo sau lưng Player |
| **10** | **B3** | **Cinder Knight** (*Hắc Kỵ Sĩ Xiềng Lửa*)<br>`cinder_knight_sheet` | `48×48` | Kỵ sĩ hắc ám đồng điệu trực tiếp với `knight_red_cape` nhưng tà ác: giáp sắt đen ám muội có khe nóng đỏ, quấn xích sắt, tay cầm **khiên tháp nặng & kiếm răng cưa** | Tư thế thủ khiên mặt trước rõ ràng (mép khiên bắt rim than hồng); khi vỡ thế khiên trong ánh Đuốc, khiên bật mở để lộ thân |
| **11** | **B3** | **Blood Sigil Acolyte** (*Tế Tư Huyết Ấn*)<br>`blood_acolyte_sheet` | `48×48` | Tư tế mặc lễ bào đỏ thẫm-đen viền vàng xỉn, mũ tế cao nhọn, tay cầm cuốn sách huyết ấn hoặc dao nghi lễ lơ lửng ấn ký đỏ | Mũ nhọn + vòng huyết ấn lơ lửng sau lưng; vẽ tia đỏ mảnh khi `BLOOD_BOLT` và giơ tay tạo vòng rune đỏ dưới chân Player khi `BLOOD_SIGIL` |
| **12** | **B3** | **Wick Leech Imp** (*Ác Linh Hút Đuốc*)<br>`wick_leech_sheet` | `48×48` | Tiểu quỷ cánh dơi xương xẩu, da đen tím nhăn nheo, miệng rộng nhe nanh, hai tay vuốt dài cháy leo lét màu tím-đỏ hút lửa | Cánh xương xòe rộng + đuôi móc dài; khi hút được Đuốc, quanh thân nổi quầng lửa cam-tím cho người chơi biết hạ nó sẽ hồi `+10%` Đuốc |
| **13** | **B3** | **Obsidian Goliath** (*Cự Khối Tro Sắt*)<br>`obsidian_goliath_sheet` | `64×64` | Khối người đá hắc diện thạch (`#140E18`–`#322338`) ghép xích sắt nung đỏ `#C93B1E`–`#FF9A2E`, một tay là **tạ xích sắt khổng lồ** | Khối vai bất đối xứng đồ sộ với các khe nứt nham thạch dọc thân; kéo tạ xích sáng rực cam trước khi quăng hoặc giáng xuống |
| **14** | **B3** | **Obsidian Gatekeeper** (*Kẻ Gác Cổng Hắc Diện* — **Elite B3**)<br>`obsidian_gatekeeper_sheet` | `64×64` | Hộ vệ giáp hắc diện nguyên khối, mũ chiến binh khép kín có cặp sừng ngắn gãy, tay phải cầm **hắc đại đao** bản lớn, tay trái quấn **xích hút sáng** | Dáng đứng vững chãi, đường cắt hắc đại đao dài sắc nét với rim cam-tím; pha `LEAP_SLAM` giơ đao vọt lên cao dễ đọc quỹ đạo rơi |
| **15** | **B3** | **Vua Nguyền Azrael** (*Azrael, Sovereign of the Hell Gate* — **Boss cuối**)<br>`boss_azrael_sheet` | `96×96` | Chúa tể hắc ám cao lớn vượt trội Player: vương miện gai hắc diện nứt, áo choàng tà rách dài đen-đỏ, giáp ngực chạm khắc rune cổ, **song kiếm huyết hỏa / hắc kiếm dài** | Vương miện gai + đôi cánh áo choàng tà lớn tạo silhouette vương giả uy nghiêm; mắt & khe giáp sáng sắc lạnh tương phản với ánh kiếm đỏ-tím qua 3 pha |

---

### 24.5. Bản đồ Phân bổ 17 Hiệu ứng `pixelfx` GĐ4 (`13` Bối cảnh + `4` Combat)

*(Xuất từ thư viện `tools/pixelfx/src/fx/` bằng `node tools/render.mjs <id> --sheet --no-actor` kèm bảng màu `--opts '{"palette": [...]}'` đồng bộ từng biome — không dùng màu neon chói).*

#### A. 13 Hiệu ứng Bối cảnh & Môi trường (`Ambient / Props / Portals`)

| # | ID `pixelfx` | Vai trò thị giác (Dark Fantasy) | Phân bổ Biome & Sự kiện cụ thể | Gợi ý Recolor Palette (Hex) |
|---:|---|---|---|---|
| **1** | `fire/brazier` | Ngọn lửa Đài Lửa cháy ổn định, làm điểm neo ấm trên toàn màn | **Biome 1, 2, 3:** Tại tất cả Đài Lửa (`Brazier`) ở điểm Checkpoint & đấu trường Boss | `#4D1608` → `#C93B1E` → `#FF7A1A` → `#FFB84D` → `#FFE6A3` |
| **2** | `fire/candle` | Ngọn nến tàn nhỏ lập lòe trên bia mộ & bệ nghỉ | **Biome 2:** Các cụm nến tàn trên bia mộ/tường; **Rest Station** (cạnh Shop/Altar) | `#4D1608` → `#C94B18` → `#FF7A1A` → `#FFB84D` → `#FFF0BD` |
| **3** | `fire/spirit-flame` | Đốm lửa ma trơi lạnh lập lòe không tỏa nhiệt | **Biome 2:** Trên quan tài đá, bình tro cốt và quanh khu vực *Hồn Ma Lồng Đèn* | `#112D38` → `#206370` → `#2A8B94` → `#5CE1E6` → `#BFF6F7` |
| **4** | `water/drip` | Giọt nước ngầm rỉ từ trần đá rơi thẳng xuống sàn | **Biome 1:** Dọc trần *Xà Lim*, *Hành Lang Xiềng Xích*, *Sảnh Giam Tầng Sâu* | `#1B222C` → `#3A4656` → `#6B8299` → `#A8C0D6` |
| **5** | `water/ripples` | Vòng gợn sóng mặt nước phản chiếu khi giọt rơi hoặc Player lướt qua | **Biome 1:** Đặt trùng tọa độ mặt trên các **vũng nước phản chiếu** trên sàn chính | `#1B222C` → `#3A4656` → `#6B8299` → `#9CB8D4` |
| **6** | `weather/fog` | Lớp sương mù mỏng trôi chậm sát mặt đất tạo chiều sâu | **Biome 1:** Sương lạnh `#6B8299` (alpha thấp)<br>**Biome 2:** Sương tro `#7C7685` | B1: `#1B222C` → `#4A5D70` → `#6B8299`<br>B2: `#1C1924` → `#463E52` → `#7C7685` |
| **7** | `weather/god-rays` | Chùm sáng xiên qua chấn song hoặc vòm đá đổ nát | **Biome 1:** Qua cửa sổ chấn song<br>**Biome 2:** Qua vòm đá nứt tầng cổ mộ | B1: `#3A4656` → `#6B8299` → `#B8CEE0`<br>B2: `#463E52` → `#7C7685` → `#C7BBA4` |
| **8** | `weather/fireflies` *(recolored)* | Hạt bụi tro / đốm ma trơi / tàn lửa bay lơ lửng theo gió nhẹ | **Biome 2:** Hạt tro `#7C7685` & đốm hồn `#5CE1E6`<br>**Biome 3:** Tàn lửa bay `#C93B1E`–`#FF9A2E` | B2: `#2A8B94` → `#5CE1E6` → `#C7BBA4`<br>B3: `#C93B1E` → `#FF7A1A` → `#FF9A2E` |
| **9** | `critters/bat` | Dơi nền bay lượn ở hậu cảnh vòm trần (chỉ trang trí, không hitbox) | **Biome 1 & Biome 2:** Bay thoáng qua ở lớp mid-parallax khi Player tiến vào hành lang tối | `#0D1117` → `#1B222C` → `#3A4656` |
| **10** | `critters/wisp` | Bóng hồn ma nhỏ trôi dạt xa xa ở lớp hậu cảnh cổ mộ | **Biome 2:** Trôi chậm ở lớp nền sau các phòng *Hầm Mộ Tro Tàn* | `#1C1924` → `#2A8B94` → `#5CE1E6` |
| **11** | `arcane/portal` | Cổng xoáy thoát màn & **Cổng Địa Ngục** cuối run | **Biome 1 & 2:** Cổng chuyển tầng ánh ngọc dịu<br>**Biome 3 (Exit):** Cổng Địa Ngục xoáy đỏ-cam-vàng | B1/B2: `#1E3A2F` → `#2A8B94` → `#4BE3B0`<br>B3: `#322338` → `#C93B1E` → `#FF9A2E` → `#FFB84D` |
| **12** | `arcane/rune-circle` | Vòng rune cổ phát sáng trên sàn tế đàn & cửa phong ấn | **Biome 1, 2, 3:** Phòng `RUNE_LOCK`, bệ `MutationAltar` ở Trạm Nghỉ, và sàn Thánh Điện Biome 3 | B1/B2: `#2A8B94` → `#5CE1E6`<br>B3: `#8F2216` → `#C93B1E` → `#FF9A2E` |
| **13** | `spawn/dissolve-burn` | Hiệu ứng tan rã thành tro / than hồng | **Cả 3 Biome:** Quái thường & Elite tan biến khi chết; tường bí mật `secret_wall_crack` mở lối | `#1C1924` → `#7C7685` → `#C93B1E` → `#FFB84D` |

#### B. 4 Hiệu ứng Combat (`Hit / Crit / Guard / Dark Magic`)

| # | ID `pixelfx` | Vai trò trong Combat | Kích hoạt tại sự kiện game | Gợi ý Recolor Palette (Hex) |
|---:|---|---|---|---|
| **14** | `impacts/hit-spark` | Tia lửa va chạm thép/xương rõ trọng lượng mỗi nhát trúng | **Toàn game (Biome 1–3):** Khi đòn đánh của `knight_red_cape` (`Kiếm`, `Song Đao`, `Rìu`, `Đại Kiếm`, `Nỏ`) chạm quái hoặc khi quái đánh trúng Player | `#8A2036` → `#FF7A1A` → `#FFB84D` → `#FFF0BD` |
| **15** | `impacts/crit-hit` | Lóe xung kích sắc nét báo đòn nặng / chí mạng | **Toàn game (Biome 1–3):** Đòn kết `combo6` của *Kiếm Gác Ngục*, cú chí mạng sau lưng/sau dodge của *Song Đao*, hoặc nhát nặng *Rìu Phán Xử* / *Đại Kiếm Lửa Ngục* phá thế | `#C93B1E` → `#FF9A2E` → `#FFB84D` → `#FFFFFF` |
| **16** | `impacts/shield-block` | Tia lửa + sóng bật ngang báo đòn bị khiên chặn giảm sát thương | **Biome 3:** Khi đòn đánh trực diện chạm thế thủ khiên của *Hắc Kỵ Sĩ Xiềng Lửa* (`Cinder Knight`) ở ngoài vùng sáng Đuốc `50–100%` | `#322338` → `#7C7685` → `#C7BBA4` → `#FF9A2E` |
| **17** | `shadow/dark-explosion` | Vụ nổ tà thuật / huyết ấn tối đặc trưng của phe nguyền rủa | **Biome 1–3:** Cầu tàn hỏa *Phù Thủy Tro Tàn*, *Huyết Ấn* nổ của *Tế Tư Huyết Ấn* (`Blood Sigil Acolyte`), và chuyển pha của Boss *Malakor* / *Vua Nguyền Azrael* | `#140E18` → `#463E52` → `#8A2036` → `#C93B1E` → `#FF7A1A` |

> **Ghi chú phối hợp với VFX GĐ0–GĐ3 hiện có:** `17` hiệu ứng GĐ4 trên bổ sung hoàn chỉnh cho bộ `8` VFX đã có trong `godot/fx/` (`torch`, `sword-slash`, `heavy-cleave`, `ground-slam`, `fire-ring`, `flame-pillar`, `double-slash`, `scythe-reap`), giữ nguyên toàn bộ timing `windup` / `hit-stop` / `recovery` đang chạy ổn định trong gameplay.

---

### 24.6. Quy tắc Chọn lọc Môi trường, Props & Đèn Lồng (GĐ4 Polish)

> **Ràng buộc GĐ4 Polish:** Mục này chỉ siết **mật độ chọn lọc thị giác** cho FX môi trường, props sàn và đèn lồng nhân vật để màn chơi sạch, dễ đọc combat và giữ đúng không khí Dark Fantasy. Giữ nguyên toàn bộ §1–§24.5; **KHÔNG** thay đổi luật chơi, số liệu cân bằng, độ khó, số vũ khí (`5` vũ khí), không thêm biome, quái hay hiệu ứng mới.

#### A. Quy tắc Chọn lọc FX Bối cảnh theo Loại phòng

- **Giới hạn cứng (Cap):**
  - **Mỗi phòng:** tối đa **`1–2` FX nền** (tuyệt đối không dồn `3+` FX nền chồng cùng lúc trong một phòng).
  - **Toàn biome:** **`MAX_FX_PER_BIOME <= 14`** (áp dụng cho FX nền đặt theo phòng; không tính VFX combat phát sinh động lúc giao chiến).
- **Bảng phân bổ FX nền theo loại phòng:**

| Loại phòng | Số FX nền tối đa | Quy tắc chọn lọc & Ví dụ áp dụng |
|---|---:|---|
| **`START`** | **`0–1`** *(nhẹ)* | Giữ khung hình mở đầu thoáng, tập trung vào nhân vật & ánh đèn lồng; tối đa `1` FX nhẹ (`weather/god-rays` hoặc `weather/fog` mỏng). |
| **`EXIT`** | **`0–1` phụ** *(+ `portal`)* | Ưu tiên **`arcane/portal`** gắn trên `ExitGate` làm điểm neo duy nhất; chỉ kèm tối đa `1` FX phụ nhẹ (hoặc `0` FX phụ). |
| **`COMBAT` / `TRANSIT` / `SHOP` / `REST`** | **`1`** *(chủ đạo)* | Chọn đúng `1` FX chủ đạo phù hợp biome, không chồng nhiều lớp gây nhiễu khi né đòn hoặc đọc telegraph quái (vd: B1 `water/drip` + `ripples` tại vũng nước hoặc `fog`; B2 `fire/candle` hoặc `spirit-flame`; B3 `rune-circle` hoặc `fireflies` dịu). |
| **`BOSS` / `ELITE` / `SECRET`** | **`2`** *(có chủ đích)* | Giàu không khí nhất trong giới hạn cho phép: tối đa `2` FX bổ trợ chiều sâu mà không che silhouette chiến đấu (vd: `shadow-tendrils` + `spirit-flame`, hoặc `fog` + `spore-burst` / `rune-circle`). Chỉ dùng FX có sẵn, không thêm effect mới. |

- **Mật độ Đom đóm / Tàn lửa (`weather/fireflies`):**
  - **Giảm một nửa (`-50%`)** mật độ xuất hiện so với mức rải cũ: giảm số điểm đặt trên toàn biome (tối đa **`2–3` điểm/biome**, không rải liên tiếp nhiều phòng liền kề).
  - Hạ độ nổi thị giác: **`alpha / opacity` dịu (`0.35–0.50`)** và **`speed_scale` chậm (`0.55–0.75`)** `[CẦN XÁC MINH khi playtest]` để tạo chiều sâu êm mắt, không gây rối màn hình hay lẫn với đạn/tia lửa combat.

#### B. Quy tắc Đặt Cỏ/Lá & Props Sàn

- **Mật độ & Cap:**
  - Đặt **thưa theo cụm có chủ đích**: **`1–3` cụm / phòng**.
  - Tổng cap toàn biome: **`MAX_FLOOR_PROPS_PER_BIOME <= 24`** (tính cho cỏ/lá, bụi rêu & props sàn trang trí).
- **Vị trí đặt:**
  - Tập trung tại các điểm neo kiến trúc: **gần góc tường**, **chân cột**, **mép bục** hoặc **quanh Đài Lửa (`Brazier`)**.
  - **Tuyệt đối không rải đều thành dải liên tục** phủ kín dọc mặt sàn.
- **Kích thước, Neo sàn & Thứ tự lớp (`z_index`):**
  - **Đa dạng cỡ:** Mỗi cụm phối hợp nhiều kích cỡ khác nhau (nhỏ / vừa / lớn, biến thể cao–thấp) để phá cảm giác lặp tile.
  - **Chạm sát mặt sàn:** Gốc prop phải rõ ràng và căn chuẩn **`bottom = floor_y`** (không lơ lửng, không chìm nửa gốc vào gạch).
  - **Hiển thị trước địa hình:** Đặt ở **`z_index >= 1`** (trước lớp tileset địa hình) để không bị gạch sàn tối che chân prop, đồng thời giữ phía sau nhân vật, quái và VFX combat để không che tầm nhìn chiến đấu.

#### C. Quy tắc Đèn Lồng Nhân vật (Chống Vẽ Trùng)

- **Đúng `1` đèn lồng duy nhất:** Nhân vật chính chỉ hiển thị **đúng `1` đèn lồng** tại mọi thời điểm.
- **Nguồn hiển thị chuẩn:** Dùng duy nhất node **`VisualPivot/LanternSprite`** với asset **`res://art/player_lantern_prop.png`**, tự nhún theo nhịp chuyển động của nhân vật và điều chỉnh độ sáng / mờ / tắt theo **`torch_tier`** (đồng bộ 4 nấc Đuốc tại §4).
- **Cấm vẽ trùng trên sprite sheet:** **Không vẽ đèn lồng thứ 2** lên các sprite sheet nhân vật trong **`godot/art/knight/*.png`** để tránh lỗi chồng hai đèn lồng hoặc còn hình đèn sáng khi Đuốc đã tắt (`0%`).

---

## 25. GĐ5 — Thiết kế lại theo Blasphemous (1 Kiếm + Kỹ năng, Fervour, Prayers, Beads, Hearts, Bình máu, Parry/Execution & Di chuyển)

> **Phạm vi & Ràng buộc GĐ5:** Mục này định nghĩa bản thiết kế lại hệ thống chiến đấu, xây dựng nhân vật và di chuyển theo phong cách **Blasphemous** (nặng tay, dứt khoát, xoay quanh 1 thanh kiếm duy nhất cùng Fervour, Prayers, Rosary Beads, Sword Hearts, Bình Huyết Lộ và Parry/Execution).
> - **Giữ nguyên tuyệt đối:** Toàn bộ §1–§24 được bảo toàn làm lịch sử thiết kế; **KHÔNG đổi** luật Đuốc (`1.8%/s`, 4 nấc sáng, Đài Lửa), tiền tệ `Cells`, cấu trúc **3 Biome** (*Ngục Tối*, *Hầm Mộ Tro Tàn*, *Thánh Điện Lò Ngục*) và **15 Quái / Boss** (*Malakor*, *Vua Nguyền Azrael*) — không thêm biome hay quái mới.
> - **Trạng thái số liệu:** Toàn bộ số liệu cân bằng mới ở §25 gắn nhãn **`[CẦN XÁC MINH]`** cho đến khi QA playtest GĐ5 xác nhận.

---

### 25.1. 1 Vũ khí Duy nhất & Di trú Save Cũ (Save Migration)

- **Vũ khí duy nhất:** **Kiếm Gác Ngục** (`id: "warden_blade"`, `name_vi: "Kiếm Gác Ngục"`, `name_en: "Warden’s Rusted Blade"`).
  - Giữ nguyên chuỗi **combo 6 đòn** đã chốt ở **§23**: sát thương `[14, 15, 17, 19, 22, 28]` (tổng `115 dmg`), `combo_window = 0.32 s`, đòn 6 (`Tuyệt Mệnh Trảm`) có `hitstop = 0.14 s` và `+1` Poise.
- **Xóa hoàn toàn khỏi gameplay, Shop, Blueprint & InputMap:**
  - Xóa 4 vũ khí: *Nỏ Xương Đen* (`blackbone_crossbow`), *Song Đao Bóng Tối* (`twin_shadowfangs`), *Rìu Phán Xử* (`executioner_cleaver`), và Blueprint *Đại Kiếm Lửa Ngục* (`hellfire_greatsword`).
  - Xóa toàn bộ phím chuyển vũ khí: `1–5` (`weapon_1..weapon_5`), `Q`, `R`, `Tab` (`weapon_next`).
  - Xóa toàn bộ **3 Mutation cũ** (§15.2: *Ngọn Lửa Không Tắt*, *Huyết Tế Bóng Tối*, *Phản Đòn Tro Tàn*), thay thế bằng hệ thống **8 Rosary Beads** (§25.5).
- **Quy tắc Di trú Save Cũ (`user://hell_gate_save.json`):**
  - Khi nạp save cũ từ GĐ2–GĐ4 có trường blueprint `hellfire_greatsword` đã mở khóa (`unlocked == true`), hệ thống tự động xóa blueprint cũ và hoàn **`+60 Cells`** vào quỹ Meta (kèm cờ `gd5_migrated: true` để chỉ hoàn đúng 1 lần).
  - Nếu save cũ đang góp dở blueprint `hellfire_greatsword` (`contributed_cells > 0` và `unlocked == false`), hoàn nguyên đúng số `contributed_cells` đã góp (tối đa `60 Cells`) vào quỹ Meta.

---

### 25.2. 4 Nhánh Kỹ năng Kiếm (`sword_skills`) `[CẦN XÁC MINH]`

- **Cơ chế mở khóa & mua:**
  - **Meta (Lò Luyện Hồn):** Người chơi nộp `Cells` để mở khóa các nhánh kỹ năng vào **pool khả dụng** của run (mặc định mở sẵn T1 của `charged_slash` hoặc toàn bộ nhánh T1 xuất hiện dần theo tiến bộ Meta; giá mở pool Meta = `30 Cells` / nhánh `[CẦN XÁC MINH]`).
  - **Trong Run (Shop / Đền Sám Hối):** Mua trực tiếp kỹ năng đang có trong pool bằng `Cells`: **Tầng 1 (T1) = `40 Cells`**, **Tầng 2 (T2) = `80 Cells`** *(bắt buộc đã sở hữu T1 của nhánh đó trong run hiện tại)*. Kỹ năng mua trong run tồn tại suốt run đó và reset khi chết.

| # | ID Chuẩn | Tên Kỹ năng | Kích hoạt | Tầng 1 (`40 Cells`) — Thông số & Cảm giác tay | Tầng 2 (`80 Cells`) — Nâng cấp |
|---:|---|---|---|---|---|
| **1** | `charged_slash` | **Tích Lực Trảm** *(Charged Slash)* | Giữ `Attack` (`J`/`LMB`) trên đất rồi thả | - Thời gian giữ tích đầy: **`0.55 s`** (kiếm lóe sáng vàng-cam khi đầy).<br>- Sát thương: **`×1.5`** sát thương đòn kiếm nặng cơ sở (**`24 × 1.5 = 36 dmg`**).<br>- Timing: `W: 0.14 s` → `A: 0.10 s` → `R: 0.24 s`, Hitbox **`60 × 38 px`**, `hitstop 0.14 s`, `shake 2.8 px`, **`+2` Poise** (phá thế khiên *Hắc Kỵ Sĩ*). | - Giảm thời gian giữ tích còn **`0.35 s`**.<br>- Khi thả lúc đầy lực, phóng thêm **Tia Kiếm Khí Sáng** bay ngang (`20 dmg`, hitbox `24 × 14 px`, tốc độ `340 px/s`, tầm `220 px`, xuyên mục tiêu, tự tỏa sáng làm quái bóng tối bị Chói Sáng `2.0 s`). |
| **2** | `plunge_attack` | **Bổ Nhào Xuyên Tâm** *(Plunge Attack)* | `Down (S/↓) + Attack` khi đang trên không (`!is_on_floor()`) | - Lao thẳng xuống tốc độ **`vy = 480 px/s`**, khóa ngang.<br>- Sát thương tăng theo độ cao rơi `fall_h` (px): **`18 .. 42 dmg`**, công thức `clamp(18 + (fall_h - 32) * 0.25, 18, 42)` *(đạt tối thiểu `18` ở `<= 32 px`, tối đa `42` ở `>= 128 px`)*.<br>- Hitbox **`30 × 38 px`**, `recovery` chạm đất `0.22 s`, `hitstop 0.10 s`, **`+1` Poise**. | - Khi chạm đất kích nổ **Sóng Xung Kích** lan 2 bên (bán kính **`56 px`**, cao `24 px`), gây thêm **`18 dmg`**, hất văng quái xung quanh **`38 px`**, ngắt `WINDUP` quái thường và gây **`+2` Poise**. |
| **3** | `dash_strike` | **Lao Né Đột Kích** *(Dash Strike)* | Bấm `Attack` trong lúc đang trượt né (`SLIDE`) | - Cắt ngang hoạt ảnh trượt để lao đâm thẳng về trước (`lunge_vx = 260 px/s` trong `0.14 s`).<br>- Sát thương: **`24 dmg`**, hitbox dài **`58 × 26 px`**, `W: 0.06 s` → `A: 0.12 s` → `R: 0.20 s`, `hitstop 0.07 s`, kế thừa `0.08 s` i-frames đầu đòn. | - Tạo thêm **Sóng Kiếm Quét Trên/Dưới** quanh mũi đâm: mở rộng hitbox lên **`66 × 52 px`** (cắt trúng cả quái bay thấp & quái sát sàn), tăng tổng sát thương lên **`34 dmg`** (`24` đâm + `10` sóng). |
| **4** | `blood_projectile` | **Đạn Máu** *(Blood Projectile)* | Phím riêng **`I`** (`blood_projectile`) | - Tiêu hao: **`20 Fervour`**.<br>- Phóng 1 lưỡi đạn máu đỏ thẫm về trước: **`22 dmg`**, hitbox `16 × 10 px`, tốc độ **`320 px/s`**, tầm tối đa **`240 px`** (vỡ khi chạm tường), `W: 0.12 s` → `A: 0.06 s` → `R: 0.16 s`, cooldown **`0.45 s`**. | - Đạn máu trở thành **Boomerang Huyết**: khi bay hết tầm `240 px` (hoặc sau khi xuyên tối đa `2` mục tiêu) sẽ **quay ngược về vị trí Player** (`360 px/s`), xuyên mục tiêu và gây thêm **`16 dmg`** ở lượt về (tổng tối đa `38 dmg`). |

---

### 25.3. Hệ thống Fervour (Nhiệt Huyết / Lòng Sùng Kính) `[CẦN XÁC MINH]`

- **Tài nguyên phép & kỹ năng máu:** Thanh **Fervour** hiển thị ngay dưới thanh HP trên HUD (tông lam-tím / huyết quang).
- **Thông số chuẩn:**
  - **Tối đa:** **`100 Fervour`** (khởi đầu mỗi run ở `0 Fervour`, giữ nguyên khi chuyển phòng/biome trong cùng run, reset về `0` khi chết).
  - **Tích lũy cơ bản:**
    - Mỗi đòn kiếm cận chiến trúng mục tiêu (combo `1–6`, `charged_slash`, `plunge_attack`, `dash_strike`): **`+8 Fervour`** *(nếu 1 nhát chém trúng nhiều quái cùng lúc, tối đa `+16 Fervour`/nhát để giữ cân bằng)*.
    - **Execution** thành công: **`+25 Fervour`**.
    - *Lưu ý chống vòng lặp vô hạn:* Đòn `blood_projectile` và các `Prayers` tiêu tốn Fervour **không** tự sinh lại Fervour khi trúng địch.
  - **Quy tắc cộng dồn hệ số nhận Fervour:** Các buff tăng Fervour (*Hạt Lòng Sùng Kính* `+25%` và *Tim Huyết* `+50%`) cộng dồn theo công thức `base * (1.0 + sum_bonus)` làm tròn xuống (ví dụ cả hai cùng bật = `×1.75`: đòn kiếm `+8 → +14`, Execution `+25 → +43`).

---

### 25.4. 3 Prayers (Lời Cầu Nguyện) `[CẦN XÁC MINH]`

- **Quy tắc trang bị & kích hoạt:**
  - Người chơi chỉ được đeo **`1` Prayer duy nhất** cùng lúc.
  - Mua bằng `Cells` tại **Shop / Đền** trong run; nếu đã sở hữu nhiều Prayer trong cùng run có thể đổi tại Đài Lửa an toàn / Shop.
  - Kích hoạt bằng phím **`U`** (`prayer`) khi đủ `Fervour` và hết cooldown.

| # | ID Chuẩn | Tên Prayer | Giá Shop | Tiêu hao Fervour | Cooldown | Timing (`W`/`A`/`R`) | Hiệu ứng & Thông số chiến đấu |
|---:|---|---|---:|---:|---:|---|---|
| **1** | `prayer_light_pillar` | **Cột Sáng** *(Pillar of Penance)* | **`120 Cells`** | **`50 Fervour`** | `1.5 s` | `0.25 s` / `0.45 s` / `0.20 s` | Triệu hồi **`3` cột ánh sáng thánh** giáng thẳng xuống quanh Player (tại vị trí Player và 2 bên cách `±44 px`, mỗi cột `28 × 140 px`), gây **`55 dmg`** diện rộng, **`+2` Poise**, đồng thời áp hiệu ứng **Chói Sáng** lên quái bóng tối trúng đòn trong `2.5 s` (nhận `+25%` dmg như ở vùng Đuốc `50–100%`). |
| **2** | `prayer_twin_lightning` | **Sét 2 Hướng** *(Twin Bolts of Condemnation)* | **`150 Cells`** | **`60 Fervour`** | `1.5 s` | `0.22 s` / `0.25 s` / `0.22 s` | Phóng **2 luồng sét thánh** đánh dọc ngang đồng thời sang **trái & phải** từ thân Player (`tầm 180 px` mỗi bên, chiều cao `36 px`), xuyên toàn bộ kẻ địch trên đường thẳng, gây **`65 dmg`**, **`+1` Poise** và làm quái thường khựng `0.35 s`. |
| **3** | `prayer_aegis` | **Hộ Thân** *(Sanctuary of the Penitent)* | **`180 Cells`** | **`80 Fervour`** | `4.0 s` *(sau khi hết)* | `0.15 s` / **`3.00 s`** / `0.10 s` | Tạo vòng hào quang bảo hộ giúp Player **bất tử hoàn toàn (`invulnerable`) trong `3.0 s`** — miễn toàn bộ sát thương đòn đánh, đạn bay, Sàn Lưới Than và hiệu ứng hút Đuốc *(không miễn rơi hố tử thần)*. Vẫn tự do di chuyển và chém kiếm bình thường. |

---

### 25.5. 8 Rosary Beads (Hạt Chuỗi Kinh — Thay toàn bộ Mutations cũ) `[CẦN XÁC MINH]`

- **Quy tắc trang bị & nhận:**
  - Thay thế hoàn toàn 3 Mutation cũ (§15.2).
  - Người chơi có tối đa **`4` ô Rosary Beads** đang kích hoạt cùng lúc trong 1 run (không gắn trùng 2 hạt cùng ID).
  - **Nguồn nhận trong run:** Rơi khi hạ Elite, mở Rương Phòng Bí Mật, chọn tại **Bệ Chuỗi Kinh** (`RosaryAltar`, thay `MutationAltar` ở Trạm Nghỉ — chọn `1` trong `3` hạt ngẫu nhiên). Có thể tháo/đổi hạt tại Trạm Nghỉ hoặc Đài Lửa an toàn.

| # | ID Chuẩn | Tên Rosary Bead | Hiệu ứng Bị động trong Run | Ghi chú Tương tác |
|---:|---|---|---|---|
| **1** | `bead_damage_up` | **Hạt Tro Chiến** *(Bead of Whetstone Ash)* | **`+10%` sát thương** | Áp dụng cho combo Kiếm, Kỹ năng Kiếm, Đạn máu và Prayer (cộng dồn tuyến tính với *Tim Lửa Ngục*). |
| **2** | `bead_max_hp` | **Hạt Huyết Thạch** *(Bead of Congealed Blood)* | **`+20` máu tối đa** | Tăng Max HP (`100 → 120`) và hồi ngay `+20 HP` khi gắn lần đầu trong run. |
| **3** | `bead_fervour_gain` | **Hạt Lòng Sùng Kính** *(Bead of Devotion)* | **`+25%` tốc độ tích Fervour** | Đòn kiếm `+8 → +10`, Execution `+25 → +31`. |
| **4** | `bead_cells_bonus` | **Hạt Hồn Lam** *(Bead of Blue Soul)* | **`+20%` Cells rơi** | Áp dụng cho quái, Elite, Boss và Rương (làm tròn lên, tối thiểu `+1` nếu nguồn `>= 3`). |
| **5** | `bead_fire_resist` | **Hạt Tro Nguội** *(Bead of Cold Cinder)* | **Kháng lửa `25%`** | Giảm `25%` sát thương thuộc tính lửa (Cầu tàn hỏa *Phù Thủy*, tàn lửa *Malakor*, Sàn Lưới Than, *Cinder Knight*, đòn lửa *Azrael*). |
| **6** | `bead_dark_resist` | **Hạt Ánh Nến** *(Bead of Vigil Flame)* | **Kháng bóng tối `25%`** | Giảm `25%` sát thương thuộc tính bóng tối/nguyền (*Hồn Ma*, *Tế Tư Huyết Ấn*, *Ác Linh Hút Đuốc*, *Thẩm Phán Tro Tàn*, *Azrael*) và giảm `25%` lượng Đuốc bị hút. |
| **7** | `bead_move_speed` | **Hạt Gió Ngục** *(Bead of Swift Chains)* | **`+10%` tốc độ di chuyển** | `max_run_speed`: `130 → 143 px/s`, `wall_climb`: `75 → 82.5 px/s`. |
| **8** | `bead_exec_heal` | **Hạt Xá Tội** *(Bead of Absolution)* | **Hồi `5 HP` khi Execution** | Kích hoạt ngay mỗi khi thực hiện đòn Execution thành công (không vượt Max HP). |

---

### 25.6. 3 Sword Hearts (Tim Kiếm — Buff kèm Phạt) `[CẦN XÁC MINH]`

- **Quy tắc trang bị & nguồn nhận:**
  - Tối đa **`1` ô Tim Kiếm** (gắn vào chuôi *Kiếm Gác Ngục*; chỉ được đổi/gỡ tại Đài Lửa an toàn, Trạm Nghỉ hoặc Shop — không đổi giữa giao chiến).
  - **Nguồn nhận:** Vật phẩm hiếm — rơi từ Rương Phòng Bí Mật (tỷ lệ hiếm `25%`), hạ Elite (`20%`), hoặc bán đặc biệt ở **Shop Biome 2–3** với giá **`100 Cells`**.

| # | ID Chuẩn | Tên Sword Heart | Lợi ích (Buff) | Cái giá phải trả (Phạt) | Lối chơi phù hợp |
|---:|---|---|---|---|---|
| **1** | `heart_hellfire` | **Tim Lửa Ngục** *(Heart of Hellfire)* | **`+25%` sát thương** *(Kiếm & Kỹ năng)* | **`-20%` máu tối đa** *(VD `100 → 80 HP`)* | Lối chơi thuần kỹ năng né/Parry, hạ Boss cực nhanh |
| **2** | `heart_blood` | **Tim Huyết** *(Heart of Crimson Fervour)* | **`+50%` Fervour nhận được** *(đòn kiếm `+12`, Exec `+37`)* | **`-10%` sát thương** *(đòn kiếm thường)* | Lối chơi spam *Đạn Máu* & *Prayers* liên tục |
| **3** | `heart_stone` | **Tim Đá** *(Heart of Obsidian Stone)* | **`+20%` phòng thủ** *(giảm `20%` mọi sát thương nhận vào)* | **`-10%` tốc độ di chuyển** *(`130 → 117 px/s`)* | Lối chơi thủ chắc, tập trung Parry & giữ mạng qua Biome 3 |

---

### 25.7. Hệ thống Bình Máu — *Bình Huyết Lộ* (`bile_flask`) `[CẦN XÁC MINH]`

- **Số lượng khởi đầu:** Bắt đầu mỗi run với **`2` bình** (`max_flasks = 2`, `current_flasks = 2`).
- **Hiệu quả hồi máu:** Mỗi lần bấm **`F`** hoặc **`H`** (`heal_flask`) tiêu hao `1` bình và hồi ngay **`+30 HP`** (không vượt quá Max HP).
  - *Cảm giác dùng (Blasphemous):* Hoạt ảnh uống kéo dài **`0.35 s`** (tốc độ đi chậm còn `30 px/s`, không thể tấn công/parry trong lúc uống; hồi máu chốt tại mốc `0.20 s` — nếu trúng đòn trước `0.20 s` bị ngắt và không mất bình).
- **Nạp đầy tại Đài Lửa (`Brazier`):**
  - Khi bấm `[E]` tại bất kỳ **Đài Lửa** nào: vừa nạp **`100%` Đuốc** (giữ nguyên luật Đuốc) vừa **nạp đầy `current_flasks = max_flasks`**.
  - *Điều chỉnh chống dư hồi máu:* Bỏ cơ chế tự động cộng thẳng `+20 HP` khi thắp Đài Lửa lần đầu của GĐ1 (§5.2) để *Bình Huyết Lộ* trở thành tài nguyên hồi máu chủ lực cần quản lý.
- **Nâng cấp `+1` bình tối đa (`max_flasks`, tối đa `4` bình / run):**
  - Là phần thưởng hiếm: nhận `+1` khi hạ **Boss** (*Đại Cai Ngục Malakor*), mở **Rương Phòng Bí Mật** đặc biệt, hoặc mua nâng cấp hiếm tại **Shop** (`90 Cells`, tối đa `1` lần/run).

---

### 25.8. Cơ chế Parry / Riposte / Execution & Bảng Phím Mới `[CẦN XÁC MINH]`

#### A. Bảng Phím Điều Khiển Mới (GĐ5 — Xóa toàn bộ phím chuyển vũ khí)

*(Không trùng phím với bảng cũ §5.3: chuyển `dodge` sang `Shift`/`L` để nhường `K`/Chuột phải cho `parry`; xóa hoàn toàn `1–5`, `Q`, `R`, `Tab`.)*

| Hành động | Action Name (`InputMap`) | Phím mặc định GĐ5 | Ghi chú thay đổi so với GĐ1–GĐ4 |
|---|---|---|---|
| Di chuyển Trái / Phải | `move_left` / `move_right` | `A` / `D` hoặc `←` / `→` | Giữ nguyên |
| Leo lên / Nhìn lên | `move_up` | `W` / `↑` | Dùng cho `wall_climb` & `ledge_grab` |
| Xuống / Bổ nhào / Buông mép | `move_down` | `S` / `↓` | Dùng cho `plunge_attack` (`Down + Attack`), `wall_climb`, `ledge_grab` |
| Nhảy / Nhảy đôi / Bật tường | `jump` | `Space` / `W` / `↑` | Giữ nguyên |
| Tấn công / Tích lực / Execution | `attack` | `J` / `Chuột trái (LMB)` | Giữ để `charged_slash`; bấm gần quái choáng để `Execution` |
| Trượt né (`Slide`) | `dodge` | `Shift` / `L` | **Đổi phím:** bỏ `K` để tránh trùng `parry` |
| **Đỡ / Parry** | **`parry`** | **`K` / `Chuột phải (RMB)`** | **Mới (GĐ5)** |
| **Lời Cầu Nguyện (Prayer)** | **`prayer`** | **`U`** | **Mới (GĐ5)** |
| **Đạn Máu (Blood Projectile)** | **`blood_projectile`** | **`I`** | **Mới (GĐ5)** |
| **Bình Máu (Bình Huyết Lộ)** | **`heal_flask`** | **`F` / `H`** | **Mới (GĐ5)** |
| Tương tác (Đài Lửa / Shop / Cổng) | `interact` | `E` | Giữ nguyên |
| Tạm dừng | `pause` | `Esc` | Giữ nguyên |
| *(Đã xóa)* Chuyển vũ khí | ~~`weapon_1..5`, `weapon_next`~~ | ~~`1–5`, `Q`, `R`, `Tab`~~ | **Xóa hoàn toàn ở GĐ5** |

#### B. Luồng Parry → Riposte → Execution

1. **Pha Đỡ (`PARRY`):**
   - Chỉ kích hoạt khi đứng trên mặt đất (`is_on_floor()`).
   - **Cửa sổ Parry (`parry_window`):** **`0.22 s`** (kiếm dựng chéo trước ngực, lóe viền thép sáng).
   - Nếu hết `0.22 s` không có đòn chạm: vào `recovery` hụt **`0.25 s`** (dễ bị phạt nếu bấm bừa).
   - **Cooldown:** **`0.45 s`** (tính từ khi kết thúc `parry_window`; reset ngay còn `0.15 s` nếu Parry thành công).
   - **Loại đòn đỡ được:** Mọi đòn cận chiến & lao húc của quái thường, Elite và Boss *(không đỡ được đạn phép tầm xa, sóng lửa sàn `Ember Grates`, và đòn chuyển pha nổ diện rộng của Boss)*.
2. **Pha Phản Đòn (`RIPOSTE` — khi Parry thành công):**
   - **Chặn `100%` sát thương**, kích hoạt **`hitstop = 0.12 s`**, rung màn hình `2.5 px`, bật VFX `impacts/shield-block` + tia lửa sáng.
   - **Trên Quái thường:** Quái bị hất lùi nhẹ và rơi vào trạng thái **Choáng Nhấp Nháy Đỏ (`STUNNED_EXEC`) trong `2.5 s`** (hiện ấn kiếm đỏ phía trên đầu báo hiệu sẵn sàng Execution).
   - **Trên Elite & Boss:** Gây **`+2` điểm Poise** và làm khựng phản công **`0.85 s`**; riêng khi **Elite/Boss còn `<= 20% HP`** (hoặc khi bị phá đủ ngưỡng Poise), Parry thành công sẽ đưa chúng vào trạng thái **`STUNNED_EXEC` (`2.5 s`)** để Execution!
3. **Pha Kết Liễu (`EXECUTION`):**
   - **Điều kiện kích hoạt:** Player đứng trong tầm **`<= 42 px`** trước mục tiêu đang ở trạng thái `STUNNED_EXEC` và bấm `Attack` (`J`/`LMB`).
   - **Trình tự:** Player nhận **`i-frames` toàn thời gian** (`0.55 s`), áp sát xuyên kiếm kết liễu với **`hitstop = 0.16 s`**, rung màn hình **`3.5 px`**, bật VFX `impacts/crit-hit`.
   - **Sát thương:**
     - **Quái thường:** **Kết liễu tức thì (`Instant Kill`)** bất kể lượng HP còn lại.
     - **Elite:** Gây **`90 dmg`** (kết liễu ngay nếu HP hiện tại `<= 90`).
     - **Boss (*Malakor*, *Azrael*):** Gây **`120 dmg`** (kết liễu ngay nếu HP hiện tại `<= 120`).
   - **Phần thưởng bắt buộc mỗi lần Execution:**
     - **`+25 Fervour`** *(nhân hệ số nếu có `bead_fervour_gain` / `heart_blood`)*.
     - **Thưởng thêm `+30%` Cells** rơi ra từ mục tiêu đó *(tối thiểu `+2 Cells`)*.
     - Kích hoạt hồi **`+5 HP`** nếu đang đeo `bead_exec_heal`.

---

### 25.9. Di chuyển Nặng / Chắc Kiểu Blasphemous (Giữ Double-Jump + Trượt Né) `[CẦN XÁC MINH]`

Để tạo cảm giác **nặng tay, dứt khoát** kiểu Blasphemous nhưng **không phá vỡ khả năng nhảy tới bục 1-way** (`48 px` / `3 tiles` cho nhảy đơn, `88 px` / `5.5 tiles` cho nhảy đôi) của toàn bộ 3 biome hiện có:

#### A. Bảng So sánh Thông số Vật lý (GĐ0–GĐ4 vs GĐ5)

| Thông số (`PlayerStateMachine.Config`) | GĐ0–GĐ4 (Cũ) | GĐ5 (Mới — Blasphemous) | Tác động cảm giác điều khiển |
|---|---:|---:|---|
| `max_run_speed` | `135 px/s` | **`130 px/s`** | Bước chạy đầm hơn (`143 px/s` khi đeo `bead_move_speed`) |
| `ground_accel` / `ground_decel` | `1400` / `1600` | **`1600` / `2000 px/s²`** | Dừng bước dứt khoát, không bị trôi chân |
| `air_accel` / `air_decel` | `950` / `550` | **`780` / `450 px/s²`** | Quỹ đạo nhảy có trọng lượng, cần tính trước hướng nhảy |
| `gravity_up` | `780 px/s²` | **`980 px/s²`** | Lên đỉnh nhanh và chắc tay hơn (`0.318 s` thay vì `0.353 s`) |
| `gravity_fall` | `1050 px/s²` | **`1480 px/s²`** | Rơi xuống nặng và dứt khoát rõ rệt |
| `max_fall_speed` | `360 px/s` | **`460 px/s`** | Hỗ trợ cảm giác đâm mạnh cho `plunge_attack` |
| `jump_cut_gravity_multiplier` | `2.2` | **`2.6`** | Nhả nút nhảy sớm cắt độ cao tức thì |
| `jump_velocity` | `-275 px/s` | **`-312 px/s`** | Giữ nguyên đỉnh nhảy đơn **`~49.7 px` (`3.1 tiles`)** — khớp 100% map cũ |
| `double_jump_velocity` (`air_jumps_max = 1`) | `-250 px/s` | **`-280 px/s`** | Giữ tổng độ cao nhảy đôi **`~89.7 px` (`5.6 tiles`)** |
| `coyote_time` / `jump_buffer_time` | `0.10 s` / `0.10 s` | **`0.10 s` / `0.10 s`** | Giữ nguyên độ nhạy điều khiển |

#### B. 3 Hành vi Di chuyển Mới / Chuyển đổi (GĐ5)

1. **Trượt thấp (`SLIDE` — thay thế Lăn né `DODGE`):**
   - `slide_speed = 270 px/s`, `slide_duration = 0.28 s` (quãng trượt `~75 px`), `slide_iframes = 0.22 s` đầu, `slide_cooldown = 0.45 s`.
   - **Hạ thấp Hitbox / Hurtbox:** Thu chiều cao collider & hurtbox từ `14 × 30 px` xuống **`14 × 16 px`** (tâm chân `(0, -8)`), cho phép trượt chui dưới đạn ngang tầm đầu và đòn quét cao.
   - Nếu đã sở hữu kỹ năng `dash_strike`, bấm `Attack` trong lúc `SLIDE` sẽ chuyển trực tiếp sang đòn đâm lao tới.
2. **Bám mép (`LEDGE_GRAB`):**
   - **Điều kiện bắt mép:** Khi Player đang rơi (`FALL`) hoặc gần đỉnh nhảy (`JUMP` với `vy > -60`) áp sát cạnh tường của **nền đặc** (không áp dụng cho bục 1-way), vùng bắt mép nằm trong khoảng `±8 px` theo trục Y so với đỉnh mép gạch và phía trên mép đủ chỗ đứng trống.
   - **Trạng thái treo:** Player bám giữ mép cố định (`vx = 0, vy = 0`, tự xoay mặt vào tường), tối đa không giới hạn thời gian (nhưng vẫn tụt Đuốc bình thường và có thể bị đánh rớt).
   - **Thoát bám mép:**
     - Bấm **`Jump` / `W` / `↑`** (hoặc hướng vào nền): leo gọn lên bục trong **`0.16 s`** (`LEDGE_CLIMB`).
     - Bấm **`S` / `↓`**: buông tay rơi xuống ngay (`0.20 s` cooldown bám lại mép cũ để không bị dính lại).
     - Bấm **`Jump` + hướng ngược tường**: nhảy bật ra khỏi mép.
3. **Leo tường có đánh dấu (`WALL_CLIMB`):**
   - **Quy tắc bề mặt:** Chỉ kích hoạt trên các bức tường được gắn dấu/layer `climbable_wall` (tường gạch nứt / lưới sắt gỉ có vạch leo thị giác rõ ràng trong tileset 3 biome). Không leo bừa trên mọi tường trơn.
   - **Hành vi:** Khi tiếp xúc tường `climbable_wall` trên không và giữ hướng vào tường (hoặc bấm `W`/`↑`), Player cắm mũi kiếm bám tường (`WALL_CLIMB`, `vy = 0`).
   - **Leo & Nhảy tường:** Giữ `W`/`↑` hoặc `S`/`↓` để leo lên/xuống tốc độ **`75 px/s`** (`82.5 px/s` khi có `bead_move_speed`); bấm `Jump` để nhảy bật chéo khỏi tường (`vx = 185 px/s`, `vy = -285 px/s`) và vẫn giữ quyền dùng nhảy đôi nếu chưa tiêu hao.

---

### 25.10. Cơ cấu Shop / Đền Mới (GĐ5) `[CẦN XÁC MINH]`

- **Nguyên tắc cứng:** **KHÔNG bán vũ khí** ở bất kỳ Shop nào.
- **Shop / Đền Sám Hối trong Run** (vẫn có 1 phòng Shop an toàn mỗi Biome kèm Đài Lửa miễn phí, tạm dừng đếm ngược Đuốc khi mở bảng mua):

| Danh mục hàng Shop GĐ5 | Mặt hàng cụ thể | Giá (`Cells`) | Quy tắc xuất hiện & Giới hạn |
|---|---|---:|---|
| **1. Kỹ năng Kiếm (`sword_skills`)** | 4 nhánh (`charged_slash`, `plunge_attack`, `dash_strike`, `blood_projectile`) | **T1: `40`**<br>**T2: `80`** | Xuất hiện từ pool đã mở ở Meta; mỗi Shop bày `2–3` ô kỹ năng chưa mua (chỉ hiện T2 khi đã có T1 trong run). |
| **2. Lời Cầu Nguyện (`Prayers`)** | `prayer_light_pillar` (*Cột Sáng*)<br>`prayer_twin_lightning` (*Sét 2 Hướng*)<br>`prayer_aegis` (*Hộ Thân*) | **`120`**<br>**`150`**<br>**`180`** | Mỗi Shop bày `1–2` Prayer chưa sở hữu; chỉ đeo `1` cái cùng lúc. |
| **3. Tim Kiếm Hiếm (`Sword Hearts`)** | `heart_hellfire` / `heart_blood` / `heart_stone` | **`100`** | Bán đặc biệt tại Shop Biome 2 & 3 (hoặc xuất hiện hiếm `1` món ở Shop Biome 1); chỉ đeo `1` ô. |
| **4. Nâng cấp Bình Huyết Lộ** | **`+1` Bình tối đa** (`max_flasks + 1`, nạp đầy ngay) | **`90`** | Tối đa `1` lần/run tại Shop (cộng thưởng Boss/Secret tối đa `4` bình). |
| **5. Phụ trợ Đuốc *(giữ từ §14.2)*** | **Dầu Đuốc Vĩnh Cửu** (`-25%` tốc độ tắt đuốc + nạp `100%`) | **`25`** | Tối đa `1` lần/run *(bảo toàn liên kết kinh tế với cơ chế Đuốc)*. |

- **Lò Luyện Hồn (Meta giữa các Run):**
  - Không còn Blueprint vũ khí hay 3 Mutation cũ.
  - Dùng `Cells` (góp từng phần được) để mở khóa vĩnh viễn **Pool Kỹ năng Kiếm** (`30 Cells`/nhánh) và các **Rosary Beads** hiếm vào kho xuất hiện của các run sau.

---

### 25.11. Art Bible Blasphemous (Chuẩn Thẩm Mỹ cho GĐ6)

*(Chi tiết kỹ thuật đầy đủ tại [docs/DESIGN.md §12](file:///D:/Job/web-factory/projects/Hell_Gate/docs/DESIGN.md#L406); GĐ5 đã bổ sung sẵn 8 sheet moveset Hiệp sĩ để chuẩn bị cho GĐ6 vẽ lại 3 Biome và 15 quái/boss đồng bộ phong cách Dark Gothic Penitence — 100% tài sản gốc tự dựng cho Hell Gate.)*

- **Bản sắc Hiệp sĩ Áo choàng đỏ (bất biến):** Giữ nguyên mũ trụ sắt kín mặt bo tròn + giáp thép lạnh (`#2A253A`–`#4F5568`, rim `#8E98AB`) + áo choàng đỏ sẫm rách mép (`#360A15`–`#B82D44`) và `LanternSprite` tách rời; **KHÔNG** dùng mũ *capirote* nhọn. Đủ **25 PNG / 33 animation keys** (`104×64`, pivot `[52, 59]`, `0` pixel bán trong suốt).
- **Bảng màu trầm chủ đạo (GĐ6):** Thay tông xanh lạnh thuần túy bằng dải trầm cổ kính giàu chất liệu mà vẫn bảo đảm tương phản gameplay `2.5×` ở `480×270 Nearest`:
  - Nền bóng sâu / outline: `#0F0B10` (cấm `#000000` kịt); Đá vôi tro lạnh: `#262228` / `#443C46` / `#6A6068`.
  - **Gỉ sắt:** `#4A352D` / `#704A38`; **Đất son cháy:** `#6B2E1E` / `#8F3F28`.
  - **Đỏ khô huyết cổ:** `#5C141E` / `#8A2036`; **Vàng máu / Đồng cổ:** `#C89232` / `#E6B84C` (telegraph Parry/Prayer/Thánh tích).
- **6 Motif Gothic biểu tượng (mỗi phòng GĐ6 dùng tối thiểu 2–3 motif):**
  1. **Nến sáp chảy chồng tầng** (ngọn lửa `#E6B84C`).
  2. **Dây gai sắt & hoa hồng gai** (`#4A352D`/`#704A38` điểm `#5C141E`).
  3. **Tượng đá nứt bịt mắt / cầu nguyện** trong hốc tường nền.
  4. **Quan tài đá & hòm thánh tích bọc đồng cổ** (`#C89232`).
  5. **Chuông đồng lớn rạn nứt** treo vòm trần hoặc vỡ trên sàn.
  6. **Lư hương treo xích** thả khói tro mảnh (`#6A6068`).

---

### 25.12. Chuẩn Moveset Blasphemous (GĐ5 Moveset Fix) `[CẦN XÁC MINH]`

*(Mục này cập nhật và chốt lại toàn bộ thông số moveset từ §25.9 theo chuẩn nặng/chắc của Blasphemous; không thay đổi hệ kỹ năng kiếm, Prayers, Beads, Hearts, Boss hay bố cục 3 biome. Ghi chú kiểm tra mã nguồn: không có file `docs/Hell-Gate-Blasphemous-Research-Notes.md`; đã đối chiếu trực tiếp `godot/scripts/player_state_machine.gd` và `godot/scripts/player.gd`.)*

#### 1. Trượt / Né (`DODGE` / `SLIDE`) — CHỈ DƯỚI ĐẤT

- **Điều kiện vào `DODGE` (bắt buộc trên mặt đất):**
  - Mọi đường vào `DODGE` / `SLIDE` — bao gồm đường kích hoạt thường (từ `IDLE` / `RUN`) **và** đường hủy đòn tấn công bằng né (`dodge-cancel` từ `ATTACK`) — đều **bắt buộc `sensors.is_on_floor == true`** và `dodge_cooldown <= 0.0`.
  - **Trên không bấm `dodge`:** **KHÔNG** vào `DODGE` / `SLIDE` và **KHÔNG** phát animation `slide`. Thay vào đó, theo bản cập nhật **§25.13**, bấm `dodge` trên không sẽ kích hoạt state riêng **`AIR_DASH`** (Lướt Bay ngang, tối đa `1` lần mỗi lần rời đất; xem chi tiết tại §25.13). *(Lưu ý: bản GĐ5 Moveset Fix ban đầu từng khóa hoàn toàn dash trên không; §25.13 đã mở lại bằng state `AIR_DASH` riêng biệt mà không thay đổi bất kỳ cơ chế nào của `SLIDE` dưới đất.)*
- **Rơi khỏi mép nền trong lúc đang `DODGE` (`not sensors.is_on_floor`):**
  - **Không ép `vy = 0.0`** khi mất mặt đất.
  - Ngay khi nhân vật trượt vượt mép nền (`not sensors.is_on_floor`), kết thúc pha trượt mặt đất và chuyển sang `FALL`: trả hitbox về chuẩn đứng (`14 × 30 px`), giữ quán tính ngang nhẹ `vx = facing * max_run_speed * 0.85`, và áp dụng trọng lực rơi tự nhiên `gravity_fall` (không lơ lửng trên không).
- **Trượt xuyên qua quái (dưới đất):**
  - Trong pha trượt chủ động dưới đất (`state_elapsed < dodge_iframes`), bật i-frames và tắt va chạm đẩy thân với quái để nhân vật trượt xuyên ra sau lưng mục tiêu và phản công (giữ `post_dodge_crit_window = 0.60 s` và hạ hitbox `14 × 16 px` như §25.9).
- **Bảng thông số Trượt / Né (`DODGE` / `SLIDE`):**

| Thông số | Giá trị chốt | Ghi chú hành vi |
|---|---:|---|
| `dodge_speed` | **`265 px/s`** | Tốc độ lao-trượt (`~2.25×` tốc độ chạy), tạo độ vọt từ trượt thay vì chạy nhanh |
| `dodge_duration` | **`0.30 s`** | Tổng thời lượng trượt (`0.24 s` pha lao + `0.06 s` hồi); quãng trượt `~68–72 px` (`~4.3–4.5 tiles`) |
| `dodge_iframes` | **`0.22 s`** | Bắt đầu ngay từ frame 0; tắt va chạm quái & miễn nhiễm sát thương trong pha lao |
| `dodge_recovery` | **`0.06 s`** | ~4 frames cuối trượt (`0.24 s → 0.30 s`): hết i-frames, hãm tốc về `facing * max_run_speed * 0.35` *(vẫn cho phép hủy bằng `dash_strike` nếu đã mở kỹ năng)* |
| `dodge_cooldown` | **`0.45 s`** | Tính từ thời điểm bắt đầu trượt (`0.15 s` nghỉ sau khi kết thúc `dodge_duration`) |
| `post_dodge_crit_window` | **`0.60 s`** | Giữ nguyên từ §25.9 cho phản công sau lưng |

#### 2. Chạy & Nhảy Nặng / Chắc Có Đà Kiểu Blasphemous

- **Triết lý cảm giác:** Chạy vừa phải, đầm nặng, có gia tốc khởi bước và giảm tốc dừng chân rõ rệt; cơ động nhanh đến từ **trượt-lao dưới đất** chứ không phải chạy nhanh.
- **Bảo toàn Level Design 3 Biome:** Vẫn giữ **double-jump (`air_jumps_max = 1`) + bổ nhào (`plunge_attack`)** trên không; **cấm air-slide** (trượt chỉ dưới đất), đồng thời hỗ trợ **Lướt Bay trên không (`AIR_DASH`, 1 lần/lần rời đất — xem §25.13)** giữ `vy` hiện tại (không bay lên) nên không phá vỡ trần nhảy. Tổ hợp `gravity_up` + `jump_velocity` + `double_jump_velocity` giữ nguyên trần nhảy đơn **`~49.6 px` (`3.10 tiles`)** và tổng nhảy đôi **`~89.7 px` (`5.60 tiles`)**, khớp 100% bục `48 px` / `88 px` của cả 3 biome.

| Thông số (`PlayerStateMachine.Config`) | §25.9 (Cũ) | §25.12 (Chốt mới) | Tác động cảm giác & Kiểm chứng toán học |
|---|---:|---:|---|
| `max_run_speed` | `130 px/s` | **`118 px/s`** | Bước chạy nặng, đầm (`~130 px/s` khi đeo `bead_move_speed`) |
| `ground_accel` | `1600 px/s²` | **`1200 px/s²`** | Mất `~0.098 s` (~6 frames) để lên tốc tối đa — có đà khởi bước rõ |
| `ground_decel` | `2000 px/s²` | **`1600 px/s²`** | Mất `~0.074 s` (~4.5 frames) để dừng hẳn — chắc chân, có trọng lượng giáp |
| `air_accel` | `780 px/s²` | **`720 px/s²`** | Quỹ đạo nhảy cam kết hơn, cần tính trước hướng nhảy |
| `air_decel` | `450 px/s²` | **`420 px/s²`** | Giữ quán tính ngang tự nhiên trên không |
| `gravity_up` | `980 px/s²` | **`1020 px/s²`** | Lên đỉnh dứt khoát (`0.312 s` tới đỉnh nhảy đơn) |
| `gravity_fall` | `1480 px/s²` | **`1550 px/s²`** | Rơi nặng và gọn kiểu Blasphemous |
| `jump_velocity` | `-312 px/s` | **`-318 px/s`** | Đỉnh nhảy đơn $H_1 = 318^2 / (2 \times 1020) = \mathbf{49.57\text{ px}}$ (`3.10 tiles`) |
| `double_jump_velocity` | `-280 px/s` | **`-286 px/s`** | Đỉnh nhảy 2 $H_2 = 286^2 / (2 \times 1020) = \mathbf{40.10\text{ px}}$ → Tổng **`89.67 px` (`5.60 tiles`)** |
| `max_fall_speed` | `460 px/s` | **`480 px/s`** | Hỗ trợ cảm giác đâm mạnh của `plunge_attack` |
| `jump_cut_gravity_multiplier` | `2.6` | **`2.6`** | Nhả nút nhảy sớm cắt độ cao gọn |
| `air_jumps_max` | `1` | **`1`** | Giữ double-jump; cấm air-slide (`SLIDE` chỉ dưới đất), dùng `AIR_DASH` riêng trên không (§25.13) |

#### 3. Coyote Time & Jump Buffer

- **Kết quả kiểm tra `player_state_machine.gd`:** Đã có sẵn `coyote_time = 0.10` (dòng 33) và `jump_buffer_time = 0.10` (dòng 34) cùng logic `coyote_timer` / `jump_buffer_timer` hoàn chỉnh.
- **Thông số chốt:**
  - `coyote_time`: **`0.10 s`** (`~6 frames` ở 60 FPS) — cho phép bấm nhảy thường trong 6 frames sau khi chạy rời mép nền.
  - `jump_buffer_time`: **`0.10 s`** (`~6 frames` ở 60 FPS) — đệm phím nhảy trước khi chạm đất.
  - Khi nhảy đã kích hoạt (tiêu thụ coyote) hoặc khi trượt `DODGE` rơi khỏi mép nền, reset `coyote_timer = 0.0` để tránh nhảy đúp lỗi.

#### 4. Bám Mép (`LEDGE_GRAB`)

- **Tư thế treo chờ:** Khi bắt được mép nền đặc (`FALL` hoặc `JUMP` với `vy > -60`), nhân vật giữ tư thế treo cố định (`vx = 0, vy = 0`, mặt hướng vào tường, animation `ledge_grab`), **không tự leo lên**.
- **Quy tắc thoát bám mép (tách bạch 3 phím — tránh leo nhầm):**

| Thao tác người chơi | Hành vi chốt | Thông số |
|---|---|---|
| **Bấm Lên (`move_up` / `W` / `↑`)** | **CHỈ phím này kích hoạt leo lên (`LEDGE_CLIMB`)** | Dịch chuyển lên bục `(+12 * wall_dir, -28) px`, `ledge_climb_cooldown = 0.16 s`, hồi `air_jumps_left = air_jumps_max` |
| **Bấm Xuống (`move_down` / `S` / `↓`)** | Buông tay rơi xuống ngay (`FALL`) | `ledge_grab_cooldown = 0.22 s` (tránh dính lại mép cũ) |
| **Bấm Nhảy (`jump`) hoặc hướng ngược + `jump`** | **Grab-cancel**: bật nhảy khỏi mép ngay lập tức (`JUMP`), **KHÔNG leo lên** | `vy = -318 px/s`; `vx = -wall_dir * 165 px/s` (nếu giữ hướng ngược) hoặc `-wall_dir * 95 px/s` (nếu `jump` trung lập); `ledge_grab_cooldown = 0.22 s`; giữ quyền dùng double-jump |

#### 5. Leo Tường Có Đánh Dấu (`WALL_CLIMB`)

- **Bề mặt hợp lệ:** Chỉ kích hoạt trên tường thuộc nhóm **`climbable_walls`** (bám bằng mũi kiếm, animation `wall_climb`). Tường thường không thể leo.
- **Đạp tường nhảy cao hơn nhảy thường (`WALL_JUMP`):**
  - `wall_climb_speed`: **`75 px/s`** (`82.5 px/s` khi có `bead_move_speed`).
  - `wall_jump_vx`: **`205 px/s`** (đẩy ngang ra khỏi tường dứt khoát theo hướng `-wall_dir`).
  - `wall_jump_vy`: **`-342 px/s`** (khỏe/cao hơn nhảy thường `-318 px/s` khoảng `+7.5%` → đạt độ cao `~57.3 px` / `~3.58 tiles`, tạo cảm giác đạp tường bật mạnh).
  - `wall_climb_cooldown` sau khi đạp tường nhảy: **`0.18 s`** (đủ để tách tường khi bật nhảy; khi bám tường hồi `air_jumps_left = air_jumps_max`).
- **Bị đánh lúc đang leo KHÔNG cấm leo tiếp:**
  - Nếu nhận sát thương trong lúc đang `WALL_CLIMB`: nhân vật thoát `WALL_CLIMB`, vào `HURT` nhận sát thương + giật nhẹ bình thường (`hurt_knockback_duration = 0.12 s`, `hurt_iframes = 0.65 s`), **tuyệt đối KHÔNG đặt cờ khóa cấm leo** và **đặt `wall_climb_cooldown = 0.0`** ngay khi kết thúc `HURT` để người chơi có thể bám/leo lại tường `climbable_walls` ngay lập tức.

---

### 25.13. Luật Dash Mới: Tách Bạch Trượt Dưới Đất (`DODGE` / `SLIDE`) và Lướt Bay Trên Không (`AIR_DASH`)

*(Ghi chú chuyển tiếp từ §25.12: Bản GĐ5 Moveset Fix trước đó đã khóa `DODGE` / `SLIDE` chỉ được phép dùng dưới đất nhằm loại bỏ lỗi trượt lơ lửng trên không. Bản cập nhật này **mở lại khả năng dash trên không bằng một state riêng `AIR_DASH`** có animation và quy tắc vật lý riêng, **hoàn toàn không làm thay đổi** bất kỳ cơ chế, thông số, collider hay animation nào của `DODGE` / `SLIDE` dưới đất.)*

#### 1. Dưới đất bấm Dash (`DODGE` / `SLIDE`) — Giữ nguyên 100%

- Vẫn là động tác **TRƯỢT thấp** sát đất (`slide`), giữ nguyên toàn bộ cơ chế và thông số đã chốt ở §25.12 mục 1:
  - Chỉ kích hoạt khi `sensors.is_on_floor == true` và `dodge_cooldown <= 0.0`.
  - Thu thấp collider & hurtbox (`14 × 16 px`), bật i-frames & trượt xuyên quái (`0.22 s`), tốc độ `dodge_speed = 265 px/s`, tổng thời lượng `dodge_duration = 0.30 s` (`0.24 s` pha lao + `0.06 s` hồi), `dodge_cooldown = 0.45 s`, `post_dodge_crit_window = 0.60 s`.
  - Khi trượt vượt mép nền (`not sensors.is_on_floor`), kết thúc `DODGE`, trả collider về chuẩn đứng (`14 × 30 px`) và chuyển sang `FALL` (không ép `vy = 0.0`).
  - **Không sửa đổi, không đụng vào `slide`.**

#### 2. Trên không bấm Dash (`AIR_DASH`) — State & Animation riêng

- **Bản chất:** Động tác **LƯỚT BAY ngang** trên không, sử dụng **state riêng (`AIR_DASH`)** và **animation riêng (`air_dash`)**.
  - **Animation `air_dash`:** **`4 frame`**, tư thế ngả người bay về trước, áo choàng tung mạnh ra sau, kiếm hướng về trước.
  - **KHÔNG** dùng animation trượt (`slide`).
  - **KHÔNG** đứng yên hoặc treo bất động trên không.
- **Quy tắc vật lý & Chuyển động:**
  - **Tốc độ ngang (`air_dash_speed`):** `~dodge_speed` = **`265 px/s`** theo hướng lướt.
  - **Thời lượng (`air_dash_duration`):** **`0.25 s`**.
  - **Vận tốc dọc (`vy`):** **Giữ nguyên `vy` hiện tại** (không ép `vy = 0`, không tạo lực bay lên).
- **Giới hạn sử dụng:**
  - Mỗi lần rời đất chỉ được `air-dash` **tối đa `1` lần**.
  - Biến trạng thái: **`air_dash_available = true`** khi nhân vật ở trên mặt đất (`is_on_floor == true`); bị tiêu thụ ngay (`air_dash_available = false`) khi kích hoạt `AIR_DASH`; chỉ hồi lại `true` khi chạm đất trở lại.
- **Điều kiện thoát `AIR_DASH`:**
  - Hết thời lượng (`state_elapsed >= 0.25 s`) khi đang ở trên không → thoát sang **`FALL`**.
  - Chạm đất (`sensors.is_on_floor == true`) trong lúc đang `AIR_DASH` → thoát ngay sang **`RUN`** (nếu đang giữ hướng di chuyển ngang) hoặc **`IDLE`** (nếu dừng trên đất).

#### 3. Bảng So sánh Nhanh `DODGE` (`SLIDE`) vs `AIR_DASH`

| Thuộc tính | `DODGE` / `SLIDE` (Dưới đất) | `AIR_DASH` (Trên không) |
|---|---|---|
| **Điều kiện kích hoạt** | `is_on_floor == true` & `dodge_cooldown <= 0.0` | `is_on_floor == false` & `air_dash_available == true` |
| **Animation** | `slide` (trượt thấp sát đất) | `air_dash` (`4 frame`: ngả người bay tới, áo choàng tung sau, kiếm hướng trước) |
| **Tốc độ ngang** | `265 px/s` | `~265 px/s` (`~dodge_speed`) |
| **Thời lượng** | `0.30 s` (`0.24 s` lao + `0.06 s` hồi) | `0.25 s` |
| **Xử lý `vy`** | Dưới đất; vượt mép nền chuyển ngay sang `FALL` | **Giữ `vy` hiện tại** (không ép `vy = 0`, không bay lên, không treo bất động) |
| **Collider / Xuyên quái** | Thu thấp `14 × 16 px`, xuyên quái trong `0.22 s` i-frames | Không thu kiểu trượt sát đất; không dùng logic `slide` |
| **Giới hạn / Hồi phục** | `dodge_cooldown = 0.45 s` | **1 lần / mỗi lần rời đất** (`air_dash_available` hồi khi chạm đất) |
| **Trạng thái thoát** | `IDLE` / `RUN` (dưới đất) hoặc `FALL` (rơi khỏi mép) | `FALL` (hết `0.25 s` trên không) hoặc `RUN` / `IDLE` (chạm đất) |








