# QA REPORT — Hell Gate (GĐ3: Biome 3, Nội dung, Art Pass & Debug Mode)

> **Ngày kiểm thử:** 2026-12-09 *(Re-check sau chốt 3 quyết định GĐ3 & vá God Mode miễn nhiễm hoàn toàn; QA headless + kiểm tra diff/mã nguồn, KHÔNG mở GUI chơi & KHÔNG chụp ảnh theo quy tắc)*  
> **Agent thực hiện:** `qa`  
> **Engine kiểm chứng:** Godot `4.7.2.stable.official.ed1daf0bf` (`--headless` trên `Godot_v4.7.2-stable_win64_console.exe`)  
> **Project Godot:** `godot/project.godot` (`480×270`, stretch `viewport`, renderer `gl_compatibility`, filter `Nearest`, 5 Autoloads: `GameData`, `SaveManager`, `RunManager`, `DebugManager`, `AudioManager`)  
> **Trạng thái repo đối chiếu:** Branch `main` tại `3a81cd4` + working tree GĐ3 đã chốt 3 quyết định thiết kế & vá God Mode miễn nhiễm hoàn toàn.  
> **Kết luận chung:** **PASS KIỂM TRA HEADLESS (`1,402/1,402` assertions PASS qua 11 bộ test + `4/4` smoke test scene exit `0`) — 3/3 quyết định thiết kế ĐÃ CHỐT (God Mode miễn nhiễm hoàn toàn, tiêu đề màn thắng `"PHÁ TAN CỔNG ĐỊA NGỤC"`, giữ nguyên `5` vũ khí); `BUG-GD3-01`, `BUG-GD3-02` (Medium), `BUG-GD3-03` ĐÃ SỬA ĐẠT; `BUG-GD3-04` ĐÃ SỬA PHẦN CHÍNH (còn sót 1 chuỗi fallback minor không chặn tại `shop_overlay.gd:330`). Đạt điều kiện headless; chờ anh Đông playtest GUI thật (Mục 4) trước khi `deploy` xuất bản cuối.**

---

## 1. Bảng Nghiệm thu GĐ3 theo 6 Tiêu chí

