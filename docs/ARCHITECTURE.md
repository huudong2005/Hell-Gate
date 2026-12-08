# ARCHITECTURE — Hell Gate (GĐ0–GĐ1 Hiện Trạng & Thiết Kế GĐ2)

> Tài liệu này phản ánh **đúng hiện trạng code GĐ0–GĐ1 đang có trong repo** và đặc tả **kiến trúc GĐ2 — Lõi Roguelike** theo chuẩn **seam-driven TDD** (`skills/engineering.md`).
> Mọi file/script/scene của GĐ2 chưa có trong repo được đánh dấu rõ `[ĐỀ XUẤT GĐ2]`; mọi thông số/quy tắc chưa chốt được đánh dấu `[CẦN XÁC MINH]`.

---

## PHẦN A — HIỆN TRẠNG HỆ THỐNG TRONG REPO (GĐ0 + GĐ1)

### 1. Cấu trúc thư mục thực tế trong repo

```text
Hell_Gate/
├── GEMINI.md
├── docs/
│   ├── BRIEF.md
│   ├── PROJECT.md
│   ├── GAME-DESIGN.md
│   ├── ARCHITECTURE.md                        # Tài liệu này
│   ├── ROADMAP.md
│   └── Hell-Gate-Game-Plan.md
├── skills/
│   └── engineering.md
├── tools/
│   └── pixelfx/                               # Xuất sprite sheet PNG + JSON (MIT)
└── godot/                                     # Project Godot 4.7.2 (GL Compatibility, 480x270)
    ├── project.godot                          # Autoload: GameData, RunManager; 11 InputMap actions
    ├── export_presets.cfg                     # Preset "Windows Desktop" -> ../builds/HellGate.exe
    ├── scenes/
    │   ├── MainMenu.tscn                      # Màn hình chính (run/main_scene)
    │   ├── Biome1.tscn                        # Màn chơi Biome 1 "Ngục Tối" (160x20 tiles = 2560x320 px)
    │   ├── MainTest.tscn                      # Sandbox kiểm chứng GĐ0
    │   ├── test_lighting.tscn                 # Scene kiểm chứng ánh sáng GĐ0
    │   ├── Player.tscn                        # CharacterBody2D + MeleeHitbox + PlayerHurtbox + TorchLight
    │   ├── combat/
    │   │   ├── PlayerBolt.tscn
    │   │   ├── DamageNumber.tscn
    │   │   └── HitSparks.tscn
    │   ├── props/
    │   │   ├── Brazier.tscn
    │   │   └── ExitGate.tscn
    │   ├── enemies/
    │   │   ├── ShackledHusk.tscn
    │   │   ├── NightbloodBat.tscn
    │   │   ├── AshenCultist.tscn
    │   │   ├── EnemyEmber.tscn
    │   │   ├── FacelessWarden.tscn
    │   │   └── WardenShockwave.tscn
    │   └── ui/
    │       ├── HUD.tscn
    │       ├── DeathScreen.tscn
    │       └── VictoryScreen.tscn
    ├── scripts/
    │   ├── run/
    │   │   ├── game_data.gd                   # Autoload GameData (static specs vũ khí, quái, copy, torch)
    │   │   └── run_manager.gd                 # Autoload RunManager (RunState, HP, Torch, Weapon, Elite)
    │   ├── player_state_machine.gd            # Seam 1 Pure Logic (RefCounted)
    │   ├── player.gd                          # Adapter CharacterBody2D cho PlayerStateMachine
    │   ├── pixelfx_loader.gd                  # Seam 2 Pure Parser + SpriteFrames Adapter
    │   ├── combat_timing_data.gd              # Seam 3 Pure Combat Timing Data
    │   ├── biome1_controller.gd               # Builder TileMapLayer cố định 5 phân khu & spawner Biome 1
    │   ├── torch_flicker.gd                   # PointLight2D flicker + 3 ngưỡng ánh sáng
    │   ├── wall_torch.gd                      # Đuốc trang trí MainMenu
    │   ├── enemies/
    │   │   ├── enemy_base.gd                  # Base class quái + tính torch modifiers
    │   │   └── faceless_warden.gd             # Elite Cai Ngục Vô Diện (Poise + Frenzy + Shockwave)
    │   ├── combat/
    │   │   ├── brazier.gd                     # Đài lửa hồi đuốc + hồi HP lần đầu
    │   │   └── exit_gate.gd                   # Cổng thoát ngục (khóa tới khi elite_defeated == true)
    │   ├── ui/
    │   │   ├── gothic_ui_theme.gd             # Bảng màu & StyleBoxFlat chuẩn Gothic Prison
    │   │   ├── main_menu.gd
    │   │   ├── hud.gd                         # HP, Torch, 4 Weapon slots, Banner, Prompt, EliteBarBox
    │   │   ├── death_screen.gd
    │   │   └── victory_screen.gd
    │   └── tests/
    │       ├── test_seams.gd                  # 74 assertions (GĐ0 seams)
    │       ├── test_gd1_seams.gd              # 117 assertions (GameData, RunManager, InputMap)
    │       ├── test_gd1_gameplay.gd           # 52 assertions (Combat, i-frames, Elite, Props)
    │       └── test_gd1_frontend.gd           # 79 assertions (MainMenu, HUD, Overlays, Biome1)
    ├── art/
    ├── audio/
    └── fx/
```

### 2. Sơ đồ hệ thống hiện tại (GĐ1)

```text
[Autoload Singletons]
  ├── GameData (game_data.gd) ----------> Dữ liệu tĩnh: 4 vũ khí, 4 enemy, torch consts, COPY
  └── RunManager (run_manager.gd) ------> State vòng đời run: TITLE / PLAYING / VICTORY / GAME_OVER
        │ signals: hp_changed, torch_changed, weapon_changed, elite_defeated_changed,
        │          run_state_changed, banner_requested
        ▼
[MainMenu.tscn] --(BƯỚC VÀO NGỤC)--> [Biome1.tscn (biome1_controller.gd)]
                                        ├── ParallaxBackground (Far 0.2, Mid 0.5)
                                        ├── TileMapLayer x3 (PrisonBgLayer, PrisonPropsLayer, PrisonTerrainLayer)
                                        ├── BarredWindows (x6 + LightOccluder2D) & Lighting (CanvasModulate + GodRayLight)
                                        ├── ArenaGates (khóa khi x >= 1904 tới khi hạ Elite)
                                        ├── Player.tscn (PlayerStateMachine + 4 vũ khí + TorchLight)
                                        ├── Spawns: 3x Brazier, 12x Quái thường, 1x FacelessWarden, 1x ExitGate
                                        └── HUD.tscn (TopLeft Bars, WeaponSlots, Banner, EliteBarBox, Death/Victory)
```

### 3. Seam đã có & được kiểm thử (GĐ0–GĐ1)

