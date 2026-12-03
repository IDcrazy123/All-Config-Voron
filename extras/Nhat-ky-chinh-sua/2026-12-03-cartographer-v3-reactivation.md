# 03/12/2026 — Hiệu chuẩn lại Cartographer V3 CAN và gỡ LDC1612

- Người vận hành xác nhận Cartographer đã về đúng gá cũ trên shuttle và đã tháo toàn bộ đầu dò LDC1612. Trên CAN 1 Mbit/s, UUID dò được khớp bo Cartographer cũ. Dùng lại offset coil X0/Y+35 mm.
- Cài plugin Cartographer 1.11.0, giữ firmware V3 6.1.0. Lúc máy đứng yên, đọc 708 mẫu, tần số trung bình 2.984.347,73 Hz, khoảng max–min 44,44 Hz, độ lệch chuẩn 14,79 Hz và nhiệt coil trung bình 28,53 °C. Phép đo này chỉ xác nhận kết nối và tín hiệu ở vị trí lúc khởi động.
- Home XY, người vận hành căn cữ 0,10 mm tại X174 Y168, `ACCEPT` và `SAVE_CONFIG`. Klipper nạp model scan `default` với nhiệt độ tham chiếu 28,62 °C. Lượt G28/QGL nguội đầu tiên giảm khoảng chênh bốn điểm từ 0,399609 xuống 0,006324 mm qua các lần chỉnh. Ngưỡng QGL là 0,007500 mm.
- Chuyển về các include chính thức, bảo toàn nguyên văn `SAVE_CONFIG` live. Đã đưa profile thử, hai CFG chẩn đoán LDC và các bản CFG cũ có LDC ra khỏi cây config live vào bản lưu riêng. Payload Git dùng placeholder CAN, giữ lịch sử LDC trong các nhật ký và báo cáo cũ.
- Klipper `ready` sau restart, model scan còn nạp. `PRINT_START` yêu cầu cả model scan và touch. Touch, QGL nóng và lớp đầu vẫn cần kiểm tra. [Quy trình Cartographer](../docs/cartographer-v3-can-commissioning.vi.md)
