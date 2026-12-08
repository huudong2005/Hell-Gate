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
