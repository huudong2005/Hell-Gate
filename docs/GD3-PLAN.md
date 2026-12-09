# GD3-PLAN — Hell Gate (GĐ3: Biome 3, Nội dung, Art Pass & Debug Mode)

> **Trạng thái:** Bản thiết kế kiến trúc GĐ3 — đối chiếu trực tiếp trên codebase GĐ2 (`823/823` assertions PASS theo `docs/QA-REPORT-GD2.md`).  
> **Nguyên tắc:** Tuân thủ **seam-driven TDD** (`skills/engineering.md`); giữ nguyên hành vi và tương thích cho toàn bộ test GĐ0–GĐ2; mọi thông số nội dung / cân bằng chưa chốt với `game-design` và chủ dự án được gắn `[CẦN XÁC MINH]`.

---

## 1. Kiểm tra `.agents/agents/qa/agent.md`

Đã đối chiếu trực tiếp [`.agents/agents/qa/agent.md`](../.agents/agents/qa/agent.md) (68 dòng): **ĐÃ ĐẦY ĐỦ** toàn bộ 5 quy tắc tiết kiệm quota bắt buộc:
1. Test logic bằng headless trước (`test_*.gd` qua Godot headless; không chơi thật để check số liệu).
2. Dùng Debug Mode nhảy thẳng tới chỗ cần test (phòng, boss, Biome); không chơi lại từ đầu để test 1 chỗ.
3. Chỉ chơi thật trọn vẹn `1` lần mỗi giai đoạn (`full run`); kiểm tra lại sau fix chỉ nhảy tới đoạn liên quan bằng Debug Mode.
4. Sửa lỗi gom theo lô; chỉ test lại sau khi các agent đã sửa xong toàn đợt.
5. Ảnh chụp có ngân sách (chỉ chụp khoảnh khắc chứng minh: màn thắng/chết, boss, bug tái hiện).

→ **Không cần sửa thêm `.agents/agents/qa/agent.md`.** Mục 3 bên dưới cung cấp đúng API & phím nóng Debug Mode để `qa` áp dụng quy tắc (2) và (3) ngay trong GĐ3.

---

## 2. Kiến trúc Biome 3 & Luồng 3-Biome Run

### 2.1. Hiện trạng liên kết Biome trong code GĐ2 (cần mở rộng)

Qua kiểm tra code thực tế tại `godot/scripts/`:
- `game_data.gd`: `const MAX_BIOME: int = 2` (dòng 25); `BIOMES` chỉ có key `1` và `2` (dòng 412–425).
- `map_generator.gd`: `generate_biome_layout()` ép `var safe_biome := 2 if biome_id == 2 else 1` (dòng 225); `get_combat_template_pool()` chỉ có nhánh `biome_id == 2` và mặc định Biome 1; cuối chuỗi chỉ sinh `BOSS` nếu `biome_id == 1` hoặc `ELITE` nếu `biome_id == 2` (dòng 308).
- `biome_level_builder.gd`:
  - `create_terrain_tileset()` chỉ chọn `CATACOMBS_TILESET_PATH` vs `PRISON_TILESET_PATH` (dòng 260).
  - `_rebuild_windows_and_godrays()` chỉ rẽ nhánh màu `biome_id == 2` vs `1` (dòng 400–401).
  - Spawn `ExitGate` (dòng 239–244): hiện đặt `if biome_id == 1: NEXT_BIOME -> Biome2.tscn else: VICTORY`. **Đây là điểm nối đang kết thúc run ở cuối Biome 2.**
- `run_manager.gd`: `advance_to_next_biome()` dừng nếu `current_biome >= _GameData.MAX_BIOME` (dòng 548) và phát banner cứng `biome2_title` / `biome2_intro` (dòng 575–576).
- `hud.gd` & `biome_transition.gd`:
  - `hud.gd` (dòng 577, 688, 707) kiểm tra cứng `biome_id == 2` để phát `BiomeTransition`.
  - `biome_transition.gd` (dòng 54–58) fallback cứng `biome_id == 2` vs `1`.
- `victory_screen.gd` (dòng 40): hiện hiển thị `biome2_victory_title` (`VƯỢT QUA CỔNG ĐỊA NGỤC`) khi `biome_id >= 2`.
- `torch_flicker.gd` (dòng 15–21, 116–130): mới định nghĩa hằng số ambient cho Biome 1 (`#3a4663 -> #141926`) và Biome 2 (`#38314d -> #1c1218`).

### 2.2. Sơ đồ Luồng 3-Biome Run (GĐ3)

