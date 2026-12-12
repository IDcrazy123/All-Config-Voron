# Vận hành StealthChanger

[English](huong-dan-he-thong-stealthchanger.en.md) · [Hiệu chuẩn Cartographer](cartographer-v3-can-commissioning.vi.md) · [Vấn đề còn mở](../../KNOWN_ISSUES.md)

Trước khi chạy, kiểm tra trạng thái home, cảm biến tool và đường đi. Tháo giá PF2 trước G28, QGL, touch, mesh hoặc in. Dùng tọa độ Z đã home để kiểm tra khoảng hở.

## In

Dùng [preset máy Orca](../../Orca%20Config/Voron%20Stealthchanger.json) và bật nhãn object để quét mesh adaptive. Truyền `TOOL`, `BED_TEMP` và nhiệt của các tool thực sự dùng. Đặt `T0_PURGE_TEMP` và `T0_MATERIAL` theo nhựa đang nạp ở T0, kể cả khi in bằng tool khác. Sensor bật và báo T0 hết nhựa thì macro lau khô.

[`PRINT_START`](../../config/Printer-Setup/print-macros.cfg) kiểm tra hai model Cartographer đã lưu. Macro home, gắp và vệ sinh T0, chờ bàn ổn định, chạy QGL, lau lần cuối, lấy mốc Z bằng touch rồi quét `BED_MESH_CALIBRATE METHOD=scan ADAPTIVE=1` nếu G-code đã khai báo object. G-code không có object, gồm các bài hiệu chuẩn Orca không gắn nhãn, dùng `BED_MESH_CALIBRATE METHOD=scan` trên toàn vùng mesh cấu hình. Sau đó macro khôi phục nhiệt bàn cùng tool prime đầu tiên, prime từng tool dùng để in và giữ tool in đầu tiên trên shuttle. `QUAD_GANTRY_LEVEL` thủ công chạy được với cả shuttle rỗng hoặc tool `T0`–`T4` khớp cảm biến. Nếu mất tín hiệu hiện diện tool khi đang in, kiểm tra shuttle trước khi resume. Khi đang `PAUSE` quá 30 phút, `[idle_timeout]` chỉ tắt nhiệt đầu phun và giữ bàn nhiệt cùng motor XYZ để có thể `RESUME`. Các macro bảo trì/hiệu chuẩn tự từ chối mềm nếu bấm nhầm lúc đang in hoặc pause để tránh lỗi `gcode:command_error` làm reset KTC.

## Hiệu chuẩn tool

1. Tháo giá PF2, home khi máy idle và nâng tới Z15. Lắp giá PF2 tại X81/Y−7.
2. Kiểm tra trạng thái nhả và nhấn bằng `QUERY_ENDSTOPS`. Chạy `CALIBRATION_STATUS`, rồi quan sát `CALIBRATE_MOVE_OVER_PROBE` để kiểm tra đường đi.
3. Chạy `CALIBRATE_COARSE_Z_OFFSETS CONFIRM=1` với người sẵn sàng dừng máy. PF2 chỉ cho Z tương đối sơ bộ. Tháo giá khi xong.
4. Đo XY bằng Axiscope, sao lưu CFG trước khi áp dụng offset đã duyệt và xác minh Z cuối bằng lớp đầu có người quan sát cho từng tool. Kiểm tra lại bằng `CHECK_OFFSETS`.
