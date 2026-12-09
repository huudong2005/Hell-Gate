# PROJECT — Hell Gate

## Thông tin kỹ thuật đã chốt

| Hạng mục | Giá trị đã chốt | Ghi chú |
|---|---|---|
| **Tên game** | Hell Gate | — |
| **Engine** | Godot `4.7.2.stable.official.ed1daf0bf` | **Chỉ dùng 4.7.2 stable**, KHÔNG dùng `4.8-rc1` |
| **Ngôn ngữ** | GDScript | — |
| **Độ phân giải & hiển thị** | Viewport `480x270`, stretch mode `viewport`, aspect `keep`, texture filter `Nearest` (upscale `pixelated`) | Đã đồng bộ trong `project.godot` (kèm cửa sổ preview `1440x810`) |
| **Renderer** | `GL Compatibility` (`gl_compatibility`) | Đã cấu hình trong `project.godot` |
| **Đường dẫn project Godot** | `godot/` (`project.godot`) | Đã chuẩn hóa từ `hell-gate/godot/hell-gate/` sang `godot/` |
| **Binary Godot trên máy dev** | `D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe` (console: `Godot_v4.7.2-stable_win64_console.exe`) | Chỉ dùng cho thao tác/build trên máy dev; **cấm** hard-code đường dẫn này trong code game |
| **Nền tảng phát hành** | itch.io trước, Steam sau (Windows trước) | — |
| **Repo Git** | Repo Git riêng tại `D:\Job\web-factory\projects\Hell_Gate\` | Không dùng chung repo web |
| **Thư viện VFX** | `tools/pixelfx/` (MIT, `pixelfx` v0.3.1, đã clone sẵn) | Xuất PNG + JSON kiểu Aseprite sang `godot/fx/` |

## Trạng thái hiện tại — GĐ3 Hoàn thành (Close-out Headless)

- **Giai đoạn hoàn thành:** **GĐ3: Biome 3, Nội dung, Art Pass & Debug Mode** *(tiếp sau mốc GĐ1 tag `gd1` tại `b424adb` và mốc GĐ2 tag `gd2` tại `18d1a10`)*.
- **Nội dung đã triển khai & nghiệm thu:**
  - **Biome 3 (*Thánh Điện Lò Ngục* / `Biome3.tscn`):** layout từ `MapGenerator` + `BiomeLevelBuilder`, Sàn Lưới Than (`EmberGrate`), `3` Bia Cổ Tự (`LoreTablet` + `LorePanel`), `4` quái mới (`CinderKnight`, `WickLeechImp`, `BloodSigilAcolyte`, `ObsidianGoliath`), Elite *Kẻ Gác Cổng Hắc Diện* (`ObsidianGatekeeper`, `480 HP`), Boss cuối *Vua Nguyền Azrael* (`AzraelBoss`, `950 HP`, 3 pha `70%`/`35%`, 2 Đài Lửa đấu trường, `ShadowOrb`), `ExitGate` -> `VictoryScreen` (`PHÁ TAN CỔNG ĐỊA NGỤC`, `3/3 Tầng`).
  - **Tái cân bằng Đuốc & Save/Load:** `GameData.TORCH_DRAIN_PER_SEC = 1.8` (`55.6s`), quy tắc Đài Lửa `MapGenerator`, `SaveDataCodec` + `SaveManager` giữ `SCHEMA_VERSION = 1` tương thích ngược GĐ2 -> GĐ3 (`discovered_lore`, `best_biome`, `runs_won`, `runs_played`, `music_volume = 0.75`).
  - **Art Pass, Sprite Nhân vật & Âm thanh:** `Player.tscn` tách `VisualPivot` khỏi `CollisionShape2D` & `PlayerHurtbox`; sprite nhân vật đã chuyển sang bộ hiệp sĩ áo choàng đỏ (`godot/art/knight/knight_red_cape.json` — chi tiết ở mục bên dưới), `SpriteSheetLoader` + `JuiceEffects` (`CapeTrail`, squash/stretch), `AudioManager` autoload + `ProceduralAudio` (24 SFX + 5 loop nhạc), `default_bus_layout.tres` (`Master`, `SFX`, `Music`) & slider `Âm lượng nhạc` trong `SettingsMenu`.
  - **Debug Mode:** `DebugManager` autoload + `DebugOverlay [F1]` + `DebugCommands` (tắt toàn bộ khi chạy release build).
- **Bản vá cuối trước close-out:** Sửa `shop_overlay.gd:330` từ chuỗi hard-code `"Chỉ bán ở Tầng 2: Hầm Mộ Tro Tàn."` sang đọc động danh sách `biomes` của món qua `_format_allowed_biomes()` (đồng bộ với dòng 235), chạy lại `test_gd2_frontend.gd` (`163/163 PASS`) và `test_gd3_frontend.gd` (`81/81 PASS`).
- **Nghiệm thu QA (GĐ3 close-out trước đợt nối sprite):** **PASS KIỂM TRA HEADLESS** — `1338/1338` assertions PASS qua 11 bộ test (`823/823` GĐ0–GĐ2 + `515/515` GĐ3) + `4/4` smoke test scene (`MainMenu`, `Biome1`, `Biome2`, `Biome3` exit `0`). Chi tiết và các mục chờ anh Đông playtest GUI thật trên máy xem [QA-REPORT-GD3.md](file:///D:/Job/web-factory/projects/Hell_Gate/docs/QA-REPORT-GD3.md).
- **Nghiệm thu QA mới nhất (sau nối sprite hiệp sĩ áo choàng đỏ):** **PASS** — **`1,374/1,374` assertions PASS**, **`4/4` smoke test scene exit `0`**, **`14/14` sheet PNG sạch alpha**.
- **Nghiệm thu QA (sau chốt 3 quyết định GĐ3 & vá God Mode):** **PASS KIỂM TRA HEADLESS** — `1,402/1,402` assertions PASS (`11/11` bộ test: `823/823` GĐ0–GĐ2 + `579/579` GĐ3), `4/4` smoke test scene exit `0` (chi tiết tại [QA-REPORT-GD3.md](file:///D:/Job/web-factory/projects/Hell_Gate/docs/QA-REPORT-GD3.md)).
- **Nghiệm thu QA (cập nhật animation nhân vật, combo kiếm 6 đòn & căn lại `SlashFxSprite`):** **PASS KIỂM TRA HEADLESS** — `1,484/1,484` assertions PASS (`11/11` bộ test), `4/4` smoke test scene exit `0`, `17/17` sheet PNG sạch alpha.
- **Nghiệm thu QA mới nhất (sửa lỗi soft-lock phòng `COMBAT_LOCK` & `RuneDoor`):** **PASS KIỂM TRA HEADLESS** — **`1,505/1,505` assertions PASS** (`11/11` bộ test, gồm **21 assertions mới** trong `test_gd2_gameplay.gd`), **`4/4` smoke test scene exit `0`**, **0 lỗi chặn**.

### 3 Quyết định GĐ3 đã chốt

- **Số vũ khí:** giữ nguyên **`5`** (`4` vũ khí cơ bản + `1` Blueprint *Đại Kiếm Lửa Ngục*), không thêm.
- **God Mode (`Bất tử`):** miễn nhiễm hoàn toàn (máu, đuốc kể cả `step()` & `drain_torch_direct()`, knockback, trạng thái `HURT`/flash/shake, sóng đẩy lùi của Azrael, hiệu ứng bất lợi; tắt God Mode chơi bình thường).
- **Tiêu đề màn thắng cuối:** **`"PHÁ TAN CỔNG ĐỊA NGỤC"`** (đồng bộ `VictoryScreen.tscn`, `victory_screen.gd`, `game_data.gd`, `docs/COPY-GD3.md`).

### Cập nhật Sprite Nhân vật — Bộ Hiệp sĩ Áo choàng đỏ, Combo Kiếm 6 Đòn & `SlashFxSprite`

- **Bộ asset nhân vật (`godot/art/knight/`):** bộ hiệp sĩ áo choàng đỏ (kèm đèn lồng trên hông) gồm **17 sheet PNG** kích thước frame **`104×64`**, sạch alpha (`17/17`): `idle.png` (8f, nhún nhẹ ~2px, không lắc ngang), `walk.png`, `run.png` (8f, chu kỳ 2 bước chân luân phiên rõ ràng, nhún 3px), `jump.png`, `fall.png`, `dash.png`, `combo1.png`, `combo2.png`, `combo3.png`, **`combo4.png` (6f)**, **`combo5.png` (6f)**, **`combo6.png` (7f)**, `air_attack.png`, `hurt.png`, `die.png`, `interact.png`, `injured_recover.png` (kèm sheet tham chiếu `godot/art/knight_red_cape.png` và clip tham khảo `godot/art/hell-gate-knight-idle-ref.mp4`).
- **Cấu hình căn chỉnh & animation (`godot/art/knight/knight_red_cape.json`):**
  - `frame_size`: `[104, 64]`, `pivot`: `[52, 59]`, `offset`: `[0, -27]` (đã đồng bộ tại `AnimatedSprite2D` trong `godot/scenes/Player.tscn`).
  - Tổng **25 animation keys**: 17 animations gốc từ 17 sheet (`combo1..combo6`, `idle`, `run`, v.v.) + 8 mapping/phân pha (`jump_anticipation`, `jump_up`, `land`, `dodge`, `attack_windup`, `attack_strike`, `attack_recovery`, `death`).
- **Chuỗi combo 6 đòn Kiếm Gác Ngục (`warden_blade`, chi tiết tại `docs/GAME-DESIGN.md §23`):**
  - Sát thương 6 bước: **`14 → 15 → 17 → 19 → 22 → 28`**.
  - Đòn thứ 6 (đòn kết): **`2.0×`** sát thương cơ bản, `hit_stop 0.14s`, `shake 3.0px`, `scale 1.22×`, `modulate #ffcf86`, `HitSparks ×1.5`, ngắt `WINDUP` + `1` Poise.
  - Giữ nguyên **4 vũ khí còn lại** (tổng `5` vũ khí không đổi).