```text
[MainMenu.tscn] ──► RunManager.start_run(seed) -> current_biome = 1
   │
   ▼
[Biome1.tscn — "Ngục Tối"] (MapGenerator biome_id=1)
   │ START -> COMBAT x3 + RUNE_LOCK + SHOP + SECRET -> BOSS (Malakor 3 pha) -> EXIT
   │ ExitGate (gate_mode="NEXT_BIOME", next_biome_scene="res://scenes/Biome2.tscn")
   ▼
[Biome2.tscn — "Hầm Mộ Tro Tàn"] (MapGenerator biome_id=2)
   │ START (+MutationAltar) -> COMBAT x3 + RUNE_LOCK + SHOP + SECRET -> ELITE (Thẩm Phán Tro Tàn) -> EXIT
   │ ExitGate (gate_mode="NEXT_BIOME", next_biome_scene="res://scenes/Biome3.tscn")  <-- ĐỔI Ở GĐ3
   ▼
[Biome3.tscn — "[CẦN XÁC MINH: Thánh Đường Hỏa Ngục / Lõi Cổng Địa Ngục]"] (MapGenerator biome_id=3)
   │ START (+Brazier + MutationAltar) -> COMBAT x3 + RUNE_LOCK + SHOP + SECRET -> BOSS_2 (Boss cuối 3 pha) -> EXIT
   │ ExitGate (gate_mode="VICTORY", next_biome_scene="")
   ▼
[RunManager.reach_exit_gate("VICTORY")] ──► SaveManager.record_run_end(victory=true, biomes_cleared=3)
   ▼
[VictoryScreen (trong HUD.tscn)] ──► Victory 3-Biome thật (biome_id >= 3)
```

> **Lưu ý tương thích test GĐ2 (`test_gd2_backend.gd` dòng 418):**  
> `test_gd2_backend.gd` gọi `rm.reach_exit_gate()` (không truyền `"NEXT_BIOME"`, mặc định `gate_mode = "AUTO"`) tại Biome 2 để kiểm chứng `RunState.VICTORY`. Do `RunManager.reach_exit_gate(gate_mode = "AUTO")` chỉ gọi `advance_to_next_biome()` khi `gate_mode == "NEXT_BIOME"`, còn `"AUTO"` / `"VICTORY"` chuyển thẳng sang `VICTORY`, nên **đổi `ExitGate` của `Biome2.tscn` sang `"NEXT_BIOME"` trong `BiomeLevelBuilder` KHÔNG làm vỡ `test_gd2_backend.gd`**.

### 2.3. Thiết kế Procedural Layout Biome 3 (`MapGenerator`, `biome_id = 3`)

- **Hằng số mở rộng:**
  - `GameData.MAX_BIOME = 3`.
  - `GameData.BIOMES[3]` = `{ "id": 3, "name_vi": "[CẦN XÁC MINH]", "name_en": "[CẦN XÁC MINH]", "scene_path": "res://scenes/Biome3.tscn" }`.
- **Chuỗi phòng Biome 3 trong `MapGenerator` (`_build_layout_for_seed`):**
  - Mở rộng `safe_biome := clampi(biome_id, 1, 3)` (thay cho `2 if biome_id == 2 else 1`).
  - Chuỗi xương sống Biome 3 (tổng `9` phòng, độ dài `~230–255 tiles` = `3680–4080 px`, chiều cao `20 tiles` = `320 px` chuẩn camera `480×270`):
    ```text
    [START (22t)] ─► [COMBAT_0 (32–36t)] ─► [RUNE_LOCK (28t)] ─► [COMBAT_1 (32–36t)]
          ─► [SHOP / COMBAT_2 xoay chiều] ─► [BOSS (38–42t, Boss cuối 3 pha)] ─► [EXIT (18t)]
                                  └─(SecretWall tại 1 trong 3 phòng COMBAT)─► [SECRET (16t)]
    ```
  - **`START` (`b3_start`):** `player_spawn`, `Brazier` bật sẵn (`starts_lit = true`), `MutationAltar` (`has_mutation_altar = true`) để tối ưu build trước chặng cuối.
  - **`COMBAT` (`get_combat_template_pool(3)`):** tối thiểu **`5` template mới** (`b3_combat_*`) có bố cục nhảy bục 2 tầng, hố trũng (`has_pit = true`), và tùy chọn `hazard_spans` (vùng than hồng/gai lửa ở đáy hố `[CẦN XÁC MINH]` với `game-design`/`gameplay`), giữ đúng quy chuẩn `FLOOR_ROW = 16`, bục `row = 13 / 10 / 9` để `PlayerStateMachine` nhảy đơn (`~48.5 px`) & nhảy đôi (`~88.5 px`) qua được `100%` không kẹt.
  - **`RUNE_LOCK` (`b3_rune_lock_0/1`):** giữ `RuneSwitch` + `RuneDoor` + `RewardChest` (có `2` biến thể vị trí switch).
  - **`SHOP` (`b3_shop_hearth`):** `Brazier` bật sẵn + `ShopAltar` (`ShopLogic` hỗ trợ `biomes: [1, 2, 3]` và giữ `elixir_of_ember` bán được ở cả Biome 2 & 3 `[CẦN XÁC MINH]`).
  - **`SECRET` (`b3_secret_vault`):** ẩn sau `SecretWall` (vẽ bằng `hell sanctum tileset` của Biome 3), cầu trên `row = 10` nối thẳng qua phòng kế để không bao giờ chặn đường chính; phần thưởng gồm `RewardChest` (`25–35 Cells`, `+25 HP`, `refill_torch = true`, hoặc rơi Blueprint chưa mở `[CẦN XÁC MINH]`) + `Brazier`.
  - **`BOSS` (`b3_boss_final`):** Đấu trường rộng `38–42 tiles` (`608–672 px`), `2` bục 1-way (`row = 12`), khóa `COMBAT_LOCK` 2 đầu khi Player vượt `trigger_x`, **`2` Đài Lửa rìa đấu trường** (`is_boss_arena = true`) giống cấu trúc Malakor để tương tác với pha chuyển của Boss cuối; nối sang `BossBarBox` trên HUD.
  - **`EXIT` (`b3_exit`):** Cổng Thoát cuối (`ExitGate` với `gate_mode = "VICTORY"`, `next_biome_scene = ""`).
