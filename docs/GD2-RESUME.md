# GD2-RESUME — Báo Cáo Hiện Trạng Tiếp Tục GĐ2 (Hell Gate)

> **Người kiểm tra:** `architecture`  
> **Thư mục dự án:** `D:\Job\web-factory\projects\Hell_Gate`  
> **Phạm vi dữ liệu:** Đối chiếu trực tiếp code, scene, config và `docs/` trên đĩa sau đợt sửa lỗi GĐ2, kết hợp kết quả chạy test & danh sách artifact từ phiên làm việc của Commander.

---

## 1. Tóm tắt Hiện trạng: ĐÃ XONG

### 1.1. Kết quả 7 bộ test headless (PASS toàn bộ)
- **GĐ0 + GĐ1 (4 bộ hồi quy — `322/322` assertions PASS):**
  - `test_seams.gd`, `test_gd1_seams.gd`, `test_gd1_frontend.gd`, `test_gd1_gameplay.gd` (`74 + 117 + 79 + 52 = 322`).
- **GĐ2 (3 bộ — `441/441` assertions PASS):**
  - [test_gd2_backend.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/tests/test_gd2_backend.gd)
  - [test_gd2_frontend.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/tests/test_gd2_frontend.gd)
  - [test_gd2_gameplay.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/tests/test_gd2_gameplay.gd) (đã bổ sung `_test_gd2_integration_fixes` kiểm tra chuỗi sửa lỗi tích hợp GĐ2).

