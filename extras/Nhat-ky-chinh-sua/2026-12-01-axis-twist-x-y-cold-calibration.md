# Bổ sung và đo axis twist X/Y nguội — 01/12/2026

## Bằng chứng trước sửa

Theo yêu cầu kiểm tra nghi vấn trục, đã đọc `AGENTS.md` hiện hành và đối chiếu Moonraker live `PRINTER_HOST:7125`. Trước thay đổi, Klipper ready/standby, XYZ homed, QGL applied từ phiên trước, KTC ready nhưng shuttle trống, heater target 0. Live `calibration-probe.cfg` đã nạp `[axis_twist_compensation]` rỗng; Git vẫn comment section. Cả hai không có hệ số. Probe LDC1612 có X0/Y+35. Live khác Git ở tap offset (-0,05 so -0,06), mật độ mesh (15×15 so 55×55), tolerance QGL (0,010 so 0,0075) và `SAVE_CONFIG`; giữ nguyên các khác biệt live này.

Người vận hành xác nhận T0 ở dock, bàn/đường đi trống, giá PF2 tháo, có mặt để thử giấy. Đã sao lưu Git/live CFG trước sửa tại `extras/backups/pre-axis-twist-20261201/`.

## Thay đổi

- `config/Printer-Setup/calibration-probe.cfg`: bật section và thêm tọa độ nozzle `calibrate_start_x=30`, `calibrate_end_x=318`, `calibrate_y=168`, `calibrate_start_y=50`, `calibrate_end_y=280`, `calibrate_x=174`; trước đó không có tọa độ. Upload riêng đúng file live, kiểm tra hash, restart lúc idle. Klipper nạp không warning, chưa có hệ số bù ở bước này.
- G28 nguội thành công; gắp T0, KTC active/detected 0. Đo `PROBE_ACCURACY` tại cùng coil X174 Y168 hai lượt 10 mẫu, range 0,038131/0,038420 mm.
- Người vận hành thao tác giấy, `TESTZ` và `ACCEPT`; trợ lý gửi wizard X và Y, hai lượt mỗi trục. X1 `-0,032491/-0,012795/+0,045287`; X2 `-0,026572/-0,014010/+0,040581`. Y1 `-0,009032/-0,008399/+0,017430`; Y2 `-0,010827/-0,008594/+0,019420`. Người vận hành gửi `SAVE_CONFIG` sau mỗi wizard, làm Klipper restart. `config/printer.cfg` trong Git được đồng bộ **riêng block axis twist** của X2/Y2 theo live, không thay các model/mesh/PID live khác.
- Đã viết quy trình tại `extras/docs/quy-trinh-do-axis-twist-klipper.vi.md`, báo cáo cùng log tại `extras/diagnostics/2026-12-01-axis-twist/REPORT.vi.md`; cập nhật `AGENTS.md` và `KNOWN_ISSUES.md`.

## Xác minh và giới hạn

Klipper ready và không config warning sau các lần restart. Người vận hành tự G28 và chạy QGL nguội sau khi lưu X/Y: lượt đầu hết 10 retry, range cuối 0,018896 mm; lượt hai đạt 0,009204 mm tại retry 2. Cuối lần đọc: Klipper ready/standby, T0 active/detected, XYZ homed, QGL applied, X177,1 Y168 Z10, heater target 0. Chưa in lớp đầu, chưa QGL nóng. Hệ số đã lưu là kết quả chẩn đoán, chưa chứng minh ray X/Y hoặc motor Z lỗi; LDC vẫn dao động khoảng 38 µm/10 mẫu tại một chỗ. Cần đo cơ khí độc lập và đảo/xen kẽ thứ tự điểm để tách sai số theo vị trí khỏi trôi theo thời gian. Không tự lặp gia nhiệt/QGL nóng khi lỗi main MCU `Missed scheduling of next digital out event` còn mở.
