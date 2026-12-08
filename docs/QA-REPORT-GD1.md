# QA REPORT — Hell Gate (GĐ1: Vertical Slice — Biome 1 "Ngục Tối")

> **Ngày kiểm thử:** 2026-12-08 *(đã re-test sau vòng sửa lỗi `frontend`)*  
> **Agent thực hiện:** `qa`  
> **Engine kiểm chứng:** Godot `4.7.2.stable.official.ed1daf0bf` (`GL Compatibility`, OpenGL 3.3.0 trên NVIDIA GeForce RTX 4050 Laptop GPU)  
> **Project Godot:** `godot/project.godot` (`480×270`, stretch `viewport`, aspect `keep`, filter `Nearest`)  
> **Trạng thái repo:** Working tree hiện tại trên nhánh `master` (chưa có commit nào).  
> **Kết luận chung:** **ĐẠT NGHIỆM THU GĐ1 (PASS — 0 lỗi chặn; 322/322 assertions CLI + 23/23 checks playtest GUI thật + 0 `ERROR:` khi Replay/Retry; còn 1 ghi chú Minor không chặn ở scene GĐ0 cũ `MainTest.tscn`).**

---

## 1. Bảng Nghiệm thu 6 Tiêu chí GĐ1

| # | Tiêu chí Nghiệm thu GĐ1 | Kết quả | Bằng chứng kiểm chứng sau re-test |
|---|---|---|---|
| **1** | Godot 4.7.2 mở project tại `godot/` sạch, không lỗi | **ĐẠT** | - Toàn bộ 4 bộ test headless pass (`test_seams.gd` 74/74, `test_gd1_seams.gd` 117/117, `test_gd1_frontend.gd` 79/79, `test_gd1_gameplay.gd` 52/52 — tổng **322/322 assertions**, exit `0`).<br>- Re-test playtest GUI thật (`MainMenu.tscn` -> `Biome1.tscn` -> Victory -> `CHƠI LẠI` -> Death -> `THỨC TỈNH LẠI`): **`0 ERROR:`** trên log console (`BUG-GD1-01` đã sửa dứt điểm).<br>- Quét toàn bộ `godot/` (`*.gd, *.tscn, *.godot, *.cfg, *.json`): 0 chuỗi `[CẦN XÁC MINH]`, `TODO`, `localhost`, hay hard-code đường dẫn máy dev trong code game. |
| **2** | Chơi trọn 1 run Biome 1 (`MainMenu.tscn` -> `Biome1.tscn`): đánh quái, gặp Elite (`FacelessWarden`), Thắng (`VictoryScreen`), Chết (`DeathScreen`) -> chơi lại được | **ĐẠT** | - Luồng chạy thật từ `MainMenu.tscn` -> bấm `BƯỚC VÀO NGỤC` -> `Biome1.tscn` -> đánh quái Khu 1–3 -> vào Đấu trường Khu 4 (khóa 2 cổng sắt, hiện thanh máu `CAI NGỤC VÔ DIỆN`) -> hạ Elite -> mở cổng -> `[E]` tại `ExitGate` -> `VictoryScreen` (`VƯỢT QUA NGỤC TỐI`, `Thời gian: 00:19.2 | Quái đã hạ: 1`) -> `CHƠI LẠI` -> `DeathScreen` (`ÁNH LỬA ĐÃ TẮT`) -> `THỨC TỈNH LẠI` đều sạch (`QA_PLAYTEST_EXIT=0`, 23/23 checks pass).<br>- Xác minh trực quan qua ảnh chụp mới: không còn trùng prompt `[E] Châm lại đuốc` (`BUG-GD1-02` đã sửa), banner không còn đè HUD góc trên-trái và tự ẩn sạch khi hiện `VictoryScreen`/`DeathScreen` (`BUG-GD1-03` đã sửa). |
| **3** | Đủ 4 vũ khí (`Kiếm Gác Ngục`, `Nỏ Xương Đen`, `Song Đao Bóng Tối`, `Rìu Phán Xử`), đổi được (`1–4` / `Q` / `Tab`), cảm giác khác nhau rõ | **ĐẠT** | - Đổi qua phím `1`, `2`, `3`, `4`, `Q`, `Tab` hoạt động tức thì cả trong code và HUD (`gd1_02`..`gd1_06`).<br>- **Cảm giác khác biệt rõ:**<br>  1. `Kiếm Gác Ngục`: combo 3 nhát cân bằng (`14 -> 16 -> 26`), VFX `sword-slash` `pixelfx` (`gd1_04_weapon_sword_slash.png`).<br>  2. `Nỏ Xương Đen`: bắn tên `PlayerBolt` bay ngang tầm xa (`22` dmg, `380 px/s`, không rơi trọng lực, `gd1_03_weapon_crossbow.png`).<br>  3. `Song Đao Bóng Tối`: combo 4 nhát siêu nhanh (`8 -> 8 -> 10 -> 18`), VFX chém chữ X xanh ngọc (`gd1_05_weapon_daggers.png`), chí mạng `×1.75` sau lưng / sau `DODGE` / nhát 4.<br>  4. `Rìu Phán Xử`: chém 2 nhát nặng (`28 -> 44`), VFX `fx_axe_cleave` rộng (`gd1_06_weapon_axe_fx.png`), hất văng & phá thế `WINDUP`/tích poise Elite. |
| **4** | Cơ chế đuốc hoạt động: tắt dần (`2.5%/s`), đốt lại được tại `Brazier` (`[E]`), quái yếu đi trong sáng (`112px`) | **ĐẠT** | - Đo thực tế trong `Biome1.tscn` qua 120 physics frames (`2.0 s`): tốc độ tắt đuốc là **`2.50%/s`** (`rate=2.499963%/s`).<br>- Cảnh báo `< 30%` (`Ánh đuốc đang lụi tàn...`, `gd1_08_torch_low_warning.png`) và `0%` (`Đuốc đã tắt — bóng tối trỗi dậy!`, HUD `0%`, `CanvasModulate` tối hẳn `#141926`, `gd1_09_torch_0pct_frenzy.png`) hoạt động đúng.<br>- Bấm `[E]` tại `Brazier2` nạp tức thì `100%` kèm banner `Ngọn lửa bùng sáng trở lại.` (`gd1_10` -> `gd1_11`).<br>- Kiểm chứng thực tế đánh `FacelessWarden` bằng Rìu nhát 1 (`28` dmg) trong bán kính `112 px` khi đuốc `100%`: gây **`34` dmg** (`+20%`), và đánh `ShackledHusk` gây **`35` dmg** (`+25%`, số vàng trong `gd1_06_weapon_axe_fx.png`). |
| **5** | 3 quái + 1 Elite có hành vi riêng, không đứng yên (`ShackledHusk`, `NightbloodBat`, `AshenCultist`, `FacelessWarden`) | **ĐẠT** | - Đủ `5` `ShackledHusk`, `4` `NightbloodBat`, `3` `AshenCultist`, `1` `FacelessWarden` trong `Biome1.tscn`.<br>- Cả 4 loại đều di chuyển và thực hiện AI riêng trong playtest:<br>  - `ShackledHusk`: tuần tra (`dx=38.0 px`), truy đuổi, vung xiềng tấn công Player (`gd1_06_weapon_axe.png`).<br>  - `NightbloodBat`: lượn & truy áp phía trên (`dist=24.1 px`), telegraph rồi bổ nhào (`gd1_07_cultist_and_bat_combat.png`).<br>  - `AshenCultist`: đứng bục cao ngắm tia đỏ (`gd1_10`, `gd1_11`), bắn cầu tàn hỏa `EnemyEmber` (`gd1_08`), lùi né khi Player áp sát (`moved=38.4 px`).<br>  - `FacelessWarden`: rượt đuổi (`dist=43.3 px`), Bổ Đại Phủ / Lao Càn, hóa Cuồng Bạo khi Đuốc `0%` (`warden_frenzy=true`, hạt lửa cam trong `gd1_09_torch_0pct_frenzy.png`). |
| **6** | `BUG-01` đã sửa (không còn rò sáng hình chữ nhật góc trên-trái `BarredWindow` trong `test_lighting.tscn` và `Biome1.tscn`) | **ĐẠT** | - Đã kiểm tra trực tiếp scene + ảnh render thật từ Godot 4.7.2:<br>  - `test_lighting.tscn`: đã dùng `light_godray_cone.png` (`texture_scale = 2.0`) + `OccluderFrameTop`, ảnh `gd1_00_test_lighting_bug01_fixed.png` sạch hoàn toàn vệt rò chữ nhật góc trên-trái.<br>  - `Biome1.tscn`: toàn bộ 6 cửa sổ `BarredWindow1..6` + `GodRayLight1..6` đều dùng `light_godray_cone.png` + `OccluderFrameTop`, kiểm tra trên ảnh `gd1_02`, `gd1_05`, `gd1_11`, `gd1_12` đều sạch, tia sáng xiên qua 3 chấn song tự nhiên. |

