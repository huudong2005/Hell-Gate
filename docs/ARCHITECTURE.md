# ARCHITECTURE — Hell Gate (GĐ0)

> Tài liệu này chỉ mô tả cấu trúc có thật trong repo và thiết kế tối thiểu cho **GĐ0 (Vertical Technical Test)**. Không thiết kế trước tính năng GĐ1/GĐ2 (quái, shop, save, inventory, map generator, boss, combo 3 nhát, vũ khí tầm xa).

---

## 1. Cấu trúc thư mục thực tế trong repo

```text
Hell_Gate/
├── GEMINI.md                              # Luật chung Web Factory
├── docs/
│   ├── Hell-Gate-BRIEF.md                 # Bản gốc mẫu brief
│   ├── Hell-Gate-Game-Plan.md             # Kế hoạch tổng thể GĐ0 -> GĐ4
│   ├── BRIEF.md                           # Brief đã chuẩn hóa [CHƯA QUYẾT] cho GĐ0
│   ├── PROJECT.md                         # Tech stack & cấu hình Godot 4.7.2
│   ├── GAME-DESIGN.md                     # Tóm tắt GĐ0 + khung cho designer/backend + scope GĐ1-GĐ2
│   ├── ARCHITECTURE.md                    # Tài liệu này
│   └── ROADMAP.md                         # Lộ trình GĐ0 -> GĐ4 & phân công GĐ1
├── skills/
│   └── engineering.md                     # Quy trình kỹ thuật (grill, spec->tickets, seam, TDD)
├── tools/
│   └── pixelfx/                           # Thư viện VFX MIT (v0.3.1, xuất sprite sheet PNG + JSON)
│       ├── package.json
│       ├── README.md
│       ├── src/                           # Nguồn hiệu ứng (core + fx)
│       └── tools/                         # Script render/check/act/sheets (.mjs)
└── godot/                                 # Thư mục gốc project Godot (đã chuẩn hóa từ hell-gate/godot/hell-gate/)
    ├── .gitignore
    ├── project.godot
    ├── icon.svg
    ├── scenes/                            # MainTest.tscn, Player.tscn, test_lighting.tscn
    ├── scripts/                           # State machine, controller, fx helper, tests/
    ├── art/                               # Tileset, sprite nhân vật, light texture
    ├── audio/                             # Âm thanh placeholder nếu có
    └── fx/                                # PNG + JSON xuất từ tools/pixelfx
```

---

## 2. Sơ đồ hệ thống GĐ0

```text
[MainTest.tscn (Node2D)]
 ├── ParallaxBackground (2 lớp nền xa/gần nhà tù)
 │    ├── ParallaxLayer_Far   -> Sprite2D
 │    └── ParallaxLayer_Mid   -> Sprite2D
 ├── TileMapLayer (cấu trúc đá nhà tù + va chạm vật lý Layer 1)
 ├── Lighting (Node2D)
 │    ├── CanvasModulate (tông tối nền)
 │    ├── TorchLight (PointLight2D - ánh sáng đuốc ấm)
 │    ├── GodRayLight (PointLight2D - tia sáng xiên qua chấn song)
 │    └── LightOccluder2D (chấn song / cột đá đổ bóng)
 ├── Player (instance của Player.tscn : CharacterBody2D)
 │    ├── CollisionShape2D
 │    ├── AnimatedSprite2D (hoạt ảnh nhân vật)
 │    ├── SlashFxSprite (AnimatedSprite2D / helper phát sprite sheet pixelfx)
 │    ├── StateMachine / Pure Logic Module (RefCounted / static rules)
 │    └── Camera2D (camera theo nhân vật + rung màn hình cục bộ khi chém/test)
 └── FxTestAnchor (tuỳ chọn: Node phát 1 hiệu ứng môi trường pixelfx, vd lửa đuốc)
```

---

## 3. Kiến trúc Scene & Script cho GĐ0

### 3.1. `MainTest.tscn`
- Root `Node2D` đóng vai trò sandbox dọc kiểm chứng 3 điểm của GĐ0:
  1. Di chuyển nhân vật trên địa hình thật (`TileMapLayer` có collision sàn, tường, bục nhảy cao để test nhảy đôi).
  2. Ánh sáng 2D trong nhà tù (`CanvasModulate` + `PointLight2D` đuốc + `PointLight2D` god ray + `LightOccluder2D`).
  3. Hiển thị hiệu ứng xuất từ `tools/pixelfx/` (`fx/`).

### 3.2. `Player.tscn` (kế thừa `CharacterBody2D`)
- Chỉ xử lý di chuyển & 1 đòn chém đơn ở GĐ0:
  - Input actions chuẩn hóa trong `InputMap` (tránh kiểm tra phím cứng rải rác): `move_left`, `move_right`, `jump`, `dodge`, `attack`.
  - Quản lý `facing` (`-1` / `+1`), `air_jumps_remaining` (reset khi `is_on_floor()`, mặc định `1` để nhảy đôi), `dodge_cooldown_timer`, `state_timer`.
  - Áp dụng trọng lực, gia tốc ngang, tốc độ nhảy, vận tốc lăn né, và timing của đòn chém 1 nhát (`windup` → `active/hit` → `recovery`).

