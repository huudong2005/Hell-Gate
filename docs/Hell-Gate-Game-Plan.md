# Hell Gate — Kế hoạch làm game

**Thể loại:** pixel-art roguelike hành động, phong cách gothic — kiểu Dead Cells.
**Tên game:** Hell Gate. **Thư mục:** `D:\Job\web-factory\projects\Hell_Gate\`
**Video tham khảo:** trailer Dead Cells (66,6 giây, 1080p60) — phân tích ở §2.
**Ngày lập kế hoạch:** 07/12/2026.

> Nguyên tắc mang từ web-factory sang: chốt **engine + nền tảng phát hành
> TRƯỚC khi code** (tương đương "chốt hosting trước khi chọn stack"), viết
> BRIEF trước, làm theo giai đoạn, mỗi giai đoạn có tiêu chí nghiệm thu rõ.

---

## 1. Tầm nhìn

Một game hành động đi cảnh 2D: người chơi chết đi sống lại, mỗi lần chơi là
một "run" qua các khu vực nối nhau kiểu metroidvania, nhặt vũ khí / nâng cấp,
đánh boss, chết thì mất đồ trong run nhưng giữ lại nâng cấp vĩnh viễn — đúng
câu của Dead Cells trong video: "Death is not the end" / "Death is the
beginning". Cảm giác chơi (game feel) là ưu tiên số 1, trên cả số lượng nội dung.

Phạm vi giai đoạn đầu: **1 nhân vật, 1 biome, 3–4 loại quái, 3–4 vũ khí,
1 boss, vòng lặp run hoàn chỉnh**. Không làm MMO, không multiplayer.

## 2. Phân tích Dead Cells từ video tham khảo

### 2.1. Mỹ thuật — cái làm nên "chất" Dead Cells

- **Palette tối + điểm sáng nóng:** nền đá tối (xám, nâu, đen), điểm nhấn
  lửa cam / máu đỏ / phép xanh ngọc / tím. Mỗi biome có một màu chủ đạo
  riêng (nhà tù xanh lạnh, khu vực lửa đỏ cam, nghĩa địa tím) — người chơi
  nhận ra đang ở đâu chỉ bằng màu.
- **Ánh sáng là nhân vật chính:** tia nắng xiên qua cửa sổ chấn song
  (god rays / volumetric light), đuốc và nến lập lòe, hố dung nham phát
  sáng, trăng đỏ khổng lồ. Ánh sáng ấm tương phản bóng tối lạnh — đúng chi
  tiết anh thích ở ảnh dungeon hôm trước.
- **Đổ bóng + chiều sâu:** nhân vật và quái có bóng đổ mềm; nền chia 3–4
  lớp parallax (tường gần, kiến trúc giữa, trời xa) nên màn chơi có chiều
  sâu dù là 2D.
- **Sprite vẽ tay kiểu pixel nhưng độ phân giải cao:** nhân vật chính
  (The Beheaded) có hoạt ảnh mượt (chạy, lăn, chém, nhảy), áo choàng bay,
  hiệu ứng lửa trên đầu. Không phải pixel thô 16×16 — là pixel-art trau
  chuốt, đường nét sạch, shading rõ.
- **Hiệu ứng (VFX) bán cú đánh:** tia lửa khi chém trúng, số sát thương
  bay lên, màn hình rung nhẹ, quái văng ra, máu bắn, đóng băng thời gian
  cực ngắn khi trúng đòn chí mạng (hit-stop). Không có mấy thứ này thì
  combat trông "nhẹ hều".

### 2.2. Gameplay — 5 trụ

1. **Vòng lặp run:** vào tù → đánh qua các biome → boss → chết hoặc thắng
   → về lại điểm xuất phát với một ít tiến bộ vĩnh viễn → chơi lại.
   Mỗi run khác nhau nhờ map sinh ngẫu nhiên theo mẫu có sẵn.
2. **Combat nhanh, nặng tay:** chém 3 nhát liên tiếp, lăn né (dodge roll
   có khung bất tử), nhảy đôi, vũ khí tầm xa (cung, nỏ), khiên đỡ đòn.
   Đòn đánh phải có wind-up (giơ lên) → trúng (đứng hình 0,1s) → hồi
   (recovery) — đây chính là hệ "acting" của pixelfx (§3).
3. **Tiến bộ vĩnh viễn (meta-progression):** cells (tiền rơi từ quái) để
   mở khóa vũ khí mới (blueprint), mutation (nâng cấp bị động), bình máu
   vĩnh viễn, rune mở đường mới. Chết mất cells chưa tiêu — tạo căng thẳng.
4. **Map liên thông kiểu metroidvania:** các biome nối nhau, có cửa khóa
   cần rune, đường tắt, phòng bí mật, shop, phòng lore, phòng thử thách
   (timed door). Người chơi nhớ đường sau vài run.
5. **Quái + boss có "tính cách":** quái thường (xương, dơi, xác sống, bẫy),
   quái tinh anh (elite, to hơn + hiệu ứng), boss lớn theo pattern
   (đồng hồ, mắt khổng lồ...). Boss đánh theo pha, không phải chỉ nhiều máu.

### 2.3. Cấu trúc nội dung (để copy khung, không copy asset)

- **Biome:** mỗi biome = 1 tileset + 1 palette + 3–5 loại quái + 1 elite +
  1 lối ra. Bắt đầu với 1 biome duy nhất.
- **Vũ khí:** kiếm, cung, khiên, phép — mỗi loại một cảm giác khác nhau.
- **Nâng cấp:** mutation (bị động), blueprint (mở khóa), bình máu.
- **Boss:** 1 boss cuối biome, đánh theo pattern 2–3 pha.

## 3. Đánh giá 2 repo anh tìm được

### 3.1. genex-games/genex-desktop — môi trường làm game bằng AI

- **Là gì:** app desktop mã nguồn mở (MIT, 929 sao, tạo 10/2026, đang
  phát triển nhanh) cho AI-native game dev. Agent tự dựng engine, build
  game và tự play-test. Hỗ trợ Unreal, Unity, **Godot**, Roblox, Three.js
  với mọi AI — gồm **Antigravity** (công cụ anh đang dùng), Claude Code,
  Codex, Cursor, Grok, OpenCode, OpenRouter, hoặc model local (Ollama).
- **Công cụ đi kèm (Genex Tools):** tạo model 3D (Tripo, Meshy), nhân vật
  rigged, animation (Uthana), âm thanh/nhạc/giọng (ElevenLabs), ảnh/texture
  (GPT Image, Gemini, fal), Blender. Publish Web/Mac/Windows/Linux.
- **Đánh giá:** đúng hướng anh cần (AI + Godot + Antigravity), nhưng
  **còn rất mới và thô** ("expect rough edges"), bản Windows là preview
  chưa ký (Windows sẽ cảnh báo khi cài). Dùng để **thử nghiệm và hỗ trợ**,
  không đặt nền móng dự án lên đó. Game vẫn build bằng Godot thuần, Genex
  chỉ là lớp hỗ trợ.

### 3.2. patch-gg/pixelfx — thư viện hiệu ứng pixel (nên dùng)

- **Là gì:** 244 hiệu ứng pixel-art, mỗi cái là một đoạn code nhỏ. MIT
  (dùng thương mại được), 11.663 sao, tạo 10/2026.
- **Có gì:** 21 nhóm — moves (12), fire, explosions, water, ice,
  lightning, sci-fi, melee, impacts, projectiles, spawn & death, arcane,
  holy, shadow, status, nature, weather, ui, pickups, transitions,
  critters. Đúng các hiệu ứng game kiểu Dead Cells cần: chém, nổ, lửa,
  băng, sét, máu, hồi máu, nhặt đồ, chết, hồi sinh.
- **Dùng thế nào:**
  - Game web (canvas/Phaser/PixiJS): `npm i github:patch-gg/pixelfx`,
    gọi trực tiếp, không dependency.
  - **Godot/Unity/GameMaker: xuất sprite sheet** — `node tools/render.mjs
    <tên-hiệu-ứng> --sheet` ra PNG trong suốt + JSON kiểu Aseprite
    (frame, thời lượng, fps, pivot) mà Godot/Unity đọc được.
  - Đổi palette được (ví dụ lửa cháy xanh) mà không sửa code.
- **Điểm quan trọng nhất — "acting":** 61 hiệu ứng có nhân vật + 12 đòn
  đánh được dàn thành chuỗi wind-up → trúng → recovery, với hit-stop
  (đứng hình 0,14 giây khi chạm đòn), rung màn hình, đẩy lùi. Timing là
  dữ liệu thuần (windup, recovery, hits với thời điểm + freeze) nên dùng
  được trong mọi engine. Đây chính là cảm giác "nặng tay" của Dead Cells.
- **Cách vẽ:** 2 buffer — `color` (màu) + `light` (phát sáng cộng thêm),
  nên thứ nóng trông nóng thật. Nhân vật mẫu là skeleton 3D vẽ xuống pixel
  "theo cách Dead Cells vẽ sprite" — pose giữ 12 fps như sprite vẽ tay.
- **Skill đi kèm:** repo có sẵn Claude Code skill (`skills/pixelfx`) để
  tìm/dùng/xuất/tạo hiệu ứng — có thể mang sang Antigravity dùng.
- **Đánh giá:** **nên dùng ngay từ GĐ1.** Nó giải quyết phần khó nhất của
  game feel mà không cần tự code particle từ đầu. Không dùng ảnh mẫu có
  watermark — hiệu ứng là code, không phải asset lấy từ game khác.

## 4. Chốt công nghệ

| Hạng mục | Chốt | Lý do |
|---|---|---|
| Engine | **Godot 4** (bản stable mới nhất lúc bắt đầu) | 2D-first, TileMap + animation + particle sẵn, miễn phí, cộng đồng roguelike lớn, xuất Steam/itch.io, đọc được sprite sheet pixelfx, Genex hỗ trợ |
| Ngôn ngữ | GDScript | Nhanh nhất trong Godot cho game 2D, agent viết được |
| Độ phân giải | Render thấp (vd 320×180 hoặc 480×270) rồi upscale `pixelated` | Đúng chuẩn pixel-art, nhẹ máy |
| Ánh sáng | Godot 2D lights + light buffer kiểu pixelfx | God rays, đuốc, phát sáng |
| Art | Aseprite (vẽ pixel) + pixelfx (hiệu ứng) + placeholder AI | Aseprite là chuẩn vẽ pixel; hiệu ứng lấy từ pixelfx |
| Âm thanh | SFX tự tạo / freesound trước, nhạc sau | Không chặn GĐ1 |
| Lưu trữ | GitHub repo riêng (không dùng chung repo web) | Tách khỏi web-factory |
| Phát hành | itch.io trước, Steam sau | itch.io miễn phí, lên nhanh để test người chơi thật |

**Không chọn:** Unity (nặng, 2D không hơn Godot cho game này, phí runtime
phức tạp), Phaser/web (hợp web game, không hợp game tải về kiểu Dead Cells),
Unreal (3D, quá nặng cho pixel 2D).

## 5. Cấu trúc dự án + agent

```
Hell_Gate/
  docs/
    BRIEF.md          — brief game (điền trước, như web-factory)
    PROJECT.md        — engine, version, nền tảng xuất, repo
    GAME-DESIGN.md    — thiết kế: biome, quái, vũ khí, boss, số liệu
    ARCHITECTURE.md   — hệ thống: scene, state, save, run
  godot/              — project Godot (project.godot, scenes, scripts)
    scenes/  scripts/  art/  audio/  fx/   (fx = sprite sheet từ pixelfx)
  .agents/agents/     — agent game (copy từ bộ dùng chung + 2 agent mới)
  skills/engineering.md