| Seam | Module thuần (Pure Logic) | Adapter (Godot Node/Scene) | Suite kiểm thử |
|---|---|---|---|
| **Seam 1** | `PlayerStateMachine` (`player_state_machine.gd`) | `player.gd` (`CharacterBody2D`) | `test_seams.gd`, `test_gd1_gameplay.gd` |
| **Seam 2** | `PixelfxMetadataParser` (`pixelfx_loader.gd`) | `AnimatedSprite2D` (`player.gd`, `brazier.gd`) | `test_seams.gd` |
| **Seam 3** | `CombatTimingData` (`combat_timing_data.gd`) | `player.gd` + `Camera2D` shake/hit-stop | `test_seams.gd` |
| **Seam 4** | `GameData` + `RunManager.step()` (`run_manager.gd`) | `Biome1`, `Brazier`, `ExitGate`, `EnemyBase`, `HUD` | `test_gd1_seams.gd`, `test_gd1_frontend.gd` |

### 4. Đối chiếu khoảng trống giữa GĐ1 và yêu cầu GĐ2

| Hạng mục GĐ2 | Hiện trạng GĐ1 | Cần bổ sung / mở rộng ở GĐ2 |
|---|---|---|
| **Map procedural theo phòng** | `biome1_controller.gd` hard-code 1 layout tĩnh `160x20` | Tạo `MapGenerator` (pure) + `RoomTemplate` + `BiomeLevelBuilder` ghép phòng theo `seed`, đảm bảo 2 run liên tiếp khác layout |
| **Cửa khóa/rune & Phòng bí mật** | Chỉ có `ArenaGates` hard-code tại `x=1872, 2352` | Thêm `LockableDoor` (khóa chiến đấu / khóa rune công tắc) + `SecretWall` (phát hiện & mở thưởng) |
| **Biome 2 & Chuyển cảnh** | Chỉ có `Biome1.tscn`; qua `ExitGate` vào thẳng `VICTORY` | Tách logic `ExitGate`: cuối Biome 1 -> `BossArena` -> `BiomeTransition` -> `Biome2.tscn` -> Elite/Boss -> `EXIT` -> `VICTORY` |
| **Boss 2–3 pha** | Mới có Elite `FacelessWarden` (1 pha + Frenzy) | Thêm `BossPhaseMachine` (pure) + `Biome1Boss` (2–3 pha, pattern rõ) + `BossHealthBar` đa pha |
| **Cells, Shop, Blueprint, Mutation** | Chưa có tiền tệ, shop, blueprint hay mutation | Thêm `ShopLogic`, `MutationSystem`, `BlueprintCatalog`, UI Shop & UI chọn Mutation |
| **Save / Load** | Chưa có lưu đĩa; tắt game mất hết | Thêm `SaveDataCodec` (pure) + `SaveManager` lưu `user://hell_gate_save.json` (meta vs run) |
| **InputMap & Menu** | 11 actions; thiếu `weapon_5`, `weapon_prev` & `pause`; chưa có Pause/Settings | Thêm `weapon_5`, `weapon_prev`, `pause`; thêm `PauseMenu`, `SettingsMenu`, cập nhật `HUD` & `MainMenu` |

---

## PHẦN B — KIẾN TRÚC GĐ2: LÕI ROGUELIKE (SEAM-DRIVEN TDD)

### 5. Sơ đồ kiến trúc tổng thể GĐ2

```text
[Autoload Singletons]
  ├── GameData (game_data.gd)          # Specs tĩnh: Vũ khí, Quái, Boss, RoomTemplates, ShopCatalog, Mutations, BiomeConfigs
  ├── SaveManager [ĐỀ XUẤT GĐ2]        # Adapter I/O user://hell_gate_save.json <-> SaveDataCodec (Pure) + Audio/Display
  └── RunManager (run_manager.gd)      # RunSessionState (tạm trong run) + Meta bridge + Event Bus
        │
        ├──► [MainMenu.tscn] ──► (BƯỚC VÀO NGỤC / CÀI ĐẶT / TIẾP TỤC?)
        │
        ▼
[RunFlow: Biome 1 -> Transition -> Biome 2 -> Victory]
  │
  ├── [Biome1.tscn / BiomeLevelRoot] (biome_level_controller.gd [ĐỀ XUẤT GĐ2])
  │     ├── MapGenerator (Pure) --(seed)--> RunLayoutSpec (Start -> Combat/Shop/Rune/Secret -> Boss -> Exit)
  │     ├── TileMapLayer Builder (dựng từ RoomTemplates: Terrain, Bg, Props, Doors, Braziers, Secrets)
  │     ├── BossBiome1 (2-3 pha via BossPhaseMachine [Pure])
  │     └── ExitGate (Mode: NEXT_BIOME -> chuyển sang Hub/Biome 2)
  │
  ├── [Transition / Sanctuary (hoặc phòng Shop+Mutation đầu Biome 2)]
  │     ├── ShopNPC / Altar -> mở ShopOverlay (tiêu Cells, mua heal/torch/Blueprint đầu tiên)
  │     └── MutationAltar   -> mở MutationOverlay (chọn/trang bị tối đa 3 Mutation đã mở khóa)
  │
  └── [Biome2.tscn] ("Hầm Lò Tro Tàn" [CẦN XÁC MINH])
        ├── MapGenerator (Pure, biome_id=2) -> Layout nhiều tầng dọc/ngang, palette nóng-tro
        ├── Biome 2 TileMapLayer + Parallax (2-3 lớp) + Lighting (CanvasModulate + Ember/Lava lights)
        ├── Quái + Elite / Boss Biome 2
        └── ExitGate (Mode: VICTORY -> ghi best_run vào SaveManager -> VictoryScreen)

[HUD.tscn (CanvasLayer, process_mode = 3)]
  ├── TopLeft: HP, Torch, Cells counter [MỚI], Biome/Room indicator [MỚI], Active Mutations icons [MỚI]
  ├── BottomLeft: Weapon Slots (4 ô + weapon_prev/weapon_next)
  ├── BottomCenter: BossHealthBar [MỚI/Mở rộng từ EliteBarBox] (tên, HP, mốc pha 2/3, Frenzy)
  └── Overlays: PauseMenu [MỚI], SettingsMenu [MỚI], ShopOverlay [MỚI], MutationOverlay [MỚI], DeathScreen, VictoryScreen
```

---

### 6. Map sinh theo mẫu (Room-based Procedural Generation)

#### 6.1. Triết lý & Ràng buộc độ phân giải
- Giữ quy chuẩn tile `16×16 px`, chiều cao phòng tiêu chuẩn **`20 tiles` (`320 px`)** (khớp viewport `480×270` và cao độ chuẩn Biome 1: trần `row 0..1`, sàn chính `row 16`, bục `row 13` / `row 10`) hoặc phòng cao `28–36 tiles` cho phòng dọc/Boss.
- Mỗi **Room Template** là dữ liệu cấu trúc thuần (`Dictionary` hoặc `Resource` data-only) gồm:
  - `template_id`: `String` (vd `"b1_combat_bridge"`, `"b1_combat_sunken"`, `"b1_shop_alcove"`, `"b1_secret_vault"`, `"b1_boss_warden_sanctum"`).
  - `room_type`: enum `RoomType { START, COMBAT, SHOP, TREASURE, SECRET, RUNE_GATE, BOSS, EXIT }`.
  - `size_tiles`: `Vector2i` (rộng `30..50` tiles = `480..800 px`, cao `20` tiles chuẩn; Boss rộng `44..50` tiles).
  - `exits`: hướng nối (`LEFT`, `RIGHT`, hoặc nhánh ẩn `SECRET_RIGHT` / `SECRET_UP` / `SECRET_DOWN`).
  - `tile_ops`: danh sách thao tác đặt sàn/hố/bục 1-way/tường/cửa sổ chấn song/prop (hoặc grid ASCII/packed array `20×W` dễ test unit!).
  - `markers`: vị trí tương đối tính từ gốc phòng cho `player_spawn`, `brazier`, `enemies`, `rune_switches`, `doors`, `shop_npc`, `secret_wall`, `reward_chest`, `exit_gate`.

