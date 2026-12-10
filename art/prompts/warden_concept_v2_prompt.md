# Prompt Guide — Warden Concept v2 (`concept-v2`)

- **Asset ID:** `char_warden_concept_v2`
- **Linked Spec:** [ASSET_SPEC.md](file:///D:/Job/web-factory/projects/Hell_Gate/art/characters/warden/ASSET_SPEC.md)
- **Owner:** `character-animation`
- **Author:** `art-director`
- **Art Bible Version:** `Draft 0.2 (10/12/2026)`
- **Output Directory:** `art/generated/characters/warden/concept-v2/`

---

## 1. Quy tắc bất biến cho Biến thể v2 (`concept-v2`)

1. **Mục đích v2:** Kết hợp **bản sắc mũ trụ tròn & motif người gác ngục của Warden v1** với **không khí, palette trầm vàng-máu/đỏ-khô, áo choàng thêu viền vàng, kiếm dài trang trí cầu kỳ và bố cục reference sheet 4 khu vực** lấy cảm hứng từ `docs/references/penitent-knight-ref-chatgpt-20261210.png`.
2. **ĐỔI BẮT BUỘC (Cấm giữ lại từ ảnh tham khảo):**
   - **Mũ:** BỎ 100% mũ nhọn *capirote* cao, bỏ đinh/gai trên mũ, bỏ vòng hào quang sau đầu, bỏ cằm hở. THAY BẰNG **mũ trụ tròn kín mặt của Warden v1** (vòm bo tròn, sống mũ thấp, khe mắt + khe thở dọc kiểu song sắt ngục).
   - **Biểu tượng tôn giáo:** BỎ 100% tượng Đức Mẹ ở mép phải, bỏ lá cờ thánh giá vàng, bỏ hình thánh giá thêu trên lưng áo choàng, bỏ hào quang thánh giá, bỏ mọi thánh giá trên chắn tay kiếm/ngực/đai. THAY BẰNG **motif Hell Gate**: song sắt ngục, mắt xích đứt ở thắt lưng, họa tiết hình học chấn song/mắt xích thêu vàng cổ.
   - **Chữ & Tên:** BỎ 100% chữ *"The Penitent Knight"*, câu *"A sinner who never stops seeking redemption."* và mọi chữ/nhãn/watermark khác. **ZERO TEXT** trên toàn bộ ảnh.
   - **FX & Đèn lồng:** BỎ vệt chém trắng dính ở hàng động tác nhỏ, KHÔNG có đèn lồng vắt hông, KHÔNG có sương tím hay halo quanh nhân vật.
3. **2 Khóa kỹ thuật từ Review v1 (Bắt buộc áp dụng đồng bộ):**
   - **Cầm kiếm tay phải** khi nhân vật mặt hướng phải (đồng nhất giữa ảnh chính, góc Front, góc Side và hàng động tác).
   - **Áo choàng quấn cổ phủ 2 vai sau lưng** đồng nhất ở mọi góc nhìn và ô cận cảnh.
4. **Quy trình tham chiếu khuyến nghị khi gọi `generate_image`:**
   - **Bước 1:** Sinh `warden_concept_v2_main.png` trước, truyền `warden_concept_main.png` (v1) làm `ImagePaths` tham chiếu cho **dáng mũ trụ tròn Warden** để AI tuyệt đối không bị trôi sang mũ nhọn. (Không truyền thẳng `penitent-knight-ref-chatgpt-20261210.png` vào `ImagePaths` nếu thấy model bị dính mũ nhọn hoặc tượng tôn giáo — ưu tiên mô tả bằng chữ thật chặt).
   - **Bước 2:** Dùng chính `warden_concept_v2_main.png` đã đạt làm `ImagePaths` tham chiếu khi sinh `warden_reference_sheet_v2.png` để khóa 100% độ đồng bộ mũ, giáp, áo choàng thêu vàng và kiếm.

---

## 2. Prompt 1 — Ảnh Concept Chính v2 (`warden_concept_v2_main.png`)

- **File đích:** `art/generated/characters/warden/concept-v2/warden_concept_v2_main.png`
- **Aspect Ratio khuyến nghị:** `3:4` hoặc `1:1`, toàn thân căn giữa, nền phẳng tối sạch.

### Prompt tiếng Anh (dùng cho `generate_image`)

```text
2D Gothic Dark Fantasy high-craft pixel art character concept of "The Warden", a cursed iron-armored dungeon jailer knight. Full-body standing side-3/4 pose facing right, heavy imposing Gothic stance with tall, long-legged heroic proportions (~7 heads tall excluding the helmet, matching dark fantasy knight anatomy — NOT short or stocky 5.5-head proportions).

Mandatory Helmet (STRICT — Warden Rounded Helmet):
- Closed rounded medieval sallet/barbute dark forged iron helmet with a low hammered ridge crest, narrow horizontal eye slit, and vertical prison-bar breathing slits across the visor, subtle tarnished antique-gold trim along the visor rim. Completely closed face. Strictly NO pointed conical helmet, NO capirote, NO spikes, NO horns, NO halo behind head.

Armor, Cloak & Hell-Gate Motifs:
- Layered dark charcoal-iron plate armor with weathered steel texture, riveted pauldrons, articulated gauntlets and heavy iron greaves/sabatons, accented with subtle tarnished antique-gold trim lines and rivets.
- Broken short iron prison chain links hanging from the dark leather-and-iron belt, worn tattered crimson-oxide tabard strip with antique-gold geometric border hanging at the front waist. Strictly NO hip lantern, NO crosses or religious symbols.
- Heavy tattered cloak in muted dried-crimson / dark oxide-red fabric wrapped tightly around the neck and draped evenly over both shoulders down behind the back to mid-calf, featuring intricate tarnished antique-gold geometric prison-bar embroidery along the ragged jagged hem and seams (NOT bright scarlet red, NO crosses).
- Holding a single ornate long Gothic steel sword ("Warden Blade") firmly in the RIGHT hand (foreground hand facing right), angled downward-forward at about 35 degrees: long slender cold forged steel blade with fuller, intricately forged tarnished antique-gold crossguard and ricasso decorated with iron prison-grate and chain-link motifs (strictly NO cross shape).

Style, Palette & Technical Cleanliness:
- Crisp deliberate dark fantasy pixel art clusters, clean 1px dark colored outline (#0F0B10), muted somber Gothic palette: deep charcoal-umber background (#171316), cold weathered iron (#28252B to #7E7C82), dried oxide-crimson (#4A141C to #82222B), and tarnished blood-gold highlights (#B58B42 to #D6B472) with subtle warm torch rim light along right-facing edges.
- Presented on a clean flat solid dark charcoal background (#171316) with ZERO scenery clutter, ZERO architecture, ZERO halo, ZERO purple mist, ZERO slash VFX, ZERO text, ZERO letters, ZERO watermarks.
```

### Negative Constraints (Kiểm tra bắt buộc — REJECT ngay nếu vi phạm)

```text
NO pointed helmet, NO conical capirote, NO Penitent One, NO helmet spikes, NO halo behind head, NO crown of thorns, NO Catholic crosses, NO religious symbols, NO Virgin Mary statue, NO hip lantern, NO bright neon red cape, NO purple smoke or glowing magic aura, NO sword slash effects, NO text, NO title, NO subtitle, NO watermark, NO sword held in left hand.
```

---

## 3. Prompt 2 — Reference Sheet v2 (`warden_reference_sheet_v2.png`)

- **File đích:** `art/generated/characters/warden/concept-v2/warden_reference_sheet_v2.png`
- **Aspect Ratio khuyến nghị:** `16:9` (khổ ngang rộng chuẩn production sheet 4 khu vực).
- **Tham chiếu `ImagePaths`:** Dùng trực tiếp `warden_concept_v2_main.png` để khóa 100% mũ tròn Warden, giáp, áo choàng thêu vàng và kiếm.

### Prompt tiếng Anh (dùng cho `generate_image`)

```text
2D Gothic Dark Fantasy high-craft pixel art game production character reference sheet for "The Warden", a cursed iron-armored dungeon knight. Organized 4-zone dark-background model sheet layout on a flat clean dark charcoal-umber canvas (#171316). Crisp deliberate pixel art clusters, 1px dark colored outline (#0F0B10). STRICTLY ZERO TEXT, ZERO TITLES, ZERO LABELS, ZERO LETTERS, ZERO NUMBERS, ZERO WATERMARKS anywhere on the image.

Zone 1 — Left Panel (Large Hero Portrait):
- Large full-body standing 3/4 view of The Warden facing right, heavy grounded Soulslike stance on a simple dark stone ledge edge, wearing the exact rounded closed iron Warden helmet (low ridge crest, prison-bar visor slits), dark iron armor with antique-gold trim, broken iron chain on belt, tattered dried-crimson cloak with tarnished antique-gold geometric border wrapped around the neck over both shoulders, holding the ornate long forged-steel Warden Blade in the RIGHT hand angled downward-forward. Strictly NO halo behind head, NO bright glow, NO religious architecture.

Zone 2 — Center-Top (3-View Orthographic Turnaround):
- Front view, Side profile view facing right, and Back view aligned strictly on the same horizontal ground line and head-height line, tall long-legged heroic proportions (~7 heads tall excluding the helmet):
  * Front view: neutral guard stance, holding Warden Blade in right hand, broken belt chain visible, cloak draped over both shoulders.
  * Side profile view facing right: canonical gameplay direction, holding Warden Blade clearly in the RIGHT (foreground) hand, rounded Warden helmet profile, cloak flowing behind.
  * Back view: full tattered dried-crimson cloak draped evenly from neck over both shoulders with tarnished antique-gold geometric prison-grate embroidery along the hem and back seam (strictly NO cross symbol).

Zone 3 — Right Panel (4 Clean Isolated Detail Callouts, NO statues, NO religious banners):
- Top-left callout: Close-up of the rounded closed iron Warden helmet (low ridge crest, horizontal eye slit + vertical prison-bar visor slits, antique-gold rim trim).
- Top-right callout: Close-up of the dark iron layered pauldrons, cuirass chestplate, leather belt with broken iron chain links (NO lantern, NO cross).
- Bottom-left callout: Isolated study of the tattered dried-crimson cloak wrapped around the neck over both shoulders with tarnished antique-gold geometric border embroidery (NO banner pole, NO cross emblem).
- Bottom-right callout: Full vertical isolated view of the ornate "Warden Blade" longsword with forged tarnished antique-gold prison-grate and chain-link crossguard (NO cross emblem).

Zone 4 — Center-Bottom (Action Pose Strip):
- Horizontal row of 5 small clean pixel-art action poses on a thin horizontal ground line, ALL wearing the exact same rounded Warden helmet and holding the sword cleanly with ZERO slash trails or VFX: (1) idle guard facing right, (2) heavy forward stride, (3) overhead sword windup, (4) forward lunge strike, (5) kneeling recovery pose.

Strict Exclusions across ALL 4 zones:
- Strictly NO pointed capirote helmet, NO spiked cone helmet, NO halo, NO Virgin Mary or religious statue, NO Catholic crosses, NO religious banner, NO hip lantern, NO sword slash arc VFX, NO purple mist, NO text or typography of any kind.
```

---

## 4. Hướng dẫn Bản Kiểm Chứng Tỷ Lệ v2 (`warden_v2_104x64_scale_proof.png`) — TÙY CHỌN / ĐỂ SAU KHI CHỐT CHIỀU CAO

- **File đích (nếu dựng kiểm chứng sơ bộ):** `art/generated/characters/warden/concept-v2/warden_v2_104x64_scale_proof.png`
- **Lưu ý cập nhật từ anh Đông:** Chiều cao sprite trong game sẽ được **chốt lại SAU khi anh Đông duyệt bộ concept v2** (KHÔNG ép cứng chiều cao đứng `38–40 px` hay tỷ lệ `5.5 đầu` của v1).
- Nếu dựng bản kiểm chứng trong khung `104×64` ở bước này, giữ đúng tỷ lệ dáng cao chân dài **~7 đầu (không tính mũ)**, chân chạm đất `y = 59`, trục thân `x = 52`, nền trong suốt alpha nhị phân `0/255`, cầm kiếm **tay phải**, áo choàng đỏ khô viền vàng quấn cổ phủ 2 vai, mũ Warden tròn.

---

## 5. Checklist tự kiểm của `character-animation` trước khi gửi duyệt v2

- [ ] **0% mũ capirote / mũ nhọn / gai / hào quang** trên mọi hình (ảnh chính, 3 góc turnaround, ô cận cảnh mũ, và toàn bộ hàng động tác nhỏ).
- [ ] **0% biểu tượng tôn giáo Công giáo Tây Ban Nha** (không tượng Đức Mẹ, không cờ thánh giá, không thánh giá thêu trên áo choàng/kiếm/giáp).
- [ ] **0% chữ / nhãn / tiêu đề / watermark** trên toàn bộ ảnh.
- [ ] **0% FX dính trên nhân vật** (đặc biệt kiểm tra kỹ hàng động tác nhỏ phía dưới không bị dính vệt chém trắng/tím).
- [ ] **Đúng 2 khóa v1:** cầm kiếm **tay phải** khi hướng phải; áo choàng **quấn cổ phủ 2 vai sau lưng** nhất quán ở mọi góc.
- [ ] Đủ 3 file trong `art/generated/characters/warden/concept-v2/` và đã cập nhật metadata vào `art/characters/warden/ASSET_SPEC.md` (giữ trạng thái v2 ở `GENERATED`, không tự đánh dấu `APPROVED`).