### 1.2. Trạng thái Git & Tài liệu
- **Git:** Nhánh `main` tại commit `b424adb` (`GĐ1: Vertical Slice Biome 1 Ngục Tối`) ([.git/logs/HEAD](file:///D:/Job/web-factory/projects/Hell_Gate/.git/logs/HEAD)); **tag `gd1` đã có** (theo xác nhận phiên làm việc). Toàn bộ code & asset GĐ2 hiện nằm trên working tree chờ QA playtest xong để commit/tag GĐ2.
- **Tài liệu đã xong / đã đồng bộ:**
  - [docs/GAME-DESIGN.md](file:///D:/Job/web-factory/projects/Hell_Gate/docs/GAME-DESIGN.md) (§11–§17) & [docs/DESIGN.md](file:///D:/Job/web-factory/projects/Hell_Gate/docs/DESIGN.md) (§10).
  - [docs/COPY-GD2.md](file:///D:/Job/web-factory/projects/Hell_Gate/docs/COPY-GD2.md): **Đã đồng bộ** toàn bộ tên riêng (*Đại Cai Ngục Malakor*, *Hầm Mộ Tro Tàn*, *Thẩm Phán Tro Tàn*, *Người Buôn Tro Tàn*, *Đại Kiếm Lửa Ngục*) và cặp khóa `elite_biome2_defeated_title` / `elite_biome2_defeated_body` theo `GameData.COPY`.
  - [docs/ARCHITECTURE.md](file:///D:/Job/web-factory/projects/Hell_Gate/docs/ARCHITECTURE.md): Đã cập nhật đường dẫn thực tế `godot/scripts/systems/shop_logic.gd` và `godot/scripts/systems/mutation_system.gd` (lưu ý khung bài viết vẫn giữ nhãn `[ĐỀ XUẤT GĐ2]` lúc thiết kế ban đầu).
- **Artifacts QA:** Thư mục `docs/qa-artifacts-gd2/` **đã có 26 ảnh**.

### 1.3. Đối chiếu các Bug Blocker đã được sửa trong code
Tất cả các lỗi từng ghi nhận ở bản báo cáo trước (10:42 AM) đều **ĐÃ ĐƯỢC SỬA** trong repo:

| Hạng mục từng lỗi | Trạng thái | Bằng chứng xác minh trong code |
|---|---|---|
| `hud.gd`: thiếu `open_shop` / `open_mutations`; `EliteBarBox` hardcode Biome 1 | **ĐÃ SỬA** | [hud.gd:991-1024](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/ui/hud.gd#L991-L1024) thêm `open_shop`, `close_shop`, `open_mutations`, `close_mutations`; [hud.gd:773-838](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/ui/hud.gd#L773-L838) hỗ trợ `elite_name` & tự hiển thị `"THẨM PHÁN TRO TÀN"` khi `_current_biome_id == 2`. |
| `room_runtime_controller.gd` & `biome_level_builder.gd`: `MalakorBoss` nối nhầm `EliteBarBox` | **ĐÃ SỬA** | [room_runtime_controller.gd:88-114,140-147](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/map/room_runtime_controller.gd#L88-L114) gọi `set_boss_engaged` cho `room_boss` / `malakor` và truyền `"THẨM PHÁN TRO TÀN"` cho `ashen_inquisitor`; [biome_level_builder.gd:195-226](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/map/biome_level_builder.gd#L195-L226) nối `boss_hp_changed`, `boss_phase_changed`, `boss_defeated` vào `HUD`. |
| `biome_level_builder.gd`: `BarredWindow` thiếu occluder & shadow | **ĐÃ SỬA** | [biome_level_builder.gd:397-441](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/map/biome_level_builder.gd#L397-L441) tạo 6 `LightOccluder2D` trên mỗi `BarredWindow` và bật `shadow_enabled = true` trên `GodRayLight`. |
| `secret_wall.gd`: dùng `prison_tileset.png` cả ở Biome 2 | **ĐÃ SỬA** | [secret_wall.gd:11,56-60](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/map/secret_wall.gd#L11) chọn `res://art/catacombs_tileset.png` khi `RunManager.current_biome == 2`. |
| `exit_gate.gd` & `biome2_controller.gd`: `BiomeTransition` bị hủy khi đổi scene | **ĐÃ SỬA** | [exit_gate.gd:124-155](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/combat/exit_gate.gd#L124-L155) chặn flash ở Biome 1 và đặt meta `pending_biome_transition`; [biome2_controller.gd:28,31-38](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/biome2_controller.gd#L28) gọi `hud.play_biome_transition(target_biome)` khi vào `Biome2.tscn`. |
| `torch_flicker.gd`: ghi đè ambient Biome 2 bằng màu Biome 1 | **ĐÃ SỬA** | [torch_flicker.gd:20-31,96-133,143-199](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/torch_flicker.gd#L20-L31) đọc `CanvasModulate` ban đầu của scene và giữ dải `#38314d` -> `#1c1218` cho Biome 2. |
| `run_manager.gd`: banner hạ `ashen_inquisitor` dùng sai tên Biome 1 | **ĐÃ SỬA** | [run_manager.gd:529-537](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/run/run_manager.gd#L529-L537) tách `elite_biome2_defeated_title` / `elite_biome2_defeated_body` cho Elite Biome 2. |

---

## 2. Những gì CÒN DỞ — Việc Cần Làm Tiếp Theo Từng Sub-Agent

### `qa` *(Chặn nghiệm thu chính)*
- **Còn thiếu:** `docs/QA-REPORT-GD2.md` **chưa có**.
- **Việc cần làm:**
  1. **Playtest GUI — 1 run full-clear Biome 1 kiểm chứng Đuốc:** kiểm tra thực tế chu kỳ tiêu hao Đuốc qua 3 ngưỡng (`STRONG >= 50%`, `DIM 1–49%`, `OUT 0%`), hồi Đuốc tại `Brazier`, tác động buff/debuff lên quái & *Malakor*, giữ ổn định gameplay từ đầu tới `ExitGate`.
  2. **Playtest GUI — End-to-end GĐ2 (ít nhất 2 run liên tiếp):**
     - Xác nhận 2 run sinh layout khác nhau; `SecretWall` phát sáng xanh ngọc khi Đuốc `>= 50%` và hiển thị đúng gạch `catacombs_tileset.png` ở Biome 2; mở `RewardChest`, kích hoạt `RuneSwitch` mở `RuneDoor`.
     - Bấm `[E]` mở `ShopOverlay` & `MutationOverlay`, mua vật phẩm, góp/mở khóa Blueprint #1 (*Đại Kiếm Lửa Ngục*, phím `5`), gắn tối đa 3 Mutation.
     - Đánh *Đại Cai Ngục Malakor* 3 pha: xác nhận `BossBarBox` (vạch `65%`/`30%`, `PHA I/II/III`, lời thoại) và dập 2 Đài Lửa đấu trường.
     - Qua `ExitGate` -> xem `BiomeTransition` đầu `Biome2.tscn`, xác nhận ánh sáng tím tro `#38314d`, đánh 3 quái mới + *Thẩm Phán Tro Tàn* (`EliteBarBox` hiện đúng tên + banner Biome 2) -> `VictoryScreen`.
     - Test `PauseMenu` (`Esc`), `SettingsMenu`, thoát game mở lại xác nhận `user://hell_gate_save.json` (giữ meta `cells`, `unlocked_blueprints`, `unlocked_mutations`, `settings`, `best_run`; chết mất `run_cells` & `active_mutations`).
  3. Tổng hợp kết quả + 26 ảnh trong `docs/qa-artifacts-gd2/` thành **`docs/QA-REPORT-GD2.md`** (đồng thời ghi nhận góp ý cân bằng cho các mục `[CẦN XÁC MINH]` ở `COPY-GD2.md` / `GAME-DESIGN.md`).

### `deploy` *(Chạy ngay sau khi QA PASS GĐ2)*
- **Còn thiếu:**
  1. **`docs/PROJECT.md` chưa cập nhật cho GĐ2:** [docs/PROJECT.md](file:///D:/Job/web-factory/projects/Hell_Gate/docs/PROJECT.md) hiện vẫn mô tả GĐ1 (2 Autoload, 11 InputMap actions, 4 bộ test, build GĐ1). Cần cập nhật khớp [godot/project.godot](file:///D:/Job/web-factory/projects/Hell_Gate/godot/project.godot):
     - **3 Autoload:** `GameData`, `SaveManager`, `RunManager`.
     - **Audio Bus:** `res://default_bus_layout.tres` (`Master`, `SFX`).
     - **14 InputMap actions:** 11 actions GĐ0–GĐ1 + `weapon_5` (`5`), `weapon_prev` (`R`), `pause` (`Esc`).
     - **7 bộ test:** 4 bộ GĐ0+GĐ1 (`322/322`) + 3 bộ GĐ2 (`441/441`).
  2. **Kiểm tra & xuất lại build Windows `builds/HellGate.exe`:** Export bản release GĐ2 bằng Godot `4.7.2` và smoke test `.exe` thật (khởi chạy từ `MainMenu`, vào gameplay, lưu/đọc `user://hell_gate_save.json`).
  3. Commit thay đổi GĐ2 và tạo tag git chuẩn theo chỉ đạo của Commander / anh Đông.

### Điểm nhỏ / Tùy chọn còn lại *(Không chặn QA — chờ chốt nếu cần polish)*
- **`designer` / `gameplay`:** [reward_chest.gd:50](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/items/reward_chest.gd#L50) và [ember_trail.gd:52](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/enemies/ember_trail.gd#L52) vẫn tạo texture procedural bằng `Image.create` (`TEMP_PLACEHOLDER_ART`) thay vì sprite PNG riêng.
- **`frontend` / `game-design`:** `PauseMenu.tscn` hiện có 4 nút (`TIẾP TỤC`, `CÀI ĐẶT`, `VỀ MÀN HÌNH CHÍNH`, `THOÁT`), chưa có nút `CHƠI LẠI` như `GAME-DESIGN.md §16.2` & `ARCHITECTURE.md §10.2` (cần giữ hay thêm tùy anh Đông chốt); `player.gd:99` vẫn bắt `KEY_5` thủ công song song với action `weapon_5` trong `project.godot` (để hỗ trợ đổi vũ khí cả trong `MainTest` ở `RunState.TITLE`).
- **`architecture`:** Sau khi `qa` và `deploy` hoàn tất, có thể rà dọn các nhãn `[ĐỀ XUẤT GĐ2]` trong `docs/ARCHITECTURE.md` về trạng thái đã triển khai.

---

## 3. Chẩn Đoán Bug Camera Sau Shop/Mutation & Kế Hoạch Sửa

> **Báo lỗi từ QA/Playtest:** Người chơi vào Shop, chọn thuộc tính sức mạnh (Mutation), sau đó sang phòng/màn khác thì quái vẫn đánh bình thường nhưng camera không kéo qua màn mới mà đứng yên ở màn cũ.

### 3.1. Nguyên nhân gốc rễ (Đã xác minh trực tiếp trong code)
1. **Ghi đè `camera_limit_right` về kích thước tĩnh GĐ1 (`2560 px`) trong [biome1_controller.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/biome1_controller.gd#L48-L59):**
   - Khi chạy từ `MainMenu` (`RunManager.run_state == RunState.PLAYING`, tức `use_procedural == true`), `_ready()` gọi theo thứ tự:
     1. `_build_procedural_level(rm)` ([biome1_controller.gd:52](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/biome1_controller.gd#L52)) → [BiomeLevelBuilder.build_from_layout()](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/map/biome_level_builder.gd#L79-L87) tính chiều rộng map procedural từ `MapGenerator` (`total_width_tiles` ≈ `236..248` tiles = **`3776..3968 px`**) và gán `player.camera_limit_right = total_cols * 16` + gọi `player._apply_camera_limits()`.
     2. Ngay ở dòng kế tiếp ([biome1_controller.gd:53](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/biome1_controller.gd#L53)), `_configure_player_camera_and_torch()` chạy và **ghi đè lại** toàn bộ 4 giới hạn camera ([biome1_controller.gd:396-401](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/biome1_controller.gd#L396-L401)) về hằng số tĩnh GĐ1 `LEVEL_COLS * 16` (`160 * 16 = 2560 px`) rồi gọi lại `_apply_camera_limits()`.
2. **Tại sao lỗi bộc lộ đúng lúc rời phòng Shop / chọn Mutation:**
   - Trong [MapGenerator._build_layout_for_seed()](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/map/map_generator.gd#L289-L309), phòng `SHOP` (chứa cả `ShopAltar` tại `start_col + 13` và `MutationAltar` tại `start_col + 18`, [map_generator.gd:580-583](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/map/map_generator.gd#L580-L583)) nằm quanh `x ≈ 1776..2992 px` (phổ biến nhất ở `x = 2096..2480 px` khi `shop_before_last_combat == true` và `secret_host_idx` là `0` hoặc `1`, với `MutationAltar` tại `x = 2384 px`).
   - Với viewport rộng `480 px` ([project.godot:26](file:///D:/Job/web-factory/projects/Hell_Gate/godot/project.godot#L26)), `Camera2D.limit_right = 2560` khóa tâm camera tối đa ở **`x = 2560 - 240 = 2320 px`**.
   - Ngay khi người chơi rời phòng `SHOP` / `MutationAltar` bước sang phòng kế tiếp (`COMBAT_2` hoặc `BOSS` ở `x > 2560 px`), nhân vật và quái/Boss ở phần map `2560..3968 px` vẫn được dựng đầy đủ và giao tranh bình thường, còn `Camera2D` bị kẹt cứng ở biên `2560` tại màn cũ.
3. **Các phần đã loại trừ:**
   - `Biome2` ([biome2_controller.gd:24-89](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/biome2_controller.gd#L24-L89)): `_configure_player_and_lighting()` **không** ghi đè `camera_limit_*`, nên `Biome2` giữ nguyên `total_cols * 16` từ `BiomeLevelBuilder`.
   - `ShopOverlay` ([shop_overlay.gd:83-107](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/ui/shop_overlay.gd#L83-L107)), `MutationOverlay` ([mutation_overlay.gd:79-103](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/ui/mutation_overlay.gd#L79-L103)), và `HUD` ([hud.gd:175-182,972-1024](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/ui/hud.gd#L175-L182)): đều unpause `RunManager` + `SceneTree` đúng khi đóng và không động vào `Camera2D` hay `camera_limit_*`.
   - `Player` ([player.gd:346-352,809-821](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/player.gd#L346-L352)): `_apply_camera_limits()` chỉ đọc các biến `camera_limit_*`, còn `_update_camera_shake()` chỉ sửa `camera.offset`.

### 3.2. Kế hoạch sửa cụ thể theo Sub-Agent

#### Giao cho `gameplay` *(Sửa lỗi chính + thêm test chống hồi quy)*
1. **[biome1_controller.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/biome1_controller.gd) — `_configure_player_camera_and_torch()` (dòng 385-402):**
   - Chỉ gán `camera_limit_right = LEVEL_COLS * 16` và `camera_limit_bottom = LEVEL_ROWS * 16` khi **không** chạy procedural (`if not has_meta("procedural_active"):`), hoặc lưu `total_width_tiles` / `total_height_tiles` từ `layout` trong `_build_procedural_level()` để không bao giờ ghi đè `camera_limit_right` về `2560`.
   - Vẫn giữ nguyên phần gán group `"player"`, ẩn `DebugHud`, và bind `_canvas_modulate` cho `TorchLight` trong cả 2 chế độ.
2. **[player.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/player.gd) (`_apply_camera_limits()`, dòng 346-352) & [biome_level_builder.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/map/biome_level_builder.gd) (dòng 79-87):**
   - `player.gd`: bổ sung hàm public `set_camera_limits(left: int, right: int, top: int, bottom: int) -> void` cập nhật 4 biến `camera_limit_*` và gọi `_apply_camera_limits()`; trong `_apply_camera_limits()`, đảm bảo `camera.enabled = true`.
   - `biome_level_builder.gd`: gọi `set_camera_limits(0, total_cols * 16, 0, total_rows * 16)` (giữ fallback cho `_apply_camera_limits()`), và gọi `camera.reset_smoothing()` sau khi đặt `player.global_position = p_pos` để tránh camera trượt từ tọa độ mặc định ở frame đầu.
3. **[test_gd2_gameplay.gd](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/tests/test_gd2_gameplay.gd) — `_test_biome1_procedural_and_biome2_flow()` / `_test_gd2_integration_fixes()`:**
   - Bổ sung assertion kiểm tra `player.get_node("Camera2D").limit_right > 2560` và khớp đúng `total_width_tiles * 16` cho cả procedural `Biome1.tscn` và `Biome2.tscn`.

#### Giao cho `frontend` *(Kiểm tra chéo & polish phụ — không chặn bug camera)*
1. Xác minh luồng đóng `ShopOverlay` / `MutationOverlay` (cả nút `RỜI ĐI` lẫn phím `Esc` qua `hud._unhandled_input`) luôn trả `get_tree().paused == false` và `RunManager.is_paused == false` trong playtest thực tế sau khi `gameplay` sửa `biome1_controller.gd`.
2. *(Tùy chọn)* Trong [shop_altar.gd:57](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/map/shop_altar.gd#L57) và [mutation_altar.gd:54](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/map/mutation_altar.gd#L54), thêm điều kiện `and not RunManager.is_paused` khi bật `prompt_panel.visible` để prompt `[E]` không hiện đè phía sau overlay đang mở.

---

## 3. Chẩn đoán Bug Camera Sau Shop / Mutation + Plan Sửa

> **Báo cáo lỗi:** *"Chơi tới cửa hàng (shop), chọn thuộc tính sức mạnh (mutation). Sang phòng/màn khác: quái vẫn đánh bình thường, nhưng camera không kéo qua màn mới, vẫn đứng ở màn cũ."*  
> **Phạm vi kiểm tra:** Đã đối chiếu trực tiếp toàn bộ code `Camera2D`, room/biome bounds, pause tree và Shop/Mutation UI/logic (`player.gd`, `Player.tscn`, `biome1_controller.gd`, `Biome1.tscn`, `biome2_controller.gd`, `Biome2.tscn`, `biome_level_builder.gd`, `map_generator.gd`, `room_runtime_controller.gd`, `shop_altar.gd`, `mutation_altar.gd`, `shop_overlay.gd`, `mutation_overlay.gd`, `hud.gd`, `run_manager.gd`).  
> **Cập nhật tham chiếu Git quan sát trên đĩa:** `.git/logs/HEAD` hiện đã có commit `0d40ed5` (`GĐ2: Lõi Roguelike (Biome 2, Boss, Cells/Shop/Mutation, Save)`) trên nhánh `main` (sau `b424adb`); `.git/refs/tags/gd1` tồn tại, `.git/refs/tags/gd2` chưa có. *(Lưu ý: sub-agent không có shell tool nên chưa chạy trực tiếp `git status` / `git tag -l`.)*

### 3.1. Nguyên nhân gốc rễ (Root Cause)

**Lỗi ghi đè `camera_limit_right` của Biome 1 procedural về lại kích thước map tĩnh GĐ1 (`2560 px`) tại [biome1_controller.gd:52-53,396-401](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/biome1_controller.gd#L52-L53):**

1. **Map procedural Biome 1 rộng `236–246 tiles` (`3776–3936 px`):**
   - [map_generator.gd:289-309,680](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/map/map_generator.gd#L289-L309) ghép chuỗi `START (22) -> COMBAT_0 (30..34) -> RUNE_LOCK (28) -> COMBAT_1 (30..34) -> [SHOP (24) / COMBAT_2 (30..34)] -> BOSS (36) -> EXIT (18)` (+ `SECRET (16)`), cho `total_width_tiles` trong khoảng `236..246 tiles` (`3776..3936 px`).
   - Tại [biome_level_builder.gd:79-87](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/map/biome_level_builder.gd#L79-L87), `build_from_layout()` đã tính đúng và gán `player.camera_limit_right = total_cols * 16` (`3776..3936 px`), rồi gọi `player._apply_camera_limits()`.
2. **`biome1_controller.gd` ghi đè ngược lại `2560 px` ngay dòng kế tiếp:**
   - Trong `_ready()` nhánh procedural ([biome1_controller.gd:50-59](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/biome1_controller.gd#L50-L59)), dòng `52` gọi `_build_procedural_level(rm)` (set `camera_limit_right = total_cols * 16`), nhưng ngay dòng `53` lại gọi `_configure_player_camera_and_torch()`.
   - Hàm `_configure_player_camera_and_torch()` tại [biome1_controller.gd:396-401](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/biome1_controller.gd#L396-L401) set lại `camera_limit_right = LEVEL_COLS * 16` với `const LEVEL_COLS := 160` ([biome1_controller.gd:21](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/biome1_controller.gd#L21)), ép `camera.limit_right = 2560`.
3. **Vì sao triệu chứng xảy ra đúng lúc rời Shop / chọn Mutation sang phòng kế tiếp:**
   - Ở Biome 1, `MutationAltar` chỉ spawn bên trong phòng `SHOP` ([map_generator.gd:347-349,580-583](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/map/map_generator.gd#L580-L583)).
   - Với các phòng phía trước (`START + COMBAT_0 + RUNE_LOCK + COMBAT_1 [+ SECRET]`), phòng `SHOP` nằm quanh vùng cột `111..163` (`x ≈ 1776..2608 px`) và kết thúc sát ngưỡng `2560 px` (với viewport `480 px`, tâm camera tối đa `2320 px` chỉ chiếu hết vùng `2080..2560 px`).
   - Ngay khi người chơi chọn Mutation / mua đồ ở Shop xong và đi tiếp sang phòng `COMBAT_2` hoặc `BOSS` (*Malakor*) ở `x > 2560 px`, `Camera2D` bị kẹp cứng tại `limit_right = 2560` (màn hình đứng yên ở phòng Shop cũ), trong khi `Player`, [room_runtime_controller.gd:56-74](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/map/room_runtime_controller.gd#L56-L74) và quái phòng mới vẫn hoạt động/tấn công bình thường ngoài khung hình.

### 3.2. Các hạng mục đã loại trừ (Không phải nguyên nhân)

- **`Camera2D` & `player._apply_camera_limits()` ([Player.tscn:96-99](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scenes/Player.tscn#L96-L99), [player.gd:346-352,809-821](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/player.gd#L346-L352)):** `Camera2D` mặc định `enabled = true`, `position_smoothing_enabled = true`; `_update_camera_shake()` chỉ sửa `camera.offset`; không có code nào khác làm hỏng `Camera2D`.
- **`ShopOverlay` / `MutationOverlay` / `get_tree().paused` ([shop_overlay.gd:83-108](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/ui/shop_overlay.gd#L83-L108), [mutation_overlay.gd:79-104](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/ui/mutation_overlay.gd#L79-L104), [run_manager.gd:167-176](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/run/run_manager.gd#L167-L176)):** Việc chọn Mutation chỉ gọi `RunManager.equip_mutation()` (`run_manager.gd:412-427`), đóng overlay đặt `RunManager.set_paused(false)` + `get_tree().paused = false` và không đụng tới `Camera2D` hay `Player`. Hiện tượng *"quái vẫn đánh bình thường"* cũng xác nhận cây scene không bị kẹt pause.
- **`Biome2` ([biome2_controller.gd:26-27,78-88](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/biome2_controller.gd#L26-L27)):** `Biome2` không có hàm ghi đè `camera_limit_right` sau `BiomeLevelBuilder.build_from_layout()`, nên giữ đúng `total_cols * 16`.
- **Lý do test headless chưa bắt được ([test_gd2_gameplay.gd:438-466](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/tests/test_gd2_gameplay.gd#L438-L466)):** `_test_biome1_procedural_and_biome2_flow` kiểm tra `procedural_active` và số lượng spawn, chưa assert `player.camera_limit_right` / `Camera2D.limit_right` khớp `total_width_tiles * 16`.

### 3.3. Plan sửa & Phân công

#### `gameplay` *(Sửa root cause + hồi quy test)*
1. **[biome1_controller.gd:53,385-401](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/biome1_controller.gd#L53):**
   - Trong nhánh `use_procedural == true`, **không** ghi đè `camera_limit_*` bằng `LEVEL_COLS * 16` / `LEVEL_ROWS * 16` nữa (chỉ áp `LEVEL_COLS * 16` cho nhánh static fallback khi `not use_procedural`). Cách sạch nhất: thêm tham số `apply_static_camera_limits: bool = true` vào `_configure_player_camera_and_torch(apply_static_camera_limits: bool = true)`, và truyền `false` tại dòng `53`.
   - Sau `_build_procedural_level(rm)`, đảm bảo `player` giữ nguyên `camera_limit_right == layout["total_width_tiles"] * 16`.
2. **[biome_level_builder.gd:79-87](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/map/biome_level_builder.gd#L79-L87):**
   - Sau khi đặt `player.global_position = p_pos` và `_apply_camera_limits()`, gọi thêm `cam.reset_smoothing()` (nếu `player.get_node_or_null("Camera2D") is Camera2D`) để camera không trượt mượt từ tọa độ cũ khi spawn.
3. **[test_gd2_gameplay.gd:438-466](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/tests/test_gd2_gameplay.gd#L438-L466):**
   - Bổ sung assertion cho cả `Biome1` (procedural) và `Biome2`: kiểm tra `player.get("camera_limit_right") > 2560` (khớp `total_width_tiles * 16` của layout, ví dụ `>= 3500`) và `player.get_node("Camera2D").limit_right == player.get("camera_limit_right")`.

#### `frontend` *(Gia cố phụ quanh Shop / Mutation Overlay — không chặn bug camera nhưng nên dọn cùng đợt)*
1. **[hud.gd:972-1024](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/ui/hud.gd#L972-L1024):**
   - Guard khi mở `ShopOverlay` / `MutationOverlay`: nếu `pause_menu.visible`, `death_screen.visible`, `victory_screen.visible` hoặc overlay còn lại đang mở thì không mở chồng chéo; ẩn `prompt_panel` khi đang mở overlay.
2. **[shop_altar.gd:57](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/map/shop_altar.gd#L57) & [mutation_altar.gd:54](file:///D:/Job/web-factory/projects/Hell_Gate/godot/scripts/map/mutation_altar.gd#L54):**
   - Thêm điều kiện `and not RunManager.is_paused` vào `prompt_panel.visible` để prompt thế giới không hiện đè/lộ cạnh khi `ShopOverlay` hoặc `MutationOverlay` đang mở.
3. **Playtest xác nhận lại trên GUI:** Mở `ShopOverlay` & `MutationOverlay`, chọn/gắn Mutation, rời phòng Shop sang `COMBAT_2` và `BOSS` *Malakor* để xác nhận camera kéo mượt tới hết `EXIT`.