- **Scene & Controller Biome 3:**
  - Tạo `godot/scenes/Biome3.tscn` và `godot/scripts/biome3_controller.gd` (cấu trúc node giống `Biome2.tscn`: `ParallaxBackground` Far/Mid, `BgLayer`, `PropsLayer`, `TerrainLayer`, `BarredWindows`, `Lighting/CanvasModulate`, `Player`, `HUD`), dùng seed `run_seed + 209717` để khác biệt hoàn toàn với Biome 1 & 2.
  - Mở rộng `BiomeLevelBuilder`:
    - `create_terrain_tileset(biome_id)`: hỗ trợ `biome_id == 3` (`SANCTUM_TILESET_PATH` `[CẦN XÁC MINH]` tên file từ `designer`).
    - `_rebuild_windows_and_godrays()`: màu ánh sáng & shadow riêng cho Biome 3 (vd đỏ cam dung nham / vàng huyết `[CẦN XÁC MINH]`).
    - `ENEMY_SCENES`: đăng ký `3` quái thường Biome 3 + `Boss 2` (Boss cuối Biome 3).
    - `ExitGate`: `biome_id == 1 -> Biome2.tscn`, `biome_id == 2 -> Biome3.tscn`, `biome_id == 3 -> VICTORY`.
  - Mở rộng `RoomRuntimeController._lock_room()`: hỗ trợ tên & max HP động từ `GameData.get_boss(eid)` cho Boss 2 trên `HUD.BossBarBox` thay vì hard-code `"ĐẠI CAI NGỤC MALAKOR"` / `650`.
  - Mở rộng `hud.gd`, `biome_transition.gd`, `victory_screen.gd`, `torch_flicker.gd`:
    - `hud.gd` tổng quát hóa `_played_biome_transition_id` cho mọi `biome_id >= 2`.
    - `victory_screen.gd`: phân biệt `biome_id >= 3` (`biome3_victory_title` — thắng trọn 3-biome run thật) với nhánh fallback `< 3`.
    - `RunManager.advance_to_next_biome()`: dùng `"biome%d_title" % current_biome` và `"biome%d_intro" % current_biome`.

### 2.4. Mở rộng Nội dung GĐ3 (`[CẦN XÁC MINH]` với `game-design` & `copywriter`)

Theo `docs/ROADMAP.md` & `docs/Hell-Gate-Game-Plan.md`:
- **Quái Biome 3:** `3` quái thường mới (`GameData.ENEMIES_BIOME3`) + `1` Boss cuối (`GameData.BOSSES["boss_final_id"]`, 3 pha dùng `BossPhaseMachine` mở rộng hoặc `FinalBossPhaseMachine` pure seam).
- **Vũ khí (`10+` vũ khí tổng thể):** Hiện có `4` vũ khí cơ bản (`WEAPONS`, giữ nguyên `size() == 4` để không phá `test_gd1_seams.gd:86`) + `1` Blueprint (`hellfire_greatsword`). Để đạt `10+` vũ khí (thêm **`5–6` vũ khí mới**), **tất cả vũ khí mới phải lưu trong `GameData.EXTRA_WEAPONS` / `GameData.BLUEPRINTS`**, mở khóa qua Blueprint / Shop / Rương, và chọn qua kho vũ khí hoặc slot `5..N` / gán loadout `4–5` ô trên HUD `[CẦN XÁC MINH]`.
- **Lore & Âm thanh:**
  - `LoreObject` / `LoreTablet` (`Node2D` tương tác `[E]`) đặt ngẫu nhiên trong `START`, `SECRET`, hoặc `RUNE_LOCK`, hiển thị panel thoại ngắn gọn & lưu ID đã đọc vào `SaveManager` (`discovered_lore`).
  - Thêm Audio Bus **`Music`** (gửi vào `Master`) trong `godot/default_bus_layout.tres`, kèm `AudioManager` nhẹ (Autoload hoặc node con `RunManager`) phát SFX đòn đánh / né / đuốc / boss + nhạc nền theo từng Biome (`MainMenu`, `Biome 1`, `Biome 2`, `Biome 3`, `Boss`).

---

## 3. Thiết kế Debug Mode (QA Tiết kiệm Quota)

### 3.1. Kiến trúc Seam & Bảo mật Build

