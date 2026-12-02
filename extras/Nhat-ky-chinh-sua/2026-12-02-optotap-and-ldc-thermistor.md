# QGL OptoTap sau vòng đổi tool và đối chứng thermistor LDC1612

## Ba lượt QGL bằng OptoTap

Ngày 02/12/2026, dùng cấu hình production để gắp lần lượt T0 → T1 → T2 → T3 → T4 → T0. Klipper xác nhận đúng tool sau cả sáu lần gắp. Giữ T0 gắn trên shuttle xuyên suốt các lượt QGL và đo LDC. Tất cả heater đều tắt.

Đã sao lưu cấu hình live và dùng lại profile OptoTap T0 đã chạy trước đó. Profile thay probe LDC bằng endstop T0 tại `^EBB0:PB6`. Do PB6 được dành cho endstop trong profile tạm, cần khởi tạo KTC thủ công với T0. Kiểm tra `QUERY_PROBE` open trước khi home. Kiểm tra offline nạp được cả hai profile nhưng dừng tại pha mô phỏng MCU do từ điển phần cứng có sẵn không khớp. Cả OptoTap và LDC không nhiệt đều được xác minh ready trên máy trước các lệnh chuyển động tương ứng.

Gọi QGL gốc với `HORIZONTAL_MOVE_Z=10` và tolerance 0,010 mm. Cân liên tiếp ba lượt, giữ kết quả cân của lượt trước cho lượt sau. Nhiệt bàn giảm từ 38,35 xuống 37,46 °C.

| Lượt | Chênh lệch cao nhất–thấp nhất giữa bốn điểm (mm) | Kết quả |
| --- | --- | --- |
| 1 | 0,203598 → 0,025598 → 0,009551 | Đạt sau 2 lần chỉnh lại |
| 2 | 0,009598 | Đạt ngay vòng đầu |
| 3 | 0,017024 → 0,011551 → 0,007551 | Đạt sau 2 lần chỉnh lại |

## LDC1612 khi tắt và bật đọc nhiệt coil

Lượt tắt đã bỏ hẳn `[temperature_probe ldc1612_eddy_coil]` và mục tương ứng trong `SAVE_CONFIG`. Lượt bật khôi phục đúng file production. Cấu hình `[probe_eddy_current]` gộp từ Klipper giống hệt ở hai lượt. NTC Generic 3950 dùng ngõ ADC PC5, còn LDC dùng I²C3 PA8/PC9. Lượt bật có mốc nhiệt hiệu chuẩn nhưng chưa có hệ số `drift_calibration`. Dây thermistor giữ nguyên cả hai lượt.

Hai lượt đều home lại bằng LDC. Đo từ endpoint raw `ldc1612/dump_ldc1612` khi đứng yên ở Z2,5. Mỗi lượt đo 60 giây ở tâm X174 Y168 và 45 giây tại từng vị trí nozzle của QGL (X20 Y10, X20 Y280, X330 Y280, X330 Y10), theo cùng thứ tự. Chờ 10 giây tại mỗi điểm trước khi lấy mẫu. Tách xu hướng bậc ba khỏi trung vị tần số theo giây trước khi khớp chu kỳ. Biên độ là biên độ một phía của thành phần tuần hoàn. Khoảng Z P5–P95 là giá trị suy ra từ đường hiệu chuẩn LDC.

| Điểm | Chu kỳ tắt / bật (s) | Biên độ tắt / bật (Hz) | Raw P5–P95 tắt / bật (Hz) | Z P5–P95 tắt / bật (µm) |
| --- | ---: | ---: | ---: | ---: |
| Tâm | 13,00 / 13,41 | 456 / 511 | 5.049 / 4.469 | 76,83 / 67,76 |
| Z0 | 13,61 / 13,63 | 464 / 464 | 4.557 / 4.363 | 65,15 / 62,17 |
| Z1 | 13,27 / 13,19 | 525 / 430 | 3.782 / 3.975 | 53,48 / 56,39 |
| Z2 | 12,85 / 12,97 | 438 / 427 | 3.395 / 3.588 | 52,89 / 56,42 |
| Z3 | 13,67 / 12,64 | 464 / 430 | 4.388 / 3.395 | 66,86 / 51,64 |

Klipper báo 0 lỗi mẫu và 0 overflow trong cả 10 lần ghi, tổng cộng 191.928 mẫu. Nhiệt bàn khoảng 37,23–36,45 °C khi tắt và 36,21–35,50 °C khi bật. Lượt bật ghi nhiệt coil khoảng 36,72–36,20 °C. CSV raw, log trạng thái, từng vòng QGL và bảng số liệu chi tiết lưu cục bộ trong `extras/diagnostics/2026-12-02-optotap-ldc-thermal/`.

## Đánh giá và trạng thái cuối

Đọc ADC PC5 không cần thiết để tạo ra dao động khoảng 13 s. Dao động có ở cả năm vị trí khi Klipper không nạp cảm biến nhiệt, biên độ thay đổi theo cả hai hướng khi bật lại. Dữ liệu không ủng hộ giả thuyết việc lấy mẫu thermistor là nguyên nhân chính gây dao động raw ở điều kiện thử. Kiểm tra này giữ nguyên dây và làm khi heater tắt. Ảnh hưởng vật lý của dây, nhiệt độ ABS, bản thân coil hoặc khe hở cơ khí vẫn cần phép tách riêng. Lần thử chỉ dùng OptoTap để cân QGL. Hai lượt LDC đo tín hiệu đứng yên.

Cuối thử, đã khôi phục đúng `printer.cfg` production theo SHA-256 của bản sao trước khi thay đổi và gỡ các profile tạm trên máy. T0 vẫn gắn và được KTC nhận tại X174 Y168 Z50, XYZ homed, heater tắt. Sau restart, `quad_gantry_level.applied=false` ở cấu hình production.
