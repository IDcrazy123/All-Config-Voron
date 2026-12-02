# Thử QGL LDC1612 ở dòng kích 20 và 21

## Điều kiện và cách thử

Người vận hành xác nhận đã lắp lại đúng tấm PEI, bàn trống, giá PF2 tháo và đang quan sát. T0 gắn, heater tắt, bàn khoảng 31 °C. Cấu hình production dùng `reg_drive_current=19`. Đã sao lưu `printer.cfg` trước khi nạp module Klipper tạm. Module chỉ chỉnh mức dòng trong RAM khi tạo phiên đọc LDC và xác minh lại thanh ghi `DRIVE_CURRENT0`. Dry run nạp được cấu hình nhưng dừng khi từ điển mô phỏng thiếu bus I²C của main MCU. Máy live khởi động thành công và home XYZ ở mức 19.

QGL thử dùng lệnh gốc `_QUAD_GANTRY_LEVEL METHOD=scan` với ngưỡng 0,010 mm. Giữ mốc home Z của mức 19 trong cả phiên và dùng bảng hiệu chuẩn production để biết có thể thay dòng trực tiếp hay không. Đo trước bốn điểm tại độ cao scan. Mức 21 cần độ cao khác khi các mẫu ở Z2 nằm ngoài bảng.

## Tín hiệu ở tâm

Giữ X174 Y168 Z2,5 và lấy mẫu 60 giây ở mỗi mức. QGL 20 diễn ra trước khi đo mức 21 nên mức 21 có thể chịu dịch chuyển khe hở cơ khí sau khi cân. Mức 19 và 20 dùng cùng mốc Z trước khi cân. Biên độ trong bảng là biên độ một phía sau tách xu hướng chậm.

| Dòng kích | Hz trung vị | Chu kỳ (s) | Biên độ (Hz) | Mẫu ngoài bảng Z cũ |
| ---: | ---: | ---: | ---: | ---: |
| 19 | 11.602.047 | 13,66 | 473 | 0 / 24.024 |
| 20 | 11.523.362 | 13,60 | 467 | 11.683 / 23.988 |
| 21 | 11.445.569 | 13,58 | 410 | 24.024 / 24.024 |

Lượt đo đầu ở mức 20 cũng cho trung vị 11.524.033 Hz. Lượt này dừng ở phép kiểm tra dải Z ngay sau khi ghi raw, rồi đo lại có ghi nhiệt và kiểm tra riêng tại độ cao QGL. Tổng 72.036 mẫu trong ba lượt chính đều ghi 0 lỗi mẫu và 0 overflow.

## Kết quả QGL

| Dòng kích | Z scan | Chênh lệch qua các vòng (mm) | Kết quả |
| ---: | ---: | --- | --- |
| 20 | 2,0 | 0,074606 → 0,039520 → 0,054001 → 0,054187 | Klipper hủy vì range tăng |
| 21 | 1,5 | 0,045801 → 0,108613 → 0,101677 → 0,130735 → 0,236739 | Klipper hủy vì range tăng |

Mức 20 qua kiểm tra bốn góc ở Z2. Mức 21 ở Z2 nằm ngoài bảng tại cả bốn góc. Đo tại Z1,5 đưa cả bốn góc vào dải và cho phép chạy QGL thử. Hai lượt QGL dùng bảng Z cũ và độ cao khác nhau, vì vậy không so trực tiếp mức nào tốt hơn sau khi hiệu chuẩn lại.

Đổi từ 19 lên 20 làm raw ở cùng tọa độ giảm khoảng **78,7 kHz** và gần như giữ nguyên biên độ nhịp 13 s. Mức 21 vẫn còn nhịp này. Đọc raw tại tâm ở cả ba mức vẫn trên 10 MHz. Dữ liệu cho thấy dòng kích ảnh hưởng mạnh đến mức Hz đọc được. Muốn đánh giá nguyên nhân gây dịch tần số, cần đo biên độ và tần số mạch LC thực. Muốn dùng mức 20 hoặc 21 cho home/cân/in, cần xác minh hoạt động rồi hiệu chuẩn đường Z riêng cho mức dòng đó.

T0 được đưa lên Z50 trước khi hoàn nguyên. Đã đọc lại thanh ghi ở mức 19, khôi phục đúng `printer.cfg` production và gỡ module tạm. Máy `ready`, heater tắt, T0 được phát hiện. Sau restart, XYZ và QGL cần thực hiện lại. Các bản raw và log QGL nằm trong `extras/diagnostics/2026-12-02-ldc-drive-20-21/`.
