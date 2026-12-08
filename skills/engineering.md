# Kỹ năng làm việc kỹ thuật — dùng chung cho mọi agent

Chắt lọc từ `mattpocock/skills` (MIT) — chỉ học read-only, không copy script
hay lệnh cài đặt của repo đó. Đây là quy trình làm việc, không phải tài liệu
cú pháp. Mọi agent trong nhà máy đều tuân thủ skill này; commander nhắc lại
trong prompt mỗi khi giao việc mới.

## Dùng khi nào

- Trước khi viết prompt commander cho tính năng mới (grill + spec + tickets).
- Khi cần kiểm tra code của agent khác (review hai trục).
- Khi bug khó (vòng chẩn đoán).
- Khi viết prompt, skill, hoặc ghi chú AGENTS.md (viết cho agent đọc).
- Sau mỗi phiên làm việc, để cải thiện setup (retro).

## 1. Grill trước — cây quyết định, vòng frontier

Trước khi làm, hỏi cho tới khi có hiểu biết chung. Vẽ công việc thành **cây
quyết định**: mỗi quyết định rẽ ra các quyết định phụ thuộc nó. Làm theo
**vòng**: **frontier** là mọi quyết định mà điều kiện tiên quyết đã chốt xong
— hỏi toàn bộ frontier trong một vòng, đánh số, mỗi câu kèm đáp án đề xuất
được viết sao cho "đồng ý" là chấp nhận. Chờ trả lời rồi mới sang vòng sau;
mỗi vòng làm thay đổi cây. Tìm **sự thật** là việc của agent (tự tra cứu,
không hỏi); **quyết định** là của Đông. Xong khi frontier rỗng và Đông xác
nhận hiểu biết chung. Không làm gì trước xác nhận đó.

## 2. Ngôn ngữ chung — glossary + ADR

Xây ngôn ngữ nghiệp vụ của dự án dần theo quá trình làm; nó làm prompt và
output của agent chính xác thay vì dài dòng.
- **Thách thức một thuật ngữ ngay khi nó mâu thuẫn** với glossary
  ("glossary nói X, anh có vẻ đang nói Y — là cái nào?").
- **Làm sắc từ mơ hồ** ("account" → Customer hay User? khác nhau).
- **Thử bằng tình huống**: bịa ca biên để ép sự chính xác về ranh giới
  giữa các khái niệm.
- **Đối chiếu từ với code**: code mâu thuẫn với lời nói thì nêu ra, không
  lặng lẽ theo một bên.
- Cập nhật glossary ngay lúc thuật ngữ được chốt. Glossary chỉ có thuật ngữ,
  không chứa spec hay ghi chú linh tinh.
- Chỉ đề xuất **ADR** khi đủ cả ba: khó đảo ngược, gây ngạc nhiên nếu không
  có ngữ cảnh, là kết quả của một đánh đổi thật. Không đủ thì bỏ qua.

## 3. Spec → tickets → làm

- **Spec** (từ cuộc trò chuyện, không phỏng vấn thêm): vấn đề, giải pháp,
  user story dài đánh số ("As an <actor>, I want <feature>, so that
  <benefit>"), quyết định triển khai (module, interface, schema, hợp đồng
  API — KHÔNG đường dẫn file hay đoạn code, chúng lỗi thời rất nhanh),
  quyết định kiểm thử, ngoài phạm vi. Vẽ **seam** kiểm thử trước và chốt
  với Đông; ưu tiên seam đã có, seam càng cao càng tốt, lý tưởng là một.
- **Tickets = lát cắt dọc**: mỗi ticket cắt một đường hẹp nhưng HOÀN CHỈNH
  qua mọi tầng (schema, API, UI, test), demo/kiểm chứng được một mình, vừa
  một cửa sổ context mới. Mỗi ticket khai **cạnh chặn** của nó; làm theo
  **frontier** (ticket nào blocker đã xong hết). Prefactor trước: "làm cho
  việc thay đổi trở nên dễ, rồi mới làm việc thay đổi dễ đó."
  **Refactor rộng** (một thay đổi cơ học khắp codebase) là ngoại lệ: làm
  theo trình tự **expand–contract** — thêm dạng mới cạnh dạng cũ, migrate
  từng loạt call site, xóa dạng cũ cuối cùng.
- **Làm**: TDD tại seam đã chốt, typecheck thường xuyên, chạy full suite
  một lần cuối, commit, rồi review code, rồi commit fix lên trên.
  Trong setup của Đông: commander đọc spec + tickets, chia implementer ra
  theo frontier (mỗi người một context mới, trao đổi thưa qua trỏ tới
  spec/tickets/commit), rồi merge và review.

## 4. TDD tại seam

- **Đỏ trước xanh.** Test lỗi trước, rồi chỉ viết đủ code để pass.
- **Một lát một lần.** Một seam, một test, một implementation tối thiểu.
- Test tại **interface công khai (seam)** — không test nội bộ, không đi
  đường vòng. Chốt seam với Đông trước.
