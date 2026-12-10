# Prompt Guide — Warden (Hiệp sĩ Áo choàng đỏ) Concept & Reference Sheet

- **Asset ID:** `char_warden_concept`
- **Linked Spec:** `art/characters/warden/ASSET_SPEC.md`
- **Owner:** `character-animation`
- **Author:** `art-director`
- **Art Bible Version:** `Draft 0.2 (10/12/2026)`
- **Output Directory:** `art/generated/characters/warden/concept/`

---

## 1. Quy tắc bắt buộc trước khi sinh ảnh

1. **Bản sắc bất biến:** Nhân vật là **Warden — Hiệp sĩ Áo choàng đỏ của Hell-Gate** (giáp thép tối rèn thô, mũ trụ kín mặt bo tròn có sống mũ thấp, áo choàng đỏ khô/đất son trầm rách tà, cầm 1 thanh *Kiếm Gác Ngục* `warden_blade`).
2. **Cấm sao chép & cấm chi tiết sai lệch:**
   - KHÔNG vẽ mũ *capirote* nhọn, KHÔNG sao chép Penitent One hay tạo hình game khác.
   - KHÔNG dùng biểu tượng Công giáo Tây Ban Nha (thánh giá, mão gai, tượng thánh). Dùng motif riêng của Hell-Gate: **song sắt ngục, mắt xích đứt, vết cháy xém ánh đuốc, giáp người gác ngục bị nguyền**.
   - KHÔNG vẽ đèn lồng vắt hông (đã bỏ từ GĐ5).
   - KHÔNG vẽ FX dính vào nhân vật (không vầng chém, không khói tím, không tia lửa, không hào quang).
   - KHÔNG có sương tím/halo bán trong suốt quanh viền, KHÔNG có chữ/nhãn đè lên nhân vật.
3. **Lưu giữ hồ sơ:** Khi sinh ảnh bằng `generate_image`, ghi lại chính xác prompt đã dùng, model/ngày sinh và đường dẫn file vào `art/characters/warden/ASSET_SPEC.md`. Không tự đổi Status sang `APPROVED`.

---

## 2. Prompt 1 — Ảnh Concept Chính (`warden_concept_main.png`)

- **File đích:** `art/generated/characters/warden/concept/warden_concept_main.png`
- **Aspect Ratio khuyến nghị:** `1:1` (hoặc `3:4`), toàn thân căn giữa, chừa lề thoáng xung quanh.
- **Mục tiêu:** Chốt silhouette, dáng đứng nặng/chắc kiểu Soulslike, chất liệu giáp thép tối + áo choàng đỏ khô + kiếm `warden_blade` và độ đọc rõ trên nền ngục tối.

### Prompt tiếng Anh (dùng cho `generate_image`)

```text
2D Gothic Dark Fantasy high-craft pixel art character concept of "The Warden", a cursed dungeon jailer knight in dark forged iron armor and a tattered dried-crimson cloak. Full-body standing side-3/4 view facing right, heavy grounded Soulslike stance with knees slightly bent and feet firmly planted on an even horizontal ground line. Compact, sturdy silhouette (not overly tall or lanky) designed for a 2D side-scrolling action game where bosses tower 3x to 6x taller.

Armor & Identity:
- Rounded closed medieval sallet/barbute iron helmet with a low hammered iron ridge crest and a narrow vertical-T prison-bar visor slit (no pointed capirote, no horns, no plumes, no religious symbols).
- Layered dark charcoal-slate forged steel plate armor with subtle prison-grate etchings, weathered dents, riveted pauldrons, heavy iron greaves and sabatons, and a short broken iron chain link hanging at the left belt buckle. No hip lantern.
- Heavy tattered cloak in muted dried-crimson / dark oxide-red fabric draped over the shoulders and flowing down behind the back to mid-calf with jagged worn hem and deep maroon fold shadows (NOT bright neon red).
- Holding a single straight Gothic steel longsword ("Warden Blade") in the right hand angled slightly downward-forward, featuring a prison-bar crossguard and cold forged steel blade with subtle fuller.

Style, Lighting & Technical Clarity:
- Crisp deliberate pixel art clusters, clean 1px dark colored outline (#0F0B10), zero blurry AI downscale noise, zero purple haze or glowing magic aura.
- High-contrast 3-value grouping for instant readability against a dark dungeon background: deep iron shadows, muted steel midtones, cool silver specular edge highlights, and subtle warm amber torch rim light catching the right-facing helmet edge, chest plate, and sword bevel.
- Presented on a clean solid flat very dark stone-charcoal background (#121016) with zero scenery clutter, zero text, zero UI labels, zero weapon slash VFX, and zero smoke.
```

### Negative Constraints (kiểm tra & loại bỏ nếu xuất hiện)

- `NO pointed conical helmet / capirote, NO Penitent One design, NO Catholic crosses or crown of thorns, NO hip lantern, NO bright scarlet/neon red cape, NO purple smoke or lavender glow halo, NO floating slash effects, NO blurry painterly anti-aliasing, NO text or watermark, NO background architecture clutter.`

