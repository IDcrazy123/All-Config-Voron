# Vận hành StealthChanger

[English](huong-dan-he-thong-stealthchanger.en.md) · [Hiệu chuẩn Cartographer](cartographer-v3-can-commissioning.vi.md) · [Vấn đề còn mở](../../KNOWN_ISSUES.md)

Trước khi chạy, kiểm tra đường đi và giữ giá, dây PF2 chắc chắn ngoài hành trình.

## In

Dùng [preset máy Orca](../../Orca%20Config/Voron%20Stealthchanger.json) và bật nhãn object để quét mesh adaptive. Truyền `TOOL`, `BED_TEMP` và nhiệt của các tool thực sự dùng. Đặt `T0_PURGE_TEMP` và `T0_MATERIAL` theo nhựa đang nạp ở T0, kể cả khi in bằng tool khác. Macro lau khô khi sensor bật và báo T0 hết nhựa, hoặc khi G-code cũ thiếu cả nhiệt purge riêng và nhiệt in của T0.

[`PRINT_START`](../../config/Printer-Setup/print-macros.cfg) kiểm tra hai model Cartographer đã lưu. Macro home, gắp và vệ sinh T0, chờ bàn ổn định, chạy QGL, lau lần cuối, lấy mốc Z bằng touch rồi quét `BED_MESH_CALIBRATE METHOD=scan ADAPTIVE=1` nếu G-code đã khai báo object. G-code không có object, gồm các bài hiệu chuẩn Orca không gắn nhãn, dùng `BED_MESH_CALIBRATE METHOD=scan` trên toàn vùng mesh cấu hình. Sau đó macro khôi phục nhiệt bàn cùng tool prime đầu tiên, prime từng tool dùng để in và giữ tool in đầu tiên trên shuttle. `QUAD_GANTRY_LEVEL` thủ công chạy được với cả shuttle rỗng hoặc tool `T0`–`T4` khớp cảm biến. Nếu mất tín hiệu hiện diện tool khi đang in, kiểm tra shuttle trước khi resume. Khi đang `PAUSE` quá 30 phút, `[idle_timeout]` chỉ tắt nhiệt đầu phun và giữ bàn nhiệt cùng motor XYZ để có thể `RESUME`. Các macro bảo trì/hiệu chuẩn tự từ chối mềm nếu bấm nhầm lúc đang in hoặc pause để tránh lỗi `gcode:command_error` làm reset KTC.

## Hiệu chuẩn tool

Khi máy rảnh và PF2 đã gắn chắc tại X81/Y−7, chọn một lệnh và quan sát máy trong khi đo.

| Muốn đo | Lệnh |
| --- | --- |
| Tất cả tool | `CALIBRATE_ALL_Z_OFFSETS` |
| T1 với T0 | `CALIBRATE_Z_OFFSETS TOOLS=T1` |
| T4 và T2 với T0 | `CALIBRATE_Z_OFFSETS TOOLS=T4,T2` |

Macro tự khởi tạo KTC, home nếu cần và luôn đo T0 trước. Xem Z tương đối sơ bộ trong console. Kết quả chỉ được báo ra, offset cuối của từng tool được chốt bằng lớp đầu có giám sát. Dùng Axiscope camera để đo XY.

## Căn dock

Khi máy rảnh, đã home XYZ và có tool trên shuttle, chạy `TOOL_ALIGN_START` để đưa đầu phun đến trước dock với mesh và offset đã xóa. Jog chậm đến vị trí dock, chạy `TOOL_ALIGN_TEST` để thử gắp và trả tool, rồi chạy `TOOL_ALIGN_DONE` khi kết quả đạt để lưu tọa độ. Quan sát trực tiếp trong khi jog và thử dock.