### 3.3. State Machine của Player (6 trạng thái GĐ0)

```text
           move != 0
  [IDLE] <===========> [RUN]
    |  ^                 |  ^
    |  | on_floor        |  | on_floor
    v  |                 v  |
  [JUMP] -------------> [FALL]
    ^                      |
    |   double jump        | (air_jumps_remaining > 0)
    +----------------------+

  Từ IDLE / RUN / JUMP / FALL:
    - nhấn dodge (khi hết cooldown) -> [DODGE] --(hết duration)--> IDLE/RUN/FALL
    - nhấn attack (theo rule cho phép) -> [ATTACK] --(hết windup+active+recovery)--> IDLE/RUN/FALL
```

| State | Ý nghĩa ở GĐ0 | Điều kiện vào | Điều kiện thoát |
|---|---|---|---|
| `IDLE` | Đứng yên trên sàn | `is_on_floor()` và `abs(input_x) == 0` | Nhập di chuyển, nhảy, rơi khỏi mép, dodge, attack |
| `RUN` | Chạy ngang trên sàn | `is_on_floor()` và `abs(input_x) > 0` | Ngừng nhập hướng, nhảy, rơi khỏi mép, dodge, attack |
| `JUMP` | Đang bay lên (`velocity.y < 0`) | Nhấn `jump` từ sàn hoặc nhảy đôi trên không | `velocity.y >= 0` → `FALL`, hoặc dodge/attack |
| `FALL` | Đang rơi (`velocity.y >= 0` & `!is_on_floor()`) | Hết lực nhảy hoặc bước ra khỏi mép | `is_on_floor()` → `IDLE`/`RUN`, nhảy đôi → `JUMP`, dodge, attack |
| `DODGE` | Lăn né theo hướng `facing` | Nhấn `dodge` & cooldown `<= 0` | Hết `dodge_duration` → `IDLE`/`RUN`/`FALL` |
| `ATTACK` | Chém **1 nhát** (3 pha timing: `windup`, `active`, `recovery`) | Nhấn `attack` (từ trạng thái không phải `DODGE`/`ATTACK`) | Hết tổng thời gian đòn đánh → `IDLE`/`RUN`/`FALL` |

> **Lưu ý GĐ0 vs GĐ1:** GĐ0 chỉ làm `ATTACK` 1 nhát. Combo 3 nhát và vũ khí tầm xa thuộc GĐ1, không đưa vào state machine GĐ0.

### 3.4. Môi trường & Ánh sáng (`ParallaxBackground`, `TileMapLayer`, `Lighting`)
- **`ParallaxBackground` (2 lớp ở GĐ0):**
  - Lớp 1 (`scroll_scale` thấp, vd `0.2`): vòm đá / cửa sổ xa.
  - Lớp 2 (`scroll_scale` trung bình, vd `0.5`): cột/tường kiến trúc giữa.
  - *(GĐ1 mới mở rộng lên 3 lớp theo `Hell-Gate-Game-Plan.md`.)*
- **`TileMapLayer`:** dùng `TileMapLayer` (chuẩn Godot 4.3+ / 4.7.2, không dùng `TileMap` cũ) cho lớp sàn/tường nhà tù có Physics Layer.
- **`Lighting`:**
  - `CanvasModulate`: kéo độ sáng môi trường xuống tông xanh lạnh tối.
  - `PointLight2D` (Đuốc): ánh sáng ấm cam, có thể dao động cường độ/tọa độ nhẹ theo thời gian (flicker).
  - `PointLight2D` (God ray): texture tia sáng xiên + `LightOccluder2D` đặt tại thanh chấn song / mép tường để tạo bóng đổ thực.

### 3.5. Helper phát Sprite Sheet `pixelfx`
- `tools/pixelfx/tools/render.mjs <effect> --sheet` xuất 2 file:
  - `<effect>.png`: sprite sheet dạng lưới.
  - `<effect>.json`: metadata kiểu Aseprite chứa `frames` (rect, duration) và `meta.pixelfx` (`fps`, `loop`, `columns`, `pivot`, và tùy chọn `act` gồm `windup`, `recovery`, `hits`, `poses`).
- Trong Godot (`godot/scripts/`), viết 1 helper thuần + loader:
  - **Parser / Spec pure helper:** nhận `Dictionary` đã parse từ JSON của `pixelfx`, trích xuất `SpriteFrames` spec (`fps`, `loop`, `frame_rects`, `durations`, `pivot`, `act` timing).
  - **Adapter Godot:** tạo `SpriteFrames` / `AtlasTexture` từ `Texture2D` + data đã parse để gán cho `AnimatedSprite2D` và căn `offset` theo `pivot`.

---

## 4. Định nghĩa Seam & Nguyên tắc kiểm thử (theo `skills/engineering.md`)

Để tuân thủ nguyên tắc **TDD tại seam** và tách logic khỏi side-effect của engine:

