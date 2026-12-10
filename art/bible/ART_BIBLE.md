# Hell-Gate Art Bible — Draft 0.2 (đã điền thông số thật, 10/12/2026)

## Identity
- Genre/setting: Gothic Dark Fantasy.
- Medium: 2D Pixel Art.
- Camera: side-view / side-scrolling.
- Mood: oppressive, ancient, mysterious; readable gameplay silhouettes.
- Reference: use genre-level inspiration only; create original character, architecture, symbols and visual motifs. Lấy cảm hứng cảm giác từ Blasphemous, không sao chép Penitent One, mũ capirote, asset hoặc bố cục cụ thể.

## ĐÃ CHỐT — thông số thật, không tự đổi
- Engine: Godot 4.7.2, GDScript, viewport 480×270, nearest filtering.
- Protagonist: hiệp sĩ áo choàng đỏ — giáp thép tối có chi tiết, áo choàng đỏ có shading, kiếm thép, mặt hướng phải. Không có đèn lồng vắt hông (đã bỏ ở GĐ5).
- Sprite nhân vật: frame 104×64, alpha chỉ 0/255 (không bán trong suốt, không sương tím), chân chạm đất y=59, ground line nhất quán mọi frame.
- Sheet hiện có: 26 PNG trong `godot/art/knight/` (idle 8, walk 7, run 8, jump 5, fall 4, dash 6, combo1–6, air_attack 4, hurt 3, die 4, interact 3, injured_recover 3, slide 6, plunge 4, parry 4, execution 6, charge 4, ledge_grab 4, wall_climb 5, prayer_cast 4, air_dash 6), xem `godot/art/knight/knight_red_cape.json` làm nguồn chân lý về frame count/FPS.
- Air-dash: bay lướt ngang, áo choàng tung về sau, kiếm hướng trước, khác hẳn slide trượt thấp dưới đất.
- Impact chém: vòng cung trắng/tím lớn `purple_impact` (5 frame × 128×96, 24 fps), không vẽ FX dính vào sheet nhân vật.
- Đuốc: ánh sáng ấm trên nền đá lạnh tối; đuốc là tài nguyên, hao 1.8%/s, châm lại ở Đài Lửa.
- 3 biome: Biome 1 "Ngục Tối" (ngục tối, đá lạnh), Biome 2 "Hầm Mộ Tro Tàn", Biome 3 "Thánh Điện Lò Ngục". Boss: Malakor, Azrael.
- Quy tắc an toàn art (sau sự cố 09/12/2026): chỉ sửa file được nêu tên trong prompt; sheet đã duyệt không được vẽ lại toàn bộ; art phải render/xem trước khi push; ảnh tham khảo để ở `docs/references/`, không để trong `godot/art/`.

## Chưa chốt — không tự suy đoán
- Exact palette values (hex), outline thickness, anti-aliasing policy.
- Pixel cluster size, lighting/shadow rules và parallax depth chi tiết.
- Animation FPS/frame counts/timing cụ thể cho asset MỚI (asset đã có giữ nguyên số liệu trong JSON).

## Approval process
Art Director proposes; Commander approves project-wide changes after a prototype review. Record accepted decisions in `docs/DECISIONS.md`. Asset phải qua cả Art Director lẫn QA duyệt mới được tích hợp; chỉ asset `APPROVED` mới vào production.
