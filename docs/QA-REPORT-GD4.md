# QA REPORT — Hell Gate (GĐ4: Art & Atmosphere Dark Fantasy)

> **Ngày kiểm thử:** 2026-12-09 *(QA headless + đọc code/diff + kiểm tra tài nguyên; KHÔNG mở GUI chơi, KHÔNG chụp ảnh, KHÔNG sửa code game theo quy tắc)*  
> **Agent thực hiện:** `qa`  
> **Engine kiểm chứng:** Godot `4.7.2.stable.official.ed1daf0bf` (`--headless` trên `Godot_v4.7.2-stable_win64_console.exe`)  
> **Project Godot:** `godot/project.godot` (`480×270`, stretch `viewport`, renderer `gl_compatibility`, filter `Nearest`)  
> **Trạng thái repo đối chiếu:** Branch `main` tại `2686b12` + working tree GĐ4 chưa commit.  
> **Kết luận chung:** **PASS KIỂM TRA HEADLESS (`1,661/1,661` assertions PASS qua 12 bộ test + `4/4` smoke test scene exit `0`, `0` lỗi chặn). Chờ anh Đông tự nghiệm thu bằng mắt khi chơi thật (Mục 3).**

---

## 1. Bảng Nghiệm thu GĐ4 theo 5 Tiêu chí