- **Pure Command Helper (tùy chọn):** `res://scripts/debug/debug_commands.gd` (`extends RefCounted`) — xử lý parse/validate tọa độ warp an toàn từ `layout["rooms"]` mà không cần `SceneTree`.
- **Autoload `DebugManager`:** `res://scripts/debug/debug_manager.gd` (`extends CanvasLayer` hoặc `Node` có `CanvasLayer` con ở `layer = 99`, `process_mode = PROCESS_MODE_ALWAYS`).
- **Điều kiện kích hoạt (Guard kép — an toàn release):**
  ```gdscript
  static func is_debug_allowed() -> bool:
      if _force_test_override:
          return true
      return OS.is_debug_build() or OS.has_feature("editor") or ("--hellgate-debug" in OS.get_cmdline_user_args())
  ```
  - Khi xuất bản release (`--export-release`), `OS.is_debug_build() == false` và `OS.has_feature("editor") == false`: phím `F1` và overlay debug **vô hiệu hóa hoàn toàn**, các hàm mutation trên `DebugManager` trả về `false` ngay lập tức (trừ khi chạy kiểm thử có truyền `-- --hellgate-debug` hoặc unit test bật `_force_test_override`).
  - **Không thêm action vào `project.godot` InputMap** để không làm sai lệch kiểm tra `InputMap` trong `test_gd1_seams.gd` / `test_gd2_backend.gd`; bắt phím `KEY_F1` trực tiếp trong `DebugManager._unhandled_input(event)`.

### 3.2. Danh sách API & Chức năng Debug Bắt buộc

| Nhóm | Hàm Public trên `DebugManager` | Nút trên Menu `F1` | Hành vi kỹ thuật & An toàn |
|---|---|---|---|
| **Mở/Đóng** | `toggle_panel()` / `set_panel_visible(v)` | Phím **`F1`** | Mở card gọn (`220×230 px`) góc phải trên `480×270`; không phá `PauseCoordinator` (`RunManager.is_paused` giữ nguyên trừ khi QA bấm nút Pause). |
| **Nhảy Biome** | `jump_to_biome(biome_id: int)` | `B1` / `B2` / `B3` | Đảm bảo `RunManager.run_state == PLAYING`, gọi `RunManager.debug_set_biome(biome_id)` (set `current_biome`, reset `elite_defeated`, `boss_defeated`, `has_rune_key`, `_lit_braziers`), rồi `get_tree().change_scene_to_file(GameData.get_biome_info(biome_id)["scene_path"])`. |
| **Nhảy Phòng** | `warp_to_room(room_key: String)` | `START`, `COMBAT 0/1/2`, `RUNE`, `SHOP`, `SECRET`, `BOSS/ELITE`, `EXIT` | Đọc `current_scene.get_generated_layout()["rooms"]`, tìm room khớp `room_id` hoặc `room_type_name`. Tính tọa độ sàn an toàn `(tile_rect.position.x + 3) * 16.0, 16 * 16.0` (riêng `BOSS`/`ELITE` đặt ở `trigger_x + 8.0` để kích hoạt khóa đấu trường & thanh máu Boss; `SECRET` đặt trong buồng bí mật + tự mở/bỏ qua `SecretWall` nếu còn nguyên; `EXIT` đặt trước `exit_gate - 24 px`). Gọi `Camera2D.reset_smoothing()`. |
| **Chỉnh Đuốc** | `set_torch_fuel(pct: float)`<br>`set_torch_frozen(frozen: bool)` | `Đuốc 100%` / `Đuốc 0%` / `[x] Đóng băng Đuốc` | Cập nhật `RunManager.torch_fuel`, reset cảnh báo `_low_torch_warned` / `_out_torch_warned` khi `>= 30%`, emit `torch_changed`. Khi `debug_torch_frozen == true`, `RunManager.step(dt)` bỏ qua đoạn trừ `torch_fuel`. |
| **Chỉnh Cells** | `add_run_cells(amount: int)`<br>`set_run_cells(amount: int)`<br>`add_meta_cells(amount: int)` | `+100 Run Cells` / `+100 Meta Cells` / `0 Cells` | Gọi `RunManager.add_run_cells()` / `SaveManager.add_cells()` để QA test nhanh ShopOverlay, Soul Forge, Blueprint & Mutation mà không phải farm quái. |
| **Chỉnh HP** | `heal_full()`<br>`set_hp(hp: int)` | `Full HP` / `1 HP` | Set `RunManager.player_hp = clampi(hp, 1, max_hp)` (hoặc `0` nếu muốn test DeathScreen) và emit `hp_changed`. |
| **Bất tử (God Mode)** | `set_god_mode(enabled: bool)`<br>`is_god_mode() -> bool` | `[x] God Mode` | Bật `RunManager.debug_god_mode = enabled`. Khi `true`, `RunManager.apply_damage()` bỏ qua trừ HP (trả về `player_hp`), và `Player.receive_hit()` không vào `HURT`/`GAME_OVER` `[CẦN XÁC MINH]` có nháy phản hồi nhẹ hay miễn nhiễm hoàn toàn hit-box. |
| **Hỗ trợ QA** | `defeat_boss_or_room()` | `Clear Room / Boss` | Hạ toàn bộ quái sống trong phòng hiện tại hoặc Boss đang đấu (gọi `take_hit` sát thương lớn hoặc `kill` sạch để kích hoạt đúng signal `died` -> mở `RuneDoor` / `ExitGate`). |

> **Seam trong `RunManager` (chỉ thêm 2 flag nhỏ, mặc định `false`, 0 ảnh hưởng gameplay thường):**
> - `var debug_torch_frozen: bool = false` (kiểm tra trong `step()`).
> - `var debug_god_mode: bool = false` (kiểm tra trong `apply_damage()`).
> - Reset cả 2 hoặc chỉ giữ `debug_god_mode` / `debug_torch_frozen` trong phiên debug qua `DebugManager` (khuyến nghị `RunManager._reset_stats()` KHÔNG tự xóa `debug_god_mode` nếu QA đang bật để test Death/Replay, nhưng `DebugManager` có nút reset tất cả).

