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

## Trạng thái hiện tại — GĐ2 Hoàn thành (Close-out)

- **Giai đoạn hoàn thành:** **GĐ2: Lõi Roguelike** *(sau mốc GĐ1 tag `gd1` tại commit `b424adb`)*.
- **Nội dung đã triển khai & nghiệm thu:**
  - **2 Biome chơi trọn vẹn:** `Biome1.tscn` (procedural layout từ `MapGenerator` + `BiomeLevelBuilder`, cửa Rune, phòng bí mật `SecretWall`) và `Biome2.tscn` (*Hầm Mộ Tro Tàn* với `Crypt Spearman`, `Lantern Wraith`, `Cursed Bell-Bearer`, Elite *Thẩm Phán Tro Tàn* và `VictoryScreen`).
  - **Boss cuối Biome 1 (*Đại Cai Ngục Malakor*):** đủ 3 pha (`PHA I/II/III`), `BossBarBox` vạch `65%`/`30%`, dập 2 Đài Lửa đấu trường, mở `ExitGate`.
  - **Hệ thống Roguelike & Meta:** `Cells`, `ShopOverlay` (5 món), Blueprint #1 (*Đại Kiếm Lửa Ngục*, phím `5`), 3 Mutation (`ember_heart`, `blood_ignite`, `shadow_step`, tối đa `3/3` slot), `SaveManager` (`user://hell_gate_save.json`), `PauseMenu` (`Esc`) & `SettingsMenu` (Audio Bus `Master` / `SFX`).
  - **Các lỗi đã sửa & xác minh trước khi đóng GĐ2:** sửa bug camera chuyển phòng sau Shop/Mutation (`BUG-CAMERA-GD2` tại `biome1_controller.gd`, `biome_level_builder.gd`, `player.gd`) và sửa `BUG-GD2-01` / `BUG-GD2-02` tại `hud.gd`.
  - **Nghiệm thu QA:** **ĐẠT (PASS)** — **`823/823` assertions** qua 7 bộ test CLI + **`23/23` GUI checks** + `10/10` ảnh chụp thật mới (`docs/screenshots/gd2/`). Chi tiết xem [QA-REPORT-GD2.md](file:///D:/Job/web-factory/projects/Hell_Gate/docs/QA-REPORT-GD2.md).

## Trạng thái đối chiếu `project.godot` hiện tại

Kiểm tra thực tế tại `godot/project.godot` — **đã đồng bộ đầy đủ với spec GĐ2**:
- **Ứng dụng & Renderer:** `config/name="Hell Gate"`, `run/main_scene="res://scenes/MainMenu.tscn"`, `config/features=PackedStringArray("4.7", "GL Compatibility")`, `renderer/rendering_method="gl_compatibility"`, `renderer/rendering_method.mobile="gl_compatibility"`, `rendering_device/driver.windows="d3d12"`.
- **Autoload (3 singletons GĐ2):** `GameData="*res://scripts/run/game_data.gd"`, `SaveManager="*res://scripts/save/save_manager.gd"`, `RunManager="*res://scripts/run/run_manager.gd"`.
- **Audio Bus:** `res://default_bus_layout.tres` (`Master`, `SFX`).
- **Hiển thị pixel-art:** `window/size/viewport_width=480`, `window/size/viewport_height=270`, `window/size/window_width_override=1440`, `window/size/window_height_override=810` (3x integer preview), `window/stretch/mode="viewport"`, `textures/canvas_textures/default_texture_filter=0` (`Nearest`).
- **InputMap (14 actions):**
  - **GĐ0 (5 actions):** `move_left`, `move_right`, `jump`, `dodge`, `attack`.
  - **GĐ1 (6 actions):** `weapon_1` (`1`), `weapon_2` (`2`), `weapon_3` (`3`), `weapon_4` (`4`), `weapon_next` (`Q` / `Tab`), `interact` (`E`).
  - **GĐ2 (3 actions):** `weapon_5` (`5`), `weapon_prev` (`R`), `pause` (`Esc`).

## Lệnh mở, Test & Build Windows (GĐ2)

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
  - `Biome1.tscn` / `Biome2.tscn`:
    ```powershell
    & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe" --path "D:\Job\web-factory\projects\Hell_Gate\godot" res://scenes/Biome1.tscn
    & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe" --path "D:\Job\web-factory\projects\Hell_Gate\godot" res://scenes/Biome2.tscn
    ```
  - `MainTest.tscn` / `test_lighting.tscn` (scene test GĐ0):
    ```powershell
    & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe" --path "D:\Job\web-factory\projects\Hell_Gate\godot" res://scenes/MainTest.tscn
    & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe" --path "D:\Job\web-factory\projects\Hell_Gate\godot" res://scenes/test_lighting.tscn
    ```
- Smoke test headless (đã kiểm chứng exit code `0` với `--quit-after 30`):
  - `MainMenu.tscn`, `Biome1.tscn`, `Biome2.tscn`:
    ```powershell
    & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --quit-after 30 res://scenes/MainMenu.tscn
    & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --quit-after 30 res://scenes/Biome1.tscn
    & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --quit-after 30 res://scenes/Biome2.tscn
    ```
- Chạy 7 bộ unit test GĐ0 + GĐ1 + GĐ2 (tổng **`823/823` assertions PASS**, exit code `0` theo [QA-REPORT-GD2.md](file:///D:/Job/web-factory/projects/Hell_Gate/docs/QA-REPORT-GD2.md)):
  - **GĐ0 + GĐ1 (`323/323`):**
    - `test_seams.gd` (`74/74 assertions`)
    - `test_gd1_seams.gd` (`117/117 assertions`)
    - `test_gd1_frontend.gd` (`80/80 assertions`)
    - `test_gd1_gameplay.gd` (`52/52 assertions`)
  - **GĐ2 (`500/500`):**
    - `test_gd2_backend.gd` (`173/173 assertions`)
    - `test_gd2_frontend.gd` (`163/163 assertions`)
    - `test_gd2_gameplay.gd` (`164/164 assertions`)
  ```powershell
  & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --script res://scripts/tests/test_seams.gd
  & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --script res://scripts/tests/test_gd1_seams.gd
  & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --script res://scripts/tests/test_gd1_frontend.gd
  & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --script res://scripts/tests/test_gd1_gameplay.gd
  & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --script res://scripts/tests/test_gd2_backend.gd
  & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --script res://scripts/tests/test_gd2_frontend.gd
  & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --script res://scripts/tests/test_gd2_gameplay.gd
  ```

### 3. Build Windows (GĐ2)
- **Trạng thái thực tế trên máy dev:**
  - Binary Godot: `4.7.2.stable.official.ed1daf0bf` (đã xác minh cả bản GUI và `_console.exe`).
  - Export templates `4.7.2.stable`: **Đã cài sẵn** tại `%APPDATA%\Godot\export_templates\4.7.2.stable\` (có `windows_release_x86_64.exe`, `windows_debug_x86_64.exe`, `windows_release_x86_64_console.exe`, v.v.).
  - `godot/export_presets.cfg`: **Đã cấu hình** preset `"Windows Desktop"` (`x86_64`, `binary_format/embed_pck=true`, `debug/export_console_wrapper=1`, `export_path="../builds/HellGate.exe"`).
  - Kết quả export release GĐ2: **Thành công** (exit code `0`), tạo `D:\Job\web-factory\projects\Hell_Gate\builds\HellGate.exe` (`112,949,304` bytes), smoke test `--headless --quit-after 30` thoát sạch với exit code `0`.
- **Lệnh xuất `.exe` chính xác tại `D:\Job\web-factory\projects\Hell_Gate\godot\`:**
  ```powershell
  New-Item -ItemType Directory -Force -Path "D:\Job\web-factory\projects\Hell_Gate\builds" | Out-Null
  & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --export-release "Windows Desktop" "D:\Job\web-factory\projects\Hell_Gate\builds\HellGate.exe"
  ```
  - Lưu ý: Thư mục `builds/` và `*.exe` đã nằm trong `.gitignore`.

### 4. Trạng thái Git repo riêng & Mốc Tag
- Đã khởi tạo Git repo riêng tại `D:\Job\web-factory\projects\Hell_Gate\.git` (remote `origin`: `https://github.com/huudong2005/Hell-Gate.git`).
- **Mốc Tag GĐ1:** tag `gd1` trỏ tới commit `b424adb` (*GĐ1: Vertical Slice Biome 1 Ngục Tối*).
- **Tài liệu nghiệm thu GĐ2:** [docs/QA-REPORT-GD2.md](file:///D:/Job/web-factory/projects/Hell_Gate/docs/QA-REPORT-GD2.md) & ảnh chụp GUI thật tại `docs/screenshots/gd2/`.
- Đã tạo `.gitignore` ở gốc dự án bỏ qua `godot/.godot/`, `godot/android/`, `tools/pixelfx/node_modules/`, `tools/pixelfx/records/`, `builds/`, `godot/builds/`, `*.exe`, `*.pck`, `.env`, `.env.*`, `*.tmp`, `*.log` (không commit secret).
- Lưu ý trên Windows: nếu Git báo `dubious ownership` do thư mục thuộc `BUILTIN/Administrators`, chạy một lần `git config --global --add safe.directory D:/Job/web-factory/projects/Hell_Gate`. Lưu ý thêm `tools/pixelfx/.git/` vẫn tồn tại từ bản clone gốc.
