# Hell-Gate — Project Direction

## Đã xác nhận
- Thể loại: 2D Gothic Dark Fantasy Pixel Art, Action Roguelike với cảm giác combat Soulslike.
- Vòng lặp run: vào run → đánh qua các phòng procedural (COMBAT_LOCK, SHOP, SECRET, BOSS, EXIT) → nhặt Cells → mua/draft kỹ năng ở shop/đền → chết thì chơi lại, meta-unlock mở pool kỹ năng.
- Combat: chậm, nặng, có anticipation, impact và recovery; 1 kiếm chính, combo 6 đòn, parry → riposte → execution.
- Engine: Godot 4.7.2, GDScript, viewport 480×270, nearest filtering.
- Nhân vật: hiệp sĩ áo choàng đỏ, giáp thép tối, frame 104×64, chân chạm đất y=59, alpha chỉ 0/255, mặt hướng phải.
- Đuốc: vừa là ánh sáng vừa là tài nguyên, hao 1.8%/s, châm lại ở Đài Lửa.
- 3 biome: Biome 1 "Ngục Tối", Biome 2 "Hầm Mộ Tro Tàn", Biome 3 "Thánh Điện Lò Ngục". Boss: Malakor, Azrael.
- Nền tảng đầu tiên: Windows PC.
- Art production: image generation/API kết hợp chỉnh sửa thủ công; asset phải qua review trước khi tích hợp.
- Quy mô mục tiêu: indie nhỏ, chất lượng cao.
- Tham khảo Blasphemous ở mức cảm hứng thể loại/cảm giác; không sao chép IP/asset/nội dung.
- Lộ trình: GĐ5.1 moveset boss → GĐ6 art quái/môi trường → GĐ7 demo itch.io 18/12/2026 → sau demo mới làm GĐ8 story, GĐ9 cutscene, GĐ10 Steam.

## ĐÃ HOÃN — không phải hướng hiện tại, không thiết kế theo
- Metroidvania rebuild: dừng procedural, bỏ nâng cấp run ngẫu nhiên, đổi save thành thế giới liên thông với ability-gated backtracking. Chủ dự án chốt ngày 10/12/2026: giữ kế hoạch hiện tại, chỉ xem xét Metroidvania sau demo.
- Vì vậy: không tự bỏ shop/C cells/run upgrades, không tự bỏ procedural generation, không tự đổi save/load thành persistent world state.

## Chưa chốt — không tự suy đoán
- Palette hex cuối cùng, outline policy, lighting rules chi tiết.
- Animation FPS/frame counts/timing cụ thể cho asset mới (asset đã có giữ nguyên số liệu trong `godot/art/knight/knight_red_cape.json`).
- Thời lượng game, giá bán.
- Tên nhân vật, cốt truyện chính thức, lore và ending (làm ở GĐ8, sau demo).
- Phạm vi controller/accessibility/language ngoài yêu cầu PC ban đầu.

Mọi quyết định mới phải được ghi trong `docs/DECISIONS.md` sau khi chủ dự án duyệt.