### Seam 1 — `PlayerLocomotion & StateMachine` (Pure Logic ↔ `CharacterBody2D` Adapter)
- **Bên thuần (test được độc lập không cần scene tree / physics step phức tạp):**
  - Đầu vào: `PlayerInputSnapshot` (`move_x`, `jump_just_pressed`, `dodge_just_pressed`, `attack_just_pressed`), `PhysicsSensors` (`is_on_floor`, `velocity`), `PlayerStateSnapshot` (`state`, `facing`, `air_jumps_left`, `state_elapsed`, `dodge_cooldown`), `dt`, và `MovementConfig` / `AttackTiming` constants.
  - Đầu ra: `PlayerStepResult` (`next_state`, `next_velocity`, `next_facing`, `next_air_jumps_left`, `next_state_elapsed`, `next_dodge_cooldown`, `phase` của attack, `events` như `jumped`, `double_jumped`, `dodged`, `attack_started`, `attack_hit_frame`).
- **Adapter (`Player.gd` gắn trên `CharacterBody2D`):**
  - Đọc `Input`, đọc `is_on_floor()` & `velocity`, gọi hàm pure step, gán `velocity`, gọi `move_and_slide()`, phát animation/FX theo `events`.
- **Lợi ích:** Toàn bộ chuyển trạng thái (`IDLE/RUN/JUMP/FALL/DODGE/ATTACK`), giới hạn nhảy đôi, hướng lăn né, và timing `windup/hit/recovery` kiểm thử xác định được bằng unit test GDScript (hoặc headless Godot script) mà không phụ thuộc render hay input giả lập UI.

### Seam 2 — `PixelfxMetadataParser` (JSON Data ↔ `SpriteFrames` / `AnimatedSprite2D` Adapter)
- **Bên thuần:** nhận dữ liệu JSON (`Dictionary` đã parse), kiểm tra schema tối thiểu (`frames`, `meta.pixelfx`), trả về dữ liệu chuẩn hóa (`frame_rects`, `fps`, `loop`, `pivot`, `act_timings`) hoặc lỗi rõ ràng nếu thiếu trường.
- **Adapter:** nạp PNG từ `res://fx/...` và dựng `SpriteFrames` / `AtlasTexture` cho `AnimatedSprite2D`.

### Seam 3 — `CombatTimingData` (Dữ liệu thuần từ `pixelfx` ↔ `Player` & `Camera2D`)
- Timing `windup`, `hit_stop` (`freeze`), `recovery`, `shake` được khai báo như **dữ liệu thuần** (Resource / Dictionary / constants) trích từ `tools/pixelfx/`, không trộn công thức thời gian vào code animation player.

### Ràng buộc kiến trúc bắt buộc
1. **Không hard-code đường dẫn máy cá nhân:** Mọi tài nguyên trong GDScript chỉ dùng đường dẫn tương đối `res://...` (tuyệt đối không xuất hiện `D:\Job\...` hay đường dẫn user trong `godot/`).
2. **Không thêm tính năng GĐ1/GĐ2 trong GĐ0:** Chưa tạo hệ thống quái, hitbox gây sát thương lên enemy, HUD/UI phức tạp, save/load, inventory, shop, map generator hay boss.
3. **Đồng bộ `project.godot`:** Trước khi QA nghiệm thu GĐ0, phải chỉnh `project.godot` khớp `480x270`, `viewport`, `keep`, texture filter `Nearest` (xem `docs/PROJECT.md`).

---

## 5. Danh sách việc cần làm cho GĐ0 (Tickets frontier gợi ý cho Commander)

1. **Config Godot (`deploy` / `gameplay`):** Cập nhật `godot/project.godot` khớp `docs/PROJECT.md` (`480x270`, `viewport`, `keep`, `Nearest`).
2. **Art & Palette GĐ0 (`designer`):** Chốt palette nhà tù tối + điểm sáng nóng và tạo placeholder/tileset + nhân vật + texture đuốc/god ray tối thiểu trong `art/`, điền mục 2 của `docs/GAME-DESIGN.md`.
3. **Pixelfx Export & Timing (`backend`):** Chọn 1–2 hiệu ứng trong `tools/pixelfx/` (vd chém kiếm + lửa đuốc), xuất sprite sheet + JSON vào `fx/`, điền timing `act` vào mục 3 của `docs/GAME-DESIGN.md`, viết `PixelfxMetadataParser`.
4. **Player & MainTest (`gameplay`):** Hiện thực seam pure `PlayerStateMachine` + adapter `Player.tscn`, dựng `MainTest.tscn` (`ParallaxBackground` 2 lớp, `TileMapLayer`, `Lighting` gồm `CanvasModulate` + `PointLight2D` + `LightOccluder2D`, gắn FX `pixelfx`).
5. **Kiểm chứng & Build Windows (`qa` + `deploy`):** Chạy test tại seam, playtest thực tế trong Godot `4.7.2`, và `deploy` xác nhận lệnh mở/build Windows vào `docs/PROJECT.md`.