#### 6.2. Các loại phòng mẫu & Đồ thị ghép phòng (1 Biome)
Thay vì ghép ngẫu nhiên hoàn toàn dễ gây kẹt đường (soft-lock), `MapGenerator` sinh **chuỗi xương sống + nhánh phụ có kiểm soát** (độ dài `6–8` phòng/biome):

```text
[START] ──► [COMBAT_1] ──► [COMBAT_2 / RUNE_ROOM] ──► [SHOP / TREASURE] ──► [COMBAT_3] ──► [BOSS_ARENA] ──► [EXIT]
                 │                    ▲                                           │
                 └──(Rune Switch)─────┘                                           └──(Secret Wall)──► [SECRET_ROOM]
```

| Loại phòng (`RoomType`) | Vai trò | Số lượng / Biome | Điều kiện bắt buộc |
|---|---|---|---|
| `START` | Điểm xuất phát, Đài Lửa #1 bật sẵn | `1` (đầu màn) | An toàn, không quái |
| `COMBAT` | Giao tranh, có Đài Lửa cuối phòng hoặc xen kẽ | `3–4` (bốc ngẫu nhiên từ pool `>= 6` template và xáo thứ tự) | Có ít nhất 2 biến thể độ khó |
| `SHOP` | Trạm thương nhân tiêu Cells + (tùy chọn) bàn Mutation | `1` (trước Boss) | Có Đài Lửa an toàn |
| `TREASURE` *(tùy chọn thay/kèm Shop)* | Phòng rương Cells / Blueprint / hồi máu | `0–1` | Có thể yêu cầu Rune Switch |
| `SECRET` | Phòng bí mật giấu sau `SecretWall` | `1` / biome | Phần thưởng: rương Cells lớn + hồi HP/Torch hoặc Blueprint |
| `BOSS` | Đấu trường Boss (Biome 1) hoặc Elite/Boss (Biome 2) | `1` (áp chót) | Khóa 2 đầu khi Player bước vào, mở khóa khi Boss chết |
| `EXIT` | Cổng chuyển Biome (`NEXT_BIOME`) hoặc thoát ngục (`VICTORY`) | `1` (cuối màn) | Chỉ mở khi Boss/Elite của biome đã bị hạ |

#### 6.3. Cơ chế Cửa khóa / Rune (`LockableDoor` & `RuneSwitch`)
Hỗ trợ 2 loại khóa cửa tách bạch trên cùng một module adapter:
1. **Khóa Chiến đấu (`COMBAT_LOCK`):**
   - Kích hoạt khi Player bước qua `trigger_x` vào phòng `COMBAT` (hoặc `BOSS`).
   - Toàn bộ `LockableDoor` của phòng đóng lại (`CollisionShape2D` bật, `ClosedVisual` hiện).
   - Khi số quái còn sống gắn `room_id` về `0` (signal từ `EnemyBase.died` thông qua `RoomRuntimeController`), cửa tự mở.
2. **Khóa Rune (`RUNE_LOCK`):**
   - Cửa phong ấn xanh ngọc (`#5ef2d6`) chặn lối tắt, phòng `TREASURE`, hoặc lối vào hành lang trước Boss.
   - Cần kích hoạt đủ `required_runes` (1–2 `RuneSwitch` đặt trong phòng hiện tại hoặc nhánh rẽ trên cao).
   - **Cách kích hoạt `RuneSwitch`:** Player chạm và bấm `[E]` (`interact`) **HOẶC** đánh trúng công tắc rune bằng đòn cận chiến / nỏ (`take_hit` hoặc `interact`) `[CẦN XÁC MINH]`. Khi đủ rune, `RuneLockLogic` phát event mở cửa vĩnh viễn trong run đó.

#### 6.4. Cơ chế Phòng Bí Mật (`SecretWall` & `SecretRoom`)
- **Cách ẩn:** Trên bản đồ `TileMapLayer`, lối vào `SECRET` bị che bởi `SecretWall` (vẽ trùng gạch đá `prison_tileset.png` có vết nứt rất mảnh/ký tự rune mờ). Collision chặn Player đi qua cho tới khi bị phá.
- **Cách phát hiện (2 kênh bổ trợ đúng chất Hell Gate):**
  1. **Ánh sáng đuốc mạnh (`TorchTier.STRONG`, `>= 50%`):** Khi Player cầm đuốc sáng mạnh đứng trong bán kính `64 px`, vết nứt/rune trên `SecretWall` phát sáng xanh ngọc `#1aa89e` nhấp nháy nhẹ để thưởng cho người chơi giữ đuốc tốt.
  2. **Tương tác phá tường:** Bấm `attack` (chém/bắn tên trúng `SecretWall` `1–2` lần) hoặc lăn né xuyên/đập vỡ → tường vỡ thành hạt đá, tắt collision và mở lối vào `SecretRoom`.
- **Phần thưởng trong `SecretRoom`:**
  - `1` Rương bí mật (`RewardChest`): rơi `+25..40` Cells + hồi `+25 HP` (hoặc nạp `100%` Đuốc) + mở khóa `Blueprint` đầu tiên nếu chưa có `[CẦN XÁC MINH]`.

#### 6.5. Đảm bảo 2 run liên tiếp sinh layout khác nhau
- **Seam `MapGenerator.generate_biome_layout(biome_id: int, seed: int, prev_signature: String = "")`:**
  - Dùng `RandomNumberGenerator` cục bộ với `rng.seed = seed` (tuyệt đối không dùng global `randi()` để test unit deterministic 100%).
  - **Thuật toán chống trùng lặp:**
    1. `RunManager` sinh `run_seed` từ timestamp + counter khi `start_run()` (trừ khi truyền `fixed_seed` để test/replay).
    2. Xáo trộn danh sách template `COMBAT`, chọn biến thể vị trí `SHOP`/`TREASURE`, vị trí gắn `SECRET` (gắn ngẫu nhiên sau phòng `COMBAT_1`, `COMBAT_2`, hoặc `COMBAT_3`), và biến thể bố trí `RuneSwitch` / `Brazier`.
    3. Tính `layout_signature` (chuỗi nối các `template_id` + `secret_parent_idx` + `door_modes`).
    4. Nếu `layout_signature == prev_signature` (trong bộ nhớ phiên hoặc `SaveManager.last_run_signature`), `MapGenerator` tự động nhảy sang `seed + 1` (tối đa `5` lần thử) hoặc hoán đổi 2 phòng `COMBAT` để **đảm bảo tuyệt đối 2 run liên tiếp có layout khác nhau**.

