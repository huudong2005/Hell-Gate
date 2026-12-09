# QA REPORT — Hell Gate (GĐ5: Thiết kế lại theo Blasphemous)

> **Ngày kiểm thử:** 2026-12-09 *(QA headless + đọc code/diff + kiểm tra 25 PNG bằng script; KHÔNG mở GUI chơi, KHÔNG chụp ảnh, KHÔNG sửa code game theo quy tắc)*  
> **Agent thực hiện:** `qa`  
> **Engine kiểm chứng:** Godot `4.7.2.stable.official.ed1daf0bf` (`--headless` trên `Godot_v4.7.2-stable_win64_console.exe`)  
> **Project Godot:** `godot/project.godot` (`480×270`, stretch `viewport`, renderer `gl_compatibility`, filter `Nearest`)  
> **Trạng thái repo đối chiếu:** Branch `main` tại `eb5eed0` + working tree GĐ5 chưa commit (`docs/COPY-GD5.md`, `docs/GAME-DESIGN.md`, `godot/project.godot`, `godot/art/knight/`, `godot/scenes/`, `godot/scripts/`).  
> **Kết luận chung:** **PASS KIỂM TRA HEADLESS (`2,187/2,187` assertions PASS qua 15/15 bộ test + `4/4` smoke test scene exit `0`, `0` lỗi chặn). Chờ anh Đông tự nghiệm thu cảm giác chơi thật trên GUI (Mục 4).**

---

## 1. Kiểm tra Code & Tài nguyên theo 4 Tiêu chí Nghiệm thu GĐ5