---

## 4. Art Pass & Juice (Seam bảo toàn Hitbox / Hurtbox)

### 4.1. Vấn đề hiện tại cần tránh phá vỡ
- Trong `godot/scenes/Player.tscn`:
  - `CollisionShape2D` (`14×30` tại `(0, -15)`), `PlayerHurtbox/CollisionShape2D` (`14×34` tại `(0, -17)`), `MeleeHitbox`, `FloorRayCast` gắn trực tiếp vào `Player` (`CharacterBody2D`).
  - `player.gd:_setup_player_animations()` đang hard-code `player_sheet.png` lưới `48×48` và số cột `4, 6, 2, 2, 4, 4`.
- Nếu `designer` thêm frame chạy/nhảy/chém/anticipation/landing hoặc đổi kích thước frame (vd `64×64`) hay chạy squash & stretch trực tiếp lên `Player`, **hitbox/hurtbox sẽ bị lệch hoặc kéo giãn theo**.

### 4.2. Kiến trúc Seam Art Pass (`VisualPivot` + `SpriteSheetLoader`)

```text
Player (CharacterBody2D)               <-- Gốc chân (0, 0), không bao giờ scale!
  ├── CollisionShape2D                 <-- Cố định (14x30 @ 0,-15)
  ├── PlayerHurtbox                    <-- Cố định (14x34 @ 0,-17)
  ├── MeleeHitbox                      <-- Cố định theo GameData weapon hitbox_size
  ├── FloorRayCast                     <-- Cố định
  ├── SoftShadow                       <-- Cố định trên mặt đất
  └── VisualPivot (Node2D @ (0, 0))    <-- CHỈ NODE NÀY nhận Squash/Stretch & Secondary Motion!
        ├── AnimatedSprite2D           <-- Nạp từ player_sheet.json (hoặc fallback 48x48 GĐ0-GĐ2)
        ├── CapeTrail / TorchEmbers    <-- Secondary motion (áo choàng / tàn lửa đuốc)
        └── SlashFxSprite              <-- VFX chém (hoặc giữ trực tiếp dưới Player nếu không muốn bị squash)
```
*(Lưu ý: `SlashFxSprite` nên giữ dưới `Player` thay vì `VisualPivot` để vệt chém pixelfx không bị méo theo squash/stretch khi Player nhảy đáp!)*

1. **Seam Metadata Sprite Sheet (`res://scripts/art/sprite_sheet_loader.gd` [ĐỀ XUẤT GĐ3], `extends RefCounted`):**
   - Hàm thuần `build_sprite_frames_from_json(json_path: String, texture: Texture2D) -> Dictionary` trả về `{"ok": bool, "frames": SpriteFrames, "frame_size": Vector2i, "pivot": Vector2}`.
   - Format JSON đề xuất cho `designer` (`player_sheet.json` và enemy sheets):
     ```json
     {
       "frame_size": [48, 48],
       "pivot": [24, 46],
       "animations": {
         "idle":  {"row": 0, "frames": 4, "fps": 8,  "loop": true},
         "run":   {"row": 1, "frames": 8, "fps": 14, "loop": true},
         "jump_anticipation": {"row": 2, "frames": 2, "fps": 18, "loop": false},
         "jump":  {"row": 3, "frames": 3, "fps": 12, "loop": false},
         "fall":  {"row": 4, "frames": 3, "fps": 12, "loop": true},
         "land":  {"row": 5, "frames": 3, "fps": 18, "loop": false},
         "dodge": {"row": 6, "frames": 6, "fps": 20, "loop": false},
         "attack_windup": {"row": 7, "frames": 3, "fps": 16, "loop": false},
         "attack": {"row": 8, "frames": 4, "fps": 0, "loop": false},
         "hurt":  {"row": 9, "frames": 2, "fps": 12, "loop": false}
       }
     }
     ```
   - **Tương thích ngược bắt buộc:** Nếu file `.json` chưa tồn tại, `player.gd` và quái tự fallback về hàm cứng `48×48` hiện tại -> không bao giờ vỡ cảnh cũ hay test headless cũ khi art đang vẽ dở.
   - `AnimatedSprite2D.offset` tính tự động từ `pivot`: `Vector2(frame_size.x * 0.5 - pivot.x, frame_size.y * 0.5 - pivot.y)` (với `48×48` pivot `[24, 46]` ra đúng `(0, -22)` / `(0, -23)` như GĐ0!).