- **Căn lại `SlashFxSprite` (`godot/scripts/player.gd`):**
  - Căn lại `position` + `offset` của `SlashFxSprite` để bám đúng tầm lưỡi kiếm cho cả 6 đòn combo và các vũ khí cận chiến khác (sửa lỗi `offset.y = -40` kết hợp `flip_v` đẩy vệt chém lệch lên trên đầu).
- **Nâng cấp code & gameplay (`SpriteSheetLoader`, `Player`, `Brazier`, `RunManager`):**
  - `godot/scripts/art/sprite_sheet_loader.gd`: `SpriteSheetLoader` hỗ trợ cấu trúc **multi-image per-animation** (đọc trường `"image"` riêng ở từng entry animation trong JSON, cache texture dùng chung) trong khi vẫn tương thích ngược với JSON 1 ảnh.
  - `godot/scripts/player.gd`, `player_state_machine.gd`, `game_data.gd`, `hit_sparks.gd`: nạp ưu tiên `res://art/knight/knight_red_cape.json` (fallback `player_sheet_artpass.json` -> `player_sheet.png`), map chuỗi combo mặt đất `combo1` -> `combo2` -> `combo3` -> `combo4` -> `combo5` -> `combo6` và đòn không trung `air_attack`.
  - `godot/scripts/combat/brazier.gd`: kích hoạt animation `interact` trên Player khi tương tác Đài Lửa `[E]`.
  - `godot/scripts/run/run_manager.gd` + `player.gd`: phát signal `player_healed` để kích hoạt animation `injured_recover` khi hồi máu lần đầu trong mỗi run (reset cờ mỗi run mới).