#### 6.6. Seam 5 — `MapGenerator` (Pure Logic ↔ `BiomeLevelBuilder` Adapter)
- **Pure Logic (`res://scripts/map/map_generator.gd` [ĐỀ XUẤT GĐ2], `extends RefCounted`):**
  - Input: `biome_id: int`, `seed: int`, `template_pool: Array[Dictionary]`, `prev_signature: String = ""`.
  - Output: `RunLayoutSpec` (`Dictionary` / class):
    - `seed: int`, `biome_id: int`, `signature: String`, `total_width_tiles: int`, `total_height_tiles: int`
    - `rooms: Array[Dictionary]` (mỗi room có `room_id`, `room_type`, `template_id`, `tile_rect: Rect2i`, `world_offset_px: Vector2`, `locked_on_enter: bool`, `rune_lock_id: String`)
    - `tiles_terrain: Dictionary` / `Array`, `tiles_bg: Dictionary`, `tiles_props: Dictionary` (hoặc per-room tile blueprint)
    - `spawns: Dictionary` (`player_spawn`, `braziers`, `enemies`, `boss`, `doors`, `rune_switches`, `secret_walls`, `chests`, `shop_npc`, `mutation_altar`, `exit_gate`)
  - Test được hoàn toàn headless trong `SceneTree` mà không cần dựng `TileMapLayer` hay `Node2D`.
- **Adapter (`res://scripts/map/biome_level_builder.gd` [ĐỀ XUẤT GĐ2]):**
  - Nhận `RunLayoutSpec`, đổ cell vào `BgLayer`, `PropsLayer`, `TerrainLayer`, đặt `BarredWindow` + `GodRayLight`, instantiate các scene (`Brazier`, `LockableDoor`, `RuneSwitch`, `SecretWall`, `ShopAltar`, `MutationAltar`, `Enemy`, `Boss`, `ExitGate`), và gắn `camera_limit_*` cho `Player`.

---

### 7. Layout Biome 2 & Luồng Chuyển Cảnh

#### 7.1. Luồng chuyển cảnh toàn Run (GĐ2)

```text
[MainMenu.tscn]
   │ "BƯỚC VÀO NGỤC" -> RunManager.start_run(seed) -> current_biome = 1
   ▼
[Biome1.tscn — "Ngục Tối" (The Forsaken Gaol)]
   │ (Map sinh theo mẫu -> Combat/Rune/Secret/Shop -> Boss Biome 1)
   │ Hạ Boss Biome 1 -> mở ExitGate (mode = NEXT_BIOME)
   │ Tương tác [E] hoặc chạm ExitGate -> RunManager.advance_to_next_biome()
   ▼
[BiomeTransition.tscn [ĐỀ XUẤT GĐ2]] (hoặc Sanctuary đầu Biome 2)
   │ - Tự động bank/lưu tiến độ tạm trong run (HP, Torch, Weapon, Active Mutations, Cells)
   │ - Hiện banner / màn hình chuyển tầng ngắn (0.8–1.2s fade) + nạp Biome 2
   ▼
[Biome2.tscn [ĐỀ XUẤT GĐ2] — "[CẦN XÁC MINH: Hầm Lò Tro Tàn / Cổng Luyện Ngục]"]
   │ (Start Sanctuary có Shop + Mutation Altar -> Combat/Rune/Secret -> Elite/Boss Biome 2)
   │ Hạ Elite/Boss Biome 2 -> mở ExitGate (mode = VICTORY)
   │ Tương tác [E] tại ExitGate -> RunManager.reach_exit_gate() -> SaveManager.record_run_end(victory=true)
   ▼
[VictoryScreen] ──► "CHƠI LẠI" (run mới với seed mới) / "VỀ MÀN HÌNH CHÍNH"
```

- **Lưu ý bảo toàn trạng thái khi chuyển `Biome 1 -> Biome 2`:**
  - `RunManager` giữ nguyên trong bộ nhớ suốt run: `player_hp`, `max_hp`, `torch_fuel` (hoặc reset về `100%` tại đài lửa đầu Biome 2 `[CẦN XÁC MINH]`), `current_weapon_index`, `active_mutations`, `run_cells`/`cells`, `enemies_killed`, `run_time`, `run_seed`.
  - Chuyển scene thông qua một `SceneTransition` / `RunManager.change_biome_scene(target_path)` có fade-out/fade-in (`CanvasLayer` layer `100`) để không giật khung hình khi `change_scene_to_file`.

#### 7.2. Cấu trúc Scene, TileMap & Lighting cho Biome 2 (`Biome2.tscn` [ĐỀ XUẤT GĐ2])
- **Cấu trúc Node đồng bộ với `Biome1.tscn`** (để tái dùng `Player.tscn`, `HUD.tscn`, `BiomeLevelBuilder`, và toàn bộ props/combat scenes):
  - `Biome2` (`Node2D`, script chung `biome_level_controller.gd` [ĐỀ XUẤT GĐ2] cấu hình `@export var biome_id := 2`)
  - `ParallaxBackground`:
    - `ParallaxLayer_Far` (`motion_scale = (0.2, 0.1)`, `motion_mirroring = (480, 0)`): vòm lò rèn/hố dung nham xa (`bg_b2_parallax_far.png` [ĐỀ XUẤT GĐ2]).
    - `ParallaxLayer_Mid` (`motion_scale = (0.5, 0.2)`, `motion_mirroring = (480, 0)`): cột đá bazan, dây xích nóng chảy (`bg_b2_parallax_mid.png` [ĐỀ XUẤT GĐ2]).
  - `TileMapLayer` x3:
    - `Biome2BgLayer` (`z_index = -3`)
    - `Biome2PropsLayer` (`z_index = -2`)
    - `Biome2TerrainLayer` (`z_index = 0`, Physics Layer 1 + one-way platforms)
    - Tileset Biome 2 (`16×16`/tile, lưới `8×4` cùng quy ước va chạm với `prison_tileset.png` để `BiomeLevelBuilder` dùng chung thuật toán atlas!).
  - `Lighting`:
    - `CanvasModulate`: tông nền tro sẫm ấm/tím than tương phản hẳn xanh lạnh của Biome 1 (`[CẦN XÁC MINH]` mã màu chính thức từ `designer`, gợi ý `#422b36` khi đuốc mạnh → `#1c1218` khi đuốc tắt).
    - `PointLight2D` môi trường: thay cho ánh trăng xanh `#9cbcff` của chấn song Biome 1, Biome 2 dùng khe nứt dung nham / ống khói lò hắt sáng cam-đỏ (`#ff6a2b` / `#ffaa44`) kèm `LightOccluder2D` dầm sắt/cột đá.
  - **Đặc thù gameplay layout Biome 2:**
    - Chiều rộng `6–8` phòng (~`220–260 tiles` = `3520–4160 px`), thêm khoảng trống nhảy bục trên hố than/bẫy nhiệt (`HazardZone` gây sát thương + đẩy nảy nhẹ `[CẦN XÁC MINH]` có đưa bẫy sàn vào GĐ2 hay chỉ dùng khoảng hở/bục 2 tầng).
    - Phòng cuối: **Elite / Boss Biome 2** `[CẦN XÁC MINH]` (chốt dùng Elite nâng cấp + lính hộ vệ hay Boss 2 riêng để không vượt scope `GAME-DESIGN.md §4` chỉ ghi "Boss cuối biome 1 (2–3 pha)").
  - `Player` (`Player.tscn`, `z_index = 1`) + `HUD` (`HUD.tscn`).