---

## 2. Kết quả Chạy các Bộ Test Tự động (Re-test cuối)

Chạy trực tiếp trên `D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe`:

| Script test | Lệnh | Kết quả | Exit code |
|---|---|---|---:|
| `test_seams.gd` (GĐ0) | `--headless --path godot --script res://scripts/tests/test_seams.gd` | `Seam tests PASSED: 74/74 assertions` | `0` |
| `test_gd1_seams.gd` | `--headless --path godot --script res://scripts/tests/test_gd1_seams.gd` | `GD1 seam tests PASSED: 117/117 assertions` | `0` |
| `test_gd1_frontend.gd` | `--headless --path godot --script res://scripts/tests/test_gd1_frontend.gd` | `GD1 frontend tests PASSED: 79/79 assertions` | `0` |
| `test_gd1_gameplay.gd` | `--headless --path godot --script res://scripts/tests/test_gd1_gameplay.gd` | `GD1 gameplay tests PASSED: 52/52 assertions` | `0` |
| **Playtest GUI thực tế** | `--path godot --script <scratch>/qa_playtest_gd1.gd` | `checks=23 errors=0`, **0 engine `ERROR:` trong stdout/stderr** | `0` |

---

## 3. Bộ Ảnh Kiểm chứng Trực quan (`docs/qa-artifacts-gd1/`)

