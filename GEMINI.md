# GEMINI.md — Web Factory (luật chung cho mọi dự án web)

> File này là luật chung của Web Factory. Commander và mọi sub-agent đều phải
> tuân theo. Đặt file này ở thư mục gốc của từng dự án web làm bằng Factory
> (copy từ `web-factory/`), chỉnh phần "Thông tin dự án" cho đúng brief.

## Thông tin dự án — ĐIỀN TRƯỚC KHI CODE (không được để trống rồi tự đoán)

* Tên thương hiệu / ngành / sản phẩm / khách mục tiêu:
* Loại web: landing page (1 trang + form) / web bán hàng (catalog + giỏ + thanh toán + vận chuyển + quản lý đơn)
* Màu / font / logo (file đính kèm):
* SĐT / Zalo / email liên hệ:
* Tên miền + hosting: ĐÃ CÓ / CHƯA — xem § Hosting bên dưới.

## Hosting — chốt TRƯỚC khi chọn stack (bài học từ Hạt Gỗ Việt)

* Hỏi nhà cung cấp và ghi vào `PROJECT.md` đủ 4 thứ, rồi mới code:

  1. Runtime + phiên bản (vd .NET 9, PHP 8.x)
  2. Database (vd MSSQL / MySQL / MariaDB) + giới hạn dung lượng
  3. Cách deploy (FTP / Plesk / Git) + SSL + backup
  4. Tên miền / subdomain cần tạo
* Dùng đúng cặp quy hoạch của host (vd host anh Bảo: .NET + MSSQL,
PHP/Node + MariaDB). Stack trộn (vd WordPress/PHP + API .NET + MySQL)
không vừa 1 host → phải tách hosting, có nguy cơ chuyển database.
* Web nhỏ (giới thiệu + form): all-in WordPress/PHP + MariaDB, 1 host.
Web cần backend riêng mạnh: 1 VPS tự quản (Docker), hoặc chuẩn hóa
.NET + MSSQL ngay từ đầu nếu dùng host anh Bảo.

## Luật code — áp cho mọi agent

* **Không hard-code localhost.** URL API và cấu hình theo môi trường lấy từ
option / biến môi trường ngay từ đầu.
* **Secret chỉ trong `.env`, không commit.** Không để token, key, mật khẩu
trong code, log, hay file commit lên git.
* **Không bịa số liệu.** Mọi con số / quy trình chưa có nguồn thì ghi rõ
`\[CẦN XÁC MINH]`, không hiển thị như số thật. Hỏi khách / chủ web để chốt.
* **Không copy tài sản chưa rõ bản quyền** (font, ảnh). Ghi rõ nguồn và
trạng thái xác minh của từng ảnh / font dùng trên web.
* **Kiểm tra bản đang chạy có khớp repo không** trước khi debug (stale build
từng gây nhầm lẫn). Dùng migration chuẩn, không SQL thô trong code khởi động.
* **Bàn giao bằng file + checklist.** Mỗi agent chỉ làm đúng phần của mình,
ghi rõ input, output, file tạo/sửa, tiêu chí nghiệm thu. Không làm chồng
lên phần của agent khác.
* Commander phân việc và tổng hợp; commander không tự sửa code.
* QA kiểm tra xong mới deploy: giao diện, form, tốc độ, mobile, rồi mới lên
production và bàn giao.
* Mọi agent tuân thủ skills/engineering.md (grill trước, spec → tickets, TDD tại seam, review hai trục).

## Quy tắc báo cáo trạng thái cho Web Factory Office

Commander tự cập nhật trạng thái cho trang Web Factory Office. File trạng thái
nằm ở `D:\Job\web-factory\office-bridge\office-status.json`, cập nhật bằng
lệnh `node office-status.js` trong cùng thư mục.
Khi bắt đầu phiên làm việc: đọc file D:\Job\web-factory\office-bridge\commands.json
   xem có lệnh mới nào (trường done: false) gửi từ panel "Giao lệnh cho Commander"
   trên trang office không. Nếu có, coi đó như lệnh anh Đông gửi, làm việc như bình
   thường và đánh dấu lệnh đã đọc (sửa `done` thành `true` trong `commands.json`).
Khi nhận lệnh mới từ anh Đông: cập nhật commander sang working:
   node office-status.js set commander working "<việc đang làm>" "<dự án>" 5
Khi giao việc cho sub-agent: cập nhật agent đó sang working với việc và dự án cụ thể:
   node office-status.js set frontend working "Code trang chủ" "Roxy Academy" 10
Khi sub-agent báo xong việc: cập nhật agent đó sang idle (hoặc waiting nếu đang
   chờ anh Đông duyệt) và ghi 1 dòng log:
   node office-status.js set backend idle "Đã xong endpoint webhook" "Roxy Academy" 100
   node office-status.js log backend "Đã xong endpoint webhook Zalo"
Khi agent đang chờ việc khác: để idle — trang office sẽ tự cho agent đó đi
   giải trí ở phòng xem phim / bida / chơi game.
Không tự bịa tiến độ: chỉ ghi progress khi biết rõ (ví dụ xong 3/5 việc thì 60).
   Không chắc thì để 0.
ID agent và trạng thái dùng được
Agent: commander, copywriter, designer, frontend, backend, qa, deploy
Trạng thái: working (đang làm), idle (rảnh), waiting (chờ duyệt),
  leisure (đang giải trí)
Ví dụ một lượt làm việc
cd D:\Job\web-factory\office-bridge
node office-status.js set commander working "Dang lam web Roxy" "Roxy Academy" 10
node office-status.js set copywriter working "Viet noi dung trang chu" "Roxy Academy" 0
node office-status.js set designer working "Thiet ke giao dien trang chu" "Roxy Academy" 0
node office-status.js log commander "Nhan lenh lam web Roxy Academy"