---

### 8. Hệ thống Boss, Cells, Shop, Mutation (Seam Pure Logic + Adapter)

#### 8.1. Seam 6 — Boss 2–3 Pha (`BossPhaseMachine` ↔ `BossController`)
- **Pure Logic (`res://scripts/enemies/boss_phase_machine.gd` [ĐỀ XUẤT GĐ2], `extends RefCounted`):**
  - Không phụ thuộc `SceneTree`, nhận `BossInputSnapshot` (`hp`, `max_hp`, `torch_tier`, `player_dx`, `player_dy`, `cooldowns`, `dt`, `rng_roll`) và `BossStateSnapshot` (`phase`, `ai_state`, `state_timer`, `pattern_cooldowns`, `is_frenzy`, `phase_transition_pending`).
  - Trả về `BossStepResult` (`next_phase`, `next_ai_state`, `next_velocity_x`, `active_hitbox_id`, `events`: `["phase_changed", "telegraph_started", "attack_active", "spawn_wave", "spawn_embers", "recovery_started"]`).
  - **Quy tắc chuyển pha (3 pha rõ ràng, có cửa sổ telegraph & bất tử ngắn lúc chuyển pha):**
    - **Pha 1 (`100% .. 65%` HP):** Pattern cơ bản (`CLEAVE` bổ gần, `LUNGE_SLASH` lướt chém trung bình), `windup` tiêu chuẩn (dễ đọc, làm quen nhịp).
    - **Pha 2 (`64% .. 30%` HP):** Gầm chuyển pha (`0.6 s` invulnerable + đẩy lùi nhẹ), mở khóa `LEAP_SLAM` (nhảy đập tạo sóng chấn động hai bên) và `EMBER_VOLLEY` (bắn 3 tia tàn hỏa hình quạt).
    - **Pha 3 (`< 30%` HP HOẶC `TorchTier == EXTINGUISHED` `[CẦN XÁC MINH]`):** Trạng thái Tuyệt Vọng / Bóng Tối Trỗi Dậy: rút ngắn `windup` `-20%`, chuỗi `CLEAVE -> SHOCKWAVE` kép hoặc `DOUBLE_CHARGE` có đánh dấu hướng rõ ràng trước `0.45 s`.
  - **Tương tác Đuốc với Boss:** Đuốc `STRONG` (`50–100%`) tăng `+15%..+20%` sát thương nhận vào của Boss; Đuốc `0%` tăng sát thương Boss gây ra `+25%` (đồng bộ `RunManager.get_torch_light_modifiers()`).
- **Adapter (`BossController` `CharacterBody2D` + Scene `BossWarden.tscn` / `BossBiome1.tscn` [ĐỀ XUẤT GĐ2]):**
  - Kế thừa hoặc chia sẻ contract `EnemyBase`: nhận `take_hit(hit_info)`, phát signals `hp_changed(cur, max)`, `phase_changed(new_phase, max_phases)`, `frenzy_changed(is_frenzy)`, `died(enemy_id, is_elite)`.
  - Kết nối vào `HUD` **Boss Health Bar** ở đáy màn hình.

#### 8.2. Seam 7 — Cells, Blueprint & Shop (`EconomyShopLogic` ↔ `RunManager` / `ShopOverlay`)

> **[CẦN XÁC MINH — Quy tắc Cells giữa các phiên]:**
> - Trong `Hell-Gate-Game-Plan.md §2.2`: "chết mất cells chưa tiêu".
> - Trong yêu cầu kiến trúc GĐ2 §4: `cells` nằm trong schema save meta (`user://hell_gate_save.json`) giữ giữa các phiên.
> - **Đề xuất chốt kiến trúc (hỗ trợ cả 2 chỉ bằng 1 flag config trong `GameData`):**
>   - `run_cells`: số Cells nhặt được trong run hiện tại (dùng để mua đồ trong Shop ngay trong run).
>   - `meta_cells` (`save.cells`): khi kết thúc biome / thắng Boss / thoát qua cổng chuyển cảnh (hoặc chọn tùy chọn "giữ toàn bộ Cells nhặt được khi chết" nếu anh Đông chốt casual hơn), `run_cells` được cộng vào `save.cells` và ghi đĩa. Mặc định theo schema prompt §4: `cells` lưu trực tiếp trong save và cộng ngay khi nhặt (hoặc chuyển vào `save.cells` tại checkpoint/cổng, chết mất phần chưa bank nếu bật `LOSE_UNBANKED_CELLS_ON_DEATH`). Cần anh Đông chốt boolean này trước khi code!

- **Nguồn rơi Cells (`CellsDropTable` trong `GameData`):**
  - Quái thường: `2–4` Cells/con `[CẦN XÁC MINH]`.
  - Elite: `15` Cells `[CẦN XÁC MINH]`.
  - Boss Biome 1: `35` Cells `[CẦN XÁC MINH]`.
  - Rương thường / Rương Phòng Bí Mật: `15–30` Cells `[CẦN XÁC MINH]`.
- **Blueprint đầu tiên (GĐ2):**
  - `unlocked_blueprints: Array[String]` lưu trong `user://hell_gate_save.json`.
  - Blueprint đầu tiên `[CẦN XÁC MINH]` tên & loại: đề xuất **1 vũ khí mới mở khóa bằng Blueprint** (ví dụ *Đại Kiếm Lửa Ngục* hoặc *Chùy Xiềng* / hoặc bản nâng cấp +15% sát thương vĩnh viễn cho vũ khí khởi đầu) — rơi từ **Boss Biome 1** lần đầu hoặc mua ở **Shop** với giá `40 Cells`, sau khi mở khóa sẽ xuất hiện trong các run tiếp theo.
- **Pure Logic (`res://scripts/systems/shop_logic.gd` — thực tế tại `godot/scripts/systems/shop_logic.gd`, `extends RefCounted`):**
  - `get_shop_inventory(biome_id: int, unlocked_blueprints: Array, seed: int) -> Array[Dictionary]`
  - `can_purchase(cells: int, item: Dictionary, run_state_snapshot: Dictionary) -> Dictionary` (`{"ok": bool, "reason": String}`)
  - `apply_purchase(cells: int, item: Dictionary, run_snapshot: Dictionary, meta_snapshot: Dictionary) -> Dictionary` (trả về bản cập nhật `next_cells`, `hp_heal`, `torch_refill`, `new_blueprint_id`, `max_hp_bonus` mà không tự mutate UI hay file save).
  - Danh mục Shop trong run GĐ2 (tối thiểu 4 mặt hàng):
    1. *Thuốc Máu Cổ* (`+40 HP`, giá `12 Cells` `[CẦN XÁC MINH]`)
    2. *Dầu Đuốc Tinh Khiết* (`+100% Torch` + tăng `+15%` thời gian cháy trong run, giá `10 Cells` `[CẦN XÁC MINH]`)
    3. *Bản Thiết Kế Vũ Khí (Blueprint)* (`Mở khóa vĩnh viễn Blueprint đầu tiên`, giá `35 Cells` `[CẦN XÁC MINH]`, ẩn/thay bằng vật phẩm khác nếu đã mở khóa)
    4. *Hòn Đá Cường Hóa* (`+15% sát thương vũ khí` trong run hiện tại, giá `20 Cells` `[CẦN XÁC MINH]`)