| # | Tiêu chí kiểm tra | Kết quả | Bằng chứng kiểm chứng thực tế (Headless + Đọc code/diff) |
|---|---|---|---|
| **1** | **Test tự động toàn game (`823` test cũ + `579` test GĐ3 = `1,402` assertions) & Smoke test scene** | **ĐẠT** | - Chạy trực tiếp ngoài sandbox trên `Godot_v4.7.2-stable_win64_console.exe --headless`:<br>  - **GĐ0–GĐ2 cũ (`823/823` PASS):** `test_seams.gd` (`74/74`), `test_gd1_seams.gd` (`117/117`), `test_gd1_frontend.gd` (`80/80`), `test_gd1_gameplay.gd` (`52/52`), `test_gd2_backend.gd` (`173/173`), `test_gd2_frontend.gd` (`163/163`), `test_gd2_gameplay.gd` (`164/164`).<br>  - **GĐ3 mới (`579/579` PASS):** `test_gd3_backend.gd` (`161/161`, `+6` assertions kiểm chứng God Mode `drain_torch_direct` & phục hồi khi tắt), `test_gd3_frontend.gd` (`81/81`), `test_gd3_gameplay.gd` (`228/228`, `+58` assertions kiểm chứng God Mode miễn nhiễm hoàn toàn & phục hồi khi tắt), `test_gd3_audio.gd` (`109/109`).<br>  - **Smoke test `--headless --quit-after 30`:** `res://scenes/MainMenu.tscn`, `res://scenes/Biome1.tscn`, `res://scenes/Biome2.tscn`, `res://scenes/Biome3.tscn` đều exit `0`.<br>  - *(Ghi chú: một số test/smoke scene có warning `2..13 ObjectDB instances were leaked at exit`, `0` assertion fail).* |
| **2** | **Luồng Biome 3 trọn vẹn (Vào → Đánh → Elite *Kẻ Gác Cổng Hắc Diện* → Boss *Azrael* → Cổng Địa Ngục → Màn thắng cuối)** | **ĐẠT**<br>*(chờ Đông playtest cảm giác)* | - Đã xác minh diff & test trên `Biome3.tscn`:<br>  - `Biome2` `ExitGate` (`NEXT_BIOME` -> `Biome3.tscn`), `Biome3` sinh đủ `START`, `COMBAT` (`5` templates, `EmberGrate` chu kỳ `3.2s`), `RUNE_LOCK`, `SHOP` (`5` món gồm `elixir_of_ember`), `SECRET`, `3` `LoreTablet`, `ELITE` (`ObsidianGatekeeper`, `480 HP`), `BOSS` (`AzraelBoss`, `950 HP`, 3 pha `70%/35%`, 2 Đài Lửa phá giáp `+10%`, `ShadowOrb` chém vỡ khi `STRONG`), `EXIT` (`requires_boss_defeated = true`).<br>  - **Tiêu đề màn thắng cuối (`[ĐÃ CHỐT]`):** Đã đối soát `VictoryScreen.tscn:50`, `victory_screen.gd:62-63`, `game_data.gd:430`, `docs/COPY-GD3.md:99` — hiển thị đúng **`"PHÁ TAN CỔNG ĐỊA NGỤC"`** (`3/3 Tầng`), `BossDeathQuotePanel` hiện thoại cuối Azrael.<br>- **Cập nhật lỗi:** `BUG-GD3-01` **ĐÃ SỬA** (`azrael_boss.gd:_push_player_from_roar()` dùng `player.move_and_collide(Vector2(dir * 36.0, 0.0))` không phụ thuộc `receive_hit(0)`). `BUG-GD3-04` phần `exit_gate.gd` & `run_manager.gd` **ĐÃ SỬA** (hiển thị đúng thông báo khóa theo Biome 1/2/3). |
| **3** | **Tái cân bằng Đuốc (`1.8%/s` ≈ `55.6s`) & Quy tắc Đài Lửa (`MapGenerator`)** | **ĐẠT LOGIC**<br>*(chờ Đông đo cảm giác)* | - `GameData.TORCH_DRAIN_PER_SEC = 1.8` (`10s` -> `82.0%`), cộng dồn `ember_heart` (`×0.70` -> `1.26%/s`) và `sacred_oil` (`×0.75` -> `0.945%/s`) khớp `GAME-DESIGN.md §18.2`.<br>- `MapGenerator` kiểm chứng qua test GĐ3: Biome 1 có Đài Lửa ở `3/3` phòng `COMBAT`; Biome 2 & 3 không có 2 phòng chính liên tiếp thiếu Đài Lửa và luôn có Đài Lửa trước `ELITE`/`BOSS`; đấu trường Azrael có 2 Đài Lửa bật sẵn và tự tắt khi chuyển pha.<br>- `WickLeechImp` hút `-8%` Đuốc khi cào trúng và trả `+10%` khi chết trong bán kính `112 px` lúc Đuốc `> 0%` *(ghi chú minor: `wick_leech_imp.gd` vẫn dùng `RunManager.debug_set_torch()` để cộng trực tiếp)*. |
| **4** | **Save/Load Biome 3 & Tương thích ngược GĐ2 → GĐ3** | **ĐẠT** | - `SaveDataCodec` + `SaveManager` giữ `SCHEMA_VERSION = 1` với trường bổ sung có default an toàn (`discovered_lore`, `best_biome`, `runs_won`, `runs_played`, `music_volume = 0.75`).<br>- Đọc JSON GĐ2 giữ nguyên `cells`, `unlocked_blueprints`, `unlocked_mutations`, `settings`, `best_run` (`best_biome` tự kế thừa `biomes_cleared`).<br>- Clamp `biomes_cleared` và `best_biome` lên `MAX_BIOME = 3`; ghi `best_biome = 3` khi đặt chân vào Biome 3, tăng `runs_won`/`runs_played`, lưu `discovered_lore` & `music_volume` qua reload. |
| **5** | **Debug Mode (`DebugManager`, `DebugOverlay [F1]`, `DebugCommands`, Release Guard)** | **ĐẠT** | - `BUG-GD3-02` **ĐÃ SỬA**: `DebugOverlay.tscn` & `debug_overlay.gd` đã tách 2 nút `Boss` (`"BOSS"`) và `Elite` (`"ELITE"`), bổ sung `1 HP`, `+100 Meta`, `0 Cells` (card vẫn gọn `<= 230×220` trên `480×270`); `DebugCommands.find_room_in_layout()` ưu tiên `BOSS` trước cho `"BOSS_OR_ELITE"` và fallback `ELITE` ở Biome 2.<br>- `BUG-GD3-03` **ĐÃ SỬA**: `DebugCommands.compute_room_warp_position()` đã đọc `layout["spawns"]["player_spawn"]` và `layout["spawns"]["exit_gate"]` trước khi fallback về root. Xác nhận trên layout thật `MapGenerator.generate_biome_layout(3, 12345)` trong `test_gd3_backend.gd`.<br>- Guard release (`_test_override_mode = 0`) chặn toàn bộ API & ẩn `[F1]`.<br>- **`God Mode` (`[ĐÃ CHỐT]` — miễn nhiễm hoàn toàn):** Đã kiểm chứng trên `player.gd`, `azrael_boss.gd`, `run_manager.gd`, `ember_grate.gd`, `enemy_projectile.gd` và 2 bộ test `test_gd3_backend.gd` + `test_gd3_gameplay.gd`: khi bật God Mode, máu & đuốc không giảm (kể cả `step()` và `drain_torch_direct()`), không nhận sát thương/knockback/`HURT`/flash/shake qua `receive_hit()`, không bị Azrael đẩy lùi trong `_push_player_from_roar()`, không dính hiệu ứng bất lợi (`EmberGrate`, `EnemyProjectile` + `pull_px`). Khi tắt God Mode hoạt động bình thường trở lại. |
| **6** | **Âm thanh (`AudioManager` + bus `Music`), Art Pass (`VisualPivot` + `JuiceEffects`) & Đối chiếu Phạm vi** | **ĐẠT CÓ GHI CHÚ**<br>*(chờ Đông nghe & nhìn thật)* | - `default_bus_layout.tres` có đủ `Master`, `SFX`, `Music`; `SettingsMenu` có slider `Âm lượng nhạc`; `AudioManager` + `ProceduralAudio` cung cấp 24 SFX + 5 loop nhạc (`main_menu`, `biome_1/2/3`, `boss`), no-op an toàn khi thiếu file.<br>- `Player.tscn` cô lập `VisualPivot` khỏi `CollisionShape2D` (`14×30`) & `PlayerHurtbox` (`14×34`); `SpriteSheetLoader` nạp 12 anims từ `player_sheet_artpass.json` + JSON quái/boss; `JuiceEffects` xử lý squash/stretch & `CapeTrail`.<br>- **Số vũ khí (`[ĐÃ CHỐT]`):** Đã đối soát `GameData.WEAPONS` (`4` vũ khí cơ bản) + `GameData.BLUEPRINTS` (`1` Blueprint `Đại Kiếm Lửa Ngục`), giữ nguyên **`5` vũ khí**, không thêm vũ khí mới, khớp `GAME-DESIGN.md §22.1`. |