2. **Seam Juice Thuần (`res://scripts/art/juice_effects.gd` [ĐỀ XUẤT GĐ3], `extends RefCounted`):**
   - **Squash & Stretch:**
     - `compute_squash_target(event_name: String, impact_vy: float = 0.0) -> Vector2`:
       - `"jumped"` / `"double_jumped"` -> `Vector2(0.84, 1.18)`
       - `"landed"` -> tỷ lệ theo `clampf(impact_vy / 360.0, 0.3, 1.0)` từ `(1.12, 0.88)` tới `(1.26, 0.76)`
       - `"dodged"` -> `Vector2(1.18, 0.84)`
       - `"attack_active"` -> `Vector2(1.10, 0.92)`
       - `"hurt"` -> `Vector2(0.86, 1.14)`
     - `player.gd` nội suy `_visual_squash = _visual_squash.lerp(Vector2.ONE, minf(1.0, delta * 14.0))` và gán cho `visual_pivot.scale` (chỉ dương, không dùng `scale.x = -1`; lật hướng vẫn dùng `animated_sprite.flip_h`).
   - **Bụi (Dust VFX):**
     - Bắt sự kiện từ `PlayerStateMachine` (`"jumped"`, `"double_jumped"`, `"dodged"`) + thêm phát hiện chuyển trạng thái tại `player.gd`:
       - `just_landed`: `!_was_on_floor and is_on_floor()` (lấy `prev_vy` trước `move_and_slide()`).
       - `run_step`: khi `state == RUN`, phát bụi nhỏ mỗi chu kỳ chân chạm đất (tại frame chạy `1` & `4` hoặc timer `0.22s`).
       - `turn_around`: đổi dấu `facing` khi đang chạy trên sàn.
     - Spawn `HitSparks.tscn` (`"dust"`) hoặc `DustPuff` nhẹ tại `(global_position.x, global_position.y - 1)`.
   - **Secondary Motion:**
     - `CapeTrail` (`Line2D` 4–5 đốt hoặc `AnimatedSprite2D` lớp áo choàng / `GPUParticles2D` tàn lửa đuốc nhỏ) đặt bên trong `VisualPivot`, đọc `velocity` của `Player` để trễ về phía ngược chiều chuyển động; giữ pixel-snap (`round()`) khi render ở `480×270`.
   - **Enemy / Boss Art Pass:** Áp dụng cùng pattern `VisualPivot` + `.json` cho quái cũ & mới để `designer` thêm frame anticipation (giơ vũ khí rõ ràng trước hitbox) mà không đổi `EnemyBase` hitbox/hurtbox.

---

## 5. Cân bằng Đuốc & Tương thích Ngược Save/Load

### 5.1. Seam Cân bằng Đuốc (Bảo vệ Test GĐ1/GĐ2)

- **Thực trạng từ `QA-REPORT-GD2.md` §2:** `TORCH_DRAIN_PER_SEC = 2.5%/s` (`40s` tắt hẳn, `20s` ở ngưỡng `STRONG`) không đủ đi thông nhiều phòng liên tiếp nếu bỏ qua Đài Lửa, đặc biệt sang Biome 2–3 nhiều bục nhảy và Boss dài.
- **Ràng buộc test cũ:**
  - `test_gd1_seams.gd` (dòng 249–261) assert cứng `rm.step(22.0) -> 45.0`, `rm.step(8.0) -> 25.0`, `rm.step(10.0) -> 0.0`.
  - `test_gd2_backend.gd` (dòng 353–354) assert cứng `rm.step(4.0) -> 93.0` với `ember_heart` (`0.7`).
- **Thiết kế Seam Cân bằng An toàn (2 lớp):**
  1. **Lớp 1 — Seam tốc độ tiêu hao trong `GameData` & `RunManager`:**
     - Thêm trong `GameData`:
       - `TORCH_DRAIN_PER_SEC_BY_BIOME: Dictionary = { 1: ..., 2: ..., 3: ... }` `[CẦN XÁC MINH]` (hoặc `TORCH_DRAIN_PER_SEC` mới nếu anh Đông/`game-design` chốt giảm chung xuống vd `1.8%/s` ≈ `55.5s` hay `2.0%/s` = `50s`).
       - Trong `RunManager`: thêm biến `var torch_drain_override: float = -1.0` (mặc định `-1.0` lấy theo `GameData.get_torch_drain_per_sec(current_biome)`).
     - **Cách xử lý test cũ khi đổi chỉ số thật:**
       - *Phương án A (Khuyến nghị — minh bạch):* Nếu thay đổi `GameData.TORCH_DRAIN_PER_SEC`, cập nhật công thức kỳ vọng trong `test_gd1_seams.gd` và `test_gd2_backend.gd` tính động theo `_GameData.TORCH_DRAIN_PER_SEC` (hoặc gọi `rm.torch_drain_override = 2.5` ở đầu `_test_run_manager_torch_and_braziers` để giữ nguyên bộ số test hồi quy GĐ1).
       - *Phương án B (Không đụng hằng số `2.5` ở Biome 1):* Giữ `TORCH_DRAIN_PER_SEC = 2.5` làm cơ sở toán học, và cân bằng thực chiến bằng **Mảnh Lửa rơi từ quái (`EmberPickup`, hồi `+6%..+8%` Đuốc `[CẦN XÁC MINH]`)** + đặt `Brazier` hợp lý ở phòng có `has_pit` trong `MapGenerator` + tuning giá/hiệu quả *Dầu Đuốc* / *Ngọn Lửa Không Tắt*.
  2. **Chốt với `game-design` & `qa`:** Cần chốt chọn Phương án A, Phương án B, hay kết hợp cả hai trước khi `backend` & `gameplay` triển khai.

### 5.2. Schema Save/Load GĐ3 (`SaveDataCodec` + `SaveManager`) — Tương thích Ngược 100%

