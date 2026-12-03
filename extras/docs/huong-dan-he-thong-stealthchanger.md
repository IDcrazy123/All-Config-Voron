# Vận hành StealthChanger

[English](huong-dan-he-thong-stealthchanger.en.md) · [Hiệu chuẩn Cartographer](cartographer-v3-can-commissioning.vi.md) · [Vấn đề còn mở](../../KNOWN_ISSUES.md)

Trước khi chạy, kiểm tra trạng thái home, cảm biến tool và đường đi. Tháo giá PF2 trước G28, QGL, touch, mesh hoặc in. Dùng tọa độ Z đã home để kiểm tra khoảng hở.

## In

Dùng [preset máy Orca](../../Orca%20Config/Voron%20Stealthchanger.json) và bật nhãn object để quét mesh adaptive. Truyền `TOOL`, `BED_TEMP` và nhiệt của các tool thực sự dùng. Đặt `T0_PURGE_TEMP` và `T0_MATERIAL` theo nhựa đang nạp ở T0, kể cả khi in bằng tool khác. Sensor bật và báo T0 hết nhựa thì macro lau khô.

[`PRINT_START`](../../config/Printer-Setup/print-macros.cfg) kiểm tra hai model Cartographer đã lưu. Macro home, gắp và vệ sinh T0, chờ bàn ổn định, chạy QGL, lau lần cuối và lấy mốc Z bằng touch. Tool prime đầu tiên lên nhiệt trong lúc quét mesh adaptive. Sau đó macro prime từng tool dùng để in và giữ tool in đầu tiên trên shuttle. Nếu mất tín hiệu hiện diện tool khi đang in, kiểm tra shuttle trước khi resume.

## Hiệu chuẩn tool

1. Tháo giá PF2, home khi máy idle và nâng tới Z15. Lắp giá PF2 tại X81/Y−7.
2. Kiểm tra trạng thái nhả và nhấn bằng `QUERY_ENDSTOPS`. Chạy `CALIBRATION_STATUS`, rồi quan sát `CALIBRATE_MOVE_OVER_PROBE` để kiểm tra đường đi.
3. Chạy `CALIBRATE_COARSE_Z_OFFSETS CONFIRM=1` với người sẵn sàng dừng máy. PF2 chỉ cho Z tương đối sơ bộ. Tháo giá khi xong.
4. Đo XY bằng Axiscope, sao lưu CFG trước khi áp dụng offset đã duyệt và xác minh Z cuối bằng lớp đầu có người quan sát cho từng tool. Kiểm tra lại bằng `CHECK_OFFSETS`.