### Sửa lỗi quái lọt qua cửa phòng khóa `COMBAT_LOCK` & `RuneDoor` (Soft-lock Biome 2/3) — Đã hoàn thành

- **Trạng thái:** **Đã hoàn thành & QA PASS** — **`1,505/1,505` assertions PASS** trên `11/11` bộ test (gồm **21 assertions mới** trong `godot/scripts/tests/test_gd2_gameplay.gd`), **`4/4` smoke test scene exit `0`**, **0 lỗi chặn**.
- **Nguyên nhân đã đối chiếu trong code:**
  - `godot/scenes/props/RuneDoor.tscn` dùng chung một sub-resource `RectangleShape2D` (`size = Vector2(16, 224)`) và `RuneDoor._build_visuals()` (`godot/scripts/map/rune_door.gd`) sửa trực tiếp `col_shape.shape.size` mà chưa `.duplicate()`, khiến cửa có `gate_height_px` thấp hơn (vd `128px` ở cửa phải phòng `hosts_secret` trong `godot/scripts/map/map_generator.gd`) ghi đè kích thước va chạm của các cửa `224px` khác, tạo khe hở phía trên cho quái bay lọt qua.
  - `RoomRuntimeController` (`godot/scripts/map/room_runtime_controller.gd`) chưa lưu vị trí spawn/home của quái và chưa kéo quái đi lạc hoặc bị knockback ra ngoài `tile_rect` về lại phòng khi khóa hoặc trong lúc phòng đang khóa.
