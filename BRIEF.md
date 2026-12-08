# BRIEF — Hell Gate

Điền brief này trước khi gửi prompt GĐ0 cho commander. Phần nào chưa quyết
được thì ghi `[CHƯA QUYẾT]` — commander làm GĐ0 không cần chờ phần đó.

## 1. Game là gì
- Tên: **Hell Gate**
- Thể loại: pixel-art roguelike hành động, phong cách gothic — kiểu Dead Cells.
- Câu tóm tắt 1 dòng (game này là gì, chơi như thế nào):
  `[ĐIỀN: vd "Chết đi sống lại, đánh qua nhà tù ngục tối để mở Cổng Địa Ngục."]`
- Người chơi là ai (nhân vật chính):
  `[ĐIỀN: vd "một linh hồn bị giam cầm, đội mũ trùm, cầm kiếm rỉ sét"]`
- Mục tiêu của người chơi trong 1 run:
  `[ĐIỀN: vd "vượt qua biome nhà tù, đánh bại boss, mở được cánh cổng"]`
- Điểm khác Dead Cells (Hell Gate có gì riêng):
  `[ĐIỀN: vd "hệ thống ... / bối cảnh ... / cơ chế ..."]`

## 2. Đối tượng chơi
- Ai chơi: `[ĐIỀN: vd "người chơi thích Dead Cells / Hades, chơi PC"]`
- Nền tảng phát hành: itch.io trước, Steam sau (Windows trước).

## 3. Phong cách (art direction)
- Tham khảo: trailer Dead Cells — palette tối + điểm sáng nóng (lửa cam,
  máu đỏ, phép xanh ngọc), god rays qua cửa sổ chấn song, parallax nhiều lớp,
  đổ bóng mềm, VFX nặng tay (hit-stop, rung màn hình, số sát thương).
- Biome đầu tiên (GĐ1): nhà tù đá tối, tông xanh lạnh + đuốc cam.
  Tên biome: `[ĐIỀN]`
- Palette chính: `[ĐIỀN nếu đã có, không thì để designer đề xuất]`

## 4. Phạm vi GĐ1 (khóa — không thêm ngoài danh sách này)
- 1 biome, 1 nhân vật, 3 loại quái + 1 elite, 3–4 vũ khí, 1 boss.
- Di chuyển: chạy, nhảy, nhảy đôi, lăn né, chém 3 nhát, 1 vũ khí tầm xa.
- Vòng lặp: chết → về điểm xuất phát → giữ 1 nâng cấp vĩnh viễn → chơi lại.
- Combat feel: wind-up → hit-stop → recovery (timing lấy từ pixelfx).

## 5. Công nghệ (đã chốt — ghi vào PROJECT.md)
- Engine: Godot 4 (bản stable mới nhất lúc bắt đầu), GDScript.
- Render thấp (320×180 hoặc 480×270) rồi upscale `pixelated`.
- Hiệu ứng: thư viện pixelfx (MIT) — xuất sprite sheet cho Godot.
- Art: Aseprite. Âm thanh: placeholder trước, nhạc sau.
- Repo: GitHub riêng. Thư mục: `D:\Job\web-factory\projects\Hell_Gate\`.

## 6. Ràng buộc
- Dự án cá nhân, làm bên cạnh việc chính — mỗi giai đoạn dừng được mà vẫn
  có thứ chơi được.
- Không dùng asset lấy từ game khác (kể cả ảnh/video tham khảo chỉ để xem).
- Không thêm tính năng ngoài BRIEF cho tới khi GĐ2 xong.