- Anti-pattern: **gắn với implementation** (đổi refactor không đổi hành vi
  mà test vỡ), **tautological** (giá trị kỳ vọng tính lại y hệt code —
  phải lấy từ nguồn độc lập: số liệu, ví dụ đã tính tay, spec),
  **cắt ngang** (viết hết test rồi mới viết hết code — làm theo lát dọc
  tracer bullet thay vì vậy).
- Refactor thuộc về giai đoạn review, không thuộc vòng đỏ → xanh.
- Nếu dự án chưa có hạ tầng test, vòng verify thủ công (build + lint +
  test thật) đóng vai trò tín hiệu đỏ/xanh tạm thời — không giả vờ nó
  tương đương test thật.

## 5. Chẩn đoán bug — sáu pha, vòng lặp trước

Bỏ pha chỉ khi có lý do rõ ràng. Che secret trước.
1. **Dựng vòng lặp phản hồi chặt** — đây mới là kỹ năng. Vòng lặp phải
   **đỏ đúng bug này**: test lỗi, script curl/HTTP, CLI với fixture,
   script headless-browser, chạy lại trace đã bắt, harness throwaway,
   vòng fuzz, harness bisect, chạy vi phân, hoặc script human-in-the-loop
   có cấu trúc (phương án cuối). Siết vòng lặp: nhanh hơn, sắc hơn
   (assert đúng triệu chứng), xác định được. **Chưa có vòng lặp thì chưa
   được đưa giả thuyết.** Nếu không dựng được vòng lặp, dừng lại và nói
   rõ, liệt kê đã thử gì, hỏi Đông lấy quyền / artifact đã bắt / cho phép
   gắn instrumentation tạm.
2. **Tái hiện + thu nhỏ.** Xác nhận vòng lặp cho thấy đúng triệu chứng của
   người dùng, không phải lỗi gần đó. Thu nhỏ repro tới khi mọi phần còn
   lại đều là load-bearing (bỏ phần nào cũng thành xanh). Repro tối thiểu
   trở thành regression test.
3. **Giả thuyết: 3–5 cái, xếp hạng, bác bỏ được.** "Nếu X là nguyên nhân,
   thì đổi Y sẽ làm bug biến mất." Cho Đông xem danh sách đã xếp hạng
   trước khi test — anh ấy thường xếp lại ngay nhờ ngữ cảnh.
4. **Đo đạc: một biến một lần.** Debugger trước, log có mục tiêu tại
   ranh giới phân biệt các giả thuyết, không bao giờ "log hết".
   Gắn tag mọi log debug (`[DEBUG-xxxx]`) để dọn bằng một lệnh grep.
   Hồi quy hiệu năng: đo trước (baseline, profiler, query plan) rồi mới
   bisect — log thường sai ở đó.
5. **Sửa + regression test.** Viết regression test *trước* khi sửa, nhưng
   chỉ tại **seam đúng** (nơi test chạm đúng mẫu bug như nó xảy ra ở call
   site). **Nếu không có seam đúng, đó tự nó đã là phát hiện** — kiến trúc
   đang ngăn bug bị khóa lại; nêu ra, đừng giả vờ tự tin bằng test nông.
   Rồi: xem nó lỗi, áp fix, xem nó pass, chạy lại vòng pha 1 trên kịch
   bản gốc.
6. **Dọn trước khi xong**: repro gốc không còn tái hiện, regression test
   pass (hoặc đã ghi rõ không có seam), mọi `[DEBUG-...]` đã xóa,
   đồ throwaway đã xóa, giả thuyết đúng ghi trong commit message để người
   debug sau học được.

## 6. Review code — hai trục, hai lượt riêng

Review diff từ một điểm cố định (commit/branch) trên hai trục, làm hai lượt
riêng để trục này không che trục kia. Không bao giờ gộp hay xếp hạng lại
phát hiện giữa hai trục.
- **Spec**: diff có làm đúng thứ prompt/spec yêu cầu? Yêu cầu thiếu hay
  làm dở, hành vi không ai yêu cầu (scope creep), yêu cầu trông như xong
  nhưng làm sai. Trích dẫn dòng prompt cho mỗi phát hiện. (Đây là bước
  kiểm code-so-prompt của Grace.)
- **Standards**: có theo quy ước đã ghi của repo? Cộng thêm baseline về
  mùi code (nhận định, không phải vi phạm cứng): tên khó hiểu, code trùng,
  feature envy, data clumps, primitive obsession, switch lặp lại, shotgun
  surgery, divergent change, speculative generality, message chains,
  middle man, refused bequest. Chuẩn repo đã ghi luôn thắng baseline; bỏ
  qua thứ tooling đã enforce. Chuẩn chung cần mang theo: không secret
  trong git, không hard-code localhost, copy UI đúng ngôn ngữ, kiểm tra
  phân quyền ở mọi endpoint.