| # | Tiêu chí nghiệm thu GĐ5 | Kết quả | Bằng chứng kiểm chứng thực tế (Code / Resource / PNG) |
|---|---|---|---|
| **1** | **1 kiếm duy nhất (`warden_blade`), bỏ đa vũ khí/blueprint & InputMap sạch** | **ĐẠT** | - [game_data.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/run/game_data.gd#L24-L172): `WEAPON_COUNT == 1`, `WEAPONS` chỉ còn `warden_blade` (*Kiếm Gác Ngục*, combo 6 đòn `[14, 15, 17, 19, 22, 28]`, `combo_window = 0.32`). `BLUEPRINT_ORDER = []`, `BLUEPRINTS = {}`, `MUTATION_ORDER = []`, `MUTATIONS = {}`; không còn `blackbone_crossbow`, `twin_shadowfangs`, `executioner_cleaver`, `hellfire_greatsword`.<br>- [run_manager.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/run/run_manager.gd#L1021-L1050): khóa `current_weapon_index = 0`, `select_weapon(0)` trả `true`, index khác trả `false`.<br>- [project.godot](file:///D:/Job/web-factory/projects/Hell_Gate/godot/project.godot#L34-L111): đã xóa hoàn toàn `weapon_1..5`, `weapon_next`, `weapon_prev`; có đủ 13 actions GĐ5 (`move_left`, `move_right`, `move_up`, `move_down`, `jump`, `dodge`, `attack`, `parry`, `prayer`, `blood_projectile`, `heal_flask`, `interact`, `pause`).<br>- [shop_overlay.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/ui/shop_overlay.gd#L185-L189): lọc bỏ `category == "weapon"` và `SHOP_ITEMS` trong `game_data.gd` không có vũ khí. |
| **2** | **8 Kỹ năng Kiếm, Fervour, 3 Prayers, 8 Rosary Beads, 3 Sword Hearts, Bình Huyết Lộ & Save Migration** | **ĐẠT** | - **8 Kỹ năng (4 nhánh × 2 tầng):** `SWORD_SKILLS` ([game_data.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/run/game_data.gd#L181-L384)) đủ `charged_slash`, `plunge_attack`, `dash_strike`, `blood_projectile`; T1 `40 Cells`, T2 `80 Cells` (yêu cầu T1 trước trong `RunManager.buy_skill()`).<br>- **Fervour:** `MAX_FERVOUR = 100.0`, `FERVOUR_ON_HIT = 8.0` (cap `16.0`/swing), `FERVOUR_ON_EXECUTION = 25.0`, `BLOOD_PROJ_FERVOUR_COST = 20.0`.<br>- **3 Prayers:** `prayer_light_pillar` (`120 C` / `50 Fervour`), `prayer_twin_lightning` (`150 C` / `60 Fervour`), `prayer_aegis` (`180 C` / `80 Fervour`, bất tử `3.0s`); chỉ đeo `1` Prayer tại `equipped_prayer`.<br>- **8 Rosary Beads:** `ROSARY_BEADS` đủ 8 hạt, `MAX_ROSARY_BEADS = 4`, chống trùng & cập nhật modifier (`damage`, `max_hp +20`, `fervour +25%`, `cells +20%`, `fire/dark resist 25%`, `move_speed +10%`, `exec_heal +5 HP`).<br>- **3 Sword Hearts:** `heart_hellfire` (`+25% dmg`, `-20% max HP`), `heart_blood` (`+50% Fervour`, `-10% dmg`), `heart_stone` (`+20% def`, `-10% speed`), `MAX_SWORD_HEARTS = 1`, `100 Cells`.<br>- **Bình Huyết Lộ:** `BASE_MAX_FLASKS = 2`, `HARD_MAX_FLASKS = 4`, `FLASK_HEAL_HP = 30`; [brazier.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/combat/brazier.gd#L130) -> `RunManager.refill_torch()` tự động gọi `refill_flasks()`; hạ Malakor / mua `flask_upgrade` (`90 C`) cộng `+1` max.<br>- **Save Migration:** [save_data_codec.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/save/save_data_codec.gd#L9-L163) nâng `SAVE_VERSION = 3`, hoàn `+60 Cells` (hoặc phần `contributed_cells` đã góp) khi gặp save v1/v2 có `hellfire_greatsword` (1 lần duy nhất qua `gd5_migrated`), xóa trắng `unlocked_blueprints`/`unlocked_mutations`, điền đủ trường GĐ5 an toàn kiểu dữ liệu. |
| **3** | **Parry / Riposte / Execution, Di chuyển Blasphemous & 25 PNG `knight/`** | **ĐẠT** | - **Parry / Riposte / Execution:** [player.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/player.gd#L944-L1035) (`PARRY_WINDOW_DURATION = 0.22s`, `PARRY_RECOVERY_DURATION = 0.25s`, `PARRY_COOLDOWN_DURATION = 0.45s` / thành công `0.15s`, chặn `100%` sát thương non-hazard -> `enter_riposte_stun(2.5)`); [enemy_base.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/enemies/enemy_base.gd#L210-L269) nhấp nháy đỏ trong `riposte_stun_timer`, `execute_by_player()` giết tức thì quái thường và burst Elite/Boss; `RunManager.on_enemy_executed()` cộng `+25 Fervour`, `+30%` (tối thiểu `+2`) Cells, `+5 HP` nếu đeo `bead_exec_heal`.<br>- **Di chuyển Blasphemous:** [player_state_machine.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/player_state_machine.gd#L21-L40) (`max_run_speed = 130`, `ground_accel/decel = 1600/2000`, `gravity_up = 980`, `gravity_fall = 1480`, `jump_velocity = -312`, `double_jump_velocity = -280`, `air_jumps_max = 1`, `dodge_speed = 270`, `dodge_duration = 0.28`); [player.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/player.gd#L384-L558) trượt thấp thu gọn collider & hurtbox xuống `14×16 px`, bám mép (`LedgeChestRay` + `LedgeHeadRay`), leo tường nhóm `climbable_walls` sinh bởi [biome_level_builder.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/map/biome_level_builder.gd#L205-L355).<br>- **25 PNG `godot/art/knight/`:** Kiểm tra pixel 25/25 sheet (`17` cũ + `8` mới: `charge`, `execution`, `ledge_grab`, `parry`, `plunge`, `prayer_cast`, `slide`, `wall_climb`): toàn bộ cao `64 px`, rộng bội số `104 px`, **`0` pixel bán trong suốt** (`semi_alpha = 0`), **`0` pixel khung đèn lồng** (`#241C1E = 0`, `#3A2E32 = 0`); các điểm vàng/cam trên `combo6`, `charge`, `execution`, `parry`, `plunge`, `prayer_cast` nằm đúng vị trí hiệu ứng kiếm/khấn nguyện (không vẽ đèn lồng hông trùng với `VisualPivot/LanternSprite`). Khớp `33` animation keys trong [knight_red_cape.json](file:///D:/Job/web-factory/projects/Hell_Gate/godot/art/knight/knight_red_cape.json). |
| **4** | **HUD / Shop / Đền Chuỗi Kinh GĐ5 & Bảo toàn Ràng buộc GĐ1–GĐ4** | **ĐẠT** | - [HUD.tscn](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scenes/ui/HUD.tscn) & [hud.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/ui/hud.gd): có thanh `FervourRow`, ô `PrayerPanel` (`[U]`), ô `HeartPanel`, `FlaskPanel` (`[F] X/Y`), `4` ô `BeadsSlotsRow`, duy nhất `1` ô kiếm *Kiếm Gác Ngục* (`WeaponSlot5Holder` ẩn).<br>- [ShopOverlay.tscn](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scenes/ui/ShopOverlay.tscn) & [shop_overlay.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/ui/shop_overlay.gd): 5 tab (`TẤT CẢ`, `KỸ NĂNG`, `CẦU NGUYỆN`, `TIM KIẾM`, `HUYẾT & ĐUỐC`), khóa T2 khi chưa có T1, hiển thị đủ buff + phạt của Tim Kiếm, không bán vũ khí.<br>- [MutationOverlay.tscn](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scenes/ui/MutationOverlay.tscn) & [mutation_overlay.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/ui/mutation_overlay.gd): tiêu đề `CHUỖI KINH CẦU NGUYỆN`, chọn `3` hạt, giới hạn `4` ô.<br>- **Bảo toàn ràng buộc:** Giữ nguyên `TORCH_DRAIN_PER_SEC = 1.8`, `MAX_BIOME = 3`, `15` quái/boss (*Malakor*, *Azrael*), hệ thống Cells; `git diff --stat eb5eed0` trên `godot/art/`, `Biome1..3.tscn`, `enemies/` xác nhận không thêm biome/quái mới và không vẽ lại quái/môi trường. |

---

## 2. Kết quả 15 Bộ Test Headless & 4 Smoke Test Scene

*(Chạy ngoài sandbox trên `D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe --headless --path D:\Job\web-factory\projects\Hell_Gate\godot`)*

| Script test | Giai đoạn | Kết quả | Exit code | Ghi chú |
|---|---|---|---:|---|
| `test_seams.gd` | GĐ0 | `74/74 PASS` | `0` | Sạch |
| `test_gd1_seams.gd` | GĐ1 | `90/90 PASS` | `0` | Sạch *(cập nhật 1 kiếm)* |
| `test_gd1_frontend.gd` | GĐ1 | `78/78 PASS` | `0` | Sạch |
| `test_gd1_gameplay.gd` | GĐ1 | `52/52 PASS` | `0` | Warning: 7 ObjectDB leaks at exit |
| `test_gd2_backend.gd` | GĐ2 | `131/131 PASS` | `0` | Sạch *(Shop/Beads/Hearts GĐ5)* |
| `test_gd2_frontend.gd` | GĐ2 | `141/141 PASS` | `0` | Warning: 2 ObjectDB leaks at exit |
| `test_gd2_gameplay.gd` | GĐ2 | `175/175 PASS` | `0` | Warning: 5 ObjectDB leaks at exit |
| `test_gd3_backend.gd` | GĐ3 | `160/160 PASS` | `0` | Sạch |
| `test_gd3_frontend.gd` | GĐ3 | `81/81 PASS` | `0` | Sạch |
| `test_gd3_gameplay.gd` | GĐ3 | `309/309 PASS` | `0` | Warning: 9 ObjectDB leaks at exit |
| `test_gd3_audio.gd` | GĐ3 | `109/109 PASS` | `0` | Warning: 10 ObjectDB leaks at exit |
| `test_gd4_atmosphere.gd` | GĐ4 | `356/356 PASS` | `0` | Warning: 6 ObjectDB leaks at exit |
| **Tổng 12 bộ test cũ** | **GĐ0–GĐ4** | **`1,756/1,756 PASS`** | **`0`** | **Không regression** |
| `test_gd5_backend.gd` | GĐ5 | `225/225 PASS` | `0` | Sạch |
| `test_gd5_frontend.gd` | GĐ5 | `89/89 PASS` | `0` | Sạch |
| `test_gd5_gameplay.gd` | GĐ5 | `117/117 PASS` | `0` | Warning: 2 ObjectDB leaks at exit |
| **Tổng 3 bộ test GĐ5** | **GĐ5** | **`431/431 PASS`** | **`0`** | **Sạch** |
| **TỔNG TOÀN BỘ SUITE (15 bộ)** | **GĐ0–GĐ5** | **`2,187/2,187 PASS`** | **`0`** | **`0` FAIL** |

**Smoke test 4 scene (`--headless --quit-after 30`):**
- `res://scenes/MainMenu.tscn` -> **Exit `0`** *(Warning: 2 ObjectDB leaks at exit)*
- `res://scenes/Biome1.tscn` -> **Exit `0`** *(Warning: 2 ObjectDB leaks at exit)*
- `res://scenes/Biome2.tscn` -> **Exit `0`** *(Sạch)*
- `res://scenes/Biome3.tscn` -> **Exit `0`** *(Warning: 2 ObjectDB leaks at exit)*

---

## 3. Danh sách Lỗi & Ghi chú Đối chiếu Spec

- **Lỗi chặn (Blocker):** **Không có (`0` lỗi chặn).**
- **Ghi chú đối chiếu nhẹ (`GAME-DESIGN.md §25` `[CẦN XÁC MINH]` vs code hiện tại — không chặn, cần anh Đông cân nhắc khi playtest):**
  1. **Sát thương & điều kiện Execution trên Elite/Boss:** [enemy_base.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/enemies/enemy_base.gd#L252-L253) dùng `maxi(80, roundi(max_hp * 0.18))` cho Elite/Boss (*Faceless Warden* nhận `80` dmg thay vì `90` như nháp §25.8, *Malakor* `117`, *Azrael* `171`), và [player.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/player.gd#L972-L976) cho phép Parry thành công kích hoạt `enter_riposte_stun(2.5)` trực tiếp trên cả quái thường lẫn Elite/Boss khi đỡ đòn cận chiến trong tầm `EXECUTION_RANGE_PX = 56.0` (bảng §25.8 ghi `42 px` và ngưỡng `<= 20% HP` cho Elite/Boss).
  2. **Nhịp uống Bình Huyết Lộ:** [player.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/player.gd#L935-L941) hồi ngay `+30 HP` khi bấm `[F]/[H]` thay vì khóa uống `0.35s` (bảng `BILE_FLASK` trong `game_data.gd` vẫn giữ sẵn `drink_duration = 0.35` nếu muốn siết thêm nhịp Blasphemous sau playtest).
  3. **ObjectDB leak warning khi thoát process:** Một số test/scene cũ có warning nhỏ `ObjectDB instances were leaked at exit` ở bước cleanup cuối script (không ảnh hưởng gameplay hay exit code `0`).

---

## 4. Hạng mục Anh Đông Chơi Thử Thật Trên GUI (Playtest GĐ5)

Do QA thực hiện bằng đọc code + kiểm tra PNG + test headless, các trải nghiệm tay cầm/chuột-phím và cảm giác chiến đấu cần anh Đông kiểm tra trực tiếp khi mở game:

1. **Cảm giác điều khiển Blasphemous & Moveset mới:**
   - Chạy, nhảy đơn / nhảy đôi (`Space`/`W`), rơi nặng, trượt né thấp (`Shift`/`L`) chui dưới đòn/đạn ngang tầm đầu, bám mép (`Ledge Grab`) và leo tường có đánh dấu (`Wall Climb`) ở cả 3 Biome.
   - Kiểm tra `8` animation moveset mới (`slide`, `plunge`, `parry`, `execution`, `charge`, `ledge_grab`, `wall_climb`, `prayer_cast`) chuyển mượt, không khựng và chỉ có đúng `1` đèn lồng bên hông.
2. **Nhịp chiến đấu 1 kiếm + 4 nhánh Kỹ năng + Parry / Execution:**
   - Combo 6 đòn *Kiếm Gác Ngục* (`J`/`LMB`), giữ `J`/`LMB` tung `Charged Slash` (T2 phóng tia sáng), `S + J` trên không `Plunge Attack` (T2 nổ xung kích), `J` trong lúc trượt tung `Dash Strike`, bấm `I` phóng `Blood Projectile` (T2 boomerang quay về).
   - Bấm `K`/`RMB` đỡ đòn quái (`PHẢN ĐÒN!`) -> quái choáng nhấp nháy đỏ -> lại gần bấm `J`/`LMB` kết liễu (`KẾT LIỄU!`) nhận `+25 Fervour` + Cells thưởng.
3. **Fervour, Prayers, Rosary Beads, Sword Hearts & Bình Huyết Lộ:**
   - Tích `Fervour`, bấm `U` gọi 3 Prayers (*Thánh Trụ Quang Minh*, *Song Lôi Phán Quyết*, *Thánh Giáp Hộ Thân* 3s bất tử).
   - Bấm `F`/`H` uống Bình Huyết Lộ (`+30 HP`), kiểm tra nạp đầy bình tại Đài Lửa `[E]`.
   - Kiểm tra bố cục `480×270` của HUD (thanh Fervour, ô Prayer, ô Heart, Bình Huyết Lộ, 4 ô Beads, 1 ô kiếm), `ShopOverlay` (5 tab, không bán vũ khí) và `MutationOverlay` (*Chuỗi Kinh Cầu Nguyện*).
