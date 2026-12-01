# Vận hành StealthChanger — máy hiện hành

[English](huong-dan-he-thong-stealthchanger.en.md) | [Tổng quan](../../README.vi.md) | [Lỗi còn mở](../../KNOWN_ISSUES.md)

KTC-Easy quản lý năm dock và pickup tool. Klipper native LDC1612 trên I²C3 Manta cung cấp mốc bàn cho Z home, QGL, mesh và tap đầu phun. Axiscope đo XY bằng camera và Z tương đối sơ bộ qua công tắc PF2 tháo rời có người giám sát. Lớp đầu có người quan sát quyết định Z production cuối.

## Trước chuyển động hoặc in

1. Đọc `print_stats`, homing, toolchanger và heater hiện tại. Xác nhận bàn/đường chạy trống. Trạng thái cuối trong nhật ký cũ không phải trạng thái máy bây giờ.
2. Tháo giá PF2 trước G28, QGL, tap, mesh hoặc in. Đây là đồ gá hiệu chuẩn có giám sát, không phải probe lắp thường trực.
3. Xác nhận tool yêu cầu thật sự trên shuttle và cảm biến hiện diện báo đúng trước khi chuyển tool. Dừng nếu khác. T3 còn thay đổi cao độ theo pickup; xem [lỗi còn mở](../../KNOWN_ISSUES.md).
4. Không lấy Z chưa home làm tọa độ cơ khí. Giữ khoảng đi lại Z15 khi đổi tool theo `_CALIBRATION_SWITCH`.

`PRINT_START` điều khiển chu trình in trong `config/Printer-Setup/print-macros.cfg`. Đọc file này cùng cấu hình live trước khi đổi quy trình hoặc deploy. Hiệu chuẩn LDC đã lưu, G28, QGL, tap và mesh thành công là những phép kiểm tra riêng; Klipper `ready` không chứng minh lớp đầu đạt. QGL nóng và lỗi thời gian MCU vẫn cần điều tra.

## Hiệu chuẩn tool

1. Tháo giá PF2, để bàn trống, home và đưa máy về trạng thái an toàn cần thiết. Không bắt đầu khi đang in.
2. Nâng tới Z15, lắp giá PF2 và kiểm tra cơ khí. Công tắc cấu hình tại X81/Y-7; T0 từng chạm gần Z3, Axiscope bắt đầu tiếp cận công tắc từ Z4.
3. Dùng `QUERY_ENDSTOPS` xác nhận cả trạng thái nhả và nhấn. Chạy `CALIBRATION_STATUS`, rồi `CALIBRATE_MOVE_OVER_PROBE` có người giám sát để kiểm tra đường đi không dò chạm.
4. Chỉ chạy `CALIBRATE_COARSE_Z_OFFSETS CONFIRM=1` khi có người sẵn sàng dừng máy. Quan sát từng pickup và lần chạm công tắc. Kết quả là Z tương đối sơ bộ; không lưu làm Z cuối.
5. Dùng camera Axiscope đo XY, xem lại giá trị, sao lưu CFG active rồi nhập offset đã duyệt thủ công. Axiscope không tự ghi cấu hình. Kiểm tra từng Z cuối bằng lớp đầu có người giám sát, rồi xem `CHECK_OFFSETS`.
6. Tháo giá trước mọi G28, QGL, mesh, tap hoặc in tiếp theo.

Các lệnh `CALIBRATE_ALL_OFFSETS`, `CALIBRATE_NOZZLE_PROBE_OFFSET` và macro KTC tự lưu offset cũ đã bị chặn. Xem riêng [LDC scan/tap/mesh](huong-dan-ldc1612-scan-tap-mesh.vi.md), [đo bù xoắn](quy-trinh-do-axis-twist-klipper.vi.md) và [dấu hiệu lỗi lịch sử](legacy-calibration-troubleshooting.md).
