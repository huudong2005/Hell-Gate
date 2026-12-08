# ROADMAP — Hell Gate

Tổng hợp lộ trình từ `docs/Hell-Gate-Game-Plan.md` và phạm vi đã khóa trong `docs/BRIEF.md`.

---

## Tổng quan các giai đoạn (GĐ0 → GĐ4)

| Giai đoạn | Mục tiêu chính | Phạm vi cốt lõi | Tiêu chí nghiệm thu |
|---|---|---|---|
| **GĐ0 — Setup + Kiểm chứng kỹ thuật** *(1 tuần)* | Khóa công cụ, kiến trúc & chứng minh luồng kỹ thuật | - Chốt `BRIEF.md`, `PROJECT.md`, `GAME-DESIGN.md`, `ARCHITECTURE.md`<br>- Khởi tạo khung thư mục Godot `4.7.2`<br>- Nhân vật chạy, nhảy, nhảy đôi, lăn né, chém 1 nhát trong `MainTest.tscn`<br>- Xuất ≥ 1 hiệu ứng từ `tools/pixelfx/` sang `fx/` và chạy trong Godot<br>- Bật được đuốc (`PointLight2D`) + god ray + `LightOccluder2D` | Godot `4.7.2` chạy được `MainTest.tscn`, nhân vật di chuyển mượt, thấy hiệu ứng `pixelfx` & ánh sáng trong game, tài liệu GĐ0 đủ. |
| **GĐ1 — Vertical Slice: 1 màn chơi hoàn chỉnh** *(3–4 tuần)* | Chứng minh combat feel & vòng lặp 1 màn | - 1 biome (nhà tù đá tối: tileset, 3 lớp parallax, đuốc + god rays)<br>- Nhân vật: chạy, nhảy, nhảy đôi, lăn né, chém 3 nhát, 1 vũ khí tầm xa<br>- 3–4 vũ khí, 3 loại quái (đi bộ, bay, bắn xa) + 1 elite + 1 boss theo `BRIEF.md` *(lưu ý: `Hell-Gate-Game-Plan.md` để boss ở GĐ2, `BRIEF.md` khóa GĐ1 có 1 boss — Commander cần chốt rõ lúc mở GĐ1)*<br>- Combat feel: wind-up → hit-stop → recovery (`pixelfx`), số sát thương, rung màn hình, particle<br>- Chết → về điểm xuất phát → giữ 1 nâng cấp vĩnh viễn → chơi lại | Chơi từ đầu tới cuối màn được, chết và chơi lại được, combat "có cảm giác" khi test bằng mắt + tay. |
| **GĐ2 — Lõi Roguelike** *(4–6 tuần)* | Hoàn thiện vòng lặp roguelike & meta-progression | - Map sinh theo mẫu (phòng nối nhau), 2 biome, cửa khóa/rune, phòng bí mật<br>- `Cells` + shop + blueprint đầu tiên + 3 mutation<br>- Boss cuối biome 1 (2 pha, pattern rõ ràng)<br>- Save/load, menu chính, pause, settings | Hoàn thành 1 run từ đầu tới boss; thắng/thua về màn hình kết quả; nâng cấp vĩnh viễn giữ qua các run. |
| **GĐ3 — Nội dung & Cân bằng** *(6–8 tuần)* | Mở rộng chiều sâu nội dung | - Thêm biome 3, thêm quái / vũ khí (10+) / boss 2<br>- Lore/text trong game, âm thanh/nhạc<br>- QA playtest nhiều run, cân bằng độ khó | 3 biome chơi liền mạch, 10+ vũ khí, 2 boss. |
| **GĐ4 — Polish + Phát hành** *(2–4 tuần)* | Đóng gói & phát hành Windows trên itch.io | - Trailer, trang itch.io<br>- Build Windows, test trên máy khác | Game lên itch.io, người lạ tải về chơi từ đầu tới cuối không lỗi chặn. |

---

## Phân công GĐ1 giữa `gameplay` và `frontend` (theo `Hell-Gate-Game-Plan.md`)

> Ranh giới tách bạch để hai agent làm song song theo seam, không sửa chồng lên nhau:

### 1. `gameplay` — Combat, Điều khiển & AI
- **Nhân vật:** nâng cấp từ GĐ0 lên combo **chém 3 nhát**, **1 vũ khí tầm xa**, 3–4 vũ khí với thông số riêng.
- **Kẻ địch:** AI + di chuyển + đòn đánh cho 3 loại quái thường (đi bộ, bay, bắn xa), 1 quái tinh anh (elite), và boss (theo phạm vi GĐ1 chốt).
- **Combat feel & Physics:** hitbox/hurtbox, wind-up → hit-stop → recovery (theo dữ liệu `pixelfx`), knockback, rung màn hình, spawn particle/VFX khi trúng đòn & khi chết.
- **Phát tín hiệu (Signals / State Events):** phát event thuần cho UI tiêu thụ (`hp_changed`, `weapon_changed`, `damage_dealt`, `cells_changed`, `player_died`, `run_completed`) — không tự vẽ UI.

### 2. `frontend` — UI & HUD trong game
- **HUD trong màn chơi (`CanvasLayer`):** thanh máu (HP), hiển thị vũ khí đang cầm / cooldown tầm xa, số `cells` / nâng cấp đang giữ.
- **Feedback trực quan trên UI:** số sát thương bay lên (floating damage numbers — nhận event từ `gameplay`), thông báo nhặt đồ / mở khóa nâng cấp vĩnh viễn.
- **Màn hình vòng lặp GĐ1:** màn hình khi chết (thống kê ngắn + chọn 1 nâng cấp vĩnh viễn + nút chơi lại), màn hình tạm dừng tối thiểu nếu cần.

### Phối hợp với các agent khác trong GĐ0–GĐ1
- **`architecture`:** giữ cấu trúc scene/seam/data contract, không sửa code game.
- **`designer`:** palette, tileset nhà tù, sprite nhân vật/quái/vũ khí, texture ánh sáng.
- **`backend`:** dữ liệu timing/acting từ `pixelfx` (GĐ0), hệ thống run state / save / nâng cấp vĩnh viễn / blueprint / mutation (GĐ1–GĐ2).
- **`qa`:** chạy test ở các seam + playtest thực tế (độ mượt, hit-stop, bug va chạm).
- **`deploy`:** kiểm chứng lệnh chạy Godot headless/editor, build Windows, phát hành itch.io.