- **Nội dung đã triển khai (chỉ sửa logic giữ biên phòng & va chạm cửa, không đổi luật mở cửa / số lượng quái / độ khó):**
  1. **Khi phòng khóa (`RoomRuntimeController._lock_room` trong `godot/scripts/map/room_runtime_controller.gd`):**
     - Lưu vị trí spawn/home của từng quái khi gọi `register_enemy(room_id, enemy_node)`.
     - Khi gọi `_lock_room(room_id)`, kiểm tra mọi quái đã đăng ký còn sống của phòng; nếu vị trí nằm ngoài `tile_rect` của phòng (có margin an toàn vào trong để tránh mép cửa hai đầu phòng), kéo ngay về vị trí spawn/home trong phòng và reset `velocity = Vector2.ZERO` nếu quái có thuộc tính `velocity`.
  2. **Trong lúc phòng đang khóa (`RoomRuntimeController._process` trong `godot/scripts/map/room_runtime_controller.gd`):**
     - Kiểm tra định kỳ theo failsafe `~0.25s` đối với mọi quái còn sống của các phòng đang nằm trong `_locked_rooms`.
     - Con nào bị knockback hoặc bay lọt ra ngoài `tile_rect` (tính kèm margin an toàn tránh mép cửa) thì kéo ngay về lại vị trí spawn/home trong phòng và reset `velocity = Vector2.ZERO`.
  3. **Co giãn va chạm cửa (`RuneDoor.configure` / `_build_visuals` trong `godot/scripts/map/rune_door.gd`):**
     - Mỗi `RuneDoor` tự tách bản sao riêng (`col_shape.shape = col_shape.shape.duplicate()`) cho `RectangleShape2D` của `CollisionShape2D` để không ghi đè lẫn nhau giữa các cửa trong cùng màn.
     - Co giãn `CollisionShape2D` khớp đúng `gate_height_px` (`size = Vector2(16.0, gate_height_px)`, `position = Vector2(0.0, -gate_height_px * 0.5)`) để bịt kín toàn bộ chiều cao cửa, không để khe hở phía trên cho dơi/quái bay lọt.
  4. **Giữ nguyên luật mở cửa & độ khó:** giữ nguyên cơ chế mở cửa khi giết hết quái đã đăng ký của phòng (`_on_room_enemy_died`), không thay đổi số lượng quái, loại quái hay độ khó.

## Trạng thái đối chiếu `project.godot` hiện tại

Kiểm tra thực tế tại `godot/project.godot` — **đã đồng bộ đầy đủ với spec GĐ3**:
- **Ứng dụng & Renderer:** `config/name="Hell Gate"`, `run/main_scene="res://scenes/MainMenu.tscn"`, `config/features=PackedStringArray("4.7", "GL Compatibility")`, `renderer/rendering_method="gl_compatibility"`, `renderer/rendering_method.mobile="gl_compatibility"`, `rendering_device/driver.windows="d3d12"`.
- **Autoload (5 singletons GĐ3):** `GameData="*res://scripts/run/game_data.gd"`, `SaveManager="*res://scripts/save/save_manager.gd"`, `RunManager="*res://scripts/run/run_manager.gd"`, `DebugManager="*res://scripts/debug/debug_manager.gd"`, `AudioManager="*res://scripts/audio/audio_manager.gd"`.
- **Audio Bus:** `res://default_bus_layout.tres` (`Master`, `SFX`, `Music`).
- **Hiển thị pixel-art:** `window/size/viewport_width=480`, `window/size/viewport_height=270`, `window/size/window_width_override=1440`, `window/size/window_height_override=810` (3x integer preview), `window/stretch/mode="viewport"`, `textures/canvas_textures/default_texture_filter=0` (`Nearest`).
- **InputMap (14 actions trong `project.godot`, cộng phím `F1` cho `DebugOverlay`):**
  - **GĐ0 (5 actions):** `move_left`, `move_right`, `jump`, `dodge`, `attack`.
  - **GĐ1 (6 actions):** `weapon_1` (`1`), `weapon_2` (`2`), `weapon_3` (`3`), `weapon_4` (`4`), `weapon_next` (`Q` / `Tab`), `interact` (`E`).
  - **GĐ2 (3 actions):** `weapon_5` (`5`), `weapon_prev` (`R`), `pause` (`Esc`).

