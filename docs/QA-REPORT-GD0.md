# QA REPORT — Hell Gate (GĐ0: Vertical Technical Test)

> **Ngày kiểm thử:** 2026-12-08  
> **Agent thực hiện:** `qa`  
> **Engine kiểm chứng:** Godot `4.7.2.stable.official.ed1daf0bf` (`GL Compatibility`, GPU RTX 4050)  
> **Project Godot:** `hell-gate/godot/hell-gate/project.godot`  
> **Trạng thái repo:** Working tree hiện tại trên nhánh `master` (chưa có commit đầu tiên).  
> **Kết luận chung:** **ĐẠT NGHIỆM THU GĐ0 (PASS — 0 lỗi chặn; có 2 lỗi nhỏ không chặn ghi nhận để polish/đồng bộ).**

---

## 1. Bảng Nghiệm thu 6 tiêu chí GĐ0

| # | Tiêu chí Nghiệm thu GĐ0 | Kết quả | Bằng chứng kiểm chứng |
|---|---|---|---|
| **1** | Godot 4.7.2 mở được project, không lỗi | **ĐẠT** | - `test_seams.gd` headless: `Seam tests PASSED: 74/74 assertions`, exit code `0`.<br>- `test_lighting.tscn` (`--write-movie`, 480×270 @ 30 FPS): `LIGHT_MOVIE_EXIT=0`, 0 errors.<br>- `MainTest.tscn` (`--write-movie`, 480×270 @ 30 FPS): `MAIN_MOVIE_EXIT=0`, 0 errors.<br>- Auto-playtest trên cửa sổ game thật `MainTest.tscn`: `QA_AUTOPLAY_EXIT=0`, 0 errors.<br>- Quét toàn bộ `hell-gate/godot/hell-gate/` (`*.gd, *.tscn, *.godot, *.cfg, *.json`): 0 đường dẫn hard-code máy cá nhân (`D:\`, `C:\`, `Users\ADMIN`). |
| **2** | Nhân vật chạy/nhảy/nhảy đôi/lăn/chém được trên màn hình (di chuyển mượt, bóng đổ mềm, nền parallax 2 lớp) | **ĐẠT** | - Log auto-playtest: `QA_CHECKS run=true jump=true double_jump=true dodge=true attack=true slash_fx=true hit_stop=true`; `start_pos=(180.0, 224.0)` → `end_pos=(315.476, 223.9857)`, `min_y=182.663986206055`.<br>- Đã kiểm tra trực quan từng pha qua 8 ảnh PNG trong `docs/qa-artifacts/qa_01_idle.png` .. `qa_08_hit_stop.png`:<br>  - `IDLE` / `RUN`: nhân vật đứng/chạy mượt trên sàn `TileMapLayer`, `SoftShadow` dưới chân, 2 lớp `ParallaxBackground` (`ParallaxLayer_Far` + `ParallaxLayer_Mid`) dịch chuyển rõ khi camera pan.<br>  - `JUMP` / `Double Jump`: `AirJumps` giảm `1 -> 0` trên không (`qa_03_jump.png` -> `qa_04_double_jump.png`), vượt lên đáp xuống bục gỗ one-way (`y=192`), `SoftShadow` thu nhỏ/mờ theo `FloorRayCast`.<br>  - `DODGE`: lăn né sát mặt bục (`qa_05_dodge.png`, `AirJumps` đã reset `1` khi chạm bục).<br>  - `ATTACK`: 3 pha `windup` (`qa_06_attack_windup.png`, mắt lóe vàng cam) -> `active` (`qa_07_sword_slash_fx.png`) -> `hit_stop` (`qa_08_hit_stop.png`, `[HIT-STOP]` khớp `0.14s`). |
| **3** | Ít nhất 1 hiệu ứng `pixelfx` hiện trong game (`torch` / `sword-slash`) | **ĐẠT** | - Cả 2 hiệu ứng `pixelfx` (`fire/torch` 60 frames loop và `melee/sword-slash` 24 frames + `act` timing) đều parse qua `PixelfxLoader` (Seam 2/3) và hiển thị rõ trên màn hình thật tại `WallTorch1`/`WallTorch2` (`MainTest.tscn`), `WallTorch` (`test_lighting.tscn`), và `SlashFxSprite` (`qa_07_sword_slash_fx.png`, `qa_08_hit_stop.png`). |
| **4** | Đuốc + god ray nhìn thấy được trong scene test (`MainTest.tscn` & `test_lighting.tscn`) | **ĐẠT** *(có 1 lỗi nhỏ không chặn)* | - Cả `maintest_00000008.png` và `lighting_00000008.png` đều thấy rõ `CanvasModulate` tông tối lạnh `#3a4663`, ngọn lửa đuốc cam ấm (`TorchLight` với `torch_flicker.gd`) và tia sáng xiên qua chấn song cửa sổ (`BarredWindow` + `GodRayLight` + `GodRayHaze`).<br>- Ghi nhận BUG-01 (Minor): có vệt sáng hình chữ nhật góc trên-trái cửa sổ chấn song (rõ nhất trong `lighting_00000008.png`). |
| **5** | `docs/PROJECT.md`, `docs/BRIEF.md`, `docs/GAME-DESIGN.md` đã điền phần GĐ0 | **ĐẠT** *(có 1 lỗi lệch tài liệu nhỏ)* | - `docs/BRIEF.md`: đã chuẩn hóa phạm vi GĐ0 và đánh dấu `[CHƯA QUYẾT]` cho nội dung GĐ1+.<br>- `docs/GAME-DESIGN.md`: đã điền đầy đủ mục 1–3 (Vertical Test, Art Direction & Palette, Bảng sprite sheet & Combat Acting/Timing `pixelfx`).<br>- `docs/PROJECT.md`: đã điền bảng kỹ thuật + mục `Lệnh mở & Build Windows (GĐ0)` (`deploy` đã xác nhận). Ghi nhận BUG-02 (Minor): mục `Trạng thái đối chiếu project.godot hiện tại` (dòng 18–26) chưa cập nhật lại theo `project.godot` mới nhất. |
| **6** | Báo cáo QA đã chơi thật, kèm đường dẫn ảnh/video màn hình | **ĐẠT** | - Đã kiểm tra trực tiếp bằng mắt toàn bộ 10 ảnh PNG render thật từ Godot `4.7.2` tại `docs/qa-artifacts/` và ghi nhận chi tiết trong mục 2 & 3 bên dưới. |

---

## 2. Chi tiết các lệnh kiểm thử & bằng chứng (Artifacts)

> **Lưu ý môi trường thực thi:** Trong sandbox agent, việc gọi trực tiếp `D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe` bị chặn (`Access is denied`). Commander đã hỗ trợ chạy trực tiếp các lệnh trên máy dev ngoài sandbox (Godot `4.7.2.stable.official.ed1daf0bf`, OpenGL Compatibility trên RTX 4050) và xuất toàn bộ log + ảnh chụp màn hình vào `docs/qa-artifacts/` để QA kiểm tra trực tiếp.

### 2.1. Unit test tại Seam (`test_seams.gd`)
- **Lệnh:**
  ```powershell
  & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\hell-gate\godot\hell-gate" --script res://scripts/tests/test_seams.gd
  ```
- **Kết quả:** `Seam tests PASSED: 74/74 assertions` (exit code `0`).
- **Phạm vi đã pass:**
  1. `PixelfxLoader torch.json` (60 frames, 30 FPS, loop `true`, pivot `(36, 94)`, size `(72, 120)`)
  2. `PixelfxLoader sword-slash.json & CombatTimingData` (24 frames, 30 FPS, loop `false`, pivot `(44, 92)`, `windup=0.55`, `hit_time=0.06`, `hit_stop=0.14`, `shake=0.18s / 2.0px`, `recovery=0.11`, `total=1.41s`)
  3. `PixelfxLoader validation & pivot flip` (`facing +1 -> (24, -40)`, `facing -1 -> (-24, -40)`)
  4. `PlayerStateMachine locomotion & double jump` (chặn triple jump, landing reset `air_jumps_left = 1`)
  5. `PlayerStateMachine coyote time & jump buffer`
  6. `PlayerStateMachine dodge & cooldown`
  7. `PlayerStateMachine attack windup -> hit-stop -> recovery`

### 2.2. Render & Playtest cửa sổ game thật (`480×270 @ 30 FPS`)
- **`test_lighting.tscn` (`--write-movie`):** `LIGHT_MOVIE_EXIT=0`, 0 errors → [lighting_00000008.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts/lighting_00000008.png)
- **`MainTest.tscn` (`--write-movie`):** `MAIN_MOVIE_EXIT=0`, 0 errors → [maintest_00000008.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts/maintest_00000008.png)
- **Playtest điều khiển thật trên `MainTest.tscn` (`QA_AUTOPLAY_EXIT=0`):**
  - `QA_INIT start_pos=(180.0, 224.0)`
  - `QA_SLASH_FX_VISIBLE frame=215 state=State: ATTACK | Facing: R | AirJumps: 1 | Phase: active`
  - `QA_HIT_STOP_ACTIVE frame=225 state=State: ATTACK [HIT-STOP] | Facing: R | AirJumps: 1 | Phase: hit_stop`
  - `QA_SUMMARY start_pos=(180.0, 224.0) end_pos=(315.476, 223.9857) min_y=182.663986206055`
  - `QA_CHECKS run=true jump=true double_jump=true dodge=true attack=true slash_fx=true hit_stop=true`

### 2.3. Bộ ảnh chụp màn hình từng pha (`docs/qa-artifacts/`)
- [lighting_00000008.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts/lighting_00000008.png) — Scene kiểm chứng ánh sáng độc lập (`test_lighting.tscn`)
- [maintest_00000008.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts/maintest_00000008.png) — Tổng quan `MainTest.tscn` lúc khởi động
- [qa_01_idle.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts/qa_01_idle.png) — Trạng thái `IDLE` trên sàn gạch + `SoftShadow`
- [qa_02_run.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts/qa_02_run.png) — Trạng thái `RUN` hướng phải + parallax 2 lớp
- [qa_03_jump.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts/qa_03_jump.png) — Trạng thái `JUMP` (`AirJumps: 1`)
- [qa_04_double_jump.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts/qa_04_double_jump.png) — Nhảy đôi trên không (`AirJumps: 0`)
- [qa_05_dodge.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts/qa_05_dodge.png) — Lăn né `DODGE` trên bục gỗ one-way
- [qa_06_attack_windup.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts/qa_06_attack_windup.png) — Pha `ATTACK` (`Phase: windup`), camera pan theo nhân vật
- [qa_07_sword_slash_fx.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts/qa_07_sword_slash_fx.png) — Pha `ATTACK` (`Phase: active`), bắt đầu phát `sword-slash` `pixelfx`
- [qa_08_hit_stop.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/qa-artifacts/qa_08_hit_stop.png) — Pha `ATTACK [HIT-STOP]` (`Phase: hit_stop`), vòng cung chém `sword-slash` + điểm lóe sáng khớp mũi kiếm

---

## 3. Danh sách lỗi / điểm cần lưu ý

> Không có **Blocker / Critical / Major** nào cản trở bàn giao GĐ0. Ghi nhận **2 lỗi Minor** để sửa/polish ngay khi đồng bộ tài liệu hoặc bước vào GĐ1:

### BUG-01 (Minor — Visual Polish): Rò sáng hình chữ nhật góc trên-trái cửa sổ chấn song (`GodRayLight`)
- **Mô tả:** Tại góc trên-trái phía ngoài `BarredWindow` xuất hiện một vùng sáng xanh lam có cạnh thẳng vuông góc (thấy rất rõ trong `lighting_00000008.png` quanh vùng cột đá phía trên-trái cửa sổ, và mờ nhẹ ở mép trên cùng của `MainTest.tscn` tại `qa_06`–`qa_08`).
- **Nguyên nhân kỹ thuật:** Trong `test_lighting.tscn` và `MainTest.tscn`, hai polygon `OccluderApertureTop` (`(-50,-50)..(10,-28)`) và `OccluderApertureLeft` (`(-50,-50)..(-24,55)`) tạo một khe hở hình chữ nhật quanh `GodRayLight` (`local (-16, -22)`). Ánh sáng hắt lên/sang trái bị cạnh phẳng của hai occluder này cắt thẳng trên nền `BackdropMid`.
- **Bước tái hiện:**
  1. Mở `res://scenes/test_lighting.tscn` (hoặc `res://scenes/MainTest.tscn` và chạy qua phải tới `BarredWindow2`).
  2. Quan sát vùng phía trên-trái khung `BarredWindow`.
  3. Thấy một khối chữ nhật sáng xanh lam có biên thẳng nằm phía trên-trái cửa sổ.
- **File / Màn hình liên quan:**
  - `hell-gate/godot/hell-gate/scenes/test_lighting.tscn` (`BarredWindow/OccluderAperture*`, `Lighting/GodRayLight`)
  - `hell-gate/godot/hell-gate/scenes/MainTest.tscn` (`BarredWindow1/2`, `GodRayLight1/2`)
- **Agent phụ trách sửa:** `designer` phối hợp `gameplay` (điều chỉnh texture light định hướng/nón cho `GodRayLight` hoặc khép kín góc trên-trái occluder vào GĐ1).

### BUG-02 (Minor — Documentation Sync): `docs/PROJECT.md` còn ghi trạng thái `project.godot` cũ
- **Mô tả:** Mục `Trạng thái đối chiếu project.godot hiện tại` (dòng 18–26 của `docs/PROJECT.md`) vẫn ghi *"Chưa đồng bộ với spec hiển thị GĐ0"* cho `viewport_width=480`, `viewport_height=270`, `stretch/mode="viewport"`, `stretch/aspect="keep"`, `default_texture_filter=0`. Thực tế kiểm tra tại `hell-gate/godot/hell-gate/project.godot` (dòng 20–25, 56) các thông số này **đều đã được cấu hình đúng**.
- **Bước tái hiện:**
  1. Mở `docs/PROJECT.md` dòng 18–26.
  2. Đối chiếu với `hell-gate/godot/hell-gate/project.godot` dòng 20–25 và 56.
  3. Thấy tài liệu ghi chưa đồng bộ trong khi cấu hình thực tế đã khớp.
- **File liên quan:** `docs/PROJECT.md`, `hell-gate/godot/hell-gate/project.godot`
- **Agent phụ trách sửa:** `architecture` / `deploy` (cập nhật lại đoạn đối chiếu trong `docs/PROJECT.md`).

---

## 4. Kết luận bàn giao

- **Quyết định QA:** **ĐẠT GĐ0** — Tất cả 6 tiêu chí nghiệm thu GĐ0 đều đạt qua chạy kiểm chứng thực tế trên Godot `4.7.2.stable`. Không có lỗi chặn (form/input hỏng, crash, vỡ pixel/viewport, sai timing `pixelfx`, hay thiếu hiệu ứng).
- **Đề xuất bước tiếp theo:** Commander cho `architecture`/`deploy` cập nhật nhanh mục đối chiếu `project.godot` trong `docs/PROJECT.md` (BUG-02), có thể giữ hoặc dọn `docs/qa-artifacts/` tùy chính sách lưu bằng chứng của repo, và tiến hành bàn giao GĐ0 cho anh Đông nghiệm thu.