Tất cả ảnh dưới đây là render thực tế `480×270` từ Godot `4.7.2.stable` (đã cập nhật lại sau vòng sửa lỗi `frontend` và kiểm tra trực quan từng file):

- [gd1_00_test_lighting_bug01_fixed.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd1/gd1_00_test_lighting_bug01_fixed.png) — `test_lighting.tscn` (`--write-movie`): xác nhận `BUG-01` đã hết rò sáng góc trên-trái cửa sổ.
- [gd1_01_main_menu.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd1/gd1_01_main_menu.png) — `MainMenu.tscn`: tiêu đề `HELL GATE`, tagline, 2 nút `BƯỚC VÀO NGỤC` / `THOÁT`, dòng hướng dẫn phím đã bổ sung `1-4, Q/Tab: Đổi vũ khí`.
- [gd1_02_biome1_start.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd1/gd1_02_biome1_start.png) — Khởi đầu `Biome1.tscn` Khu 1 (`100/100` HP, `99%` đuốc, slot 1 `Kiếm Gác Ngục`); banner `NGỤC TỐI` đặt gọn dưới HUD góc trên-trái, **không còn đè chữ**.
- [gd1_03_weapon_crossbow.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd1/gd1_03_weapon_crossbow.png) — Đổi vũ khí 2 `Nỏ Xương Đen`, bắn mũi tên xanh ngọc; **chỉ còn duy nhất 1 prompt `[E] Châm lại đuốc` phía trên `Brazier1`**.
- [gd1_04_weapon_sword_slash.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd1/gd1_04_weapon_sword_slash.png) — `Kiếm Gác Ngục` đánh trúng `ShackledHusk` (`28` dmg).
- [gd1_05_weapon_daggers.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd1/gd1_05_weapon_daggers.png) — `Song Đao Bóng Tối` chém chữ X xanh ngọc (`10` dmg).
- [gd1_06_weapon_axe.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd1/gd1_06_weapon_axe.png) — `Rìu Phán Xử` (slot 4) trong giao chiến với `ShackledHusk` (`-15` HP khi Player bị cào).
- [gd1_06_weapon_axe_fx.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd1/gd1_06_weapon_axe_fx.png) — Vệt bổ `fx_axe_cleave` của `Rìu Phán Xử` + sát thương bonus ánh sáng màu vàng **`35`** (`28 × 1.25`).
- [gd1_07_cultist_and_bat_combat.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd1/gd1_07_cultist_and_bat_combat.png) — Khu 2: 2 `NightbloodBat` bay ở cao độ khác nhau, `AshenCultist` trên bục cao, `Brazier2` chưa thắp.
- [gd1_08_torch_low_warning.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd1/gd1_08_torch_low_warning.png) — Đuốc còn `22%`: hiện cảnh báo `Ánh đuốc đang lụi tàn...` và đạn tàn hỏa của `AshenCultist` đang bay.
- [gd1_09_torch_0pct_frenzy.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd1/gd1_09_torch_0pct_frenzy.png) — Đuốc tắt `0%` trong Đấu trường: HUD `0%`, màn hình tối sầm `#141926`, cảnh báo `Đuốc đã tắt — bóng tối trỗi dậy!`, `Cai Ngục Vô Diện: Cuồng Bạo!` tỏa hạt lửa cam.
- [gd1_10_brazier_prompt.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd1/gd1_10_brazier_prompt.png) — Đứng cạnh `Brazier2` chưa thắp: chỉ có 1 prompt `[E] Châm lại đuốc` phía trên đài lửa; 2 tia ngắm đỏ từ `AshenCultist`.
- [gd1_11_brazier_relit.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd1/gd1_11_brazier_relit.png) — Sau khi bấm `[E]`: `Brazier2` bùng cháy, đuốc nạp `100%`, HP hồi `55 -> 75/100`, banner `Ngọn lửa bùng sáng trở lại.`, **chỉ còn 1 prompt `[E] Châm lại đuốc`**.
- [gd1_12_elite_arena_fight.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd1/gd1_12_elite_arena_fight.png) — Khu 4 Đấu trường: cổng sắt trái đóng khóa, `BarredWindow6` sạch sáng, thanh máu `CAI NGỤC VÔ DIỆN` dưới đáy, Elite `FacelessWarden` tiến công.
- [gd1_13_elite_defeated_gate_open.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd1/gd1_13_elite_defeated_gate_open.png) — Hạ `FacelessWarden` (`53` dmg kết liễu): trạng thái `Cai Ngục Vô Diện: Đã hạ gục` hiển thị rõ, banner nằm gọn phía dưới không đè HUD.
- [gd1_14_victory_screen.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd1/gd1_14_victory_screen.png) — `VictoryScreen` (`VƯỢT QUA NGỤC TỐI`, `Thời gian: 00:19.2 | Quái đã hạ: 1`, nút `CHƠI LẠI` / `VỀ MÀN HÌNH CHÍNH`), banner đã ẩn sạch phía sau.
- [gd1_15_death_screen.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd1/gd1_15_death_screen.png) — `DeathScreen` (`ÁNH LỬA ĐÃ TẮT`, nút `THỨC TỈNH LẠI` / `VỀ MÀN HÌNH CHÍNH`), banner đã ẩn sạch phía sau.
- [gd1_16_retry_after_death.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts-gd1/gd1_16_retry_after_death.png) — Sau khi bấm `THỨC TỈNH LẠI`: khởi đầu run mới sạch sẽ tại Khu 1 (`100/100` HP, `100%` Đuốc, 0 lỗi).

