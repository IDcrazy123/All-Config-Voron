# 2026-12-12 — Rút gọn thao tác đo PF2 và kiểm tra PRINT_START

## Cách vận hành

- `CALIBRATE_ALL_Z_OFFSETS` dùng tên lệnh Axiscope quen thuộc để đo tất cả tool.
- `CALIBRATE_Z_OFFSETS TOOLS=T1` hoặc `CALIBRATE_Z_OFFSETS TOOLS=T4,T2` đo nhóm chỉ định. T0 được đo trước làm mốc và được tính một lần, kể cả khi có tên trong danh sách.
- Hai lệnh dùng chung quy trình Axiscope. Macro tự khởi tạo KTC, home khi cần, xác minh tool sau khi gắp, đo PF2 và chỉ báo giá trị Z tương đối của lần đo. Hook kết thúc nâng Z an toàn rồi trả về T0 một lần. Lưu ý người vận hành giữ giá và dây PF2 chắc chắn ngoài đường đi.

## PRINT_START

Rút gọn tiền kiểm trạng thái và dùng cùng một bảng nhiệt từ Orca để gia nhiệt và prime. Giữ thứ tự home, xác minh T0, ổn nhiệt, QGL, lau, touch, mesh và prime. Trạng thái pause từ virtual-SD cũng khiến nút PRINT_START từ chối mềm. Kiểm tra T0 có trong registry trước chuỗi chuẩn bị.

## Kiểm chứng

Hai file macro được đối chiếu chỉ đọc với bản trên máy trước sửa. Suite offline qua Git Bash có 81 ca, 73 đạt, 8 skip và 0 lỗi. So sánh đầu ra trên 16 tình huống in hợp lệ, gồm một hoặc nhiều tool, adaptive/toàn vùng và chuyển từ sấy sang in, cho cùng chuỗi G-code với bản trước sửa.

Nghiệm thu tại máy còn mở cho quy trình PF2 mới, gồm chạy từ trạng thái chưa home, đo hai nhóm mẫu và kiểm tra lặp. Kết quả PF2 là Z tương đối sơ bộ. Chốt Z từng tool qua lớp đầu có giám sát.