```

**Agent cho game** (từ bộ 9 agent dùng chung, đổi vai):
- commander — chỉ huy, chia việc, không tự sửa code (như cũ).
- game-design — NEW: thiết kế biome/quái/vũ khí/số liệu (thay copywriter
  ở mảng nội dung game; copywriter giữ viết lore/text trong game).
- architecture — hệ thống game: scene, state machine, save, run, map.
- designer — art direction pixel-art: palette, tileset, nhân vật, ánh sáng.
- gameplay — NEW (tách từ frontend): code chơi được — di chuyển, combat,
  quái AI, boss pattern. (frontend cũ làm UI/menu trong game.)
- backend — hệ thống: run/save/progression/cells/mutation.
- qa — playtest: chơi thật, ghi bug, đo độ khó, check hit-stop/feel.
- deploy — xuất bản: build Windows, up itch.io, sau này Steam.
- mobile — chưa dùng (chỉ khi làm bản mobile sau này).

## 6. Lộ trình

### GĐ0 — Setup + BRIEF (1 tuần)
- Cài Godot 4, Aseprite (hoặc bản dùng thử), clone pixelfx về.
- Viết `BRIEF.md` (game là gì, cho ai chơi, khác Dead Cells ở đâu),
  `PROJECT.md` (engine, version, nền tảng xuất, repo).
- Kiểm chứng kỹ thuật: xuất 1 hiệu ứng pixelfx sang sprite sheet Godot,
  chạy được nhân vật di chuyển trên màn hình, bật được đèn đuốc + god ray.
- **Nghiệm thu:** Godot chạy được, nhân vật di chuyển, 1 hiệu ứng pixelfx
  hiện trong game, BRIEF + PROJECT đã điền.

### GĐ1 — Vertical slice: chơi được 1 màn (3–4 tuần)
- 1 biome (nhà tù): tileset, 3 nền parallax, đuốc + god rays.
- Nhân vật: chạy, nhảy, nhảy đôi, lăn né, chém 3 nhát, 1 vũ khí tầm xa.
- 3 loại quái (đi bộ, bay, bắn xa) + 1 elite.
- Combat feel: wind-up → hit-stop → recovery (lấy timing từ pixelfx),
  số sát thương, rung màn hình, particle máu/lửa.
- Chết → về lại điểm xuất phát, giữ 1 nâng cấp vĩnh viễn đầu tiên.
- **Nghiệm thu:** chơi từ đầu màn tới cuối màn được, chết và chơi lại
  được, combat "có cảm giác" (test bằng mắt + tay, không chỉ xem code).

### GĐ2 — Lõi roguelike (4–6 tuần)
- Map sinh theo mẫu (phòng nối nhau), 2 biome, cửa khóa/rune, phòng bí mật.
- Cells + shop + blueprint đầu tiên + 3 mutation.
- Boss cuối biome 1 (2 pha, pattern rõ ràng).
- Save/load, menu chính, pause, setting.
- **Nghiệm thu:** 1 run hoàn chỉnh từ đầu tới boss, thắng/thua đều về
  được màn hình kết quả, nâng cấp vĩnh viễn giữ qua các run.

### GĐ3 — Nội dung (6–8 tuần)
- Thêm biome 3, thêm quái/vũ khí/boss 2, lore/text trong game, nhạc.
- Cân bằng độ khó (qa playtest nhiều run, ghi số liệu chết ở đâu).
- **Nghiệm thu:** 3 biome chơi được liền mạch, 10+ vũ khí, 2 boss.

### GĐ4 — Polish + phát hành (2–4 tuần)
- Trailer, trang itch.io, build Windows, test trên máy khác.
- **Nghiệm thu:** game lên itch.io, người lạ tải về chơi được từ đầu
  tới cuối không lỗi chặn.

## 7. Rủi ro + cách giảm

- **Scope phình (rủi ro lớn nhất):** roguelike dễ làm mãi không xong.
  Giảm bằng GĐ1 nhỏ và khóa phạm vi: không thêm tính năng ngoài BRIEF
  cho tới khi GĐ2 xong.
- **Art là nút thắt:** vẽ pixel + animate nhân vật/quái tốn thời gian
  nhất. Giảm bằng pixelfx (hiệu ứng), asset placeholder trước, thuê/mua
  asset sau nếu cần. Không để art chặn code.
- **Học engine mới:** Godot + GDScript là mới với anh. Giảm bằng GĐ0
  kiểm chứng kỹ thuật trước, và dùng agent + Genex hỗ trợ.
- **Genex còn non:** chỉ dùng thử, không đặt cược dự án vào đó.
- **Cháy túi thời gian:** game là dự án cá nhân bên cạnh việc chính —
  làm theo giai đoạn, mỗi giai đoạn dừng được mà vẫn có thứ chơi được.

## 8. Bước tiếp theo (tuần này)

1. Anh cài **Godot 4** (bản stable) + **Aseprite**, clone **pixelfx** về
   máy (MIT, dùng được ngay).
2. Em viết `BRIEF.md` mẫu cho Hell Gate (dựa trên §1–§2) để anh điền.
3. Gửi prompt GĐ0 cho commander (setup + kiểm chứng kỹ thuật) — làm
   xong GĐ0 mới quyết tiếp.
