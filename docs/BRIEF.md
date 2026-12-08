# BRIEF — Hell Gate

> **Trạng thái hiện tại: GĐ1 — Vertical Slice (Biome 1 "Ngục Tối")**
> GĐ0 (Setup + Kiểm chứng kỹ thuật: di chuyển cơ bản, 1 nhát chém, hiệu ứng `pixelfx`, ánh sáng đuốc + god ray) đã hoàn thành. Tài liệu này đã cập nhật các mục chốt cho GĐ1; mục chưa chốt bởi chủ dự án giữ nguyên `[CHƯA QUYẾT]`.

## 1. Game là gì
- Tên: **Hell Gate**
- Thể loại: pixel-art roguelike hành động, phong cách gothic — kiểu Dead Cells.
- Câu tóm tắt 1 dòng (game này là gì, chơi như thế nào):
  Game hành động roguelike đi cảnh 2D phong cách gothic tối: vào vai người gác ngục cuối cùng bị nguyền giữ ngọn đuốc cháy sáng để làm suy yếu quái bóng tối, chiến đấu qua các tầng ngục và thoát qua Cổng Địa Ngục.
- Người chơi là ai (nhân vật chính):
  **Người gác ngục cuối cùng bị nguyền rủa.**
- Mục tiêu của người chơi trong 1 run:
  **Thoát qua cổng sau 3 biome** *(riêng phạm vi GĐ1 chỉ có Biome 1 "Ngục Tối", nên 1 run kết thúc khi hạ Elite **Cai Ngục Vô Diện** và bước qua cửa ra thoát ngục)*.
- Điểm khác Dead Cells (Hell Gate có gì riêng):
  **Đuốc vừa là ánh sáng vừa là tài nguyên sinh tồn** — ánh sáng đuốc làm suy yếu quái bóng tối, nhưng ngọn đuốc tắt dần theo thời gian và phải đốt lại ở các đài lửa đặt trong màn; khi đuốc tắt hẳn, kẻ địch bóng tối trở nên nguy hiểm hơn.

## 2. Đối tượng chơi
- Ai chơi: `[CHƯA QUYẾT]` *(gợi ý: người chơi PC yêu thích game hành động roguelike 2D nhịp nhanh như Dead Cells / Hades)*
- Nền tảng phát hành: itch.io trước, Steam sau (Windows trước).

## 3. Phong cách (art direction)
- Tham khảo: trailer Dead Cells — palette tối + điểm sáng nóng (lửa cam,
  máu đỏ, phép xanh ngọc), god rays qua cửa sổ chấn song, parallax nhiều lớp,
  đổ bóng mềm, VFX nặng tay (hit-stop, rung màn hình, số sát thương).
- Biome đầu tiên (GĐ1): nhà tù đá tối, tông xanh lạnh + đuốc cam.
  Tên biome: **Ngục Tối** *(phụ đề tùy chọn: `The Forsaken Gaol`)*
- Palette chính: **Đã chốt ở GĐ0 (`docs/DESIGN.md`)** — Nền đá tối lạnh (`#070910` → `#455678`, rêu ẩm `#1f3d38`) tương phản với điểm sáng nóng: lửa đuốc cam (`#ffc23d`, `#ff8a2a`, `#c9281f`), máu/khăn đỏ (`#9e1b24`, `#e03c3c`), phép/mắt xanh ngọc (`#1aa89e`, `#5ef2d6`), ánh trăng god ray (`#9cbcff`).

## 4. Phạm vi GĐ1 (khóa — không thêm ngoài danh sách này)
- 1 biome (**Ngục Tối**), 1 nhân vật chính, **3 loại quái thường + 1 elite**, **4 vũ khí** *(không boss ở GĐ1 — boss dời sang GĐ2)*.
- Di chuyển & chiến đấu: chạy, nhảy, nhảy đôi, lăn né, combo cận chiến (kiếm 3 nhát, song đao, rìu), 1 vũ khí tầm xa (nỏ), và cơ chế Đuốc + đài lửa.
- Vòng lặp GĐ1: vào màn → chiến đấu & giữ lửa đuốc → hạ Elite & qua cửa ra (thắng) hoặc hết HP (chết) → về điểm xuất phát → chơi lại *(chưa có cells / shop / blueprint / mutation / save đầy đủ — dời sang GĐ2)*.
- Combat feel: wind-up → hit-stop (`0.14 s` cho đòn nặng / kết combo) → recovery (timing lấy từ `pixelfx`).

## 5. Công nghệ (đã chốt — ghi chi tiết trong `docs/PROJECT.md`)
- Engine: Godot 4 (bản stable đã chốt trong `PROJECT.md`: `4.7.2.stable.official.ed1daf0bf`), GDScript.
- Render thấp (`480x270` đã chốt trong `PROJECT.md`) rồi upscale `pixelated`.
- Hiệu ứng: thư viện pixelfx (MIT) — xuất sprite sheet cho Godot.
- Art: Aseprite. Âm thanh: placeholder trước, nhạc sau.
- Repo: GitHub riêng. Thư mục: `D:\Job\web-factory\projects\Hell_Gate\`.

## 6. Ràng buộc
- Dự án cá nhân, làm bên cạnh việc chính — mỗi giai đoạn dừng được mà vẫn
  có thứ chơi được.
- Không dùng asset lấy từ game khác (kể cả ảnh/video tham khảo chỉ để xem).
- Không thêm tính năng ngoài BRIEF cho tới khi GĐ2 xong.
