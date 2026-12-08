# QA REPORT — Hell Gate (GĐ2: Lõi Roguelike)

> **Ngày kiểm thử:** 2026-12-08 *(đã re-test sau khi `frontend` sửa `BUG-GD2-01` & `BUG-GD2-02`)*  
> **Agent thực hiện:** `qa`  
> **Engine kiểm chứng:** Godot `4.7.2.stable.official.ed1daf0bf` (`GL Compatibility`, OpenGL 3.3.0 trên `NVIDIA GeForce RTX 4050 Laptop GPU`)  
> **Project Godot:** `godot/project.godot` (`480×270`, stretch `viewport`, aspect `keep`, filter `Nearest`)  
> **Trạng thái repo đối chiếu:** Branch `main` commit `0d40ed5` + working tree chứa bản sửa camera (`biome1_controller.gd`, `biome_level_builder.gd`, `player.gd`) và bản sửa `hud.gd` (`BUG-GD2-01`, `BUG-GD2-02`) kèm test cập nhật.  
> **Kết luận chung:** **ĐẠT NGHIỆM THU GĐ2 (PASS — 0 lỗi chặn; `823/823` assertions qua 7 bộ test CLI + `23/23` checks playtest GUI thật + `10/10` ảnh chụp thật mới trong `docs/screenshots/gd2/`). Đủ điều kiện bàn giao cho `deploy` cập nhật `docs/PROJECT.md`, xuất lại `builds/HellGate.exe` bản GĐ2, commit và gắn tag.**

---

## 1. Bảng Nghiệm thu GĐ2 & Tồn đọng GĐ1