## Lệnh mở, Test & Build Windows (GĐ3)

### 1. Mở Editor Godot 4.7.2
- Mở GUI Editor đúng project:
  ```powershell
  & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe" --editor --path "D:\Job\web-factory\projects\Hell_Gate\godot"
  ```
- Kiểm tra / nạp cache project không cần cửa sổ (đã kiểm chứng sạch, không lỗi, exit code `0`):
  ```powershell
  & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --editor --path "D:\Job\web-factory\projects\Hell_Gate\godot" --quit
  ```

### 2. Chạy game & unit test từ CLI
- Chạy chơi trực tiếp (GUI):
  - `MainMenu.tscn` (`run/main_scene` mặc định):
    ```powershell
    & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe" --path "D:\Job\web-factory\projects\Hell_Gate\godot"
    ```
  - `Biome1.tscn` / `Biome2.tscn` / `Biome3.tscn`:
    ```powershell
    & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe" --path "D:\Job\web-factory\projects\Hell_Gate\godot" res://scenes/Biome1.tscn
    & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe" --path "D:\Job\web-factory\projects\Hell_Gate\godot" res://scenes/Biome2.tscn
    & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe" --path "D:\Job\web-factory\projects\Hell_Gate\godot" res://scenes/Biome3.tscn
    ```
  - `MainTest.tscn` / `test_lighting.tscn` (scene test GĐ0):
    ```powershell
    & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe" --path "D:\Job\web-factory\projects\Hell_Gate\godot" res://scenes/MainTest.tscn
    & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe" --path "D:\Job\web-factory\projects\Hell_Gate\godot" res://scenes/test_lighting.tscn
    ```
- Smoke test headless (đã kiểm chứng exit code `0` với `--quit-after 30`):
  - `MainMenu.tscn`, `Biome1.tscn`, `Biome2.tscn`, `Biome3.tscn`:
    ```powershell
    & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --quit-after 30 res://scenes/MainMenu.tscn
    & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --quit-after 30 res://scenes/Biome1.tscn
    & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --quit-after 30 res://scenes/Biome2.tscn
    & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --quit-after 30 res://scenes/Biome3.tscn
    ```