---

## 2. Kết quả 11 Bộ Test Headless & Smoke Test (Re-check)

*(Chạy trực tiếp trên `D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe --headless --path D:\Job\web-factory\projects\Hell_Gate\godot`)*

| Script test | Giai đoạn | Kết quả | Exit code | Ghi chú |
|---|---|---|---:|---|
| `test_seams.gd` | GĐ0 | `74/74 PASS` | `0` | Sạch |
| `test_gd1_seams.gd` | GĐ1 | `117/117 PASS` | `0` | Sạch |
| `test_gd1_frontend.gd` | GĐ1 | `80/80 PASS` | `0` | Warning: 4 ObjectDB leaks at exit |
| `test_gd1_gameplay.gd` | GĐ1 | `52/52 PASS` | `0` | Warning: 7 ObjectDB leaks at exit |
| `test_gd2_backend.gd` | GĐ2 | `173/173 PASS` | `0` | Sạch |
| `test_gd2_frontend.gd` | GĐ2 | `163/163 PASS` | `0` | Warning: 2 ObjectDB leaks at exit |
| `test_gd2_gameplay.gd` | GĐ2 | `164/164 PASS` | `0` | Warning: 2 ObjectDB leaks at exit |
| **Tổng test cũ GĐ0–GĐ2** | **GĐ0–GĐ2** | **`823/823 PASS`** | **`0`** | **Không regression** |
| `test_gd3_backend.gd` | GĐ3 | `161/161 PASS` | `0` | Sạch (`+6` assertions verify God Mode `drain_torch_direct` & tắt God Mode) |
| `test_gd3_frontend.gd` | GĐ3 | `81/81 PASS` | `0` | Sạch |
| `test_gd3_gameplay.gd` | GĐ3 | `228/228 PASS` | `0` | Warning: 10 ObjectDB leaks at exit (`+58` assertions verify God Mode miễn nhiễm hoàn toàn & tắt God Mode) |
| `test_gd3_audio.gd` | GĐ3 | `109/109 PASS` | `0` | Warning: 13 ObjectDB leaks at exit |
| **Tổng test GĐ3** | **GĐ3** | **`579/579 PASS`** | **`0`** | — |
| **TỔNG TOÀN BỘ SUITE** | **GĐ0–GĐ3** | **`1,402/1,402 PASS`** | **`0`** | **`0` FAIL** |