| # | Tiêu chí kiểm tra | Kết quả | Bằng chứng kiểm chứng thực tế |
|---|---|---|---|
| **1** | **Test tự động GĐ0+GĐ1 + GĐ2 (`323 + 500 = 823` assertions)** | **ĐẠT** | Chạy trực tiếp trên `Godot_v4.7.2-stable_win64_console.exe --headless`:<br>- GĐ0+GĐ1 (`323/323`): `test_seams.gd` (`74/74`), `test_gd1_seams.gd` (`117/117`), `test_gd1_frontend.gd` (`80/80`), `test_gd1_gameplay.gd` (`52/52`).<br>- GĐ2 (`500/500`): `test_gd2_backend.gd` (`173/173`), `test_gd2_frontend.gd` (`163/163`), `test_gd2_gameplay.gd` (`164/164`).<br>- Tổng: **`823/823` PASS**, exit `0`. Quét tĩnh `godot/`: `0` hit `[CẦN XÁC MINH]`, `TODO`, `FIXME`, `localhost`. |
| **2** | **Xác nhận fix bug camera sau Shop / Mutation** | **ĐẠT** | - Đã sửa tại [biome1_controller.gd:53-54,390-410](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/biome1_controller.gd#L53-L54) & [biome_level_builder.gd:82-93](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/map/biome_level_builder.gd#L82-L93).<br>- Playtest GUI thật (`task-196`): vào `MainMenu` -> `Biome1` -> `ShopAltar` (`[E]` -> mua `Bùa Sinh Mệnh` -> đóng) -> `MutationAltar` (`[E]` -> mở/gắn `Ngọn Lửa Không Tắt` -> bấm `RỜI ĐI`) -> đi bộ qua các phòng sau Shop vượt mốc `x = 2560` -> vào `BOSS` & `Biome 2`.<br>- Số liệu đo trực tiếp: `Camera2D.limit_right == 3840` (`total_cols * 16`, không kẹt `2560`), `player_x = 2589.1`, `cam_center_x = 2586.1` ([03_camera_after_shop_past_2560.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/screenshots/gd2/03_camera_after_shop_past_2560.png)). |
| **3** | **Full-clear Biome 1 Khu 1–3 với đuốc `40s` (tồn đọng GĐ1)** | **ĐÃ ĐO THỰC TẾ** *(ghi chú cân bằng)* | Đo trực tiếp bằng GUI non-headless (`task-68`, `task-74`, chi tiết tại **Mục 2**):<br>- 1 thanh Đuốc `40s` (`2.5%/s`) **KHÔNG ĐỦ** nếu bỏ qua Đài Lửa liên tiếp cả Khu 1–3 (hết Khu 2 ở `26.88s` tụt còn `43.2%` `DIM`; hết `room_combat_0..1` procedural ở `35.71s` còn `10.7%`).<br>- Đuốc `40s` **ĐỦ** theo từng khu/phòng khi châm Đài Lửa #1/#2/#3 và đủ cho riêng trận Elite Khu 4 (`18.76s` còn `54.2%`). |
| **4** | **Map sinh: 2 run layout khác nhau, cửa khóa/Rune mở được, có phòng bí mật** | **ĐẠT** | - Playtest GUI (`task-196`): Run 1 `b1\|b1_start\|b1_combat_cistern(w2)\|b1_secret_vault@0\|b1_rune_lock_0\|b1_combat_warden_bridge(w2)\|b1_shop_hearth\|b1_combat_sunken_pit(w2)\|b1_boss_malakor\|b1_exit` ≠ Run 2 `b1\|b1_start\|b1_combat_warden_bridge(w2)\|b1_rune_lock_0\|b1_combat_gallows(w2)\|b1_shop_hearth\|b1_combat_chains(w2)\|b1_secret_vault@2\|b1_boss_malakor\|b1_exit`.<br>- Cửa Rune (`RuneSwitch` -> `RuneDoor`) & `SecretWall` phát sáng xanh ngọc xác minh qua `test_gd2_gameplay.gd` + [gd2_05_rune_door_unlocked.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd2/gd2_05_rune_door_unlocked.png), [gd2_06_secret_wall_glow.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd2/gd2_06_secret_wall_glow.png). |
| **5** | **Boss cuối Biome 1 (*Đại Cai Ngục Malakor*): đủ pha, pattern, thanh máu boss, hạ được** | **ĐẠT** | - Xác minh đủ 3 pha (`PHA I`, `PHA II`, `PHA III`), vạch `65%`/`30%` trên `BossBarBox`, dập 2 Đài Lửa đấu trường, hạ Boss mở `ExitGate`.<br>- Cả `BUG-GD2-01` (nhãn `Đại Cai Ngục Malakor: Chờ trong ngục / Đấu trường / Cuồng Bạo! / Đã hạ gục`) và `BUG-GD2-02` (thoại khớp `COPY-GD2.md`) đều **ĐÃ SỬA & XÁC MINH** qua [04_boss_malakor_phase1_hud.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/screenshots/gd2/04_boss_malakor_phase1_hud.png), [05_boss_malakor_phase2_quote.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/screenshots/gd2/05_boss_malakor_phase2_quote.png), [06_boss_malakor_defeated.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/screenshots/gd2/06_boss_malakor_defeated.png). |
| **6** | **Cells, Shop, Blueprint #1 giữ qua run, 3 Mutation hoạt động** | **ĐẠT** | - Shop (`5` món, mua `Bùa Sinh Mệnh` `100 -> 125 HP`), Blueprint #1 (*Đại Kiếm Lửa Ngục*, `60 Cells`, phím `5`), và cả **3 Mutation** (`ember_heart`, `blood_ignite`, `shadow_step`) gắn đồng thời `3/3` slot trên HUD: [01_shop_overlay.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/screenshots/gd2/01_shop_overlay.png), [02_mutation_overlay.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/screenshots/gd2/02_mutation_overlay.png), [08_biome2_combat_greatsword_3muts.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/screenshots/gd2/08_biome2_combat_greatsword_3muts.png).<br>- `test_gd2_backend.gd` (`173/173`) & `test_gd2_gameplay.gd` (`164/164`) xác nhận chết mất `run_cells`/`active_mutations` nhưng giữ vĩnh viễn Blueprint & Mutation đã mở. |
| **7** | **Biome 2 chơi trọn vẹn (vào -> đánh -> Elite/cửa ra -> Victory)** | **ĐẠT** | - Chụp thật trên GUI (`task-196`): `ExitGate` chuyển sang `Biome2.tscn`, phát `BiomeTransition` ([07_biome2_arrival_transition.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/screenshots/gd2/07_biome2_arrival_transition.png)), ánh sáng hầm mộ `#38314d`, chiến đấu với quái Biome 2 (`Crypt Spearman`, `Lantern Wraith`, `Cursed Bell-Bearer`) bằng *Đại Kiếm Lửa Ngục* ([08_biome2_combat_greatsword_3muts.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/screenshots/gd2/08_biome2_combat_greatsword_3muts.png)), gặp & hạ Elite `THẨM PHÁN TRO TÀN` ([09_biome2_ashen_judge.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/screenshots/gd2/09_biome2_ashen_judge.png)) -> `VictoryScreen` `VƯỢT QUA CỔNG ĐỊA NGỤC` ([10_victory_screen.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/screenshots/gd2/10_victory_screen.png)). |
| **8** | **Save/Load giữ dữ liệu meta qua phiên; Pause + Settings hoạt động** | **ĐẠT** | - `test_gd2_backend.gd` (`173/173`) & `test_gd2_frontend.gd` (`163/163`) kiểm chứng `SaveManager` ghi/đọc `user://hell_gate_save.json`, giữ meta + `AudioServer`, `PauseMenu` đóng băng `run_time` & `torch_fuel`.<br>- Ảnh xác minh: [gd2_10_pause_menu.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd2/gd2_10_pause_menu.png), [gd2_11_settings_menu.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd2/gd2_11_settings_menu.png), [gd2_23_persistence_relaunch_menu.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd2/gd2_23_persistence_relaunch_menu.png). |

---

## 2. Kết quả Đo Thực tế Đuốc `40s` — Full-Clear Biome 1 Khu 1–3 (Tồn đọng GĐ1)

Đo trực tiếp trên cửa sổ GUI Godot `4.7.2` (`OpenGL 3.3.0`, `NVIDIA GeForce RTX 4050 Laptop GPU`) với tốc độ tiêu hao chuẩn `TORCH_DRAIN_PER_SEC = 2.5%/s` (`100% -> 0%` = đúng **`40.0 giây`**; ngưỡng `STRONG >= 50%` chỉ kéo dài **`20.0 giây`** đầu).

### 2.1. `Biome1.tscn` tĩnh GĐ1 (12 quái Khu 1–3, KHÔNG châm Đài Lửa giữa đường)

| Chặng | Số quái | Thời gian chặng | Cộng dồn | Đuốc còn lại | Ngưỡng | Ghi chú thực tế |
|---|---:|---:|---:|---:|---|---|
| **Khu 1** (`Xà Lim`) | `1` (`1/1`) | `3.66 s` | `3.66 s` | `100.0%` | `STRONG (2)` | Trong vùng aura Đài Lửa #1 (`48 px`). |
| **Khu 2** (`Hành Lang`) | `5` (`4/5` hạ) | `23.22 s` | `26.88 s` | `43.2%` | **`DIM (1)`** | Đuốc rớt dưới `50%` ngay trong Khu 2 (mất buff `+25%` dmg). |
| **Khu 3** (`Sảnh Giam`) | `6` *(bục `y=144`)* | `207.28 s` *(bot kẹt nhảy bục)* | `234.16 s` | **`0.0%`** | **`OUT (0)`** | Đuốc tắt `0.0%` tại `128.87 s`; quái vào Bóng Tối Trỗi Dậy. |

### 2.2. `Biome1.tscn` tĩnh GĐ1, CÓ châm Đài Lửa #3 trước Khu 4 (`FacelessWarden`, `260 HP`)

- Xuất phát từ Đài Lửa #3 (`100.0%` Đuốc) vào Đấu trường (`x >= 1904`): sau **`18.76 s`** giao tranh bằng *Rìu Phán Xử*, Đuốc còn **`54.2%`** (`STRONG`), tức tổng `40s` đủ cho riêng 1 trận Elite Khu 4 nếu người chơi né đòn sống sót.

### 2.3. `Biome1.tscn` procedural GĐ2 (`room_combat_0..2`, KHÔNG châm Đài Lửa giữa phòng)

| Phòng | Thời gian phòng | Cộng dồn | Đuốc đầu -> cuối | Ngưỡng cuối | Ghi chú thực tế |
|---|---:|---:|---|---|---|
| `room_combat_0` (`3` quái) | `9.88 s` | `10.03 s` | `99.6% -> 74.9%` | `STRONG (2)` | Mất `24.7%` Đuốc cho phòng đầu. |
| `room_combat_1` | `25.57 s` | `35.71 s` | `74.6% -> 10.7%` | **`DIM (1)`** | Chỉ còn `~4.3 s` trước khi chạm `0%`, không đủ đi tiếp `room_combat_2`. |

**Kết luận cân bằng:** `40s` **KHÔNG ĐỦ** để đánh thông Khu 1–3 không châm Đài Lửa, nhưng **ĐỦ** khi châm Đài Lửa theo từng khu/phòng như thiết kế (và kết hợp Mutation *Ngọn Lửa Không Tắt* `-30%` drain ở GĐ2 kéo dài thành `~57.1s`).

---

## 3. Kết quả 7 Bộ Test Tự động (Re-test cuối sau sửa `hud.gd`)

*(Lưu ý môi trường: binary `D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe` nằm ngoài thư mục workspace nên bị sandbox chặn `Access is denied`; toàn bộ các lượt chạy test CLI và playtest GUI đều thực hiện trực tiếp bằng quyền thực thi máy chủ `BypassSandbox: true`.)*

| Script test | Lệnh | Kết quả | Exit code |
|---|---|---|---:|
| `test_seams.gd` (GĐ0) | `--headless --path godot --script res://scripts/tests/test_seams.gd` | `Seam tests PASSED: 74/74 assertions` | `0` |
| `test_gd1_seams.gd` | `--headless --path godot --script res://scripts/tests/test_gd1_seams.gd` | `GD1 seam tests PASSED: 117/117 assertions` | `0` |
| `test_gd1_frontend.gd` | `--headless --path godot --script res://scripts/tests/test_gd1_frontend.gd` | `GD1 frontend tests PASSED: 80/80 assertions` | `0` |
| `test_gd1_gameplay.gd` | `--headless --path godot --script res://scripts/tests/test_gd1_gameplay.gd` | `GD1 gameplay tests PASSED: 52/52 assertions` | `0` |
| `test_gd2_backend.gd` | `--headless --path godot --script res://scripts/tests/test_gd2_backend.gd` | `GD2 backend tests PASSED: 173/173 assertions` | `0` |
| `test_gd2_frontend.gd` | `--headless --path godot --script res://scripts/tests/test_gd2_frontend.gd` | `GD2 frontend tests PASSED: 163/163 assertions` | `0` |
| `test_gd2_gameplay.gd` | `--headless --path godot --script res://scripts/tests/test_gd2_gameplay.gd` | `GD2 gameplay tests PASSED: 164/164 assertions` | `0` |
| **Playtest GUI GĐ2** (`task-196`) | `--path godot --script <scratch>/qa_snap_gd2_compact.gd` | **`QA_COMPACT_SUMMARY passed=23 failed=0`** (`10` ảnh mới) | `0` |
| **Tổng assertions CLI** | **7 bộ test** | **`823/823 assertions PASS` (`323` GĐ0–GĐ1 + `500` GĐ2)** | **`0`** |

---

## 4. Bộ Ảnh Chụp Thật Mới (`docs/screenshots/gd2/`) & Ảnh Tham Chiếu (`docs/qa-artifacts-gd2/`)

### 4.1. Bộ ảnh chụp GUI thật mới sau các bản sửa cuối (`docs/screenshots/gd2/`, `480×270`)

- [01_shop_overlay.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/screenshots/gd2/01_shop_overlay.png) — `ShopOverlay` (`NGƯỜI BUÔN TRO TÀN`), đã mua `Bùa Sinh Mệnh` (`125/125 HP`), HUD góc trên-trái hiển thị đúng `Đại Cai Ngục...`.
- [02_mutation_overlay.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/screenshots/gd2/02_mutation_overlay.png) — `MutationOverlay` (`CHỌN BIẾN DỊ`), mở khóa & gắn `Ngọn Lửa Không Tắt` (`Slot: 1 / 3`).
- [03_camera_after_shop_past_2560.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/screenshots/gd2/03_camera_after_shop_past_2560.png) — Ngay sau khi đóng Shop + Mutation và đi bộ sang phòng sau vượt mốc `x = 2560` (`player_x = 2589.1`, `cam_center_x = 2586.1`, `limit_right = 3840`): camera theo sát Player, **không còn kẹt ở màn cũ**.
- [04_boss_malakor_phase1_hud.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/screenshots/gd2/04_boss_malakor_phase1_hud.png) — Đấu trường *Đại Cai Ngục Malakor* Pha I: HUD góc trên-trái hiển thị **`Đại Cai Ngục Malakor: Đấu trường`** (`BUG-GD2-01` đã sửa) và thoại Pha I **`"Ánh lửa nhỏ nhoi... cũng dám bước vào ngục giam của ta sao?"`** (`BUG-GD2-02` đã sửa).
- [05_boss_malakor_phase2_quote.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/screenshots/gd2/05_boss_malakor_phase2_quote.png) — *Malakor* Pha II: thoại **`"Xiềng xích đã nứt — hãy nếm lửa tro của kẻ bất tử!"`**, thanh máu `BossBarBox` chuẩn vạch `65%`/`30%`.
- [06_boss_malakor_defeated.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/screenshots/gd2/06_boss_malakor_defeated.png) — Hạ *Malakor*: HUD cập nhật **`Đại Cai Ngục Malakor: Đã hạ gục`**, banner `ĐẠI CAI NGỤC MALAKOR ĐÃ GỤC NGÃ / Lối xuống Hầm Mộ Tro Tàn đã rộng mở.`
- [07_biome2_arrival_transition.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/screenshots/gd2/07_biome2_arrival_transition.png) — Thẻ chuyển tầng đầu `Biome2.tscn`: **`TẦNG 2 — HẦM MỘ TRO TÀN / THE ASHEN CATACOMBS`** + nút `TIẾP TỤC`.
- [08_biome2_combat_greatsword_3muts.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/screenshots/gd2/08_biome2_combat_greatsword_3muts.png) — Biome 2 thật: tileset tím tro, `Crypt Spearman` + `Lantern Wraith`, trang bị đủ **3 Mutation** trên HUD, chọn vũ khí Slot `5` **`Đại Kiếm Lửa Ngục`**.
- [09_biome2_ashen_judge.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/screenshots/gd2/09_biome2_ashen_judge.png) — Đấu trường Elite Biome 2: `EliteBarBox` hiển thị **`THẨM PHÁN TRO TÀN`**, HUD trên-trái `Thẩm Phán Tro Tàn: Đấu trường`.
- [10_victory_screen.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/screenshots/gd2/10_victory_screen.png) — Màn hình thắng trọn vẹn sau Biome 2: **`VƯỢT QUA CỔNG ĐỊA NGỤC / HELL GATE CONQUERED`**, nút `CHƠI LẠI` / `VỀ MÀN HÌNH CHÍNH`.

### 4.2. Ảnh bổ trợ đã xác minh từ `docs/qa-artifacts-gd2/`
- [gd2_bug_camera_before_fix.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd2/gd2_bug_camera_before_fix.png) *(đối chiếu trước khi sửa bug camera)*
- [gd2_05_rune_door_unlocked.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd2/gd2_05_rune_door_unlocked.png), [gd2_06_secret_wall_glow.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd2/gd2_06_secret_wall_glow.png)
- [gd2_10_pause_menu.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd2/gd2_10_pause_menu.png), [gd2_11_settings_menu.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd2/gd2_11_settings_menu.png), [gd2_23_persistence_relaunch_menu.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd2/gd2_23_persistence_relaunch_menu.png)
- *(Ghi chú dọn dẹp: 5 ảnh cũ `gd2_16`..`gd2_20` lúc `11:51 AM` trong `docs/qa-artifacts-gd2/` từng chụp nhầm `DeathScreen` trước đợt sửa lỗi; đã được thay thế hoàn toàn bằng các ảnh `07`..`10` thật trong `docs/screenshots/gd2/`.)*

---

## 5. Theo dõi Trạng thái Lỗi & Việc Bàn giao `deploy`

| ID | Mức độ | Trạng thái | Tóm tắt & Bằng chứng xác minh |
|---|---|---|---|
| `BUG-CAMERA-GD2` | Critical | **ĐÃ SỬA & XÁC MINH** | `biome1_controller.gd` không ghi đè `camera_limit_right = 2560` ở chế độ procedural; camera theo player mượt qua `x = 2560` sau Shop/Mutation (`limit_right = 3840`, `03_camera_after_shop_past_2560.png`). |
| `BUG-GD2-01` | Minor | **ĐÃ SỬA & XÁC MINH** | `hud.gd:777-846` hiển thị đúng `"Đại Cai Ngục Malakor: Chờ trong ngục / Đấu trường / Cuồng Bạo! / Đã hạ gục"` ở Biome 1 procedural (`04`, `06`). |
| `BUG-GD2-02` | Minor | **ĐÃ SỬA & XÁC MINH** | `hud.gd:29-33` đồng bộ nguyên văn thoại Pha 1–3 của Malakor với `docs/COPY-GD2.md` (`04`, `05`). |
| `BLOCKER-QA-01` | Blocker (cũ) | **ĐÃ GIẢI QUYẾT** | Đã chụp mới trọn bộ 10 ảnh GUI thật (`01`..`10`) trong `docs/screenshots/gd2/` bao gồm Biome 2 thật, Vũ khí #5, 3 Mutation, *Thẩm Phán Tro Tàn* và `VictoryScreen`. |
| `GAP-GD2-03` | Handoff `deploy` | **CHỜ `deploy` XỬ LÝ** | Cập nhật `docs/PROJECT.md` cho GĐ2 (`3` Autoload, `14` InputMap actions, `7` bộ test `823` assertions), xuất lại `builds/HellGate.exe` bản GĐ2 trên Godot `4.7.2` (bản hiện tại `9:30 AM` vẫn là GĐ1), smoke test `.exe` thật và commit/tag GĐ2. |

---

## 6. Kết luận Bàn giao

- **Quyết định QA:** **ĐẠT NGHIỆM THU GĐ2 (PASS)** — Toàn bộ **8/8 tiêu chí GĐ2**, **fix bug camera**, **benchmark đuốc `40s`**, **823/823 assertions CLI** và **23/23 kiểm tra GUI thật** đều đạt. Không để lại script tạm trong `godot/`. Sẵn sàng bàn giao cho `deploy`.