- Kết thúc mỗi trục bằng một dòng: tổng số phát hiện + vấn đề nặng nhất
  của trục đó.

## 7. Module sâu — interface nhỏ, hành vi nhiều

Từ vựng (dùng đúng các từ này): **module** (thứ gì có interface +
implementation), **interface** (mọi thứ caller phải biết: signature,
bất biến, thứ tự, lỗi, config, hiệu năng), **implementation** (bên trong),
**seam** (nơi hành vi đổi được mà không sửa chỗ đó), **adapter** (thứ cụ
thể ở seam), **depth** (hành vi trên một đơn vị interface), **leverage**
(caller được gì), **locality** (người bảo trì được gì).
- Khi thiết kế hãy hỏi: ít method hơn? param đơn giản hơn? giấu nhiều hơn
  vào trong?
- **Bài test xóa**: xóa module trong đầu — nếu độ phức tạp biến mất thì nó
  chỉ là pass-through; nếu nó xuất hiện lại ở N caller thì nó đang làm
  việc thật.
- Interface là bề mặt test. Một adapter = seam giả định; hai adapter =
  seam thật — đừng tạo seam mà không có gì thay đổi qua nó.
- Để test được: nhận dependency, đừng tự tạo; trả kết quả, đừng mutate.

## 8. Bước chỉ người làm được — kỷ luật wizard

Với quy trình chỉ Đông làm được (deploy qua FileZilla, sửa web.config,
DNS/SSL, console nền tảng, secret): đưa **stage** có thứ tự, mỗi stage có
đường dẫn/click chính xác, giá trị nào được lấy, ghi vào đâu, và **xác
nhận trước mọi hành động không đảo ngược được**. Không bao giờ bịa bước UI
chưa kiểm chứng với dashboard/docs thật.

## 9. Prototype để trả lời câu hỏi

Code throwaway trả lời một câu hỏi — logic ("mô hình state này có ổn
không?") hay UI ("trông nên như thế nào?"). Đánh dấu throwaway, chạy
được ngay, mặc định không persistence, hiện đầy đủ state liên quan sau
mỗi action, bỏ qua polish. Gộp quyết định đã kiểm chứng vào code thật,
giữ prototype trên branch throwaway với trỏ từ issue.

## 10. Handoff + viết cho agent

- **Doc handoff**: ngắn, trỏ tới artifact bằng đường dẫn/URL thay vì chép
  lại, che secret, nêu skill gợi ý cho agent tiếp theo.
- **Pointer**: cách viết của pointer quyết định lúc nào tài liệu được mở.
  Dồn từ dẫn đầu lên trước, một trigger cho một nhánh, cắt identity mà
  body đã có.
- **Step kết thúc bằng tiêu chí hoàn thành** kiểm chứng được *và* đầy đủ
  ("mọi model đã sửa đều được tính", không phải "đưa ra danh sách").
- **Từ dẫn đầu**: tái dùng từ đã có sẵn — *tight*, *red*, *tracer
  bullet*, *seam*, *frontier* — chúng kéo prior miễn phí; từ bịa tốn
  token định nghĩa.
- **Prompt theo hướng tích cực**: nêu hành vi mục tiêu; cấm đoán ("đừng...")
  lôi hành vi bị cấm vào context. Lệnh cấm chỉ xứng đáng khi là guardrail
  cứng, kèm theo mục tiêu tích cực.
- **Tỉa**: một nguồn sự thật cho một ý nghĩa; môi trường (script trong
  package.json, config, bố cục thư mục) cũng là nguồn sự thật — đừng nhắc
  lại, chỉ cache thứ không tra được (quy ước chưa viết, lý do, gotcha).
  Xóa no-op (dòng không đổi hành vi so với mặc định) và dòng cũ; trầm tích
  là số phận mặc định của mọi doc dài.

## 11. Retro sau phiên

Đề xuất cải thiện môi trường của agent, nặng nhất trước: pointer điều
hướng, **check tự động** (vi phạm cơ học thì có check xác định — rule
linter, hook, CI job — trước rule viết; dành CODING_STANDARDS.md cho
nhận định thật sự), AGENTS.md giữ mỏng (chỉ pointer), kinh tế tool,
no-op, quyền truy cập thông tin. Nhớ: **reviewer** (ít áp lực context
nhất, nhận được diff) mới là người enforce chuẩn — không phải implementer.

## Cái KHÔNG chuyển qua

- Luồng PR (commit thẳng lên main; không PR, không phán merge-danger).
- Setup issue tracker (không dùng tracker; prompt sống trong file).
- Skill upstream đang làm dở (software-factory, chief-of-staff...) —
  chưa ổn định thì bỏ qua.
- Lệnh cài đặt/setup của repo gốc — không dùng ở đây; học read-only,
  không cài hay chạy gì từ repo đó.