- **Nguyên tắc:** File `user://hell_gate_save.json` từ bản GĐ2 (`schema_version = 1`) khi mở trên bản GĐ3 **không được mất `cells`, `unlocked_blueprints`, `unlocked_mutations`, `settings`, `best_run`**.
- **Mở rộng trường trong `SaveDataCodec` (`godot/scripts/save/save_data_codec.gd`):**
  - Mọi đọc trường dùng `.get(key, default)` trong `sanitize()`:
  ```json
  {
    "schema_version": 2,
    "cells": 0,
    "unlocked_blueprints": [],
    "found_blueprints": [],
    "blueprint_contributions": {},
    "unlocked_mutations": [],
    "mutation_contributions": {},
    "discovered_lore": [],
    "settings": {
      "master_volume": 0.85,
      "sfx_volume": 0.90,
      "music_volume": 0.75,
      "fullscreen": false
    },
    "best_run": {
      "best_time": 0.0,
      "best_kills": 0,
      "biomes_cleared": 0,
      "best_biome": 0,
      "runs_won": 0,
      "runs_played": 0
    },
    "last_layout_signature": ""
  }
  ```
- **Chi tiết Migration & Clamp (quan trọng để không phá test GĐ2):**
  1. `best_run.biomes_cleared`: đổi `clampi(..., 0, 2)` (dòng 64 & 113 `save_data_codec.gd`) thành `clampi(..., 0, _GameData.MAX_BIOME)` (`0..3`).
  2. `best_run.best_biome`: `clampi(int(b.get("best_biome", b.get("biomes_cleared", 0))), 0, _GameData.MAX_BIOME)` — tự kế thừa `biomes_cleared` nếu đọc từ save GĐ2 chưa có `best_biome`. Trong `update_best_run()`, cập nhật `maxi(best_biome, run_biome_reached)` (ví dụ chết ở Biome 3 vẫn ghi `best_biome = 3`, còn `biomes_cleared = 2`).
  3. `best_run.runs_won`: cộng `+1` mỗi khi `victory == true`. `runs_played`: cộng `+1` mỗi lần `record_run_end()`.
  4. `settings.music_volume`: mặc định `0.75`, clamp `0.0..1.0`; `SaveManager.apply_settings()` áp dụng lên bus `"Music"` nếu tồn tại.
  5. **Chú ý `test_gd2_backend.gd` dòng 114:** Hiện assert `_assert_eq(def.get("schema_version", 0), 1, ...)`. Nếu nâng `SCHEMA_VERSION = 2` trong `SaveDataCodec`, `backend` phải đồng thời cập nhật dòng 114 trong `test_gd2_backend.gd` (hoặc giữ `SCHEMA_VERSION = 1` vì toàn bộ trường mới là optional additive fields có default — cần chốt thống nhất với `backend` khi mở ticket Wave 1).

---

## 6. Phân công & Thứ tự Triển khai GĐ3 (Wave-based)

### Wave 0 — Chốt thiết kế & nội dung (Trước khi code)
1. **`game-design`:** Chốt số liệu `[CẦN XÁC MINH]` và cập nhật `docs/GAME-DESIGN.md` (§18+ cho GĐ3):
   - Tên, chủ đề, palette Biome 3; thông số `3` quái thường Biome 3 + `Boss 2` (3 pha, pattern, Poise, Cells drop).
   - Danh sách vũ khí mới (để đạt `10+` vũ khí tổng thể), giá Blueprint mới, và cân bằng Đuốc (Phương án A/B & giá trị cụ thể).
2. **`copywriter`:** Viết `docs/COPY-GD3.md` đồng bộ với `game-design`: tên & lời dẫn Biome 3, thoại Boss 2 theo pha, mô tả quái/vũ khí mới, **Lore tablets** trong game, và copy `VictoryScreen` 3-biome thật.

### Wave 1 — Nền tảng kỹ thuật song song (Pure Seams, Art & Debug)
3. **`backend`:**
   - Mở rộng `GameData` (`MAX_BIOME = 3`, `BIOMES[3]`, `ENEMIES_BIOME3`, Boss 2, vũ khí mới trong `EXTRA_WEAPONS`/`BLUEPRINTS`, `LORE_ENTRIES`, `TORCH_BALANCE` seam, `COPY` GĐ3).
   - Mở rộng `SaveDataCodec` + `SaveManager` (`best_biome`, `runs_won`, `runs_played`, `discovered_lore`, `music_volume`, giữ tương thích save GĐ2 v1).
   - Thêm bus `Music` vào `godot/default_bus_layout.tres` + seam `AudioManager`.
   - Cập nhật `RunManager` (`advance_to_next_biome()` cho Biome 2 -> 3, `debug_torch_frozen`, `debug_god_mode`, `torch_drain_override`, `lore` state).
   - Cài đặt **Debug Mode** (`scripts/debug/debug_commands.gd` + `scripts/debug/debug_manager.gd`, phím `F1`, guard `OS.is_debug_build()`).
   - Mở rộng `MapGenerator` (`biome_id = 3`, pool `>= 5` templates Biome 3, phòng Boss 2 & Exit) + viết test headless `test_gd3_backend.gd`.