- **Adapter:** `ShopAltar` (`Node2D` trong phòng `SHOP`, nhấn `[E]` mở `ShopOverlay.tscn`), gọi `ShopLogic`, cập nhật `RunManager` + `SaveManager`.

#### 8.3. Seam 8 — Mutation System (`MutationSystem` ↔ `RunManager` / `Player` / `EnemyBase`)
- **Pure Logic (`res://scripts/systems/mutation_system.gd` — thực tế tại `godot/scripts/systems/mutation_system.gd`, `extends RefCounted`):**
  - Quản lý `MAX_ACTIVE_MUTATIONS = 3` (khớp phạm vi 3 mutation GĐ2).
  - Danh sách **3 Mutation GĐ2** (`GameData.MUTATIONS` — tên & số liệu `[CẦN XÁC MINH]` cùng `game-design`):
    1. `ember_heart` (*Trái Tim Tro Tàn*): Giảm tốc độ tắt đuốc `-30%` (`torch_drain_mult = 0.70`) và tăng `+10` HP tối đa.
    2. `shadow_step` (*Bước Chân Bóng Đêm*): Giảm cooldown lăn né `-25%` (`dodge_cooldown_mult = 0.75`) và tăng i-frames lăn né `+0.04 s`.
    3. `blood_ignite` (*Huyết Hỏa Phán Xử*): Khi Đuốc `STRONG` (`>= 50%`), tăng `+20%` sát thương gây ra (`bonus_damage_mult = 1.20`) và hồi `+4 HP` mỗi khi hạ quái bằng chí mạng/đòn kết combo.
  - Pure API:
    - `roll_choices(unlocked_mutations: Array[String], active_mutations: Array[String], seed: int, count: int = 3) -> Array[Dictionary]`
    - `equip_mutation(active_mutations: Array[String], mutation_id: String, max_slots: int = 3) -> Dictionary`
    - `compute_stat_modifiers(active_mutations: Array[String], catalog: Dictionary) -> Dictionary` (trả về `torch_drain_mult`, `dodge_cooldown_mult`, `dodge_iframes_bonus`, `max_hp_bonus`, `strong_torch_dmg_mult`, `heal_on_crit_kill`).
- **Tích hợp sạch qua Adapter:**
  - `RunManager.active_mutations: Array[String]` (chỉ sống trong run, reset khi chết/chơi lại).
  - Khi `active_mutations` thay đổi, `RunManager` phát signal `mutations_changed(active_mutations, computed_modifiers)`:
    - `RunManager.step()` nhân `TORCH_DRAIN_PER_SEC * modifiers.torch_drain_mult`.
    - `Player.gd` cập nhật `_config.dodge_cooldown` và `_config.dodge_iframes`.
    - `Player.gd` / `EnemyBase` áp dụng `strong_torch_dmg_mult` và `heal_on_crit_kill`.

---

### 9. Schema Save / Load (`user://hell_gate_save.json`)

#### 9.1. Ranh giới dữ liệu: Meta (Lưu đĩa) vs Run Session (RAM trong 1 run)

| Nhóm dữ liệu | Nơi lưu | Vòng đời | Nội dung chính |
|---|---|---|---|
| **Meta Progression & Settings** | `user://hell_gate_save.json` | Vĩnh viễn giữa các phiên chơi | `cells`, `unlocked_blueprints`, `unlocked_mutations`, `settings`, `best_run`, `last_layout_signature` |
| **Run Session State** | `RunManager` (RAM) | Chỉ tồn tại trong 1 run; **chết (`GAME_OVER`) hoặc quay lại menu là reset** | `seed`, `current_biome`, `current_room_id`, `player_hp`, `max_hp`, `torch_fuel`, `active_mutations`, `run_cells`, `current_weapon_index`, `cleared_rooms`, `opened_secrets`, `unlocked_doors`, `boss_defeated`, `elite_defeated`, `enemies_killed`, `run_time` |

> **Ghi chú:** Không hỗ trợ "save giữa run để resume sau khi tắt game" ở GĐ2 (đúng yêu cầu: *"Dữ liệu run hiện tại ... chỉ tồn tại trong run, chết là reset"*).

#### 9.2. Schema JSON chuẩn của `user://hell_gate_save.json`

```json
{
  "schema_version": 1,
  "cells": 0,
  "unlocked_blueprints": [],
  "unlocked_mutations": [
    "ember_heart",
    "shadow_step",
    "blood_ignite"
  ],
  "settings": {
    "master_volume": 0.85,
    "sfx_volume": 0.90,
    "fullscreen": false
  },
  "best_run": {
    "best_time": 0.0,
    "best_kills": 0,
    "biomes_cleared": 0
  },
  "last_layout_signature": ""
}
```

- **Chi tiết validation & giá trị mặc định (`SaveDataCodec` [ĐỀ XUẤT GĐ2]):**
  - `schema_version` (`int`, mặc định `1`): dùng để migrate schema về sau nếu GĐ3 thêm trường mới.
  - `cells` (`int`, `>= 0`): clamp không âm.
  - `unlocked_blueprints` (`Array[String]`): lọc trùng, chỉ giữ ID hợp lệ hoặc string không rỗng.
  - `unlocked_mutations` (`Array[String]`): mặc định GĐ2 mở sẵn 3 mutation cơ bản để người chơi chọn trong run (hoặc mở 1–2 và mở thêm bằng Cells `[CẦN XÁC MINH]`).
  - `settings`:
    - `master_volume`: `float` clamp `0.0 .. 1.0` (mặc định `0.85`).
    - `sfx_volume`: `float` clamp `0.0 .. 1.0` (mặc định `0.90`).
    - `fullscreen`: `bool` (mặc định `false`).
  - `best_run`:
    - `best_time`: `float` (`0.0` = chưa thắng lần nào; chỉ cập nhật khi thắng trọn run `VICTORY` và `run_time < best_time` hoặc `best_time == 0.0`).
    - `best_kills`: `int` (`max(best_kills, enemies_killed)`).
    - `biomes_cleared`: `int` (`max(biomes_cleared, run_biomes_cleared)` — `0`, `1`, hoặc `2`).
  - `last_layout_signature` (`String`): phục vụ chống trùng lặp layout giữa 2 run liên tiếp ngay cả khi tắt mở lại game.

