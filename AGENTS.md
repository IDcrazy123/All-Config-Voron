# Quy tắc hiện hành — Voron 5 Tool

Cập nhật: 2026-12-03. Đây là điểm vào cho repository. `../.agents/` và nhật ký cũ chỉ là lịch sử; [tổng hợp và manifest phục hồi](extras/history/2026-12-01/README.vi.md) ghi lại các giai đoạn đã qua.
Cập nhật: 2026-12-08. Đây là điểm vào cho repository. `../.agents/` và nhật ký cũ chỉ là lịch sử; [tổng hợp và manifest phục hồi](extras/history/2026-12-01/README.vi.md) ghi lại các giai đoạn đã qua.

## Nguồn sự thật và phạm vi

- Địa chỉ production nằm trong file cục bộ bỏ qua Git `.machine.local.env` (`VORON_MOONRAKER_URL`); nếu thiếu, lấy từ người vận hành. Trước khi sửa hoặc triển khai, đọc `print_stats`, homing, toolchanger, `configfile` và log liên quan; đối chiếu với `config/` trong Git. Ghi rõ khác biệt live/Git. `ready` hoặc test offline không chứng minh đã kiểm tra cơ khí.
- Chỉ `config/` là payload Klipper/Moonraker của repository; `Orca Config/` là preset slicer. Không sửa CFG tồn dư ở workspace cha, backup hoặc cấu hình retired. `toolchanger/readonly-configs/` thuộc KTC-Easy.
- Ưu tiên log/trạng thái live đúng thời điểm, rồi cấu hình live, cấu hình Git, report mới, cuối cùng mới đến backup/lịch sử. Không dùng tọa độ Z chưa home làm mốc cơ khí.
- Không triển khai hoặc restart trong lúc đang in, pause, đổi tool hay sấy. Trước mỗi chuyển động, đọc lại trạng thái và xác nhận đường đi. Bàn tối đa trong Git là 120 °C; không nâng giới hạn để né lỗi.

## Kiến trúc và vấn đề còn mở

- KTC-Easy quản lý năm tool. Cartographer V3 CAN trên shuttle quản lý Z home/QGL/mesh/touch; Axiscope ngoài repository quản lý camera XY; PF2 tháo rời chỉ đo Z tương đối sơ bộ. Z cuối cần lớp đầu có người quan sát. Tháo giá PF2 trước G28, QGL, mesh hoặc in.
- Đã khép lỗi hội tụ QGL với Cartographer. Sau khi hiệu chuẩn scan lại ở bàn 80 °C, T0 150 °C, QGL đạt 0,001728 mm ở ngưỡng 0,007500 mm. Kiểm tra lớp đầu và độ lặp sau đổi tool theo [danh sách vấn đề còn mở](KNOWN_ISSUES.md).
- `[axis_twist_compensation]` X/Y của cấu hình cũ từng được lưu sau hai lượt wizard giấy nguội ngày 01/12. Phép đo lặp xu hướng nhưng LDC tại một điểm biến thiên khoảng 0,038 mm/10 mẫu; chưa chứng minh ray hoặc motor Z lỗi. Xem [report](extras/diagnostics/2026-12-01-axis-twist/REPORT.vi.md) và [quy trình](extras/docs/quy-trinh-do-axis-twist-klipper.vi.md).
- LDC1612 đã tháo. Lỗi `Missed scheduling of next digital out event` xảy ra trong giai đoạn chạy LDC1612 và được giữ trong lịch sử. Người vận hành xác nhận đã sửa lỗi gắp T3. Offset Z T1–T4 vẫn cần xác minh qua lớp đầu.
- KTC-Easy quản lý năm tool. Cartographer V3 CAN trên shuttle quản lý Z home/QGL/mesh/touch (`probe_count: 21, 21`, `speed: 200`); Axiscope ngoài repository quản lý camera XY; PF2 tháo rời chỉ đo Z tương đối sơ bộ. Z cuối cần lớp đầu có người quan sát. Tháo giá PF2 trước G28, QGL, mesh hoặc in.
- Đã khép lỗi hội tụ QGL với Cartographer. `QUAD_GANTRY_LEVEL` chấp nhận shuttle rỗng (`active == detected == -1`) hoặc bất kỳ tool đã đăng ký (`T0`–`T4`) khi KTC `ready` và cảm biến khớp; vẫn chặn khi lệch cảm biến hoặc lỗi trạng thái. Kiểm tra lớp đầu và QGL thực tế theo [danh sách vấn đề còn mở](KNOWN_ISSUES.md).
- KTC-Easy `toolchanger.py` (`_handle_command_error`) reset `toolchanger` về `uninitialized` và xóa `gcode_transform.tool` khi xảy ra bất kỳ `gcode.CommandError` nào. Mọi macro bảo trì/chuẩn bị/hiệu chuẩn khi bấm nhầm trong lúc đang in hoặc pause phải từ chối mềm bằng `RESPOND TYPE=error` (không `action_raise_error`). `[idle_timeout]` trong lúc pause chỉ tắt nhiệt đầu phun và giữ bàn nhiệt + motor XYZ để `RESUME` an toàn.
- `[axis_twist_compensation]` đang bật trong `calibration-probe.cfg` cùng bộ hệ số lưu trong `SAVE_CONFIG` live; cấu hình input shaper shuttle đang chạy ở `43,6 Hz / 0,124` (X) và `33,4 Hz / 0,080` (Y). Xem [report](extras/diagnostics/2026-12-01-axis-twist/REPORT.vi.md) và [quy trình](extras/docs/quy-trinh-do-axis-twist-klipper.vi.md).
- LDC1612 đã tháo. Lỗi `Missed scheduling of next digital out event` xảy ra trong giai đoạn chạy LDC1612 và được giữ trong lịch sử. Người vận hành xác nhận đã sửa lỗi gắp T3. Offset Z T1/T3/T4 vẫn cần xác minh qua lớp đầu (T0/T2 đã chạy Oxplow ABS).
- So model scan/touch Cartographer, QGL, mesh và offset tool giữa live và Git. Luôn so lại ngay trước deploy; không đè `SAVE_CONFIG` live chưa được xét duyệt.

## Quy trình thay đổi

1. Đọc section active và bằng chứng hiện tại. Giới hạn thay đổi ở phần có cơ sở.
2. Trước khi sửa CFG/CONF/SH, lưu bản trước sửa có timestamp và README trong `extras/backups/` cục bộ, đã bỏ theo dõi Git. Không stage bản có CAN UUID, IP, khóa hoặc dữ liệu máy thô.
3. Kiểm tra cú pháp, include/template và trường hợp ranh giới liên quan. Test offline chỉ chứng minh logic; ghi rõ kiểm tra vật lý còn thiếu.
4. Ghi nhật ký tiếng Việt cho thay đổi vận hành, gồm giá trị cũ/mới, bằng chứng, trạng thái live và việc chưa xác minh. Cập nhật `KNOWN_ISSUES.md` khi tình trạng còn mở thay đổi.
5. Stage đúng file, commit message tiếng Anh và push sau khi xem diff. Chỉ deploy/restart khi máy idle và sau khi đối chiếu live; chạy dry run trước thay đổi production.

Chat/nhật ký dùng tiếng Việt; comment CFG, README và commit message dùng tiếng Anh. Yêu cầu mới của người vận hành và trạng thái live có ưu tiên hơn tài liệu lịch sử.