- Chạy 11 bộ unit test GĐ0–GĐ3 (kết quả mới nhất: **`1,505/1,505` assertions PASS**, `11/11` bộ test — gồm 21 assertions mới trong `test_gd2_gameplay.gd`, `4/4` smoke test scene exit `0`; mốc tham chiếu chi tiết từng bộ test trước đó tại [QA-REPORT-GD3.md](file:///D:/Job/web-factory/projects/Hell_Gate/docs/QA-REPORT-GD3.md) là `1,402/1,402` trước khi bổ sung combo 6 đòn & vá `COMBAT_LOCK`/`RuneDoor`):
  - **GĐ0 + GĐ1 (`323/323`):**
    - `test_seams.gd` (`74/74 assertions`)
    - `test_gd1_seams.gd` (`117/117 assertions`)
    - `test_gd1_frontend.gd` (`80/80 assertions`)
    - `test_gd1_gameplay.gd` (`52/52 assertions`)
  - **GĐ2 (`500/500`):**
    - `test_gd2_backend.gd` (`173/173 assertions`)
    - `test_gd2_frontend.gd` (`163/163 assertions`)
    - `test_gd2_gameplay.gd` (`164/164 assertions`)
  - **GĐ3 (`579/579`):**
    - `test_gd3_backend.gd` (`161/161 assertions`)
    - `test_gd3_frontend.gd` (`81/81 assertions`)
    - `test_gd3_gameplay.gd` (`228/228 assertions`)
    - `test_gd3_audio.gd` (`109/109 assertions`)
  ```powershell
  & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --script res://scripts/tests/test_seams.gd
  & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --script res://scripts/tests/test_gd1_seams.gd
  & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --script res://scripts/tests/test_gd1_frontend.gd
  & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --script res://scripts/tests/test_gd1_gameplay.gd
  & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --script res://scripts/tests/test_gd2_backend.gd
  & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --script res://scripts/tests/test_gd2_frontend.gd
  & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --script res://scripts/tests/test_gd2_gameplay.gd
  & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --script res://scripts/tests/test_gd3_backend.gd
  & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --script res://scripts/tests/test_gd3_frontend.gd
  & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --script res://scripts/tests/test_gd3_gameplay.gd
  & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --script res://scripts/tests/test_gd3_audio.gd
  ```

### 3. Build Windows (GĐ3)
- **Trạng thái thực tế trên máy dev:**
  - Binary Godot: `4.7.2.stable.official.ed1daf0bf` (đã xác minh cả bản GUI và `_console.exe`).
  - Export templates `4.7.2.stable`: **Đã cài sẵn** tại `%APPDATA%\Godot\export_templates\4.7.2.stable\` (có `windows_release_x86_64.exe`, `windows_debug_x86_64.exe`, `windows_release_x86_64_console.exe`, v.v.).
  - `godot/export_presets.cfg`: **Đã cấu hình** preset `"Windows Desktop"` (`x86_64`, `binary_format/embed_pck=true`, `debug/export_console_wrapper=1`, `export_path="../builds/HellGate.exe"`).
  - Kết quả export release GĐ3: **Thành công** (exit code `0`), tạo `D:\Job\web-factory\projects\Hell_Gate\builds\HellGate.exe` (`115,374,080` bytes), smoke test `HellGate.exe --headless --quit-after 30` thoát sạch với exit code `0`.
- **Lệnh xuất `.exe` chính xác tại `D:\Job\web-factory\projects\Hell_Gate\godot\`:**
  ```powershell
  New-Item -ItemType Directory -Force -Path "D:\Job\web-factory\projects\Hell_Gate\builds" | Out-Null
  & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --export-release "Windows Desktop" "D:\Job\web-factory\projects\Hell_Gate\builds\HellGate.exe"
  ```
  - Lưu ý: Thư mục `builds/` và `*.exe` đã nằm trong `.gitignore`.

### 4. Trạng thái Git repo riêng & Mốc Tag
- Đã khởi tạo Git repo riêng tại `D:\Job\web-factory\projects\Hell_Gate\.git` (remote `origin`: `https://github.com/huudong2005/Hell-Gate.git`).
- **Các mốc Tag:**
  - `gd1`: commit `b424adb` (*GĐ1: Vertical Slice Biome 1 Ngục Tối*).
  - `gd2`: commit `18d1a10` (*GĐ2 Close-out: sửa camera/HUD, QA PASS*).
  - `gd3`: commit close-out GĐ3 trên nhánh `main`.
- **Tài liệu nghiệm thu:** [docs/QA-REPORT-GD2.md](file:///D:/Job/web-factory/projects/Hell_Gate/docs/QA-REPORT-GD2.md) (`docs/screenshots/gd2/`) & [docs/QA-REPORT-GD3.md](file:///D:/Job/web-factory/projects/Hell_Gate/docs/QA-REPORT-GD3.md) (`docs/screenshots/gd3/`).
- Đã tạo `.gitignore` ở gốc dự án bỏ qua `godot/.godot/`, `godot/android/`, `tools/pixelfx/node_modules/`, `tools/pixelfx/records/`, `builds/`, `godot/builds/`, `*.exe`, `*.pck`, `.env`, `.env.*`, `*.tmp`, `*.log` (không commit secret).
- Lưu ý trên Windows: nếu Git báo `dubious ownership` do thư mục thuộc `BUILTIN/Administrators`, chạy một lần `git config --global --add safe.directory D:/Job/web-factory/projects/Hell_Gate`. Lưu ý thêm `tools/pixelfx/.git/` vẫn tồn tại từ bản clone gốc.
