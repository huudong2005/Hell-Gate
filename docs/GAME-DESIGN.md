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
| **Kiếm Gác Ngục** (*Warden’s Rusted Blade*) | `1` | Cận chiến combo 3 nhát cân bằng | `14` → `16` → `26` *(Tổng `56`)* | `44 × 32 px` *(nhát 3: `54 × 36 px`)* | `0.14 s` | Nhịp mượt 3 nhịp, nhát 3 tiến bước & đẩy lùi mạnh |
| **Nỏ Xương Đen** (*Blackbone Crossbow*) | `2` | Tầm xa bắn đạn đơn | `22` / mũi tên | Tốc độ `380 px/s`, tầm `360 px`, đạn `12 × 6 px` | `0.04 s` *(chỉ target)* | Bắn xuyên không gian tối, hạ Dơi & Phù Thủy an toàn |
| **Song Đao Bóng Tối** (*Twin Shadowfangs*) | `3` | Cận chiến combo 4 nhát siêu nhanh | `8` → `8` → `10` → `18` *(Chí mạng `×1.75`)* | `30 × 24 px` *(nhát 4: `38 × 28 px`)* | `0.14 s` | Ra đòn chớp nhoáng, **Chí Mạng `×1.75`** sau lưng / sau lăn né / nhát 4 |
| **Rìu Phán Xử** (*Executioner’s Cleaver*) | `4` | Cận chiến combo 2 nhát nặng | `28` → `44` *(Tổng `72`)* | `56 × 40 px` *(nhát 2: `60 × 44 px`)* | `0.14 s` | Chém nặng tay, **Hất văng** xa & **Phá wind-up/choáng** mạnh nhất |

### 9.2. Timing Chi tiết & Tham chiếu `pixelfx`

1. **Kiếm Gác Ngục** *(tham chiếu `tools/pixelfx/src/fx/melee/sword-slash.js` & `godot/fx/sword-slash.json`)*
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
