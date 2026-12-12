# Hiệu chuẩn Cartographer V3 CAN trên Voron 5 Tool

Cartographer gắn cố định trên shuttle. Cấu hình dùng plugin [Cartographer v1.11.0](https://github.com/Cartographer3D/cartographer3d-plugin/releases/tag/v1.11.0), offset coil `X=0, Y=+35 mm`, tốc độ quét `200 mm/s` và lưới gốc `21 × 21` (kèm `[axis_twist_compensation]`). KTC quản lý home và đổi tool, Axiscope tiếp tục đo XY của tool. [Cấu hình đầu dò](../../config/Printer-Setup/calibration-probe.cfg)

## Sau khi tháo lắp đầu dò

1. Kiểm tra gá cứng, tấm PEI và khoảng hở coil so với mũi T0. Hãng hướng dẫn tâm coil cao hơn mũi vòi khoảng 2,6–3,0 mm. Bo V3 dùng nguồn 5 V. [Hướng dẫn lắp](https://docs.cartographer3d.com/cartographer-probe/installation-and-setup/probe-installation/)
2. Khi máy idle, kiểm tra CAN bằng `~/klippy-env/bin/python ~/klipper/scripts/canbus_query.py can0` nếu đầu dò chưa có trong Klipper. Máy dùng CAN 1 Mbit/s. UUID thật giữ trên máy. CFG công khai dùng `@VORON_CAN_CARTOGRAPHER@`. [Cấu hình CAN](https://docs.cartographer3d.com/cartographer-probe/installation-and-setup/software-configuration/klipper-setup/)
3. Xác nhận `ready` và đúng firmware bằng `CARTOGRAPHER_QUERY FIELD=mcu`. Để lấy mẫu đứng yên, dùng `CARTOGRAPHER_STREAM ACTION=start`, rồi `CARTOGRAPHER_QUERY FIELD=mcu` để xem một mẫu có raw count. `CARTOGRAPHER_STREAM ACTION=stop` lưu CSV tần số và nhiệt độ.

## Scan, QGL và touch

1. Gắn chắc T0, dọn trống đường đi (kể cả khoảng hở của giá và dây PF2) và xác nhận bàn có PEI. Home XY bằng `G28 X Y`.
2. Chạy `CARTOGRAPHER_SCAN_CALIBRATE MODEL=default`. Ở tâm bàn X174 Y168, dùng `TESTZ` hạ T0 đến khi cữ 0,10 mm vừa sít. Rút cữ, rời tay, rồi `ACCEPT`. Xác minh model và lưu bằng `SAVE_CONFIG`. [Quy trình scan của hãng](https://docs.cartographer3d.com/cartographer-probe/installation-and-setup/software-configuration/scan-calibration/)
3. Chạy `G28`, đo lặp `PROBE_ACCURACY SAMPLES=10` ở cùng XY và ghi khoảng max–min. Vì Cartographer gắn cố định trên shuttle, `QUAD_GANTRY_LEVEL` chấp nhận cả **shuttle rỗng (`active == detected == -1`)** lẫn bất kỳ tool đã đăng ký (`T0`–`T4`) có cảm biến khớp, rồi có thể thử `BED_MESH_CALIBRATE METHOD=scan`. QGL vẫn từ chối khi `toolchanger` chưa `ready` hoặc cảm biến nhận diện tool không khớp. Bốn điểm coil hiện tại là `(20,45)`, `(20,315)`, `(330,315)`, `(330,45)`.
4. Hiệu chuẩn touch với đầu phun sạch, tối đa 150 °C. `PRINT_START` yêu cầu model scan và touch tên `default`. Xem [chu trình in](huong-dan-he-thong-stealthchanger.md#in) và xác minh lớp đầu sau hiệu chuẩn. [Touch calibration](https://docs.cartographer3d.com/cartographer-probe/installation-and-setup/software-configuration/touch-calibration/)

[Nhật ký chuyển đổi ngày 03/12/2026](../Nhat-ky-chinh-sua/2026-12-03-cartographer-v3-reactivation.md) lưu kết quả ban đầu. [Hướng dẫn LDC1612 cũ](huong-dan-ldc1612-scan-tap-mesh.vi.md) được giữ làm lịch sử.
