# 2026-12-12 — Đồng bộ cấu hình Git theo máy đang chạy

## Bằng chứng

Đối chiếu 28 file CFG/CONF bằng Moonraker GET với phần payload được quản lý trong Git. Klipper đang `ready`, không có config warning và không có `SAVE_CONFIG` chờ ghi. Cảm biến hết nhựa T0 dùng `^EBB0:PB8` cả trong cấu hình đã nạp và file live. Git dùng `^EBB0:PB9`. Tọa độ dock T0 và các giá trị vận hành còn lại trong nhóm file đã kiểm đều khớp sau khi tách hiệu chuẩn và thay định danh bằng placeholder.

## Thay đổi và dữ liệu riêng

- Đồng bộ `config/toolchanger/tools/T0.cfg` sang `^EBB0:PB8`. Giữ CAN UUID dưới dạng placeholder và giữ mẫu Moonraker công khai ở loopback.
- Lưu khối `SAVE_CONFIG` live cùng snapshot đọc từ Moonraker trong backup local được Git bỏ qua. Giữ riêng cấu hình trước khi sửa để có thể đối chiếu lại.
- Giữ phần thân `printer.cfg` trong Git. Installer dùng nguyên khối hiệu chuẩn của file đích trong staging tạm. Khi thiếu khối live, payload công khai dừng trước khi ghi. Payload riêng muốn thay khối hiện có vẫn cần opt-in được duyệt. Bộ quét privacy chặn khối autosave trong các file CFG công khai.

## Kiểm chứng và bàn giao

Suite `Test-ProductionCfg.ps1` với Git Bash chạy trên workspace và bản trích xuất từ Git index. Mỗi lần chạy có 79 ca, 71 đạt, 8 skip và 0 lỗi. Các skip thuộc kiểm tra lịch sử đã được thay thế, baseline Klipper cục bộ và PTY POSIX. Runner đã được cập nhật để chạy với cấu hình hiện tại trong checkout sạch. Ca installer dùng fixture cục bộ và xác nhận staging giữ nguyên bytes của autosave. Kiểm tra privacy đạt và chặn được khối autosave giả.

Đã đóng mục lệch pin T0 trong `KNOWN_ISSUES.md`. Chỉ thao tác với Git và truy vấn đọc trên Moonraker trong phiên này.
