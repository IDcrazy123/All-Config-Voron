# Voron 2.4 StealthChanger

[English](README.md) · [Cấu hình](config/README.vi.md) · [Vận hành](extras/docs/huong-dan-he-thong-stealthchanger.md) · [Vấn đề còn mở](KNOWN_ISSUES.md)

Cấu hình Klipper và preset OrcaSlicer công khai cho Voron 2.4 khổ 350 mm. CM4 và Manta M8P V2.0 điều khiển năm board tool qua CAN. KTC-Easy quản lý dock, Cartographer V3 CAN tạo mốc bàn và Axiscope đo XY từng tool.

| Công việc | Tài liệu |
| --- | --- |
| Tra phần cứng, dock hoặc chuỗi include | [Cấu hình Klipper](config/README.vi.md) · [Năm file tool](config/toolchanger/tools/) |
| Slice hoặc kiểm tra lớp đầu | [Preset OrcaSlicer](Orca%20Config/README.vi.md) · [Oxplow](extras/Printables-Package/README.md) |
| Hiệu chuẩn đầu dò và offset | [Hiệu chuẩn Cartographer](extras/docs/cartographer-v3-can-commissioning.vi.md) · [Hiệu chuẩn tool](extras/docs/huong-dan-he-thong-stealthchanger.md#hiệu-chuẩn-tool) |
| Cài đặt hoặc cập nhật | [Triển khai](config/README.vi.md#triển-khai) · [Thích nghi máy khác](extras/docs/machine-adaptation.md) |
| Xem lịch sử | [Nhật ký](extras/Nhat-ky-chinh-sua/) · [Chẩn đoán](extras/diagnostics/) · [Chỉ mục lưu trữ](extras/history/2026-12-01/README.vi.md) |

## Chu trình in

`PRINT_START` home trước khi gắp T0. Khi bàn ổn định, macro chạy QGL, lau lại T0, lấy mốc Z bằng `CARTOGRAPHER_TOUCH_HOME` và quét mesh adaptive khi G-code đã khai báo object, hoặc quét toàn vùng mesh cấu hình khi không có object. Sau đó macro khôi phục nhiệt bàn cùng tool prime đầu tiên, prime các tool được dùng rồi chuyển sang G-code đã slice. QGL thủ công chấp nhận cả shuttle rỗng hoặc bất kỳ tool `T0`–`T4` đã xác minh, và các macro bảo trì/hiệu chuẩn từ chối mềm khi đang in hoặc pause để không làm KTC rơi về `uninitialized` do bấm nhầm. Xem [hướng dẫn vận hành](extras/docs/huong-dan-he-thong-stealthchanger.md) để kiểm tra tham số Orca và điều kiện trước khi chạy.

Giữ UUID CAN, cấu hình mạng và hiệu chuẩn riêng trên máy. Đối chiếu `SAVE_CONFIG` live trước khi triển khai. [Quy tắc quyền riêng tư](extras/docs/privacy-and-security.md)
