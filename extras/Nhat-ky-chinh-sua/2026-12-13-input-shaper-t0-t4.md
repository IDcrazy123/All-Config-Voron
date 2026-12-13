# Đồng bộ input shaper T0–T4 sau hiệu chuẩn

Ngày 2026-12-13, giờ Việt Nam. Hiệu chuẩn có giám sát với các heater tắt. Mỗi tool đo X và Y bằng ADXL345 trên EBB của chính tool đó khi đang gắn trên shuttle. Điểm đo X180 Y168 Z20, dải quét 5–135 Hz ở 2 Hz/s và hệ số kích thích 50 mm/s²/Hz. Dùng kết quả fit của Klipper với damping 0,10 cho cả hai trục.

| Tool | Shaper X | Shaper Y | Gia tốc X/Y gợi ý từ độ làm mượt (mm/s²) |
| --- | --- | --- | --- |
| T0 | MZV 57,2 Hz | 3HUMP_EI 87,8 Hz | 9600 / 5100 |
| T1 | 2HUMP_EI 87,0 Hz | MZV 38,4 Hz | 8000 / 4300 |
| T2 | EI 60,2 Hz | MZV 39,8 Hz | 6600 / 4700 |
| T3 | MZV 55,4 Hz | MZV 39,0 Hz | 9000 / 4500 |
| T4 | 3HUMP_EI 100,4 Hz | MZV 40,2 Hz | 6700 / 4800 |

Lúc 09:59:38, Klipper báo `ready` sau khi các profile được lưu và nạp lại. KTC báo đủ 30 giá trị gồm loại shaper, tần số và damping cho hai trục của năm tool. Phép đo được thực hiện khi máy nguội tại một vị trí trên bàn. Cột gia tốc lấy từ báo cáo fit để tham chiếu về độ làm mượt. Kiểm chứng chất lượng bề mặt bằng mẫu in vẫn còn mở.

Trong lượt đồng bộ Git, truy vấn chỉ đọc xác nhận cấu hình trên đĩa và giá trị KTC đang nạp khớp nhau. Git cập nhật đúng sáu tùy chọn `params_input_shaper_*` trong mỗi file T0–T4. Hook KTC áp dụng profile riêng khi tần số của trục dương. Profile chung vẫn là giá trị dự phòng. Toàn bộ `printer.cfg`, gồm khối `SAVE_CONFIG`, khớp từng byte với bản trước hiệu chuẩn.

`Test-ProductionCfg.ps1` với Git Bash chạy 88 ca, 80 đạt và 8 bỏ qua theo điều kiện của bộ test. Kiểm tra riêng dùng cấu hình Git để chạy template hook KTC, xác nhận lệnh `SET_INPUT_SHAPER` khớp đủ sáu giá trị trên từng tool.