---

## 3. Prompt 2 — Reference Sheet (`warden_reference_sheet.png`)

- **File đích:** `art/generated/characters/warden/concept/warden_reference_sheet.png`
- **Aspect Ratio khuyến nghị:** `16:9` (khổ ngang rộng để dàn đủ 3 góc nhìn + 4 ô cận cảnh không chồng lấn).
- **Mục tiêu:** Làm tài liệu tham chiếu hình khối, tỷ lệ, cấu tạo từng bộ phận và điểm neo áo choàng/kiếm cho toàn bộ quá trình vẽ lại hoặc chuẩn hóa animation `104×64` sau này.

### Prompt tiếng Anh (dùng cho `generate_image`)

```text
2D Gothic Dark Fantasy pixel art character turnaround and detail reference sheet for "The Warden", a cursed iron-armored dungeon knight with a tattered dried-crimson cloak. Clean organized game-production model sheet layout on a flat neutral dark slate background (#18161E), crisp pixel clusters, 1px dark colored outline (#0F0B10), zero text labels overlapping the character, zero magic VFX, zero purple mist.

Left half — 3 Full-Body Orthographic Views aligned strictly on the same horizontal ground line and head-height line (sturdy 5.5-head proportions, compact grounded Soulslike build):
1. Front view (neutral heavy guard stance, cape hanging symmetrically behind shoulders).
2. Side profile view facing right (canonical gameplay direction, showing exact helmet curve, shoulder pauldron profile, cape attachment anchor at collar/back, sword length about 70% of character height).
3. Back view (showing full tattered dried-crimson cloak drapery, ragged lower hem, iron collar clasp, and belt chain detail).

Right half — 4 Clean Callout Detail Studies (spaced neatly apart, no overlapping text):
1. Close-up of the rounded closed iron helmet with low ridge crest and narrow prison-bar visor slit (front-3/4 and side).
2. Close-up of layered riveted iron pauldrons, chest cuirass with subtle prison-grate motif, and broken chain belt clasp (no lantern).
3. Close-up of the dried-crimson / oxide-red cloak fabric shading folds, shoulder clasp anchor, and jagged torn hem.
4. Full isolated view of "Warden Blade" — straight Gothic forged steel longsword with prison-bar iron crossguard, dark leather-wrapped grip, and notched iron pommel.

Palette & Material Consistency:
- Dark forged iron/slate armor with cool steel edge speculars and subtle warm amber torch rim lighting.
- Dried-crimson / muted oxide-red cloak (never bright blood-red).
- Strictly NO capirote pointed helmet, NO religious crosses, NO hip lantern, NO purple aura/smoke, NO blurry gradients, NO watermark.
```

### Ghi chú bổ sung cho `character-animation` khi hoàn thiện Reference Sheet

- Nếu tool sinh ảnh tạo ra chữ bị lỗi chính tả (gibberish text) trên sheet, **yêu cầu xóa sạch chữ** hoặc sinh lại với nền sạch; mọi thông số tỷ lệ (`104×64`, `y=59`, chiều cao đứng `38–40 px`, dài kiếm `26–28 px`, điểm neo áo choàng) đã được khóa bằng số liệu trong `art/characters/warden/ASSET_SPEC.md` — không cần AI tự viết chữ lên ảnh.
- Ảnh concept chính (`warden_concept_main.png`) nên được sinh và chọn phương án tốt nhất **trước**, sau đó dùng chính ảnh đó làm `ImagePaths` tham chiếu khi sinh `warden_reference_sheet.png` để khóa đồng bộ 100% thiết kế mũ, giáp, áo choàng và kiếm.

---

## 4. Checklist tự kiểm của `character-animation` trước khi gửi Art Director duyệt

- [ ] Đúng bản sắc Hiệp sĩ Áo choàng đỏ Hell-Gate (mũ trụ bo tròn có sống mũ thấp, giáp thép tối, áo choàng đỏ khô/đất son trầm, kiếm `warden_blade`).
- [ ] Không có mũ capirote, không có biểu tượng Công giáo Tây Ban Nha, không có đèn lồng vắt hông.
- [ ] Không có sương tím, không có halo/vầng chém/FX dính trên nhân vật, không có chữ đè lên hình.
- [ ] Dáng đứng nặng/chắc kiểu Soulslike, mặt hướng phải (ở ảnh chính và góc bên của reference sheet), chân đứng phẳng cùng 1 đường ground line.
- [ ] Tỷ lệ gọn (~5.5 đầu), giáp chân chắc khỏe, độ dài kiếm nhất quán (~70% chiều cao thân), đọc rõ silhouette trên nền tối.
- [ ] Đã lưu đủ 2 file vào `art/generated/characters/warden/concept/` và cập nhật mục Generation metadata trong `art/characters/warden/ASSET_SPEC.md`.