4. **`designer`:**
   - Bộ art Biome 3: tileset `16×16` (`8×4` cùng quy ước va chạm `prison_tileset.png` / `catacombs_tileset.png`), `2` lớp Parallax Far/Mid, props, cửa sổ/khe sáng Biome 3.
   - Sprite sheet mới cho `3` quái Biome 3, `Boss 2`, vũ khí mới, và `LoreTablet`.
   - **Art Pass nhân vật & quái chính:** xuất `player_sheet.png` + `player_sheet.json` bổ sung frame chạy/đánh/nhảy/anticipation/landing giữ nguyên gốc chân (pivot đáy) để không lệch collider.
   - Bổ sung VFX `pixelfx` cho vũ khí mới / Boss 2 vào `godot/fx/`.

### Wave 2 — Gameplay, Level Assembly & UI
5. **`gameplay`:**
   - Implement `Biome3.tscn` + `biome3_controller.gd`, mở rộng `BiomeLevelBuilder` (nối `Biome 2 ExitGate -> NEXT_BIOME -> Biome3.tscn`, `Biome 3 ExitGate -> VICTORY`, tileset & lighting Biome 3) và `RoomRuntimeController` (hiển thị Boss 2 động trên HUD).
   - Implement `3` quái Biome 3 + `Boss 2` (3 pha qua pure seam `BossPhaseMachine` hoặc `FinalBossPhaseMachine`), `LoreTablet`, vũ khí mới (`player.gd` + `PlayerBolt` / hitbox), và cơ chế cân bằng đuốc đã chốt.
   - Refactor `Player.tscn` / `player.gd` thêm `VisualPivot` + `SpriteSheetLoader` + `JuiceEffects` (squash/stretch, bụi chạy/nhảy/đáp/lăn, secondary motion) **giữ nguyên `CollisionShape2D` & `PlayerHurtbox`**.
   - Viết test headless `test_gd3_gameplay.gd`.
6. **`frontend`:**
   - Cập nhật `hud.gd`, `biome_transition.gd`, `victory_screen.gd` cho run `3` biome (`Tầng 3`, `VictoryScreen` thật, Boss 2 quotes/HP bar, hiển thị vũ khí mở rộng & `LoreOverlay` / `MainMenu` stats `runs_won`, `best_biome`).
   - Cập nhật `SettingsMenu` thêm slider `Âm lượng Nhạc` (`music_volume` -> bus `Music`).
   - Làm UI gọn cho Debug Overlay (`F1`) phối hợp với `DebugManager`.
   - Viết test headless `test_gd3_frontend.gd`.

### Wave 3 — Kiểm thử & Đóng gói
7. **`qa` (tuân thủ nghiêm `.agents/agents/qa/agent.md`):**
   - **Bước 1 (Headless Gate):** Chạy toàn bộ test GĐ0 + GĐ1 + GĐ2 + GĐ3 (`test_*.gd`) bằng Godot headless trước — chỉ chuyển sang GUI khi headless đạt `100%` PASS.
   - **Bước 2 (Debug-assisted Checks):** Dùng Debug Mode (`F1`) kiểm tra nhanh từng phòng Biome 3, Boss 2 các pha, cân bằng Đuốc, save migration từ JSON GĐ2, Art Pass & Juice.
   - **Bước 3 (1 Full Run duy nhất):** Chơi trọn vẹn `1` lần từ `MainMenu` -> Biome 1 -> Biome 2 -> Biome 3 -> `VictoryScreen`, ghi nhận cân bằng độ khó & cảm giác chơi; chụp ảnh theo ngân sách vào `docs/screenshots/gd3/`.
   - **Bước 4 (Batch Fix & Retest):** Gom toàn bộ lỗi vào `docs/QA-REPORT-GD3.md`, giao đúng agent sửa theo lô, rồi chỉ test lại đoạn liên quan bằng Debug Mode.
8. **`deploy`:**
   - Cập nhật `docs/PROJECT.md` cho GĐ3, kiểm tra không lọt Debug Mode trong bản `--export-release`, xuất `builds/HellGate.exe`, smoke test `.exe` thật, commit & gắn tag `gd3`.

---

## 7. Danh mục `[CẦN XÁC MINH]` Chờ Chốt Trước Wave 1

1. **Chủ đề, Tên, Palette & Thông số Biome 3 + Boss 2:** Chốt chính thức với `game-design`, `copywriter`, `designer`.
2. **Danh sách Vũ khí mới đạt `10+` & Cách chọn trên HUD:** Chốt `5–6` vũ khí mới (nằm ngoài `GameData.WEAPONS` để giữ test GĐ1) và UX chọn vũ khí khi vượt quá 5 ô (Loadout 4–5 ô trước/trong run hay thanh cuộn `1–9` + `Q`/`R`).
3. **Thông số Cân bằng Đuốc:** Chọn Phương án A (giảm tốc độ tắt đuốc + cập nhật test seam) hoặc Phương án B (giữ `2.5%/s` + thêm Mảnh Lửa rơi từ quái / chỉnh mật độ Đài Lửa) hoặc kết hợp.
4. **Quy ước `SCHEMA_VERSION` trong `SaveDataCodec`:** Giữ `1` (additive-only) hay nâng `2` (kèm cập nhật assertion `test_gd2_backend.gd:114` + test migrate v1 → v2).
5. **Hành vi `God Mode` khi bị đánh:** Miễn sát thương hoàn toàn không kích hoạt `HURT`/knockback, hay vẫn chớp nhẹ để QA kiểm tra hitbox quái mà không mất HP.