| # | Tiêu chí nghiệm thu GĐ4 | Kết quả | Bằng chứng kiểm chứng thực tế (Code/Diff & Headless) |
|---|---|---|---|
| **1** | **Đủ 17 hiệu ứng `pixelfx` mới (`13` bối cảnh + `4` combat), `SpriteFrames` static cache & giới hạn node/phòng chống rớt frame** | **ĐẠT** | - **13 bối cảnh:** `fog`, `god-rays`, `drip`, `spore-burst`, `bat`, `fireflies`, `spirit-flame`, `wisp`, `ghost`, `shadow-tendrils`, `grasping-hands` (nối qua `AtmosphereFxBuilder.BIOME_AMBIENT_FX` tại `biome_level_builder.gd:93` cho Biome 1/2/3 & `biome1_controller.gd:70` fallback tĩnh Biome 1); `rune-circle` (`rune_door.gd:186` cho `RUNE_LOCK`); `portal` (`exit_gate.gd:109`).<br>- **4 combat bursts:** `soul-rise` (`enemy_base.gd:252`), `collect-burst` (`cell_pickup.gd:112`), `heal` (`player.gd:502`), `sword-combo` (`player.gd:961` cho `warden_blade` combo6, giữ nguyên `SlashFxSprite.scale == Vector2(1.22, 1.22)`).<br>- **Cache & chống rớt frame:** `AtmosphereFxBuilder._fx_cache` (`atmosphere_fx_builder.gd:44-60`) tái sử dụng chung `SpriteFrames`/`Texture2D` (kể cả `PixelfxBurst.play_fx()` trong `pixelfx_burst.gd:11`); `PixelfxBurst` tự `queue_free()` khi phát xong; cap cứng `MAX_PROPS_PER_ROOM = 6`, `MAX_PROPS_PER_BIOME = 44`, `MAX_FX_PER_ROOM = 3` (`2` cho `START`/`EXIT`/`SECRET`), `MAX_FX_PER_BIOME = 24`; `24` props từ `dark_fantasy_props.json` chỉ tạo `Sprite2D` (`0` collider/child). |
| **2** | **`Player` có `VisualPivot/LanternSprite` phản ứng theo `torch_tier` & hướng quay** | **ĐẠT** | - [Player.tscn](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scenes/Player.tscn#L55-L60): node `VisualPivot/LanternSprite` (`Sprite2D`, unshaded, `scale 0.75`) gắn `res://art/player_lantern_prop.png` (`16×16`).<br>- [player.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/player.gd#L1139-L1159): `_update_lantern_visual()` đồng bộ `flip_h` + đổi bên `position.x = -dir_x * 5.0` theo `_state.facing` và đổi độ sáng `modulate` qua 3 tier (`2`: vàng cam nhấp nháy -> `1`: cam mờ -> `0`: xám tối). |
| **3** | **Chính tả `biome1_intro` & Chống chồng `Brazier/PromptPanel` với `HUD/BannerPanel`** | **ĐẠT** | - [game_data.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/run/game_data.gd#L424) & [COPY-GD1.md](file:///D:/Job/web-factory/projects/Hell_Gate/docs/COPY-GD1.md#L43): khớp chính xác `"Không còn ai sống sót dưới đáy ngục, ngoại trừ lời nguyền đang chảy trong huyết quản. Giữ ngọn đuốc sáng để tìm lối thoát."` (không lỗi `"ngoài trừ"` / `"lối nguyên"`).<br>- [HUD.tscn](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scenes/ui/HUD.tscn#L234-L267): `BannerAnchor` đặt `offset_top = 44.0`, `offset_bottom = 96.0`, `BannerBody.custom_minimum_size.x = 272.0`.<br>- [Brazier.tscn](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scenes/props/Brazier.tscn#L50-L53) & [brazier.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/combat/brazier.gd#L100-L114): `PromptPanel` đặt dưới đài lửa (`offset_top = 4.0`, `offset_bottom = 20.0`) và tự ẩn khi `HUD/BannerPanel` đang hiện. |
| **4** | **Không đổi luật chơi, số liệu cân bằng, độ khó, số vũ khí (`5`), không thêm biome/quái mới** | **ĐẠT** | - Đối chiếu `git diff` xác nhận [game_data.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/run/game_data.gd) chỉ sửa duy nhất 1 dòng `biome1_intro`.<br>- Giữ nguyên `5` vũ khí (`4` `WEAPONS` + `1` Blueprint `hellfire_greatsword`), `3` `BIOMES`, `15` quái/boss, giữ nguyên thông số HP/sát thương/đuốc (`1.8%/s`)/Cells và state machine. |
| **5** | **Toàn bộ 12 bộ test headless (`1,661/1,661`) & 4 smoke test scene exit `0`** | **ĐẠT** | - `12/12` script test đạt `1,661/1,661 PASS` (`1,505` assertions qua 11 bộ cũ + `156` assertions `test_gd4_atmosphere.gd`).<br>- `4/4` smoke test scene (`MainMenu`, `Biome1`, `Biome2`, `Biome3`) đều exit `0`. |

---

## 2. Kết quả 12 Bộ Test Headless & 4 Smoke Test

*(Chạy ngoài sandbox trên `D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe --headless --path D:\Job\web-factory\projects\Hell_Gate\godot`)*

| Script test | Giai đoạn | Kết quả | Exit code | Ghi chú |
|---|---|---|---:|---|
| `test_seams.gd` | GĐ0 | `74/74 PASS` | `0` | Sạch |
| `test_gd1_seams.gd` | GĐ1 | `118/118 PASS` | `0` | Sạch |
| `test_gd1_frontend.gd` | GĐ1 | `80/80 PASS` | `0` | Warning: 4 ObjectDB leaks at exit |
| `test_gd1_gameplay.gd` | GĐ1 | `52/52 PASS` | `0` | Warning: 0 leak |
| `test_gd2_backend.gd` | GĐ2 | `173/173 PASS` | `0` | Sạch |
| `test_gd2_frontend.gd` | GĐ2 | `163/163 PASS` | `0` | Sạch |
| `test_gd2_gameplay.gd` | GĐ2 | `185/185 PASS` | `0` | Warning: 5 ObjectDB leaks at exit |
| `test_gd3_backend.gd` | GĐ3 | `161/161 PASS` | `0` | Sạch |
| `test_gd3_frontend.gd` | GĐ3 | `81/81 PASS` | `0` | Sạch |
| `test_gd3_gameplay.gd` | GĐ3 | `309/309 PASS` | `0` | Warning: 9 ObjectDB leaks at exit |
| `test_gd3_audio.gd` | GĐ3 | `109/109 PASS` | `0` | Warning: 12 ObjectDB leaks at exit |
| **Tổng 11 bộ test cũ** | **GĐ0–GĐ3** | **`1,505/1,505 PASS`** | **`0`** | **Không regression** |
| `test_gd4_atmosphere.gd` | GĐ4 | `156/156 PASS` | `0` | Warning: 6 ObjectDB leaks at exit |
| **TỔNG TOÀN BỘ SUITE** | **GĐ0–GĐ4** | **`1,661/1,661 PASS`** | **`0`** | **`0` FAIL** |

**Smoke test 4 scene (`--headless --quit-after 30`):**
- `res://scenes/MainMenu.tscn` -> **Exit `0`** *(Warning: 2 ObjectDB leaks at exit)*
- `res://scenes/Biome1.tscn` -> **Exit `0`** *(Warning: 2 ObjectDB leaks at exit)*
- `res://scenes/Biome2.tscn` -> **Exit `0`** *(Warning: 2 ObjectDB leaks at exit)*
- `res://scenes/Biome3.tscn` -> **Exit `0`** *(Warning: 2 ObjectDB leaks at exit)*

**Danh sách lỗi chặn:** Không có (`0` lỗi chặn).  
*(Ghi chú minor không chặn: `ObjectDB instances were leaked at exit` ở một số scene/test exit; ngoài ra tên 17 `pixelfx` triển khai thực tế trong `godot/fx/` khớp `test_gd4_atmosphere.gd` — có thể đồng bộ lại bảng liệt kê §24.5 trong `GAME-DESIGN.md` sau nếu cần).*

---

## 3. Hạng mục Anh Đông Tự Nghiệm thu Bằng Mắt Khi Chơi Thật

Do QA GĐ4 kiểm chứng hoàn toàn bằng đọc code + script/test headless, các cảm nhận thị giác và hiệu năng thực tế dưới đây cần anh Đông tự kiểm tra khi mở game chơi thật:

1. **Bầu không khí Dark Fantasy & 3 lớp chiều sâu ở 3 Biome:**
   - Quan sát parallax nền (`Far` + `Mid`), tileset, `24` props (`dark_fantasy_props`) và `11` ambient `pixelfx` (`fog`, `god-rays`, `drip`, `spore-burst`, `bat`, `fireflies`, `spirit-flame`, `wisp`, `ghost`, `shadow-tendrils`, `grasping-hands`) có hòa tông, không rối mắt hay che khuất đòn đánh / bẫy.
2. **Đèn lồng Player (`LanternSprite`) & Tách silhouette quái/boss:**
   - Kiểm tra `LanternSprite` đổi bên khi quay trái/phải và giảm sáng rõ qua 3 mức đuốc (`>=50%`, `1-49%`, `0%`); kiểm tra rim light của `15` quái/boss tách rõ khỏi nền tối.
3. **4 Combat `pixelfx` & Portal/Rune VFX:**
   - Quan sát `sword-combo` ở nhát kết `combo6` của *Kiếm Gác Ngục*, `heal` khi hồi máu, `soul-rise` khi quái chết, `collect-burst` khi nhặt Cells, `rune-circle` ở cửa `RUNE_LOCK` và `portal` ở `ExitGate`.
4. **Banner Intro & Prompt Đài Lửa:**
   - Vào `Biome 1` đứng cạnh Đài Lửa đầu màn: kiểm tra banner intro đọc rõ chính tả mới và `PromptPanel` (`[E] Châm lại đuốc`) không chồng lên banner.
5. **Độ mượt khung hình (60 FPS):**
   - Di chuyển qua các phòng nhiều hiệu ứng và đấu Boss để xác nhận không giật khựng hay rớt frame.

---

## 4. Kết quả Re-check GĐ4 Polish (§24.6)

> **Ngày kiểm thử:** 2026-12-09 *(QA headless + đọc code/diff + kiểm tra PNG bằng script; KHÔNG mở game chơi, KHÔNG chụp ảnh, KHÔNG sửa code game)*  
> **Trạng thái repo đối chiếu:** Branch `main` tại `8583471` + working tree GĐ4 Polish (`docs/GAME-DESIGN.md`, `godot/art/dark_fantasy_props.*`, `godot/art/knight/*.png`, `godot/scripts/art/atmosphere_fx_builder.gd`, `godot/scripts/tests/test_gd4_atmosphere.gd`).  
> **Kết luận GĐ4 Polish:** **PASS (`1,861/1,861` assertions PASS qua 12 bộ test + `4/4` smoke test scene exit `0`, `0` lỗi chặn).**

### 4.1. Bảng Kiểm tra 3 Hạng mục Polish

| # | Hạng mục GĐ4 Polish | Kết quả | Bằng chứng kiểm chứng thực tế |
|---|---|---|---|
| **1** | **1 đèn lồng duy nhất (`VisualPivot/LanternSprite` + sạch 17 sheet `knight/`)** | **ĐẠT** | - Kiểm tra pixel `17/17` PNG trong `godot/art/knight/`: **`0` pixel bán trong suốt** (`alpha` `1..254`).<br>- `16/16` sheet (`air_attack`, `combo1`–`combo5`, `dash`, `die`, `fall`, `hurt`, `idle`, `injured_recover`, `interact`, `jump`, `run`, `walk`): `0` pixel màu đèn lồng (`#FFE066`, `#FF8C24`, `#C95218`) và `0` pixel khung (`#241C1E`, `#3A2E32`).<br>- `combo6.png` (`728×64`): `0` pixel khung đèn lồng hông (`#241C1E=0`, `#3A2E32=0`), vẫn giữ nguyên vệt chém lửa (`#FFE066`: `961` px, `#FF8C24`: `810` px).<br>- [Player.tscn](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scenes/Player.tscn#L55-L60): có đúng `1` node `VisualPivot/LanternSprite` (`res://art/player_lantern_prop.png`). |
| **2** | **Neo đáy props sàn (`bottom_pad == 0`) & `z_index >= 1`** | **ĐẠT** | - [dark_fantasy_props.json](file:///D:/Job/web-factory/projects/Hell_Gate/godot/art/dark_fantasy_props.json): toàn bộ `14/14` prop `anchor == "floor"` đều có `"bottom_pad": 0` (khớp `14/14` vùng pixel thực tế trong `dark_fantasy_props.png`).<br>- [atmosphere_fx_builder.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/art/atmosphere_fx_builder.gd#L161-L196): `compute_floor_prop_y` căn `floor_y - (region_h * 0.5 - bottom_pad) * scale_y` khớp `floor_y` với `centered = true`; `create_prop_sprite` gán `spr.z_index = 1 if anchor == "floor" else -2` (`>= 1`, trước địa hình `z = 0`). |
| **3** | **Chọn lọc FX & props (§24.6) và giữ nguyên gameplay** | **ĐẠT** | - [atmosphere_fx_builder.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/art/atmosphere_fx_builder.gd#L51-L55): `MAX_PROPS_PER_ROOM == 3`, `MAX_PROPS_PER_BIOME == 24`, `MAX_FX_PER_ROOM == 2`, `MAX_FX_PER_BIOME == 14`, `MAX_FIREFLIES_PER_BIOME == 3`.<br>- `_room_fx_cap_for_type` (L317–L326): `START` `<= 1` (`1`), `EXIT` `<= 1` (`0`), `COMBAT`/khác `<= 1` (`1`), `BOSS`/`ELITE`/`SECRET` `<= 2` (`2`).<br>- Đối chiếu `git diff --stat`: không thay đổi `game_data.gd`, luật chơi, số liệu cân bằng, độ khó, `5` vũ khí, số biome/quái hay danh sách effect. |

### 4.2. Kết quả Re-run 12 Bộ Test Headless & 4 Smoke Test

| Script test / Scene | Giai đoạn | Kết quả | Exit code | Ghi chú |
|---|---|---|---:|---|
| 11 bộ test cũ (`test_seams` .. `test_gd3_audio`) | GĐ0–GĐ3 | **`1,505/1,505 PASS`** | `0` | Không regression *(lẻ tẻ ObjectDB leak warning ở 4 script cũ)* |
| `test_gd4_atmosphere.gd` | GĐ4 + Polish | **`356/356 PASS`** | `0` | Warning: 6 ObjectDB leaks at exit |
| **TỔNG TOÀN BỘ SUITE (12 bộ)** | **GĐ0–GĐ4 Polish** | **`1,861/1,861 PASS`** | **`0`** | **`0` FAIL** |
| Smoke test `MainMenu`, `Biome1`, `Biome2`, `Biome3` | `--quit-after 30` | **`4/4 PASS`** | **`0`** | `Biome1` & `Biome3` sạch; `MainMenu` & `Biome2` warning 2 ObjectDB leaks |