#### 9.3. Seam 9 — `SaveDataCodec` (Pure Logic ↔ `SaveManager` Adapter)
- **Pure Logic (`res://scripts/save/save_data_codec.gd` [ĐỀ XUẤT GĐ2], `extends RefCounted`):**
  - `create_default() -> Dictionary`
  - `decode(json_text: String) -> Dictionary` (parse JSON, nếu lỗi cú pháp hoặc thiếu key thì merge an toàn với `create_default()`, trả về `{"ok": bool, "data": Dictionary, "error": String}`).
  - `encode(data: Dictionary) -> String` (chuẩn hóa kiểu, clamp phạm vi, `JSON.stringify(..., "\t")`).
  - `update_best_run(save_data: Dictionary, run_summary: Dictionary) -> Dictionary` (pure helper tính `best_time`, `best_kills`, `biomes_cleared` mới).
- **Adapter (`res://scripts/save/save_manager.gd` [ĐỀ XUẤT GĐ2], Autoload `SaveManager` hoặc thuộc `RunManager`):**
  - Chịu trách nhiệm duy nhất về `FileAccess.open("user://hell_gate_save.json", ...)` (hỗ trợ tiêm `save_path` trong unit test để không ghi đè save thật của dev!).
  - Áp dụng `settings` ngay khi boot (`AudioServer.set_bus_volume_db` cho `Master` & `SFX`, `DisplayServer.window_set_mode`).

---

### 10. InputMap & Giao diện UI mới (GĐ2)

#### 10.1. Bổ sung `InputMap` trong `godot/project.godot`

Giữ nguyên 11 actions GĐ0–GĐ1 (`move_left`, `move_right`, `jump`, `dodge`, `attack`, `weapon_1`..`weapon_4`, `weapon_next`, `interact`) và thêm **3 actions GĐ2** (tổng **14 actions**):

| Action Name | Phím GĐ2 | Mã / Chi tiết kỹ thuật | Ghi chú xử lý |
|---|---|---|---|
| `weapon_5` | `5` | `KEY_5` (`physical_keycode = 53`) | Chọn nhanh vũ khí Blueprint #1 (*Đại Kiếm Lửa Ngục* ở slot `5` khi đã mở khóa) |
| `weapon_prev` | `R` *(và tùy chọn `Shift+Tab`)* | `KEY_R` (`physical_keycode = 82`); nếu thêm `Shift+Tab`, gắn `KEY_TAB` với `shift_pressed = true` | **Lưu ý xung đột:** `Shift` đang gán cho `dodge` (`just_pressed`), nên cần đặt `R` làm phím chính; với `Shift+Tab`, `RunManager` bắt `weapon_prev` trước hoặc chỉ trigger khi `event.is_action_pressed("weapon_prev")` và `player.gd` tránh dodge ngoài ý muốn khi giữ Shift `[CẦN XÁC MINH]` có cần `Shift+Tab` hay chỉ giữ `R` |
| `pause` | `Esc` | `KEY_ESCAPE` (`physical_keycode = 4194305`) | Chỉ toggle Pause khi `RunManager.run_state == PLAYING` và không đang mở overlay Death/Victory; `process_mode = PROCESS_MODE_ALWAYS` trên node xử lý pause |

- Trong `RunManager`: thêm `cycle_weapon_prev() -> int` (`(current_weapon_index - 1 + WEAPON_COUNT) % WEAPON_COUNT`).

#### 10.2. Đặc tả UI mới (`480×270`, dùng `GothicUITheme`)

Tất cả UI overlay chạy trên `HUD` (`CanvasLayer`, `layer = 20`, `process_mode = 3` — luôn nhận input ngay cả khi `get_tree().paused == true`):

| Scene / Component `[ĐỀ XUẤT GĐ2]` | Vị trí & Kích thước (`480×270`) | Dữ liệu hiển thị & Binding | Hành động người chơi |
|---|---|---|---|
| **HUD mở rộng** (`HUD.tscn`) | TopRight (`8 px` margin): `CellsLabel` + `BiomeRoomLabel`; dưới Torch/HP: `ActiveMutationsRow` (tối đa 3 icon `14×14`) | Signal `cells_changed`, `biome_changed`, `mutations_changed` từ `RunManager` | Chỉ đọc (reactive) |
| **Boss Health Bar** (`BossBarBox` trong `HUD.tscn`) | BottomCenter (`260×10 px`, nâng cấp từ `EliteBarBox`) | Tên Boss/Elite, thanh HP đỏ `#9e1b24`, vạch chia pha (`65%`, `30%`), nhãn pha (`Pha I / II / III`) & cảnh báo Cuồng Bạo khi Đuốc `0%` | Chỉ đọc theo signal `hp_changed`, `phase_changed`, `frenzy_changed` |
| **Pause Menu** (`PauseMenu.tscn`) | Toàn màn hình overlay `#070910cc` + Card giữa (`220×160`) | Trạng thái run hiện tại (Biome, Thời gian, Cells) | `Tiếp tục` (`Esc`), `Cài đặt` (mở `SettingsMenu`), `Chơi lại` (reset run), `Về Màn hình chính` |
| **Settings Menu** (`SettingsMenu.tscn`) | Card giữa (`260×170`), mở được từ `MainMenu` và `PauseMenu` | Slider `Âm lượng Tổng` (`master_volume`), Slider `Âm lượng Hiệu ứng` (`sfx_volume`), Toggle `Toàn màn hình` (`fullscreen`) | Thay đổi cập nhật live qua `SaveManager.apply_settings()`, `Lưu & Đóng` ghi `user://hell_gate_save.json` |
| **Shop UI** (`ShopOverlay.tscn`) | Card giữa (`320×190`), tạm dừng gameplay (`paused = true`) | Số `Cells` hiện có, danh sách 4 mặt hàng từ `ShopLogic` (tên, mô tả ngắn, giá, badge `ĐÃ MỞ` / `KHÔNG ĐỦ CELLS`) | Chọn mua bằng chuột hoặc phím mũi tên/`Enter`, đóng bằng `Esc` / `E` / nút `Rời đi` |
| **Mutation UI** (`MutationOverlay.tscn`) | Card giữa (`360×180`), tạm dừng gameplay (`paused = true`) | 3 thẻ Mutation (`name_vi`, icon, mô tả hiệu ứng, slot hiện tại `1..3`) | Chọn 1 Mutation để gắn vào run (nếu đủ 3 slot thì chọn slot thay thế hoặc bỏ qua), đóng về gameplay |

---

### 11. Bảng Tổng Hợp Seam Kiểm Thử GĐ2 (TDD Contract)

Mọi module logic mới của GĐ2 đều viết **pure GDScript (`extends RefCounted`)**, không chạm `SceneTree`, test qua script headless mới (vd `test_gd2_seams.gd` [ĐỀ XUẤT GĐ2]):