---

## 4. Theo dõi Trạng thái Lỗi (GĐ1)

| ID | Mức độ | Trạng thái | Tóm tắt & Bằng chứng xác minh |
|---|---|---|---|
| `BUG-GD1-01` | Major | **ĐÃ SỬA & XÁC MINH** | Lỗi `get_node_or_null("/root/RunManager")` ở `hud.gd:487` khi Replay/Retry đã hết hoàn toàn (`0 ERROR:` trong playtest GUI thật và `test_gd1_frontend.gd` 79/79 pass). |
| `BUG-GD1-02` | Major | **ĐÃ SỬA & XÁC MINH** | Bỏ trùng prompt đáy HUD khi đứng cạnh Brazier đang cháy — kiểm tra qua `gd1_03_weapon_crossbow.png` & `gd1_11_brazier_relit.png` chỉ còn đúng 1 hộp `[E] Châm lại đuốc` trên đài lửa. |
| `BUG-GD1-03` | Minor | **ĐÃ SỬA & XÁC MINH** | Banner hạ thấp dưới HUD góc trên-trái (không đè chữ trong `gd1_02`, `gd1_13`) và tự ẩn sạch khi mở `VictoryScreen`/`DeathScreen` (`gd1_14`, `gd1_15`). |
| `BUG-GD1-05` | Minor | **ĐÃ SỬA & XÁC MINH** | `docs/PROJECT.md` đã đồng bộ đúng spec GĐ1 (`MainMenu.tscn`, `GameData`/`RunManager`, 11 InputMap actions); `MainMenu.tscn` đã bổ sung `1-4, Q/Tab: Đổi vũ khí` (`gd1_01_main_menu.png`). |
| `BUG-GD1-04` | Minor *(không chặn)* | **GHI NHẬN** | Scene test GĐ0 cũ `godot/scenes/MainTest.tscn` vẫn giữ cấu hình occluder GĐ0 (`OccluderApertureTop`/`Left` + `light_radial.png`); không ảnh hưởng build/luồng chơi GĐ1 (`MainMenu.tscn` -> `Biome1.tscn`), có thể đồng bộ khi dọn GĐ0/GĐ2. |

---

## 5. Kết luận Bàn giao GĐ1

- **Quyết định QA:** **ĐẠT NGHIỆM THU GĐ1 (PASS)** — Cả **6/6 tiêu chí GĐ1** đều đạt qua kiểm chứng thực tế trên Godot `4.7.2.stable.official.ed1daf0bf`. Không còn lỗi chặn hay lỗi runtime; đủ điều kiện bàn giao cho `deploy` đóng gói / kiểm tra build Windows và bàn giao anh Đông nghiệm thu.