# Đối chứng QGL OptoTap T0 và LDC1612, 02/12/2026

## Mục đích và trạng thái trước thử

Người vận hành xác nhận đang quan sát máy, bàn trống, giá PF2 tháo, đường G28/QGL và đường gắp T0 thông thoáng. Klipper `ready`, bản in trước đã hoàn tất, XYZ homed, heater target 0. Cấu hình live dùng LDC1612 để home/QGL/mesh; PB6 của từng tool chỉ làm `detection_pin`. Macro QGL live ép scan tại `HORIZONTAL_MOVE_Z=2`, tolerance 0,010 mm. Git và live khác nhau ở macro QGL, tap offset và mesh; không đẩy bản Git lên máy.

## Cấu hình tạm và kiểm tra an toàn

Đã sao lưu file live `printer.cfg` và `Printer-Setup/calibration-probe.cfg` vào `extras/backups/20261202-203109-t0-tap-diagnostic/`, kèm các tool CFG và include. SHA-256 `printer.cfg` trước sửa: `f4ad0f149b16cc57e4da77e13eb1d931bb18965da2f52949f91d71d7ced394e8`.

Profile tạm thay LDC bằng `[tool_probe_endstop]` và `[tool_probe T0] pin: ^EBB0:PB6`. Cực tính này ngược với `detection_pin: ^!EBB0:PB6`: khi T0 chưa chạm, `QUERY_PROBE` open; khi người vận hành ấn OptoTap ở Z cao, triggered; thả ra lại open. Do KTC không chấp nhận chỉ một phần tool thiếu detection pin, profile tạm bỏ detection của cả năm tool và khởi tạo thủ công `INITIALIZE_TOOLCHANGER T=0`. Chỉ dùng T0 trong thử nghiệm. Profile đã nạp qua dry run đến pha MCU; từ điển mô phỏng EBB không đúng nên dry run không xác nhận phần MCU. Klipper live restart khi idle, tất cả heater target 0; `G28` bằng OptoTap hoàn tất. Các file profile đã dùng được giữ **chỉ trong backup cục bộ**; bản inactive trên máy và trong `config/` đã xóa sau khi hoàn nguyên.

## Kết quả

- OptoTap tại vị trí mặt bàn X174 Y203: `PROBE_ACCURACY SAMPLES=10`, tốc độ 2 mm/s, range 0,004000 mm. Tại Z1 và Z2, range chạm lặp tại chỗ lần lượt 0,006000 và 0,004000 mm.
- Ba lượt bốn góc không chỉnh motor: cùng điểm Z1 trải 0,038000 mm, Z2 trải 0,028000 mm sau các hành trình XY. Đây không phải nhiễu chạm tại chỗ đơn thuần.
- QGL trực tiếp bằng OptoTap T0, `HORIZONTAL_MOVE_Z=10`, tolerance 0,010 mm: lượt đầu đạt range 0,002575 mm sau ba retry; lượt xác nhận đạt 0,004575 mm sau một retry.
- Khôi phục chính xác `printer.cfg` production, restart, `G28` bằng LDC; T0 vẫn gắn. QGL scan live ở bàn khoảng 43°C, heater OFF, từ range 0,053638 giảm tới 0,011474 mm rồi dao động và kết thúc `Too many retries` sau 10 retry.
- Dock T0; LDC tại cùng vị trí mặt bàn X174 Y203: 10 lần hạ đầu có range 0,031849 mm ở 5 mm/s, 0,027678 mm ở 2 mm/s. Giảm tốc không đạt độ lặp của OptoTap.

Xem [báo cáo và log](../diagnostics/2026-12-02-qgl-convergence/REPORT.vi.md) để có từng số đo và điều kiện.

## Đánh giá và trạng thái cuối

Đường đo LDC/scan là nghi vấn chính cho QGL khó hội tụ; hai lượt OptoTap đạt chứng minh bốn motor Z có thể đáp ứng lệnh cân. Chưa tách được riêng chip LDC khỏi coil/dây/gá, biến dạng khe hở thực, hoặc tác động khác nhau của scan tại Z2 so với tap tại Z10. Biến thiên 28–38 µm của OptoTap sau khi đi XY cũng cần điều tra. Không thay motor mapping, dòng hoặc tolerance để che triệu chứng.

Cuối thử, production `printer.cfg` khớp SHA-256 backup; Klipper `ready`, XYZ homed, T0 ở dock, shuttle trống tại X174 Y168 Z50, QGL `applied=false`, mọi heater target 0. Cần một lượt QGL production đạt trước khi in. Không thử QGL nóng vì lỗi shutdown MCU khi giữ nhiệt/đọc LDC còn mở.
