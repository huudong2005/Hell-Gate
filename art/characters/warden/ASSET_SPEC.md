# Asset Specification — Warden (Protagonist Concept & Reference)

- **Asset ID:** `char_warden_concept`
- **Display name:** `Warden — Hiệp sĩ Áo choàng đỏ (Concept & Reference Sheet)`
- **Type:** `character` (Concept & Reference Foundation)
- **Owner:** `character-animation`
- **Reviewer:** `art-director, qa`
- **Art Bible version:** `Draft 0.2 (10/12/2026)`
- **Status:** `GENERATED`
- **Intended use/scene:** Chuẩn hình ảnh gốc (Visual North Star) cho nhân vật chính Warden xuyên suốt toàn bộ game (`Player.tscn`, Biome 1–3) và làm tài liệu tham chiếu bắt buộc trước khi vẽ/chuẩn hóa bất kỳ animation sheet mới nào trong `godot/art/knight/`.
- **Prompt:** [warden_concept_prompt.md](file:///D:/Job/web-factory/projects/Hell_Gate/art/prompts/warden_concept_prompt.md)
- **References and rights/source:**
  - Tài sản hiện có trong repo dự án Hell-Gate: `godot/art/knight_red_cape.png`, `godot/art/knight/idle.png`, `run.png`, `combo1.png`, và 8 sheet `tam` (`slide.png`, `plunge.png`, `parry.png`, `execution.png`, `charge.png`, `ledge_grab.png`, `wall_climb.png`, `prayer_cast.png`).
  - Tham khảo cảm giác thể loại Gothic Dark Fantasy từ *Blasphemous* ở mức không khí/nhịp nặng (KHÔNG sao chép thiết kế, nhân vật, biểu tượng hay asset của game khác).
- **Generation tool/model/date:**
  - `warden_concept_main.png`: `generate_image` (2026-12-10), chuyển đổi lossless sang 32-bit RGBA PNG bằng `.NET System.Drawing`.
  - `warden_reference_sheet.png`: `generate_image` với `ImagePaths` tham chiếu trực tiếp ảnh gốc `warden_concept_main` để đồng bộ 100% thiết kế (2026-12-10), chuyển đổi lossless sang 32-bit RGBA PNG bằng `.NET System.Drawing`.
  - `warden_104x64_scale_proof.png`: Hand-crafted pixel-cluster script bằng Python chuẩn (`zlib`/`struct`, 2026-12-10) bám sát silhouette và bảng màu `PROPOSED` của `warden_concept_main.png` để kiểm chứng tỷ lệ thực ở độ phân giải game `104×64`.
- **Original file:**
  1. `art/generated/characters/warden/concept/warden_concept_main.png` (`1024×1024 px`, RGBA, alpha nhị phân `{255}`, `0` pixel bán trong suốt `1..254`, `1,081,124 bytes`)
  2. `art/generated/characters/warden/concept/warden_reference_sheet.png` (`1344×756 px`, RGBA, alpha nhị phân `{255}`, `0` pixel bán trong suốt `1..254`, `1,238,386 bytes`)
  3. `art/generated/characters/warden/concept/warden_104x64_scale_proof.png` (`104×64 px`, RGBA nền trong suốt, alpha nhị phân `{0, 255}`, `0` pixel bán trong suốt `1..254`, `751 bytes`, bbox `(30,20)..(82,59)`, cao đứng `40 px`, chân chạm `y = 59`, trục thân `x = 52.0`, chiều dài kiếm `26.83 px`)
- **Edited file:** `[NONE — 2 ảnh concept/reference sạch ngay từ lượt sinh đầu (không gibberish text, không halo/sương tím, không cần tẩy chữ); chỉ chuyển định dạng JPG→PNG lossless và tự xây bản kiểm chứng tỷ lệ 104×64]`
- **Dimensions/frame layout:**
  - Concept & Reference Sheet: ảnh tĩnh độ phân giải cao (khuyến nghị `1:1` hoặc `3:4` cho concept chính; `16:9` cho reference sheet), hiển thị rõ cụm pixel sắc nét.
  - Target sprite sản xuất sau này (đã chốt trong Art Bible & `knight_red_cape.json`): **`104×64 px` / frame**, ngang 1 hàng (`row: 0`).
- **Pivot/anchor/ground line:**
  - Target sprite trong game: `pivot: [52, 59]`, `offset: [0, -27]`, **chân chạm đất tại `y = 59`** trong khung `104×64`.
  - Điểm neo áo choàng: móc khóa sắt ở cổ áo / 2 cầu vai sau lưng (cố định vị trí neo qua mọi animation).
- **Godot import settings:** N/A ở bước Concept (`art/generated/` không đưa vào `godot/`). Khi sang bước sprite sản xuất: `Nearest` filter, không mipmap, alpha nhị phân `0/255`.
- **QA findings:** `QA PASS kỹ thuật` (2026-12-10, kiểm tra code + headless bằng Python decoder, KHÔNG chơi thử, `0` lỗi chặn):
  - **Format & Alpha nhị phân `0/255`:** Cả 3 file PNG 8-bit RGBA (`warden_concept_main.png` `1024×1024`, `warden_reference_sheet.png` `1344×756`, `warden_104x64_scale_proof.png` `104×64`) có **`0` pixel bán trong suốt (`1..254`)**, kích thước & dung lượng khớp 100% spec.
  - **Scale proof `104×64`:** BBox `(30,20)..(82,59)`, 1 thành phần liên thông (`909 px` opaque, `5,747 px` transparent), **chân chạm đúng `y=59`**, cao **`40 px`** (đạt `38–40 px`), không chạm mép biên, đúng 19 màu `PROPOSED` (0 màu ám tím).
  - **Phạm vi & Production:** `godot/art/knight/` không bị chạm (`git status` sạch); `python tools/knight_sheet/qa_knight_sheets.py` **PASS** (`26 file, 135 frame`).
  - **Ghi chú minor (trùng nhận xét Art Director):** Đồng bộ tay cầm kiếm (`handedness`: tay trái xa camera ở ảnh chính/Front vs tay phải gần camera ở góc Side) trước bước sản xuất sprite `104×64`.
- **Art review:** `ART-DIRECTOR PASS — chờ anh Đông duyệt cuối` (2026-12-10, giữ nguyên `Status: GENERATED`, chưa đổi sang `APPROVED`/`INTEGRATED`).
  - **Concept chính (`warden_concept_main.png`) & Reference Sheet (`warden_reference_sheet.png`):** **ĐẠT XUẤT SẮC.** Đúng 100% bản sắc Hiệp sĩ Áo choàng đỏ Hell-Gate (mũ trụ kín bo tròn sống mũ thấp + khe mắt song sắt ngục, giáp thép tối trung tính đã khử hoàn toàn ám tím, áo choàng đỏ khô/đất son trầm rách tà có shading sâu, mắt xích đứt ở đai hông, kiếm `warden_blade` cân đối; KHÔNG đèn lồng, KHÔNG Penitent One/capirote, KHÔNG biểu tượng Công giáo Tây Ban Nha). Dáng nặng/chắc kiểu Soulslike (~5.5 đầu), sạch tuyệt đối (0 chữ lỗi, 0 halo/sương tím, 0 FX dính nhân vật). Độ nhất quán giữa ảnh chính và 3 góc turnaround + 4 cận cảnh rất cao (~95–98%).
  - **Ghi chú khóa trước khi sang bước sản xuất sprite `104×64` (không chặn duyệt Concept):**
    1. *Thống nhất tay cầm kiếm:* Ảnh chính & góc Front cầm kiếm tay trái, còn góc Side cầm tay phải; khi vẽ animation gameplay hướng phải cần khóa cứng cầm kiếm tay phải/phía trước (như góc Side) để lưỡi kiếm không bị che sau thân.
    2. *Thống nhất điểm neo áo choàng:* Dùng kiểu choàng quấn cổ phủ 2 vai sau lưng (như ảnh chính & 3 góc turnaround) thay vì khuy lệch vai ở ô cận cảnh.
    3. *Về `warden_104x64_scale_proof.png`:* Đạt vai trò **chứng minh tỷ lệ & kỹ thuật** (`40 px` cao, `y=59`, kiếm `26.8 px`, alpha `0/255`), nhưng hình khối còn thô kiểu script (ống chân dày cộm, nếp áo chia múi đều, các chấm rim light cam 1 px rời rạc dễ nhìn nhầm thành đinh vàng) — **chỉ dùng kiểm chứng tỷ lệ, KHÔNG dùng làm khuôn pixel sản xuất cuối**.
- **Integration verification:** `PENDING` *(Concept không tích hợp trực tiếp vào `godot/`; chỉ dùng làm chuẩn duyệt cho bước sprite tiếp theo)*

---

## 1. Phân tích đối chiếu hiện trạng: Sheet gốc vs 8 Sheet `tam`

Khảo sát trực tiếp `godot/art/knight_red_cape.png`, nhóm gốc (`idle.png`, `run.png`, `combo1.png`), nhóm 8 sheet `tam` (`slide.png`, `plunge.png`, `parry.png`, `execution.png`, `charge.png`, `ledge_grab.png`, `wall_climb.png`, `prayer_cast.png`), cùng `knight_red_cape.json`, `extract_knight_sheet.py` và `qa_knight_sheets.py`:

### 1.1. Bảng đối chiếu kỹ thuật & thị giác

| Hạng mục | Nhóm gốc (`idle`, `run`, `combo1`... tách từ `knight_red_cape.png`) | Nhóm 8 sheet `tam` (`slide`, `plunge`, `parry`, `execution`, `charge`, `ledge_grab`, `wall_climb`, `prayer_cast`) | Nhận xét độ lệch |
|---|---|---|---|
| **Nguồn tạo lập** | Tách tự động từ sheet AI độ phân giải lớn (`242×149`/frame → scale `~0.43` xuống `104×64`, area-average + ngưỡng alpha `>=128` → `0/255`). | Cắt ghép/tái sử dụng (kitbash) trực tiếp các pose có sẵn từ `knight_red_cape.png` cho 8 hành động mới. | Cùng gốc pixel nhưng 8 sheet `tam` bị ép pose cũ vào hành động mới → sai ngữ nghĩa chuyển động. |
| **Chiều cao thực tế trong `104×64`** *(đo trực quan từ PNG)* | Đứng thẳng (`idle`): **~36–39 px** (đỉnh mũ `y ≈ 21–23` → gót chân `y = 59`). Chạy (`run`): **~34–36 px**. | Đứng tấn (`parry`, `charge`, `prayer_cast`): **~35–38 px**. `slide`: **~28–32 px** (vẫn cao, chưa rạp sát sàn khớp collider `14×16 px`). `plunge`/`ledge_grab`/`wall_climb`: **~36–44 px** (do dính vệt nhọn nhô lên trên mũ). | Chiều cao đứng tương đồng (~36–39 px), nhưng `slide` quá cao còn `plunge`/`climb` bị phình chiều cao giả do artifact. |
| **Tỷ lệ Đầu / Thân / Chân / Kiếm** *(đo trực quan từ PNG)* | **~5.5–6 đầu**: đầu mũ `~6–7 px`, thân+vai `~12–13 px`, chân `~16–18 px` (ống chân hơi mảnh `~2–3 px`). Kiếm ở `combo1` dài **~20–24 px** (~0.58× chiều cao), biến mất ở `idle`/`run`. | Đầu/thân/chân giữ nguyên khung gốc nhưng **kiếm biến dạng nặng**: dài vọt **~30–34 px** ở `execution` f3–f4; ngắn ~20 px ở `parry`/`charge`; biến mất ở `slide`, `prayer_cast`, `wall_climb`, `ledge_grab`, `plunge` f2–f3. | **Lệch nghiêm trọng độ nhất quán vũ khí** (`warden_blade` lúc dài, lúc ngắn, lúc biến mất). |
| **Đường chân chạm đất (`y=59`)** | Đã căn `y=59` bởi `extract_knight_sheet.py`, QA PASS (`±1 px`). | Đã hạ 1 px về `y=59` cho nhóm đứng đất (`slide`, `parry`, `charge`, `execution`, `prayer_cast`), QA PASS. | Đạt kỹ thuật `y=59`, nhưng `execution` f3–f4 ngả người sau làm trọng tâm lệch hẳn so với f0–f2 và f5. |
| **Mật độ chi tiết (Pixel density)** | **Downscaled painterly/AI**: quá nhiều pixel chuyển sắc nhỏ lẻ (micro-noise/internal AA), thiếu mảng màu cụm (pixel cluster) sạch. | Giống nhóm gốc (mờ cụm) + thêm **artifact cắt ghép**: mép áo choàng bên trái bị cắt thẳng đứng (`slide` f0), sợi ngang thừa sau lưng (`slide` f2–f3), mảnh kiếm dính sau mũ như cặp sừng (`ledge_grab` f0–f1, `wall_climb` f1–f3, `plunge` f2–f3). | Không đạt chuẩn pixel art sắc nét ở `480×270 Nearest`; lộ rõ lỗi cắt ghép ở nhóm `tam`. |
| **Độ dày & tính chất Outline** | Viền mỏng `~1 px` không đều, nhiều đoạn bị vỡ/hòa vào bóng giáp tím-xám đậm (`broken/soft dark outline`). | Tương tự nhóm gốc; các cạnh cắt ghép có rìa răng cưa gắt hơn. | Thiếu chính sách outline nhất quán; dễ lẫn vào nền đá tối khi thiếu ánh đuốc. |
| **Màu sắc thực tế đang dùng** | Giáp **tím-xám lạnh (violet-slate)** ám sắc oải hương (`lavender` highlight) mạnh do nguồn AI có sương tím; áo choàng đỏ rượu vang sẫm (`crimson-maroon`). | Giống hệt bảng màu ám tím của sheet gốc. | **Lệch tông màu** với Art Bible GĐ6 (đá vôi tro + gỉ sắt + ánh đuốc ấm); ám tím làm giáp trông như ma pháp thay vì thép rèn ngục tối. |

### 1.2. 5 Điểm lệch cốt lõi cần giải quyết dứt điểm

1. **Lệch Readability hành động ở 8 sheet `tam`:** `parry` và `charge` gần như trùng hình nhau; `prayer_cast` dùng lại `interact`; `slide` dùng lại `dash`; `plunge` thiếu tư thế đâm kiếm xuống; `ledge_grab`/`wall_climb` dùng lại `fall`/`jump`.
2. **Lệch cấu tạo mũ & artifact:** Mảnh kiếm/vệt cũ dính sát đỉnh mũ ở `plunge`/`ledge_grab`/`wall_climb` tạo ảo giác mũ có sừng/tai nhọn, phá vỡ bản sắc mũ trụ bo tròn.
3. **Lệch vũ khí `warden_blade`:** Chiều dài và sự hiện diện của kiếm không ổn định giữa các animation.
4. **Lệch chất liệu pixel (Downscaled AI vs Crisp Pixel Art):** Micro-noise và ám sắc tím-oải hương làm giảm độ sắc nét ở viewport `480×270 Nearest`.
5. **Dáng đứng hơi mảnh ở phần chân:** Ống chân `2–3 px` chưa đủ cảm giác nặng/chắc kiểu Soulslike.

---

## 2. Chuẩn Phong Cách Duy Nhất Được Chọn (Single Unified Visual Standard)

Art Director chọn **1 chuẩn duy nhất** làm nền tảng cho Concept và toàn bộ pipeline Warden về sau:

### **"Grounded Iron Warden" — Crisp 2D Gothic Dark Fantasy Pixel Art**

1. **Giữ trọn bản sắc hiện có, nâng cấp độ sạch & trọng lượng:**
   - Giữ nguyên nhân vật **Hiệp sĩ Áo choàng đỏ giáp thép tối**, không thiết kế nhân vật khác.
   - Chuyển từ chất liệu "AI downscaled mờ + ám tím" sang **pixel art cụm màu sắc nét (deliberate pixel clusters)**, sạch cạnh, tối ưu cho `480×270 Nearest`.
2. **Khóa hình thể & tỷ lệ gọn (để Boss to gấp 3–6 lần):**
   - Chiều cao đứng mục tiêu trong frame `104×64`: **`38–40 px`** (từ đỉnh sống mũ `y ≈ 19–21` đến đế giày `y = 59`). Chiếm ~14–15% chiều cao viewport `270 px`, bảo đảm Boss cao `110–220 px` tạo cảm giác áp đảo.
   - Tỷ lệ: **`~5.5 đầu`** — Đầu mũ `7–8 px`, Thân+vai `13–14 px`, Chân+giáp ống `17–18 px`.
   - Tăng độ dày chắc cho giáp ống chân (`4–5 px`), bả vai phân tầng rõ và thế đứng hạ trọng tâm nhẹ để đạt cảm giác **nặng/chắc kiểu Soulslike**.
3. **Khóa vũ khí `warden_blade` nhất quán:**
   - Chiều dài chuẩn: **`26–28 px`** (`~0.68–0.72×` chiều cao đứng của nhân vật).
   - Thiết kế: Kiếm thẳng Gothic lưỡi thép lạnh có rãnh máu mảnh, chắn tay dạng thanh song sắt ngục rèn thô, chuôi bọc da tối, đốc kiếm sắt có khía.
   - Luôn hiện diện rõ ràng (cầm tay trong chiến đấu/đứng sẵn sàng), không co giãn tùy tiện giữa các động tác.
4. **Khóa cấu trúc áo choàng đỏ:**
   - Điểm neo cố định tại **vòng cổ sắt & 2 cầu vai sau lưng**, che phần vai lưng và buông tới ngang bắp chân (`~65–70%` chiều cao từ vai xuống đất), đuôi áo rách răng cưa bất đối xứng nhẹ.
   - Có phân tầng nếp gấp (shadow / midtone / rim) rõ bằng cụm màu, không bệt phẳng.
5. **Khóa Outline & Value Grouping (`PROPOSED` — kiểm chứng qua Concept):**
   - **Outline:** `1 px` tối có màu (colored dark outline, `#0F0B10` / `#14121A`), KHÔNG dùng `#000000` kịt, KHÔNG anti-aliasing viền ngoài.
   - **3 tầng Value rõ rệt:** Bóng sâu (`10–25%`), Trung gian giáp thép & áo choàng (`30–50%`), Specular thép lạnh + Rim light ấm từ ánh đuốc (`65–85%`) giúp tách silhouette tức thì khỏi nền ngục tối.
   - **Loại bỏ hoàn toàn ám tím (lavender cast)** khỏi giáp thép và lưỡi kiếm.

---

## 3. Brief Tạo Hình & Bản Sắc Nhân Vật

- **Vai trò & Cảm giác:** *The Warden* — người gác ngục bị nguyền rủa, trầm mặc, bền bỉ, mang sức nặng của sắt rèn và tro tàn địa ngục.
- **Các chi tiết nhận diện bắt buộc:**
  1. **Mũ trụ sắt kín mặt bo tròn:** Dạng sallet/barbute kín mặt cổ điển, có sống mũ thấp rèn tay (`low iron ridge`) và khe mắt chữ T hẹp gợi hình **song sắt ngục**.
  2. **Giáp vai & ngực nhiều lớp:** Giáp tấm thép tối có đinh tán, vết xước chiến trận và hoa văn khía song sắt kín đáo; thắt lưng sắt có **đoạn mắt xích đứt ngắn** bên hông trái (motif người gác ngục bị nguyền).
  3. **Áo choàng đỏ khô / đất son trầm:** Dày nặng, tả tơi ở gấu áo, khóa chặt ở vai bằng khuy sắt tối.
  4. **Kiếm Gác Ngục (`warden_blade`):** Vũ khí duy nhất của game, cầm tay phải, dáng kiếm sắt thực chiến nặng tay.
- **Danh sách CẤM TUYỆT ĐỐI:**
  - KHÔNG sao chép Penitent One hoặc bất kỳ nhân vật nào của *Blasphemous* / game khác.
  - KHÔNG mũ *capirote* nhọn, KHÔNG sừng, KHÔNG lông vũ trang trí.
  - KHÔNG biểu tượng Công giáo Tây Ban Nha (thánh giá, mão gai, huy hiệu tôn giáo thực).
  - KHÔNG có đèn lồng vắt hông (đã bỏ hoàn toàn ở GĐ5; ánh sáng đuốc xử lý bằng `PointLight2D` riêng).
  - KHÔNG có FX dính lên nhân vật (không vệt chém, không khói tím, không hào quang ma thuật).

---

## 4. Bảng Màu & Chất Liệu Đề Xuất (`PROPOSED`)

> **Lưu ý:** Toàn bộ mã hex dưới đây đang ở trạng thái **`PROPOSED`** (chưa chốt vào `ART_BIBLE.md` cho đến khi Concept được duyệt và kiểm chứng trên nền Biome 1–3). Tham chiếu định hướng tương phản từ `docs/DESIGN.md §12`.

| Nhóm chất liệu | Vai trò | Mã Hex (`PROPOSED`) | Ghi chú sử dụng |
|---|---|---|---|
| **Outline / Deep Shadow** | Viền ngoài `1 px`, khe giáp sâu nhất | `#0F0B10` *(PROPOSED)*, `#18161E` *(PROPOSED)* | Tối có màu (không dùng `#000000` kịt), tách hình sạch |
| **Giáp thép tối (Iron / Slate / Charcoal)** | Shadow → Midtone → Edge Specular | `#23252F` *(PROPOSED)* → `#383C4A` *(PROPOSED)* → `#565E70` *(PROPOSED)* → `#8C97AB` *(PROPOSED)* | Thép lạnh trung tính (đã khử ám tím); điểm sáng sắc `#B8C2D4` *(PROPOSED)* chỉ dùng tiết chế 1–2 px cạnh sắc |
| **Áo choàng đỏ khô / Đất son trầm** | Shadow sâu → Base trầm → Highlight vải | `#330D14` *(PROPOSED)* → `#5C1822` *(PROPOSED)* → `#82242E` *(PROPOSED)* → `#9E3339` *(PROPOSED)* | Đỏ khô/đất son trầm có shading. **CẤM dùng đỏ tươi (`#D82020`+)** — đỏ tươi dành riêng cho máu/sát thương |
| **Kiếm Gác Ngục (`warden_blade`)** | Chuôi/Chắn sắt → Thân lưỡi → Mép sắc | `#2C2629` *(PROPOSED)*, `#4F5666` *(PROPOSED)* → `#8A94A6` *(PROPOSED)* → `#C6CEDE` *(PROPOSED)* | Sáng hơn giáp thân 1 bậc để đọc rõ quỹ đạo chém & parry trên nền tối |
| **Chi tiết gỉ sắt / Xích / Da tối** | Mắt xích đứt, dây đai, viền gỉ cũ | `#3B2822` *(PROPOSED)*, `#5E3E30` *(PROPOSED)* | Gắn kết tự nhiên với palette Biome 1–3 |
| **Điểm nhấn ấm ánh đuốc (Torch Rim Light)** | Rim light hắt từ hướng ánh đuốc lên mép giáp/mũ/kiếm | `#B8782A` *(PROPOSED)*, `#E2A84B` *(PROPOSED)* | Chỉ đặt mảng mảnh `1 px` trên cạnh đón sáng ấm để tách silhouette khỏi nền đá lạnh |

---

## 5. Yêu Cầu 2 Sản Phẩm Concept Bàn Giao

`character-animation` tạo 2 ảnh lưu tại `art/generated/characters/warden/concept/`:

### Sản phẩm 1: Ảnh Concept Chính (`warden_concept_main.png`)
- **Tư thế:** Đứng toàn thân, mặt hướng phải (hướng gameplay chuẩn), dáng nặng/chắc kiểu Soulslike (gối hơi chùng, vai vững, trọng tâm thấp).
- **Silhouette:** Đọc rõ tức thì trên nền tối (đầu mũ bo tròn + khối vai giáp + tam giác tà áo choàng rách phía sau + đường thẳng kiếm `warden_blade` bên tay phải).
- **Tỷ lệ:** Gọn, chắc (~5.5 đầu), bảo đảm cảm giác nhỏ gọn trước các Boss cao gấp 3–6 lần.
- **Nền & Độ sạch:** Nền phẳng tối trung tính (hoặc trong suốt sạch) không cảnh nền rối, không sương tím, không halo, không chữ nhãn, không FX.

### Sản phẩm 2: Reference Sheet (`warden_reference_sheet.png`)
- **Bố cục chuẩn gồm 2 phần tách biệt, không chồng chữ lên nhân vật:**
  1. **3 góc nhìn toàn thân (Turnaround)** căn thẳng cùng 1 đường mặt đất (ground line) và cùng đường đỉnh đầu:
     - Mặt trước (Front)
     - Mặt bên hướng phải (Side — hướng gameplay chuẩn)
     - Mặt sau (Back — rõ cấu trúc rủ và tà rách của áo choàng đỏ)
  2. **4 cụm cận cảnh chi tiết (Callouts):**
     - Cận cảnh mũ giáp (sống mũ thấp, khe mắt song sắt)
     - Cận cảnh giáp vai / giáp ngực / khóa đai có mắt xích đứt (không đèn lồng)
     - Cận cảnh chất liệu & nếp gấp áo choàng đỏ khô + điểm neo ở cổ/vai
     - Cận cảnh toàn bộ Kiếm Gác Ngục (`warden_blade`)
- **Thông số tỷ lệ khóa kèm theo Reference Sheet (áp dụng khi chuyển sang sprite `104×64`):**
  - Khung sprite chuẩn: `104×64 px`
  - Chiều cao nhân vật đứng: `38–40 px` (từ `y ≈ 19–21` đến `y = 59`)
  - Đường chân chạm đất: `y = 59`, trục thân `x = 52`
  - Chiều dài kiếm `warden_blade`: `26–28 px` (~70% chiều cao đứng)
  - Điểm neo áo choàng: cổ áo & mặt sau cầu vai

---

## 6. Ràng Buộc Kỹ Thuật & Tiêu Chí Duyệt Bước Concept

- **Ràng buộc cho Concept:**
  - Không có sương tím, không có nền giả/halo phát sáng quanh viền, không có chữ nhãn đè lên nhân vật, không có FX dính vào nhân vật.
  - Khi xuất phiên bản nền trong suốt (cho sprite hoặc preview tách nền): bắt buộc **alpha nhị phân `0/255`**, `0` pixel bán trong suốt (`1..254`).
  - Lưu đúng thư mục `art/generated/characters/warden/concept/`, KHÔNG chạm vào `godot/art/knight/` hay bất kỳ file game nào.
- **Cổng duyệt:**
  1. `character-animation` đã tạo đủ 3 ảnh (`warden_concept_main.png`, `warden_reference_sheet.png`, `warden_104x64_scale_proof.png`) theo `art/prompts/warden_concept_prompt.md`, kiểm tra kỹ thuật alpha nhị phân `0/255` + tự kiểm trực quan từng file, điền metadata vào `ASSET_SPEC.md` và chuyển `Status: GENERATED` chờ duyệt (ngày `2026-12-10`).
  2. `art-director` duyệt silhouette, value grouping, palette, tỷ lệ, bản sắc Hell-Gate và độ đồng bộ giữa ảnh chính với reference sheet + scale proof.
  3. `qa` kiểm tra tính sạch kỹ thuật (alpha nhị phân `0/255`, không halo/text/FX thừa, đúng đường dẫn, đúng spec).
  4. Chỉ sau khi concept đạt `APPROVED` (và Commander chốt các đề xuất cập nhật `ART_BIBLE.md` nếu cần), mới mở bước sản xuất animation sheet mới.

---

## 7. Nhật Ký Sinh Ảnh & Prompt Thực Tế (2026-12-10)

- **Nguồn prompt gốc:** [warden_concept_prompt.md](file:///D:/Job/web-factory/projects/Hell_Gate/art/prompts/warden_concept_prompt.md).
- **Chỉnh sửa prompt thực tế áp dụng khi sinh:**
  1. **`warden_concept_main.png` (`AspectRatio: 1:1`):** Giữ nguyên nội dung Prompt 1 trong `warden_concept_prompt.md`, nhấn mạnh thêm `sturdy ~5.5-head proportions`, `neutral cold dark iron, NO purple or lavender tint`, `length about 70% of character height`, `zero ground props, zero halo`. Kết quả đạt ngay lượt 1 (`1024×1024`), sạch hoàn toàn.
  2. **`warden_reference_sheet.png` (`AspectRatio: 16:9`):** Dùng trực tiếp ảnh gốc của `warden_concept_main` làm `ImagePaths` đầu vào theo đúng hướng dẫn §3; áp dụng Prompt 2 trong `warden_concept_prompt.md` kèm ràng buộc mạnh `STRICTLY ZERO TEXT, ZERO LABELS, ZERO LETTERS, ZERO NUMBERS, ZERO WATERMARKS` và bố cục lưới 2×2 thoáng cho 4 ô cận cảnh bên phải. Kết quả đạt đồng bộ 100% với concept chính ngay lượt 1 (`1344×756`), không có chữ lỗi/gibberish text.
  3. **`warden_104x64_scale_proof.png` (`104×64 px`, nền trong suốt):** Dựng pixel-cluster trực tiếp bằng bảng màu `PROPOSED` ở §4 (`#0F0B10`, `#23252F`–`#B8C2D4`, `#330D14`–`#9E3339`, `#4F5666`–`#C6CEDE`, `#3B2822`/`#5E3E30`, `#B8782A`/`#E2A84B`), viền `1 px` `#0F0B10`, qua 2 vòng tinh chỉnh hình khối (lấp đặc nếp gấp áo choàng, mở thế chân Soulslike, tiết chế rim light ấm, khóa nét kiếm góc 2:1) để đạt thông số chính xác: cao đứng `40 px` (`y = 20..59`), chân chạm `y = 59`, trục thân `x = 52.0`, chiều dài kiếm `26.83 px`, `0` pixel bán trong suốt.

---

## 8. Biến Thể Concept v2 (`concept-v2`) — Trạng thái: `GENERATED`

- **Variant ID:** `char_warden_concept_v2`
- **Status (v2):** `GENERATED` *(đã sinh đủ 3 file ngày `2026-12-10` theo tỷ lệ dáng cao ~7 đầu của anh Đông; chờ Art Director & QA duyệt; giữ nguyên trạng thái v1 ở trên)*
- **Owner:** `character-animation`
- **Reviewer:** `art-director, qa`
- **Prompt v2:** [warden_concept_v2_prompt.md](file:///D:/Job/web-factory/projects/Hell_Gate/art/prompts/warden_concept_v2_prompt.md) *(cập nhật theo chỉ đạo khẩn của anh Đông ngày 10/12/2026: giữ dáng cao, chân dài ~7 đầu không tính mũ như ảnh tham khảo `penitent-knight-ref-chatgpt-20261210.png`, không ép nén về 5.5 đầu / 38–40 px)*
- **Generation tool/model/date (v2):**
  - `warden_concept_v2_main.png`: `generate_image` (`AspectRatio: 2:3`, `2026-12-10`), chuyển lossless sang 32-bit RGBA PNG bằng `.NET System.Drawing`.
  - `warden_reference_sheet_v2.png`: `generate_image` (`AspectRatio: 16:9`, `2026-12-10`) dùng trực tiếp `warden_concept_v2_main` làm `ImagePaths` tham chiếu để khóa 100% dáng cao ~7 đầu, mũ trụ tròn Warden, tay phải cầm kiếm và áo choàng thêu vàng quấn cổ phủ 2 vai; chuyển lossless sang 32-bit RGBA PNG bằng `.NET System.Drawing`.
  - `warden_v2_104x64_scale_proof.png`: Hand-crafted pixel-cluster script bằng Python chuẩn (`zlib`/`struct`, `2026-12-10`) dựng ở tỷ lệ dáng cao ~7 đầu (`48 px` / ~6.9 đầu, không nén về 38–40 px) để thử nghiệm độ đọc silhouette v2 trong khung `104×64`.
- **Nguồn cảm hứng bố cục/palette v2:** `docs/references/penitent-knight-ref-chatgpt-20261210.png` *(CHỈ mượn dáng cao ~7 đầu, không khí/palette trầm, bố cục sheet 4 khu vực và độ cầu kỳ của áo choàng thêu vàng/kiếm; tuyệt đối KHÔNG sao chép mũ, tượng hay biểu tượng tôn giáo)*.
- **Output Directory (v2):** `art/generated/characters/warden/concept-v2/`
  1. `art/generated/characters/warden/concept-v2/warden_concept_v2_main.png` (`832×1248 px`, RGBA, alpha nhị phân `{255}`, `0` pixel bán trong suốt `1..254`, `1,326,755 bytes`)
  2. `art/generated/characters/warden/concept-v2/warden_reference_sheet_v2.png` (`1344×756 px`, RGBA, alpha nhị phân `{255}`, `0` pixel bán trong suốt `1..254`, `1,554,180 bytes`)
  3. `art/generated/characters/warden/concept-v2/warden_v2_104x64_scale_proof.png` (`104×64 px`, RGBA nền trong suốt, alpha nhị phân `{0, 255}`, `0` pixel bán trong suốt `1..254`, `820 bytes`, `opaque=1030`, `trans=5626`, bbox `(34,12)..(71,59)`, cao thử nghiệm dáng ~7 đầu = `48 px` / ~6.9 đầu, chân chạm `y = 59`, trục thân `x = 52.5`, kiếm tay phải dài `31.30 px`)
- **Art review (v2):** `ART-DIRECTOR PASS (v2) — chờ anh Đông duyệt cuối` (2026-12-10, giữ nguyên `Status (v2): GENERATED`, chưa đổi sang `APPROVED`/`INTEGRATED`).
  - **Concept chính v2 (`warden_concept_v2_main.png`) & Reference Sheet v2 (`warden_reference_sheet_v2.png`):** **ĐẠT XUẤT SẮC TOÀN DIỆN.**
    1. *Đổi mũ triệt để 100%:* Toàn bộ ảnh chính, ảnh hero trái, 3 góc turnaround (Front/Side/Back), ô cận cảnh mũ và cả 5/5 động tác nhỏ ở dưới đều là **mũ trụ kín bo tròn Warden** (sống mũ thấp, khe mắt ngang + khe thở dọc song sắt ngục, viền vàng cổ mảnh) — **0% capirote nhọn, 0% gai, 0% hào quang**.
    2. *Tỷ lệ đúng chỉ đạo anh Đông:* Giữ trọn dáng cao, chân dài **~7 đầu không tính mũ** đúng như ảnh tham khảo `penitent-knight-ref-chatgpt-20261210.png` (không nén về 5.5 đầu của v1).
    3. *Biểu tượng & Độ sạch 100%:* **0% tượng Đức Mẹ, 0% cờ thánh giá, 0% thánh giá trên lưng áo/kiếm/giáp, 0% chữ/nhãn, 0% vệt chém FX ở hàng 5 pose nhỏ, 0% đèn lồng vắt hông, 0% sương tím/halo.** Motif Hell Gate (song sắt ngục, mắt xích đứt ở thắt lưng, họa tiết hình học thêu vàng cổ) thể hiện cực kỳ tự nhiên và có khí chất Gothic cổ xưa.
    4. *2 khóa v1 đạt 100%:* Thống nhất hoàn toàn **cầm kiếm tay phải** khi hướng phải (ảnh chính, Front, Side, pose nhỏ) và **áo choàng đỏ khô thêu vàng quấn cổ phủ 2 vai sau lưng** nhất quán cả 3 góc lẫn ô cận cảnh. Bố cục 4 khu vực cực gọn, chuyên nghiệp.
  - **Về `warden_v2_104x64_scale_proof.png` (`104×64`):** Đạt vai trò **kiểm chứng thử nghiệm tỷ lệ ~7 đầu** (`48 px` cao, chân `y=59`, kiếm tay phải, alpha nhị phân `0/255`). Lưu ý kỹ thuật để anh Đông cân nhắc khi chốt chiều cao sprite sau duyệt v2: ở chiều cao `48 px` trong khung `64 px`, khoảng đệm đỉnh đầu còn `12 px` (sẽ khá sát trần khung cho các động tác giơ kiếm cao như `combo1`/`plunge`/`prayer_cast` nếu giữ nguyên `104×64`); ngoài ra bản script này chỉ dùng thử tỷ lệ, **KHÔNG dùng làm khuôn pixel sản xuất cuối**.
- **QA findings (v2):** `QA PASS kỹ thuật` (2026-12-10, kiểm tra code + headless bằng Python PNG decoder, KHÔNG chơi thử, `0` lỗi chặn):
  - **Format & Alpha nhị phân `0/255`:** Cả 3 PNG v2 8-bit RGBA (`warden_concept_v2_main.png` `832×1248`, `warden_reference_sheet_v2.png` `1344×756`, `warden_v2_104x64_scale_proof.png` `104×64`) có **`0` pixel bán trong suốt (`1..254`)**, kích thước & dung lượng khớp 100% spec §8.
  - **Scale proof v2 `104×64`:** BBox `(34,12)..(71,59)`, 1 thành phần liên thông (`1,030 px` opaque, `5,626 px` transparent), **chân chạm đúng `y=59`**, cao thử nghiệm **`48 px`** (~6.9 đầu, không nén về `38–40 px`), không chạm mép biên, 21 màu opaque khớp bảng màu `PROPOSED` §4 + §8.2 (`0` màu ám tím).
  - **Thị giác & Phạm vi:** 100% mũ trụ tròn Warden (0% capirote/gai/hào quang), 0% tượng Đức Mẹ / cờ thánh giá / thánh giá trên áo & kiếm, 0% chữ, 0% vệt chém FX; `docs/references/penitent-knight-ref-chatgpt-20261210.png` đúng thư mục (không có trong `godot/art/`); `godot/art/knight/` & `art/bible/ART_BIBLE.md` nguyên vẹn (`qa_knight_sheets.py` PASS `26 file, 135 frame`).

### 8.1. Bảng đối chiếu GIỮ vs ĐỔI BẮT BUỘC từ ảnh tham khảo (`penitent-knight-ref-chatgpt-20261210.png`)

| Hạng mục | GIỮ / KẾ THỪA (cho Warden v2) | ĐỔI BẮT BUỘC — CẤM GIỮ NGUYÊN |
|---|---|---|
| **Mũ giáp** | Độ sờn rèn thô của thép cũ và điểm nẹp đồng/vàng cổ rất mảnh đồng bộ với giáp. | **BỎ 100%** mũ nhọn *capirote* cao, đinh/gai cắm quanh mũ, cằm hở, và vòng hào quang vàng sau đầu (trên cả ảnh lớn, 3 góc turnaround, ô cận cảnh mũ, và cả hàng động tác nhỏ). **THAY BẰNG** mũ trụ kín bo tròn của Warden v1 (sống mũ thấp, khe mắt ngang + khe thở dọc kiểu song sắt ngục). |
| **Biểu tượng & Nền phải** | Không khí Gothic u tối cổ xưa, nền tối sạch tương phản cao. | **BỎ 100%** tượng Đức Mẹ đội hào quang ở mép phải, cờ rủ thánh giá vàng, hình thánh giá thêu trên lưng áo choàng, và mọi thánh giá trên chắn tay kiếm/ngực/đai. **THAY BẰNG** motif riêng Hell Gate: song sắt ngục, mắt xích đứt ở thắt lưng, họa tiết hình học chấn song/xích thêu vàng cổ, dấu ấn ánh đuốc. |
| **Chữ & Tên nhân vật** | Không dùng chữ trên ảnh; nhân vật giữ nguyên danh tính **Warden** (người gác ngục bị nguyền). | **BỎ 100%** tiêu đề *"The Penitent Knight"*, thánh giá nhỏ dưới tiêu đề, và câu *"A sinner who never stops seeking redemption."* **CẤM thêm bất kỳ chữ/nhãn/watermark nào vào ảnh.** |
| **Bố cục Reference Sheet** | Bố cục 4 khu vực: (1) ảnh lớn đứng oai vệ bên trái, (2) 3 góc Front/Side/Back ở giữa-trên, (3) 4 cụm cận cảnh bên phải (mũ Warden / giáp ngực-vai-đai xích / áo choàng đỏ thêu vàng / kiếm `warden_blade`), (4) hàng 5 động tác nhỏ ở dưới trên cùng ground line. | Bỏ lá cờ thánh giá & tượng nền bên phải; **bỏ hoàn toàn vệt chém trắng FX** dính trên pose thứ 4 ở hàng động tác nhỏ. |
| **Áo choàng & Kiếm** | Áo choàng **đỏ khô / đất son trầm** rách tà có **thêu viền vàng cổ**; tấm vải rách thêu vàng giữa hông trước; kiếm `warden_blade` dài trang trí cầu kỳ theo motif song sắt/xích Hell Gate. | Áo choàng khóa cứng kiểu **quấn cổ phủ 2 vai sau lưng** nhất quán ở mọi góc nhìn & cận cảnh; cầm kiếm khóa cứng **tay phải** khi mặt hướng phải (sửa triệt để lỗi đảo tay v1). KHÔNG có đèn lồng vắt hông. |
| **Tỷ lệ cơ thể & Chiều cao** | **GIỮ NGUYÊN tỷ lệ ảnh tham khảo:** dáng cao, chân dài, **khoảng 7 đầu (không tính mũ)** — chỉ thay mũ nhọn thành mũ trụ tròn Warden. | **KHÔNG** vẽ lại theo tỷ lệ `5.5 đầu`, cao `38–40 px` của concept v1. Chiều cao sprite trong game sẽ được **chốt lại SAU khi anh Đông duyệt biến thể v2**. |
| **Ràng buộc kỹ thuật game** | Target sprite dự kiến `104×64` (hoặc điều chỉnh sau khi chốt chiều cao v2), chân chạm đất `y = 59`, trục thân `x = 52`. | Alpha nhị phân tuyệt đối `0/255` cho bản kiểm chứng nền trong suốt; không sương tím, không nền giả/halo, không FX dính vào nhân vật. |

### 8.2. Bảng màu bổ sung cho Biến thể v2 (`PROPOSED` — chưa chốt vào `ART_BIBLE.md`)

Kế thừa bảng màu `PROPOSED` ở §4 (giáp thép tối khử ám tím + áo choàng đỏ khô/đất son trầm) và bổ sung dải **vàng máu / vàng thêu cổ** + **nền than nâu trầm** từ hướng thẩm mỹ v2:

| Nhóm bổ sung v2 | Vai trò | Mã Hex (`PROPOSED`) | Ghi chú sử dụng |
|---|---|---|---|
| **Nền trầm v2 (Dark Umber Charcoal)** | Nền phẳng concept/reference sheet | `#171316` *(PROPOSED)*, `#221C20` *(PROPOSED)* | Ấm trầm hơn nền xám lạnh v1, làm nổi rõ vàng cổ và đỏ đất son |
| **Vàng máu / Thêu vàng cổ (Tarnished Antique Gold)** | Đường thêu viền áo choàng, nẹp mảnh trên mũ/giáp, chắn tay kiếm cầu kỳ | `#6E5128` *(PROPOSED)* → `#9E7638` *(PROPOSED)* → `#C69D52` *(PROPOSED)* → `#DFC48A` *(PROPOSED)* | Giữ sắc vàng cổ/xỉn trầm, không dùng vàng chói kiểu hoạt hình; tiết chế để không lấn át độ tối của giáp thép |
| **Đỏ khô đất son v2 (Deep Dried Crimson)** | Cân chỉnh nhẹ sắc đỏ trầm hài hòa với chỉ thêu vàng | `#3A0F16` *(PROPOSED)* → `#5E1922` *(PROPOSED)* → `#80242D` *(PROPOSED)* | Tiếp tục **CẤM đỏ tươi (`#D82020`+)** — giữ đỏ tươi cho máu/sát thương |

### 8.3. Nhật ký sinh ảnh & xác nhận đã loại bỏ chi tiết cấm (v2, 2026-12-10)

- **Điều chỉnh prompt theo chỉ đạo khẩn từ anh Đông:** Thay đổi yêu cầu tỷ lệ từ `~5.5-head compact` sang **dáng cao, chân dài `~7–7.5 heads` không tính mũ** đúng như `penitent-knight-ref-chatgpt-20261210.png` (`AspectRatio: 2:3` cho ảnh chính v2, và khóa đồng bộ 100% sang `warden_reference_sheet_v2.png` `16:9` qua `ImagePaths`). Bản `warden_v2_104x64_scale_proof.png` giữ thử nghiệm tỷ lệ ~7 đầu (`48 px` cao trong `104×64`, không nén về `38–40 px`; chiều cao sản xuất cuối cùng sẽ chốt sau khi anh Đông duyệt v2).
- **Danh sách chi tiết đã ĐỔI / BỎ 100% (đã tự kiểm trực quan từng PNG bằng `read_file`):**
  - **Mũ:** Đổi 100% mũ nhọn *capirote*, đinh gai, cằm hở và vòng hào quang sau đầu → **mũ trụ kín bo tròn Warden** (sống mũ thấp, khe mắt ngang + khe thở dọc song sắt ngục, viền vàng cổ mảnh) trên **tất cả** mọi góc nhìn (ảnh hero trái, Front/Side/Back, ô cận cảnh mũ, và cả 5/5 pose nhỏ dưới đáy).
  - **Biểu tượng Công giáo:** Bỏ 100% tượng Đức Mẹ mép phải, bỏ lá cờ thánh giá, bỏ hình thánh giá thêu trên lưng áo choàng/tabard/chắn tay kiếm → thay bằng mắt xích đứt ở thắt lưng, họa tiết hình học thêu vàng cổ và chắn tay kiếm rèn hình học/xích Hell Gate.
  - **Chữ & FX:** Bỏ 100% chữ (*"The Penitent Knight"*, phụ đề, nhãn, watermark), bỏ 100% vệt chém trắng/tím ở hàng 5 động tác nhỏ, bỏ đèn lồng vắt hông, không sương tím/halo.
  - **Khóa v1 giữ vững:** Cầm kiếm `warden_blade` bằng **tay phải** (tay gần camera khi mặt hướng phải) và áo choàng đỏ khô thêu vàng **quấn cổ phủ 2 vai sau lưng** nhất quán toàn bộ sheet.
