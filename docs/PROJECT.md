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

## Trạng thái hiện tại — GĐ5 Hoàn thành (Close-out Headless)

- **Giai đoạn hoàn thành:** **GĐ5 — Thiết kế lại theo Blasphemous (1 Kiếm + Kỹ năng)** *(tiếp sau mốc GĐ1 `gd1` tại `b424adb`, GĐ2 `gd2` tại `18d1a10`, GĐ3 `gd3` tại `4bb1b2e` / `2686b12`, và GĐ4 `gd4` tại `8583471` / `eb5eed0`)*.
- **Nội dung GĐ5 đã triển khai & nghiệm thu (`docs/GAME-DESIGN.md §25`):**
  - **1 vũ khí duy nhất — *Kiếm Gác Ngục* (`warden_blade`):** combo 6 đòn (`[14, 15, 17, 19, 22, 28]`), xóa hoàn toàn đa vũ khí (`blackbone_crossbow`, `twin_shadowfangs`, `executioner_cleaver`, `hellfire_greatsword`), xóa Blueprint & phím chuyển vũ khí `1–5` / `Q` / `R` / `Tab`.
  - **Hệ thống Kỹ năng, Fervour, Prayers, Beads, Hearts & Bình Huyết Lộ:**
    - **4 nhánh Kỹ năng Kiếm × 2 tầng (`8` kỹ năng):** `charged_slash`, `plunge_attack`, `dash_strike`, `blood_projectile` (T1 `40 Cells`, T2 `80 Cells`; yêu cầu T1 trước khi mở T2).
    - **Fervour (Nhiệt Huyết):** `max 100`, `+8` mỗi hit (`cap 16`/nhát), `+25` mỗi Execution; dùng cho `Blood Projectile` (`20` Fervour) và `Prayers`.
    - **3 Prayers (Lời Cầu Nguyện):** `prayer_light_pillar` (`120 Cells` / `50 Fervour`), `prayer_twin_lightning` (`150 Cells` / `60 Fervour`), `prayer_aegis` (`180 Cells` / `80 Fervour`, bất tử `3.0 s`); chỉ đeo `1` Prayer tại `equipped_prayer`.
    - **8 Rosary Beads (Hạt Chuỗi Kinh — thay Mutations cũ):** tối đa `4` ô đeo (`bead_damage`, `bead_max_hp`, `bead_fervour`, `bead_cells`, `bead_fire_res`, `bead_dark_res`, `bead_speed`, `bead_exec_heal`).
    - **3 Sword Hearts (Tim Kiếm):** tối đa `1` ô (`heart_hellfire`, `heart_blood`, `heart_stone`), mỗi tim có buff kèm phạt.
    - **Bình Huyết Lộ (Bile Flasks):** khởi đầu `2` bình (tối đa `4`), hồi `+30 HP`/bình (`[F]`/`[H]`), tự động nạp đầy tại Đài Lửa (`[E]`), `+1` bình tối đa hiếm từ Shop/Boss.
  - **Parry / Riposte / Execution & Di chuyển kiểu Blasphemous:**
    - **Parry (`K` / Chuột phải RMB):** cửa sổ `0.22 s`, chặn `100%` sát thương cận chiến → **Riposte** làm quái choáng nhấp nháy đỏ (`2.5 s`) → **Execution** (`J`/LMB ở tầm gần) kết liễu tức thì quái thường / burst Elite & Boss kèm `+25 Fervour` + `+30%` Cells.
    - **Di chuyển nặng/chắc (`player_state_machine.gd`, `player.gd`):** giữ double-jump (`air_jumps_max = 1`), trượt thấp (`slide`, thu collider & hurtbox còn `14×16 px`), bám mép (`ledge_grab`), leo tường đánh dấu (`wall_climb` trên `climbable_walls`).
  - **Moveset Hiệp sĩ, Art Bible GĐ6 & Copy Gothic:**
    - Bổ sung **8 sheet moveset mới** (`charge`, `execution`, `ledge_grab`, `parry`, `plunge`, `prayer_cast`, `slide`, `wall_climb`) nâng tổng `godot/art/knight/` lên **`25` PNG / `33` animation keys** trong `knight_red_cape.json` (sạch alpha nhị phân, không đèn lồng vẽ trùng).
    - **Art Bible Blasphemous cho GĐ6:** [docs/DESIGN.md §12](file:///D:/Job/web-factory/projects/Hell_Gate/docs/DESIGN.md#L406) và [docs/GAME-DESIGN.md §25.11](file:///D:/Job/web-factory/projects/Hell_Gate/docs/GAME-DESIGN.md#L1258) (palette trầm đá vôi/gỉ sắt/đất son/đỏ khô/vàng máu, 6 motif Gothic, giữ bản sắc Hiệp sĩ Áo choàng đỏ không mũ *capirote*).
    - **Copy Gothic GĐ5:** [docs/COPY-GD5.md](file:///D:/Job/web-factory/projects/Hell_Gate/docs/COPY-GD5.md).
  - **Art pass moveset hiệp sĩ (xử lý sheet gốc, chưa vẽ lại tay):**
    - `tools/knight_sheet/extract_knight_sheet.py` tách lại **14 sheet có khung trong sheet gốc** (`idle`, `walk`, `run`, `jump`, `fall`, `dash`, `combo1`–`combo3`, `air_attack`, `hurt`, `die`, `interact`, `injured_recover`) từ `godot/art/knight_red_cape.png`: ngưỡng alpha `>=128` (bỏ sương/hào quang), loại nhãn chữ, loại vầng chém lavender & khói tím, thu nhỏ bằng trung bình diện tích rồi ép alpha `0/255`, giữ tỉ lệ nhân vật cũ (~`0.43`), căn **gót chân → `y=59`**, thân → `x=52`.
    - `walk` đổi `6 → 7` frame (`fps 10 → 12`), `run` đổi `8 → 5` frame (`fps 12 → 8`) vì sheet gốc chỉ có `7`/`5` frame thật (bản cũ lặp `4` frame ×2). `idle` giữ `8` frame bằng ping-pong `5` frame gốc. Tổng `124` frame / `25` PNG / `33` animation keys.
    - Hạ `1px` các sheet `charge`, `execution`, `parry`, `prayer_cast`, `slide` (chân từ `y=60` → `59`) cho cùng đường đất. Các sheet không có trong sheet gốc (`combo4`–`combo6`, `plunge`, `charge`, `execution`, `parry`, `slide`, `ledge_grab`, `wall_climb`, `prayer_cast`) **giữ nguyên nét vẽ**, chờ designer vẽ lại tay.
    - `tools/knight_sheet/qa_knight_sheets.py` kiểm tra `25` PNG: đúng `104×64`, alpha chỉ `0/255`, đủ frame theo JSON, không frame rỗng. Test headless Godot `4.7.2`: **`2,187/2,187` assertions PASS** (`15/15` bộ), không regression.
    - **Còn tồn đọng cho designer:** `dash` (khói tím còn sót), `combo2` frame 3 (vệt chém mỏng bị cắt), vòng chạy `run`, `combo6`, `plunge`, `parry`; `combo4`–`combo6` và một số sheet cũ còn vệt sáng cam vẽ sẵn trong frame.
  - **Save Migration v3 (`save_data_codec.gd`):** nâng `SAVE_VERSION = 3`, hoàn `+60 Cells` (hoặc phần `contributed_cells`) cho blueprint cũ, xóa trắng `unlocked_blueprints`/`unlocked_mutations`, tương thích ngược load save v1/v2 không crash.
  - **UI mới:** `HUD` (thanh Fervour, ô Prayer `[U]`, ô Heart, Bình Huyết Lộ `[F]`, `4` ô Beads, duy nhất `1` ô kiếm), `ShopOverlay` (5 tab, `0` vũ khí), `MutationOverlay` (*Chuỗi Kinh Cầu Nguyện*, chọn 3 hạt, giới hạn 4 ô).
- **Kết quả QA GĐ5 ([QA-REPORT-GD5.md](file:///D:/Job/web-factory/projects/Hell_Gate/docs/QA-REPORT-GD5.md)):** **PASS KIỂM TRA HEADLESS** — bản đầu GĐ5 **`2,187/2,187` assertions PASS** qua **15/15 bộ test** (`1,756/1,756` qua 12 bộ GĐ0–GĐ4 + **`431/431`** qua 3 bộ GĐ5); sau **GĐ5 Moveset Fix** đạt **`2,264/2,264` assertions PASS** (15/15 bộ test), **`4/4` smoke test scene** (`MainMenu`, `Biome1`, `Biome2`, `Biome3`) exit `0`, **`0` lỗi chặn** (chờ anh Đông playtest GUI thật trên máy).

### GĐ5 Moveset Fix (§25.12 & Đèn Lồng) — Hoàn thành & QA PASS

- **Trượt chỉ dưới đất (`DODGE` / `SLIDE`):**
  - `DODGE`/`SLIDE` **CHỈ hoạt động dưới đất** (`is_on_floor == true` cho cả đường vào thường và `dodge-cancel` từ tấn công); bấm `dodge` trên không không làm gì cả (không ép `vy = 0`, không đổi `vx`/`vy`, không tiêu `dodge_cooldown` hay `invuln_timer`); trượt qua mép nền thoát ngay sang `FALL` rơi tự nhiên (`vy > 0`).
- **Vật lý Blasphemous nặng/chắc (`docs/GAME-DESIGN.md §25.12`, `player_state_machine.gd`):**
  - `max_run_speed = 118`, `ground_accel = 1200`, `ground_decel = 1600`, `gravity_up = 1020`, `gravity_fall = 1550`, `jump = -318`, `double_jump = -286`, `dodge = 265 / 0.30s (0.06s recovery) / 0.22s iframes`, `coyote_time = 0.10s`.
- **Bám mép & Leo tường (`player.gd`, `knight_red_cape.json`):**
  - Bám mép (`ledge_hang` / `ledge_climb`): chỉ leo khi bấm `move_up`, bấm `move_down` buông rơi, bấm `jump` grab-cancel bật nhảy.
  - Leo tường đánh dấu (`climbable_walls`): đạp tường nhảy cao hơn (`-342`), bị đánh thoát bám tường và không cấm leo tiếp.
  - Bổ sung 3 animation keys (`ledge_hang`, `ledge_climb`, `wall_jump`) → tổng **`36` keys** trong `godot/art/knight/knight_red_cape.json` (cùng `ledge_grab.png` 4f và `wall_climb.png` 5f sạch alpha).
- **Ánh sáng & Đèn lồng (`Player.tscn`, `player.gd`, `torch_flicker.gd`):**
  - Xóa hẳn node `LanternSprite` trong `Player.tscn` & `player.gd` và xóa `godot/art/player_lantern_prop.png` (+ `.import`); giữ nguyên `TorchLight` (`PointLight2D`) + `EyeGlowLight` + `torch_flicker.gd` theo `torch_tier`.
- **Kết quả QA mới nhất ([QA-REPORT-GD5.md §5](file:///D:/Job/web-factory/projects/Hell_Gate/docs/QA-REPORT-GD5.md#L83)):** **`2,264/2,264` assertions PASS** qua **15/15 bộ test** (gồm `test_gd4_atmosphere.gd` **`364/364`** và `test_gd5_gameplay.gd` **`186/186`**), **`4/4` smoke test scene** exit `0`, **`0` lỗi chặn**.

### Vẽ lại Moveset Hiệp sĩ Áo choàng đỏ + Air-Dash (§25.13) — Hoàn thành & QA PASS

- **Luật Dash mới (`docs/GAME-DESIGN.md §25.13`):**
  - Dưới đất bấm dash = trượt thấp (`DODGE` / `SLIDE`, giữ nguyên 100%).
  - Trên không bấm dash = lướt bay ngang (`AIR_DASH`, tư thế & animation riêng `air_dash`, tốc độ `265 px/s`, thời lượng `0.25 s`, giữ nguyên `vy` hiện tại không ép `vy=0` và không bay lên, tối đa `1` lần mỗi lần rời đất, chạm đất hồi lại).
- **Art Moveset (`godot/art/knight/`, `tools/knight_sheet/build_air_dash.py`):**
  - **Khôi phục 25 sheet cũ từ `f355b01`** (giữ nguyên tạo hình hiệp sĩ giáp tối + áo choàng đỏ gốc, không dùng bản vẽ lại ở `9ce2a74`).
  - **Vẽ lại riêng `godot/art/knight/air_dash.png` (`6` frame, `624×64`, `104×64`/frame, `24 fps` ≈ `0.25 s`)** theo mẫu Dash/Dodge (`docs/references/preview (10).webp`) qua script `tools/knight_sheet/build_air_dash.py` (tư thế bay ngang trên không, kiếm chĩa trước, áo choàng đỏ tung ra sau, chỉ frame 3 có vệt bóng tím rõ, `alpha` chỉ `0/255`, khác hẳn `slide.png`).
  - Cập nhật `godot/art/knight/knight_red_cape.json`: mục `air_dash` `frames: 6`, `fps: 24`, `loop: false` (tổng **`26` file PNG / `135` frame / `37` animation keys**).
- **Gameplay (`godot/scripts/player_state_machine.gd`, `godot/scripts/player.gd`):**
  - Thêm `State.AIR_DASH` (đặt cuối `enum State` sau `HURT` để giữ tương thích ngược), biến `air_dash_available`, nối animation `"air_dash"` (giữ collider đứng bình thường, không dùng `slide`).
- **Kết quả QA mới nhất:**
  - `python tools/knight_sheet/qa_knight_sheets.py`: **PASS** (`26` PNG, `135` frame, `37` JSON keys, `0` lỗi, `0` pixel bán trong suốt).
  - Test headless Godot `4.7.2`: **`2,291/2,291` assertions PASS** qua **15/15 bộ test** (gồm `test_gd5_gameplay.gd` `213/213` và `test_gd3_gameplay.gd` `309/309`), `0` lỗi regression.

### Tách hiệu ứng impact tím (`purple_impact`) cho `SlashFxSprite` — Hoàn thành & QA PASS

- **Tách hiệu ứng (`godot/art/fx/purple_impact.png`, `godot/art/fx/purple_impact.json`, `tools/knight_sheet/extract_purple_impact.py`):**
  - Tách trực tiếp 5 frame vòng cung chém trắng/tím & tàn năng lượng tím từ sheet gốc `godot/art/knight_red_cape.png` (`Combo 2 f2`, `Combo 1 f7`, `Combo 2 f3`, `Skill – Dark Leap f0`, `Effects #1`), không vẽ mới từ đầu, không lẫn pixel nhân vật hay chữ nhãn.
  - Kích thước `640×96` (`5` frame × `128×96`, pivot `[48, 52]`, `24 fps`, `loop: false`), `alpha` sạch tuyệt đối `0/255` (`0` pixel bán trong suốt, `0` pixel đỏ áo choàng, `0` chạm mép).
  - Tuyệt đối giữ nguyên toàn bộ `26` sheet trong `godot/art/knight/` (không sửa file nhân vật nào).
- **Nối vào `SlashFxSprite` (`godot/scripts/player.gd`):**
  - `_try_load_purple_impact_fx()` nạp `purple_impact.json` + `purple_impact.png` vào `SlashFxSprite` (`animation = "purple_impact"`), thay arc chém `sword-slash` cũ khi kiếm chém; giữ nguyên `_config.combat_timing` (`hit_stop = 0.14s`), hit-flash trên quái, `sword-combo` burst ở combo6, các hiệu ứng `pixelfx` khác và căn chỉnh theo lưỡi kiếm.
- **Kết quả QA:**
  - Pixel/JSON **PASS** (`5` frame × `128×96`, `alpha` chỉ `0/255`, `0` pixel nhân vật); kiểm tra runtime `Player.tscn` xác nhận `SlashFxSprite` nạp `"purple_impact"` (`5` frame, `24 fps`).
  - Test headless Godot `4.7.2`: **`2,291/2,291` assertions PASS** qua **15/15 bộ test**, `0` regression.

### Tích hợp 8 sheet hiệp sĩ do Đông vẽ lại (`knight_tam.zip`) — Hoàn thành & QA PASS

- **8 sheet thay bản GĐ5 cũ (`godot/art/knight/`):** `slide.png` (6f), `plunge.png` (4f), `parry.png` (4f), `execution.png` (6f), `charge.png` (4f), `ledge_grab.png` (4f), `wall_climb.png` (5f gồm `wall_jump`), `prayer_cast.png` (4f) — bản do anh Đông vẽ lại khớp phong cách hiệp sĩ gốc (giáp thép tối có chi tiết, áo choàng đỏ có shading).
- **Giữ nguyên 100%:** `17` sheet cũ còn lại, `air_dash.png`, `godot/art/knight/knight_red_cape.json` và toàn bộ code gameplay (`player.gd` / `player_state_machine.gd`).
- **Kết quả QA:**
  - `python tools/knight_sheet/qa_knight_sheets.py`: **PASS** (`26` PNG, `135` frame, `0` lỗi, `0` cảnh báo trên cả 8 sheet mới, `alpha` chỉ `0/255`, `104×64`/frame, khớp JSON).
  - Kiểm tra thị giác 8 sheet mới + `air_dash.png`: khớp phong cách gốc, `slide` khác rõ `air_dash`, đọc rõ từng động tác.
  - Test headless Godot `4.7.2`: **`2,291/2,291` assertions PASS** qua **15/15 bộ test**, `0` regression.
- **Ghi chú follow-up FX (không vẽ dính vào sheet):** `parry`/`charge` cần thêm FX lóe sáng vàng / tụ lực cam từ code để phân biệt tức thì; `prayer_cast` cần FX vòng rune cầu nguyện từ code; `execution`/`plunge` có thể bổ sung FX vệt đâm/chém dọc từ code (chờ anh Đông playtest duyệt cuối).

### Bỏ 2 hiệu ứng chém thừa nhỏ sau đòn combo 6 — Hoàn thành & QA PASS

- **Nguyên nhân & bản sửa (`godot/scripts/player.gd`):** Trong `_trigger_weapon_slash_fx()` nhánh `step_idx == 5` (combo 6), bọc `_AtmosphereFxBuilder.spawn_burst(..., SWORD_COMBO_FX_JSON_PATH, ...)` trong `if not _using_purple_impact_fx:` để bỏ hoàn toàn burst `sword-combo` thừa khi đang dùng `purple_impact` — đòn 6 giờ chỉ phát đúng `1` vòng cung impact chính `purple_impact` (giữ nguyên toàn bộ `5` frame của `purple_impact.png`, giữ nguyên đòn `0..4`, `scale (1.22, 1.22)`, `modulate (#ffcf86)`, timing/damage/hit-stop/knockback, `dash_strike` tier 2 và toàn bộ `26` sheet trong `godot/art/knight/`).
- **Test & QA (`godot/scripts/tests/test_gd4_atmosphere.gd`):** Cập nhật assertion combo 6 xác nhận không spawn burst `sword-combo` thừa khi `_using_purple_impact_fx == true` và vẫn phát `purple_impact` trên `SlashFxSprite`. Test headless Godot `4.7.2`: **`2,293/2,293` assertions PASS** qua **15/15 bộ test** (`test_gd4_atmosphere.gd` `366/366`, `test_gd5_gameplay.gd` `213/213`, `test_gd3_gameplay.gd` `309/309`), `0` regression.

### Concept nhân vật chính Warden (Art Department — Nhiệm vụ #1) — `GENERATED` (chờ anh Đông duyệt)

- **Mục tiêu & Phạm vi:** Chuẩn hóa bản sắc **Warden — Hiệp sĩ Áo choàng đỏ** (`Grounded Iron Warden`) giải quyết độ lệch giữa sheet gốc và 8 sheet `tam` trước khi vẽ bất kỳ animation sheet mới nào. **KHÔNG** chạm `godot/art/knight/`, **KHÔNG** sửa `art/bible/ART_BIBLE.md` trước khi duyệt cuối, **KHÔNG** tự đánh dấu `APPROVED`/`INTEGRATED`.
- **Sản phẩm bàn giao (`art/generated/characters/warden/concept/`):**
  - `warden_concept_main.png` (`1024×1024`, RGBA, alpha `0/255`): concept chính hướng phải, dáng nặng/chắc Soulslike, mũ trụ kín khe song sắt ngục, giáp thép tối khử ám tím, áo choàng đỏ khô rách tà, kiếm `warden_blade`, mắt xích đứt, không đèn lồng / không capirote / không FX dính nhân vật.
  - `warden_reference_sheet.png` (`1344×756`, RGBA, alpha `0/255`): 3 góc nhìn toàn thân (Front / Side hướng phải / Back) cùng ground line + 4 cận cảnh chi tiết (mũ, giáp vai/ngực + xích, áo choàng + điểm neo, kiếm `warden_blade`), sạch chữ hoàn toàn.
  - `warden_104x64_scale_proof.png` (`104×64`, RGBA nền trong suốt, alpha `0/255`): bản chứng minh tỷ lệ kỹ thuật (`cao 40 px`, chân chạm `y=59`, kiếm `26.83 px`, chỉ dùng kiểm chứng tỷ lệ).
- **Hồ sơ kỹ thuật & Prompt:** [art/characters/warden/ASSET_SPEC.md](file:///D:/Job/web-factory/projects/Hell_Gate/art/characters/warden/ASSET_SPEC.md) (`Status: GENERATED`, bảng màu giữ `PROPOSED`), [art/prompts/warden_concept_prompt.md](file:///D:/Job/web-factory/projects/Hell_Gate/art/prompts/warden_concept_prompt.md).
- **Kết quả kiểm duyệt:**
  - **Art Director:** `ART-DIRECTOR PASS — chờ anh Đông duyệt cuối` (khóa 2 điểm nhỏ cho bước sprite sau: thống nhất tay cầm kiếm tay phải/phía trước khi quay phải và điểm neo áo choàng quấn cổ phủ 2 vai).
  - **QA (headless):** `PASS kỹ thuật` (`0` pixel bán trong suốt trên cả 3 PNG, `godot/art/knight/` nguyên vẹn, `qa_knight_sheets.py` PASS `26 file, 135 frame`).
  - **Chờ duyệt cuối:** Anh Đông xem ảnh concept và chốt trước khi chuyển `APPROVED` và cập nhật `art/bible/ART_BIBLE.md`.

### Biến thể Concept Warden v2 (`concept-v2` — Đổi mũ, dáng cao ~7 đầu) — `GENERATED` (chờ anh Đông duyệt)

- **Mục tiêu & Phạm vi:** Tạo biến thể v2 theo bố cục/palette/không khí Gothic của ảnh tham khảo [penitent-knight-ref-chatgpt-20261210.png](file:///D:/Job/web-factory/projects/Hell_Gate/docs/references/penitent-knight-ref-chatgpt-20261210.png) (lưu tại `docs/references/`, KHÔNG trong `godot/art/`), giữ dáng cao, chân dài **~7 đầu không tính mũ** (không ép nén về 5.5 đầu / 38–40 px của v1; chiều cao sprite trong game chốt sau khi anh Đông duyệt), **ĐỔI MŨ** sang mũ trụ kín bo tròn Warden và loại bỏ 100% biểu tượng Công giáo Tây Ban Nha + chữ. **KHÔNG** chạm `godot/art/knight/`, **KHÔNG** sửa `art/bible/ART_BIBLE.md`, **KHÔNG** tự đánh dấu `APPROVED`/`INTEGRATED`.
- **Sản phẩm bàn giao (`art/generated/characters/warden/concept-v2/`):**
  - `warden_concept_v2_main.png` (`832×1248`, RGBA, alpha `0/255`): dáng cao ~7 đầu hướng phải, mũ trụ kín bo tròn Warden (sống mũ thấp, khe song sắt ngục), áo choàng đỏ khô rách tà thêu vàng cổ quấn cổ phủ 2 vai sau lưng, cầm kiếm `warden_blade` trang trí cầu kỳ bằng **tay phải**, mắt xích đứt ở thắt lưng, 0% capirote/gai/hào quang/biểu tượng tôn giáo/chữ/FX.
  - `warden_reference_sheet_v2.png` (`1344×756`, RGBA, alpha `0/255`): bố cục 4 khu vực chuẩn (hero lớn bên trái, 3 góc Front/Side/Back ở giữa-trên, 4 cận cảnh mũ/giáp-xích/áo choàng thêu vàng/kiếm bên phải, hàng 5 động tác nhỏ ở dưới cùng ground line) — 100% mũ Warden tròn, 0% tượng Đức Mẹ / cờ thánh giá / thánh giá / chữ / vệt chém FX.
  - `warden_v2_104x64_scale_proof.png` (`104×64`, RGBA nền trong suốt, alpha `0/255`): thử nghiệm tỷ lệ dáng cao ~7 đầu (`cao 48 px`, chân chạm `y=59`, cầm kiếm tay phải; chỉ dùng thử tỷ lệ).
- **Hồ sơ & Prompt:** [art/characters/warden/ASSET_SPEC.md](file:///D:/Job/web-factory/projects/Hell_Gate/art/characters/warden/ASSET_SPEC.md) (§8, `Status (v2): GENERATED`, bảng màu bổ sung vàng cổ giữ `PROPOSED`), [art/prompts/warden_concept_v2_prompt.md](file:///D:/Job/web-factory/projects/Hell_Gate/art/prompts/warden_concept_v2_prompt.md).
- **Kết quả kiểm duyệt:**
  - **Art Director:** `ART-DIRECTOR PASS (v2) — chờ anh Đông duyệt cuối` (đổi mũ triệt để 100%, bỏ sạch biểu tượng Công giáo & chữ, đạt 100% 2 khóa v1 về tay phải cầm kiếm và áo choàng quấn cổ phủ 2 vai).
  - **QA (headless):** `PASS kỹ thuật` (`0` pixel bán trong suốt trên cả 3 PNG v2, `godot/art/knight/` & `art/bible/ART_BIBLE.md` nguyên vẹn, `qa_knight_sheets.py` PASS `26 file, 135 frame`).
  - **Chờ duyệt cuối:** Anh Đông so sánh v1 vs v2 và chốt phương án + chiều cao sprite trong game trước khi chuyển `APPROVED` và cập nhật `art/bible/ART_BIBLE.md`.

---

## Trạng thái GĐ4 + GĐ4 Polish (Đã hoàn thành trước GĐ5)

- **Giai đoạn hoàn thành:** **GĐ4 — Art & Atmosphere Dark Fantasy** *(tiếp sau mốc GĐ1 `gd1` tại `b424adb`, GĐ2 `gd2` tại `18d1a10`, và GĐ3 `gd3` tại `4bb1b2e` / `2686b12`)*.
- **Nội dung GĐ4 đã triển khai & nghiệm thu:**
  - **Art Bible Dark Fantasy (`docs/GAME-DESIGN.md §24`):** chuẩn hóa palette, ánh sáng/bóng đổ, rim light tách silhouette và quy tắc không khí cho 3 biome khớp phong cách hiệp sĩ áo choàng đỏ (`knight_red_cape`).
  - **Môi trường 3 biome vẽ lại (`godot/art/`):**
    - 3 tileset: `prison_tileset.png`, `catacombs_tileset.png`, `infernal_tileset.png`.
    - 6 parallax backgrounds: `bg_parallax_far.png`, `bg_parallax_mid.png`, `bg_biome2_far.png`, `bg_biome2_mid.png`, `bg_biome3_far.png`, `bg_biome3_mid.png`.
    - Props & đạo cụ: vẽ lại `prison_props.png`, bổ sung bộ 24 props trang trí mới `dark_fantasy_props.png` + `dark_fantasy_props.json` (tối ưu chỉ tạo `Sprite2D`, cap theo phòng/biome), và `player_lantern_prop.png`.
  - **Toàn bộ 15 quái & boss làm lại (`godot/art/`):** đồng bộ phong cách Dark Fantasy khớp hiệp sĩ áo choàng đỏ với rim light tách nền tối, giữ nguyên kích thước sheet & lưới JSON.
  - **17 hiệu ứng `pixelfx` mới (`godot/fx/`):**
    - **13 bối cảnh:** `fog`, `god-rays`, `drip`, `spore-burst`, `bat`, `fireflies`, `spirit-flame`, `wisp`, `ghost`, `shadow-tendrils`, `grasping-hands` (nối qua `AtmosphereFxBuilder` với static `SpriteFrames` cache + cap cứng số node mỗi phòng/biome trong `biome_level_builder.gd` & `biome1_controller.gd`), `rune-circle` (`RuneDoor`), `portal` (`ExitGate`).
    - **4 combat bursts:** `soul-rise` (`enemy_base.gd`), `collect-burst` (`cell_pickup.gd`), `heal` (`player.gd`), `sword-combo` (`player.gd` cho `warden_blade` combo 6), phát qua `PixelfxBurst` & `PixelfxLoader`.
  - **`Player` & Đèn lồng (`godot/scenes/Player.tscn`, `godot/scripts/player.gd`):** thêm `VisualPivot/LanternSprite` dùng `player_lantern_prop.png`, tự đổi bên theo hướng quay và thay đổi độ sáng theo `torch_tier`.
  - **Chính tả `biome1_intro` & Chống chồng khung `[E]` Đài Lửa:** chuẩn hóa chính tả `biome1_intro` trong `game_data.gd` & `docs/COPY-GD1.md`; chỉnh vị trí `HUD/BannerPanel` (`HUD.tscn`) và `Brazier/PromptPanel` (`Brazier.tscn`, `brazier.gd`) để không chồng nhau khi banner intro hiển thị.
- **Nghiệm thu QA GĐ4 ban đầu ([QA-REPORT-GD4.md](file:///D:/Job/web-factory/projects/Hell_Gate/docs/QA-REPORT-GD4.md)):** PASS kiểm tra headless (`1,661/1,661` assertions PASS qua 12/12 bộ test, `4/4` smoke test scene exit `0`).

### GĐ4 Polish — Hoàn thành & Nghiệm thu (`docs/GAME-DESIGN.md §24.6`)

- **1 đèn lồng duy nhất (chống vẽ trùng):**
  - Bỏ đèn lồng vẽ sẵn trên cả **17/17 sheet `godot/art/knight/*.png`** (`0` pixel bán trong suốt, `0` pixel khung/đèn hông; riêng `combo6.png` giữ nguyên vệt chém lửa).
  - Giữ duy nhất `1` node `VisualPivot/LanternSprite` (`res://art/player_lantern_prop.png`) nhún theo nhân vật và đổi sáng / mờ / tắt theo `torch_tier`.
- **Props sàn chạm đất & hiển thị trước địa hình:**
  - Vẽ lại cụm cỏ / rêu / lá nhiều cỡ có gốc chạm sát đáy (`14/14` prop sàn có `bottom_pad == 0` trong `godot/art/dark_fantasy_props.png` & `dark_fantasy_props.json`).
  - Sửa `AtmosphereFxBuilder` (`godot/scripts/art/atmosphere_fx_builder.gd`) neo đáy props chạm đúng `floor_y` theo chiều cao thật của atlas (`compute_floor_prop_y`), đồng thời đưa prop sàn lên `z_index = 1` (hiển thị trước lớp địa hình `z = 0`, giữ prop trần/tường ở `z_index = -2`).
- **Quy tắc chọn lọc FX & props theo phòng/biome:**
  - `MAX_FX_PER_ROOM = 2` (`START <= 1`, `EXIT = 0` FX nền phụ ngoài `ExitGate/portal`, `COMBAT`/khác `<= 1`, `BOSS`/`ELITE`/`SECRET <= 2`), `MAX_FX_PER_BIOME = 14`.
  - `MAX_PROPS_PER_ROOM = 3`, `MAX_PROPS_PER_BIOME = 24`.
  - `MAX_FIREFLIES_PER_BIOME = 3` (alpha dịu `0.40–0.48`, speed chậm `0.60–0.70`).
- **Kết quả QA mới nhất ([QA-REPORT-GD4.md §4](file:///D:/Job/web-factory/projects/Hell_Gate/docs/QA-REPORT-GD4.md#L73)):** **PASS KIỂM TRA HEADLESS** — **`1,861/1,861` assertions PASS** qua **12/12 bộ test** (`1,505/1,505` qua 11 bộ GĐ0–GĐ3 + **`356/356`** trong `test_gd4_atmosphere.gd`), **`4/4` smoke test scene** (`MainMenu`, `Biome1`, `Biome2`, `Biome3`) exit `0`, **`0` lỗi chặn** (chờ anh Đông nghiệm thu thị giác khi chơi GUI thật).

---

## Trạng thái GĐ3 (Đã hoàn thành trước GĐ4)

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

Kiểm tra thực tế tại `godot/project.godot` — **đã đồng bộ đầy đủ với spec GĐ5**:
- **Ứng dụng & Renderer:** `config/name="Hell Gate"`, `run/main_scene="res://scenes/MainMenu.tscn"`, `config/features=PackedStringArray("4.7", "GL Compatibility")`, `renderer/rendering_method="gl_compatibility"`, `renderer/rendering_method.mobile="gl_compatibility"`, `rendering_device/driver.windows="d3d12"`.
- **Autoload (5 singletons):** `GameData="*res://scripts/run/game_data.gd"`, `SaveManager="*res://scripts/save/save_manager.gd"`, `RunManager="*res://scripts/run/run_manager.gd"`, `DebugManager="*res://scripts/debug/debug_manager.gd"`, `AudioManager="*res://scripts/audio/audio_manager.gd"`.
- **Audio Bus:** `res://default_bus_layout.tres` (`Master`, `SFX`, `Music`).
- **Hiển thị pixel-art:** `window/size/viewport_width=480`, `window/size/viewport_height=270`, `window/size/window_width_override=1440`, `window/size/window_height_override=810` (3x integer preview), `window/stretch/mode="viewport"`, `textures/canvas_textures/default_texture_filter=0` (`Nearest`).
- **InputMap (13 actions trong `project.godot`, cộng phím `F1` cho `DebugOverlay`):**
  - **Di chuyển & Cơ bản:** `move_left` (`A`/`←`), `move_right` (`D`/`→`), `move_up` (`W`/`↑`), `move_down` (`S`/`↓`), `jump` (`Space`/`W`/`↑`), `dodge` (`Shift`/`L` — trượt thấp `slide`), `attack` (`J`/`Z`/`LMB`), `interact` (`E`), `pause` (`Esc`).
  - **Chiến đấu Blasphemous (GĐ5):** `parry` (`K`/`RMB`), `prayer` (`U`), `blood_projectile` (`I`), `heal_flask` (`F`/`H`).
  - **Đã xóa ở GĐ5:** toàn bộ `weapon_1..5`, `weapon_next`, `weapon_prev` (`1–5`, `Q`, `R`, `Tab`).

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
- Chạy 15 bộ unit test GĐ0–GĐ5 (kết quả mới nhất tại [QA-REPORT-GD5.md §5](file:///D:/Job/web-factory/projects/Hell_Gate/docs/QA-REPORT-GD5.md#L83): **`2,264/2,264` assertions PASS**, `15/15` bộ test, `4/4` smoke test scene exit `0`):
  - **GĐ0 + GĐ1 (`294/294`):**
    - `test_seams.gd` (`74/74 assertions`)
    - `test_gd1_seams.gd` (`90/90 assertions`)
    - `test_gd1_frontend.gd` (`78/78 assertions`)
    - `test_gd1_gameplay.gd` (`52/52 assertions`)
  - **GĐ2 (`447/447`):**
    - `test_gd2_backend.gd` (`131/131 assertions`)
    - `test_gd2_frontend.gd` (`141/141 assertions`)
    - `test_gd2_gameplay.gd` (`175/175 assertions`)
  - **GĐ3 (`659/659`):**
    - `test_gd3_backend.gd` (`160/160 assertions`)
    - `test_gd3_frontend.gd` (`81/81 assertions`)
    - `test_gd3_gameplay.gd` (`309/309 assertions`)
    - `test_gd3_audio.gd` (`109/109 assertions`)
  - **GĐ4 + GĐ4 Polish (`364/364`):**
    - `test_gd4_atmosphere.gd` (`364/364 assertions`)
  - **GĐ5 + Moveset Fix (`500/500`):**
    - `test_gd5_backend.gd` (`225/225 assertions`)
    - `test_gd5_frontend.gd` (`89/89 assertions`)
    - `test_gd5_gameplay.gd` (`186/186 assertions`)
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
  & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --script res://scripts/tests/test_gd4_atmosphere.gd
  & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --script res://scripts/tests/test_gd5_backend.gd
  & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --script res://scripts/tests/test_gd5_frontend.gd
  & "D:\Job\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\Job\web-factory\projects\Hell_Gate\godot" --script res://scripts/tests/test_gd5_gameplay.gd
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
  - `gd3`: commit `4bb1b2e` (*GĐ3: Biome 3 Thánh Điện Lò Ngục, Boss Azrael, Art Pass, Audio & Debug Mode*).
  - `gd4`: commit `8583471` (*GĐ4: Art & Atmosphere Dark Fantasy*, tiếp nối GĐ4 Polish `eb5eed0`).
  - `gd5`: commit close-out GĐ5 trên nhánh `main` (*GĐ5: Thiết kế lại theo Blasphemous — 1 kiếm + 8 kỹ năng, Fervour, Prayers, Beads, Hearts, Parry/Execution, Save v3*).
- **Tài liệu nghiệm thu:** [docs/QA-REPORT-GD2.md](file:///D:/Job/web-factory/projects/Hell_Gate/docs/QA-REPORT-GD2.md) (`docs/screenshots/gd2/`), [docs/QA-REPORT-GD3.md](file:///D:/Job/web-factory/projects/Hell_Gate/docs/QA-REPORT-GD3.md) (`docs/screenshots/gd3/`), [docs/QA-REPORT-GD4.md](file:///D:/Job/web-factory/projects/Hell_Gate/docs/QA-REPORT-GD4.md) & [docs/QA-REPORT-GD5.md](file:///D:/Job/web-factory/projects/Hell_Gate/docs/QA-REPORT-GD5.md).
- Đã tạo `.gitignore` ở gốc dự án bỏ qua `godot/.godot/`, `godot/android/`, `tools/pixelfx/node_modules/`, `tools/pixelfx/records/`, `builds/`, `godot/builds/`, `*.exe`, `*.pck`, `.env`, `.env.*`, `*.tmp`, `*.log` (không commit secret).
- Lưu ý trên Windows: nếu Git báo `dubious ownership` do thư mục thuộc `BUILTIN/Administrators`, chạy một lần `git config --global --add safe.directory D:/Job/web-factory/projects/Hell_Gate`. Lưu ý thêm `tools/pixelfx/.git/` vẫn tồn tại từ bản clone gốc.
