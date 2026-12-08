# Skill: pixelfx — hiệu ứng pixel-art cho game

Thư viện 244 hiệu ứng pixel-art, mỗi cái là một đoạn code nhỏ (MIT, dùng
thương mại được). Repo đã clone sẵn ở `tools/pixelfx/`. Hiệu ứng là code,
không phải ảnh — không lấy asset từ game khác.

## Tìm hiệu ứng

Mỗi hiệu ứng là 1 file `src/fx/<nhóm>/<tên>.js`. Các nhóm: moves, fire,
explosions, water, ice, lightning, sci-fi, melee, impacts, projectiles,
spawn & death, arcane, holy, shadow, status, nature, weather, ui, pickups,
transitions, critters. Ví dụ: `fire/torch` (đuốc), `melee/sword-slash`
(chém kiếm), `ice/frost-nova`, `shadow/dark-explosion`.

## Dùng trong game web (canvas / Phaser / PixiJS)

```js
import { createFrame, clearFrame, createFx, composite } from "pixelfx";
import * as frostNova from "pixelfx/fx/ice/frost-nova";
const frame = createFrame(320, 180);
const fx = createFx(frostNova, { x: 160, y: 140 });
// mỗi tick: fx.update(dt); clearFrame(frame); fx.draw(frame, "back");
// drawCharacters(); fx.draw(frame, "front"); composite(...); putImageData
```

## Dùng trong Godot / Unity (xuất sprite sheet)

```bash
node tools/render.mjs <nhóm>/<tên> --sheet
# vd: node tools/render.mjs fire/torch --sheet
```

Ra file PNG trong suốt + JSON kiểu Aseprite (frame, thời lượng, fps,
pivot) mà Godot / Unity đọc được. `node tools/sheets.mjs` xuất cả thư viện.

## Đổi màu không cần sửa code

Mọi hiệu ứng nhận `palette` (dãy màu tối → sáng). Ví dụ lửa cháy xanh:
đổi palette thành các màu xanh, giữ nguyên code hiệu ứng.

## Acting — cái làm cú đánh nặng tay (quan trọng nhất)

61 hiệu ứng có nhân vật + 12 đòn đánh được dàn thành: wind-up → trúng →
recovery, kèm hit-stop (đứng hình khi chạm đòn), rung màn hình, đẩy lùi.
Timing là dữ liệu thuần trong `act` của hiệu ứng (hoặc `meta.pixelfx.act`
trong JSON sprite sheet): `windup`, `recovery`, `hits` với `t` (thời điểm)
và `freeze` (thời gian đứng hình, vd 0,14 giây).

Cách dùng trong engine: bắt đầu animation wind-up của nhân vật trước
hiệu ứng đúng `windup` giây; tới mỗi `hit`, dừng cập nhật mọi thứ trong
`freeze` giây.

## Tự làm hiệu ứng mới

```bash
node tools/new.mjs <nhóm>/<tên-mới>   # tạo file mẫu
node tools/render.mjs <nhóm>/<tên-mới> # xem contact sheet, sửa chỗ xấu nhất, render lại
node tools/check.mjs <nhóm>/<tên-mới>  # kiểm tra lỗi tràn, đường nối, random không seed
```

## Cách vẽ (để hiểu khi debug)

Hai buffer: `color` (màu) + `light` (phát sáng cộng thêm). Thứ nóng trông
nóng thật nhờ buffer `light`. Mọi số ngẫu nhiên đều theo `seed` nên frame
nào cũng giống nhau mỗi lần chạy.