**Smoke test 4 scene (`--headless --quit-after 30`):**
- `res://scenes/MainMenu.tscn` -> **Exit `0`** *(Warning: 2 ObjectDB leaks at exit)*
- `res://scenes/Biome1.tscn` -> **Exit `0`** *(Warning: 2 ObjectDB leaks at exit)*
- `res://scenes/Biome2.tscn` -> **Exit `0`** *(Warning: 2 ObjectDB leaks at exit)*
- `res://scenes/Biome3.tscn` -> **Exit `0`** *(Warning: 2 ObjectDB leaks at exit)*

---

## 3. Trạng thái Đối soát Lỗi `BUG-GD3-01..04`

| ID | Mức độ | Trạng thái re-check | Chi tiết kiểm chứng trên code/diff & test | Agent phụ trách |
|---|---|---|---|---|
| **`BUG-GD3-01`** | **Minor** | **ĐÃ SỬA** | [azrael_boss.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/enemies/azrael_boss.gd#L370-L379): `_push_player_from_roar()` đã bỏ `receive_hit(0, ...)` (vốn bị `player.gd:223` chặn khi `damage <= 0`), đổi sang `player.call("move_and_collide", Vector2(dir * 36.0, 0.0))` trong phạm vi `140 px` ngang / `44 px` dọc và bỏ qua khi `_is_god_mode_active()`. | `gameplay` *(xong)* |
| **`BUG-GD3-02`** | **Medium** | **ĐÃ SỬA** | - [DebugOverlay.tscn](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scenes/ui/DebugOverlay.tscn#L137-L221) & [debug_overlay.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/ui/debug_overlay.gd#L25-L124): Tách nút `RoomBossButton` (`"BOSS"`) và `RoomEliteButton` (`"ELITE"`), thêm `Hp1Button` (`1 HP`), `MetaCellsButton` (`+100 Meta`), `ZeroCellsButton` (`0 Cells`).<br>- [debug_commands.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/debug/debug_commands.gd#L44-L63): `"BOSS_OR_ELITE"` ưu tiên `BOSS` trước (Azrael ở Biome 3) và fallback `ELITE` ở Biome 2.<br>- Xác nhận bởi `test_gd3_backend.gd` (`161/161`) và `test_gd3_frontend.gd` (`81/81`). | `frontend` + `backend` *(xong)* |
| **`BUG-GD3-03`** | **Minor** | **ĐÃ SỬA** | [debug_commands.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/debug/debug_commands.gd#L82-L100): `compute_room_warp_position()` đã đọc `layout["spawns"]["player_spawn"]` và `layout["spawns"]["exit_gate"]` trước khi fallback về root. Xác nhận trên layout thật `MapGenerator.generate_biome_layout(3, 12345)` trong `test_gd3_backend.gd`. | `backend` *(xong)* |
| **`BUG-GD3-04`** | **Minor** | **ĐÃ SỬA PHẦN CHÍNH — CÒN SÓT 1 CHỖ NHỎ (KHÔNG CHẶN)** | - **Đã sửa:**<br>  - [exit_gate.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/combat/exit_gate.gd#L139-L147): `_locked_message()` rẽ nhánh đúng Biome 3 (`"Cổng Địa Ngục vẫn bị phong ấn — hãy hạ Vua Nguyền Azrael."`), Biome 2 (`elite_biome2_exit_locked`), Biome 1 (`exit_locked`). *(Lưu ý nhỏ: key `"boss_azrael_exit_locked"` chưa có trong `GameData.COPY` nên đang dùng đúng chuỗi fallback tiếng Việt ở tham số 2).*<br>  - [run_manager.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/run/run_manager.gd#L575-L586): `_get_exit_locked_copy()` đã rẽ nhánh Biome 1/2/3.<br>  - [shop_overlay.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/ui/shop_overlay.gd#L234-L236): Nút item sai tầng hiển thị động `"TẦNG " + "/".join(...)` -> `"TẦNG 2/3"` cho *Bình Máu Đầy* (`test_gd2_frontend.gd:264`).<br>- **Còn sót (Minor, không chặn UI):**<br>  - [shop_overlay.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/ui/shop_overlay.gd#L329-L330): Nhánh `elif reason == "wrong_biome":` trong `buy_item()` vẫn hard-code `_set_status("Chỉ bán ở Tầng 2: Hầm Mộ Tro Tàn.", ...)` thay vì nhắc `Tầng 2/3` (trên UI thực tế nút đã `disabled = true` khi sai tầng nên người chơi không bấm được, chỉ lộ nếu gọi `buy_item()` trực tiếp từ code). | `gameplay` *(xong)* + `backend` *(xong)* + `frontend` *(còn sót dòng 330 `shop_overlay.gd`, không chặn)* |

**Ghi chú kỹ thuật bổ sung (không chặn):**
- `wick_leech_imp.gd:176-177` gọi `RunManager.debug_set_torch(...)` để hồi `+10%` Đuốc khi giết quái; có thể tách hàm gameplay riêng nếu refactor sau.

---

## 4. Hạng mục Cần Anh Đông Chơi Thử Thật Trên Máy (GUI) & Chốt Thiết kế

Do QA chạy theo quy tắc chỉ kiểm tra headless + đọc code/diff, các hạng mục cảm giác chơi, hình ảnh và âm thanh dưới đây **cần anh Đông kiểm tra trực tiếp trên máy** (có thể dùng `F1` Debug Overlay với các nút `Boss` / `Elite` / `B1..B3` vừa tách để test nhanh, hoặc chơi 1 full run từ `MainMenu`):

1. **Full Run 3 Biome & Cảm giác chiến đấu Biome 3:**
   - Chơi liên tục `MainMenu` -> `Biome 1` (Malakor) -> `Biome 2` (Thẩm Phán Tro Tàn) -> `Biome 3` (*Thánh Điện Lò Ngục*) -> `VictoryScreen`.
   - Kiểm tra Sàn Lưới Than (`EmberGrate`: `14 HP`, chu kỳ `3.2s`), `3` Bia Cổ Tự (`LoreTablet` `[E]` -> `LorePanel`), 4 quái mới (*Hắc Kỵ Sĩ Xiềng Lửa*, *Ác Linh Hút Đuốc*, *Tế Tư Huyết Ấn*, *Cự Khối Tro Sắt*) và Elite *Kẻ Gác Cổng Hắc Diện*.
2. **Đánh Boss Cuối *Vua Nguyền Azrael*:**
   - Kiểm tra độ đọc đòn của 7 pattern qua 3 pha (`70%` / `35%`), sóng đẩy lùi chuyển pha, chém vỡ *Hắc Tinh* khi Đuốc `>= 50%`, *Phản Quang Choáng* ngắt *Tia Quét Nhật Thực*, và nhịp châm lại 2 Đài Lửa sau mỗi lần chuyển pha.
3. **Cân bằng Đuốc `1.8%/s` (`55.6s`):**
   - Kiểm tra cảm giác ánh sáng/tắt đuốc kết hợp mật độ Đài Lửa mới và cơ chế hút/trả Đuốc ở Biome 3.
4. **Thẩm định Art Pass, Juice & UI `480×270`:**
   - Quan sát chuyển động Player (14 sheets, 22 anims từ `knight_red_cape.json` / `player_sheet_artpass.json`), `CapeTrail`, squash/stretch, khớp hitbox/collider trên `Nearest`, độ tương phản nền `#422026` Biome 3, và độ gọn của `DebugOverlay [F1]` (sau khi thêm `Elite`, `1 HP`, `+100 Meta`, `0 Cells`).
5. **Thẩm định Âm thanh (`AudioManager`):**
   - Nghe thử `24` SFX & `5` loop nhạc procedural (`MainMenu`, `Biome 1/2/3`, `Boss`), kiểm tra thanh kéo `Âm lượng nhạc` trong `SettingsMenu`.
6. **Trạng thái chốt 3 điểm thiết kế (`3/3 [ĐÃ CHỐT]`):**
   - **Số vũ khí (`[ĐÃ CHỐT]`):** Giữ nguyên **`5` vũ khí** (`4` vũ khí gốc trong `GameData.WEAPONS` + `1` Blueprint `Đại Kiếm Lửa Ngục` trong `GameData.BLUEPRINTS`) theo `GAME-DESIGN.md §22.1`.
   - **Tiêu đề màn thắng cuối (`[ĐÃ CHỐT]`):** Chốt dùng **`"PHÁ TAN CỔNG ĐỊA NGỤC"`** (`VictoryScreen.tscn`, `victory_screen.gd`, `GameData.COPY["biome3_victory_title"]`, `COPY-GD3.md`), thay cho phương án còn lại `"VƯỢT QUA CỔNG ĐỊA NGỤC"`.
   - **Hành vi `God Mode` (`Bất tử`) (`[ĐÃ CHỐT]`):** Miễn nhiễm hoàn toàn — máu & đuốc không giảm (kể cả `step()` và `drain_torch_direct()`), không nhận sát thương/knockback/`HURT`/flash/shake qua `receive_hit()`, không bị Azrael đẩy lùi trong `_push_player_from_roar()`, không bị hiệu ứng bất lợi (`EmberGrate`, `EnemyProjectile` + `pull_px`); tắt God Mode hoạt động bình thường.

---

## 5. Kết luận Bàn giao

- **Kết luận QA Headless (Re-check):** **PASS** — **`1,402/1,402` assertions PASS** (`823` GĐ0–GĐ2 + `579` GĐ3), **`4/4` smoke test scene exit `0`**, `0` lỗi chặn (crash, kẹt màn, sai số liệu, camera lệch); **3/3 quyết định thiết kế GĐ3 đều `[ĐÃ CHỐT]` và khớp code + test**.
- **Trạng thái lô `BUG-GD3-01..04`:** `BUG-GD3-01`, `BUG-GD3-02` (Medium), `BUG-GD3-03` đã sửa xong hoàn toàn; `BUG-GD3-04` đã sửa toàn bộ phần hiển thị thực tế (`exit_gate.gd`, `run_manager.gd`, `shop_overlay.gd:235`), chỉ còn 1 dòng fallback minor không chặn tại `shop_overlay.gd:330` (không thể kích hoạt qua UI vì nút sai tầng đã `disabled`).
- **Điều kiện bước tiếp:** Đạt điều kiện headless; bàn giao anh Đông playtest GUI thật theo **Mục 4** (và `frontend` có thể sửa nốt 1 dòng `shop_overlay.gd:330` nếu muốn trước khi `deploy` xuất `builds/HellGate.exe` và gắn tag `gd3`).