| Seam ID | Pure Module (Không SceneTree) | Adapter (Engine/UI) | Tiêu chí Unit Test Bắt Buộc (Headless) |
|---|---|---|---|
| **Seam 5** | `MapGenerator` | `BiomeLevelBuilder` | Seed giống nhau ra layout giống hệt; 2 run liên tiếp (`prev_signature`) luôn ra layout khác; mọi biome đều đủ `START`, `COMBAT`, `SHOP`, `SECRET`, `BOSS/EXIT` liên thông không ngõ cụt |
| **Seam 6** | `BossPhaseMachine` | `BossController` + `BossBarBox` | Đúng ngưỡng chuyển Pha 1 → 2 (`<=65%`) → 3 (`<30%` hoặc Đuốc `0%`); chuyển pha phát đúng `phase_changed` & telegraph trước active |
| **Seam 7** | `ShopLogic` | `ShopAltar` + `ShopOverlay` | Chặn mua khi thiếu Cells hoặc đã mở khóa Blueprint; trừ đúng Cells và trả đúng effect/blueprint |
| **Seam 8** | `MutationSystem` | `RunManager` + `Player` + `EnemyBase` | Giới hạn 3 slot; `compute_stat_modifiers()` tính chính xác `torch_drain_mult`, `dodge_cooldown_mult`, `strong_torch_dmg_mult` |
| **Seam 9** | `SaveDataCodec` | `SaveManager` (`user://hell_gate_save.json`) | Round-trip JSON đầy đủ `cells`, `unlocked_blueprints`, `unlocked_mutations`, `settings`, `best_run`; file hỏng/thiếu key tự fallback an toàn về default; `best_run` chỉ cập nhật kỷ lục tốt hơn |
| **Seam 10** | `RunManager` (GĐ2 ext) | `HUD`, `ExitGate`, `PauseMenu` | `cycle_weapon_prev()` xoay `0 -> 3 -> 2`; `advance_to_next_biome()` giữ HP/Mutations/Weapons nhưng reset `boss_defeated` & `lit_braziers`; chết (`GAME_OVER`) reset toàn bộ run state nhưng giữ meta save |

---

### 12. Ràng buộc Kiến trúc & Danh mục `[CẦN XÁC MINH]` cho GĐ2

#### Ràng buộc bắt buộc
1. **Giữ tương thích test GĐ0–GĐ1:** Toàn bộ `test_seams.gd`, `test_gd1_seams.gd`, `test_gd1_gameplay.gd`, `test_gd1_frontend.gd` phải tiếp tục PASS trong suốt quá trình mở rộng GĐ2 (áp dụng chuỗi *expand–contract* nếu thay đổi signature của `RunManager` hoặc `ExitGate`).
2. **Không hard-code đường dẫn máy cá nhân:** Mọi file save dùng `user://hell_gate_save.json`; mọi asset/scene dùng `res://...`.
3. **Tách bạch Audio Bus:** Trước khi `SettingsMenu` điều chỉnh `master_volume` và `sfx_volume`, phải đảm bảo `godot/default_bus_layout.tres` (hoặc tạo bus lúc khởi động nếu chưa có) có đủ 2 bus `Master` và `SFX`.
4. **Pause an toàn:** Khi mở `PauseMenu`, `SettingsMenu`, `ShopOverlay`, hoặc `MutationOverlay`, dùng một `PauseCoordinator` (hoặc đếm modal stack trong `RunManager`) để tránh trường hợp đóng Shop lại vô tình tắt Pause hoặc cho phép Player di chuyển khi đang mua đồ.

#### Danh mục `[CẦN XÁC MINH]` cần anh Đông & team chốt trước khi implement GĐ2
1. **Chính sách Cells khi chết:** Khi chết trong run, người chơi **giữ toàn bộ Cells đã nhặt** (cộng thẳng vào `save.cells`), hay **chỉ giữ Cells đã nạp qua cổng/shop (mất Cells chưa tiêu trong run)**?
2. **Tên, palette & kẻ địch Biome 2:** Chốt tên chính thức của Biome 2 (vd *Hầm Lò Tro Tàn* / *Nghĩa Địa Tro*), mã màu `CanvasModulate`/tileset, và phòng cuối Biome 2 dùng **Elite nâng cấp** hay **Boss 2 riêng**.
3. **Boss Biome 1 (thay thế hay đi sau Elite `Cai Ngục Vô Diện`):** Trong Biome 1 GĐ2, *Cai Ngục Vô Diện* giữ làm mid-biome Elite trước một Boss 2–3 pha mới, hay được nâng cấp thành Boss 3 pha của Biome 1?
4. **Thông số cân bằng Shop, Blueprint đầu tiên & 3 Mutation:** Chốt tên chính thức, giá Cells, và chỉ số cụ thể của 3 Mutation + 1 Blueprint đầu tiên từ `game-design`.
5. **Phím `weapon_prev` (`R` vs `Shift+Tab`):** Xác nhận chỉ dùng `R` hay hỗ trợ cả `Shift+Tab` (do `Shift` đang gán cho `dodge`).
6. **Châm đuốc khi qua Biome 2:** Bước sang Biome 2 có tự động hồi `100%` Đuốc (hoặc đặt Đài Lửa ở phòng Start Biome 2) và giữ nguyên HP hiện tại không?

---

### 13. Frontier Tickets Gợi Ý Cho GĐ2 (Cho Commander Điều Phối)

- **Wave 1 (Nền tảng song song — không chặn nhau):**
  1. `backend`: `SaveDataCodec` + `SaveManager` (`user://hell_gate_save.json`) + `default_bus_layout.tres` (`Master`, `SFX`) + mở rộng `InputMap` (`weapon_5`, `weapon_prev`, `pause`) + `cycle_weapon_prev()`.
  2. `backend`: Pure seams `ShopLogic`, `MutationSystem`, và mở rộng `GameData` (catalog Shop, Blueprint đầu tiên, 3 Mutation, cấu hình Biome 2).
  3. `backend` / `architecture`: Pure seam `MapGenerator` + `RoomTemplate` pool cho Biome 1 & Biome 2 (kèm chống trùng signature giữa 2 run liên tiếp).
  4. `gameplay`: Pure seam `BossPhaseMachine` (2–3 pha) + các prop `LockableDoor`, `RuneSwitch`, `SecretWall`, `RewardChest`.
  5. `designer`: Tileset + 2 lớp Parallax + props cho Biome 2 (đồng bộ quy chuẩn `16×16` tile và lưới `8×4` như Biome 1) + icon Cells/Mutation/Boss.
- **Wave 2 (Tích hợp Engine & UI — phụ thuộc Wave 1):**
  6. `gameplay`: `BiomeLevelBuilder` dựng `Biome1` (procedural) & `Biome2.tscn`, `BossController`, luồng chuyển cảnh `Biome 1 -> Biome 2 -> Victory`.
  7. `frontend`: `PauseMenu.tscn`, `SettingsMenu.tscn`, `ShopOverlay.tscn`, `MutationOverlay.tscn`, nâng cấp `HUD.tscn` (Cells, Mutations, Boss Health Bar theo pha), và nút `Cài đặt` trên `MainMenu.tscn`.
- **Wave 3 (Nghiệm thu):**
  8. `qa`: Viết & chạy `test_gd2_seams.gd` + kiểm tra toàn bộ `test_seams.gd` + `test_gd1_*.gd` + playtest 2 run liên tiếp (kiểm tra layout khác nhau, phá secret, mở cửa rune, Boss 2–3 pha, mua shop, chọn mutation, qua Biome 2, save/load sau khi tắt mở lại game).
