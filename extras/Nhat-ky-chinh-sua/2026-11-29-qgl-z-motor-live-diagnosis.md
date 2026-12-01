# Chẩn đoán QGL và bốn motor Z live — 29/11/2026

Theo yêu cầu người vận hành, đọc trạng thái/config/log live rồi đo dịch chuyển riêng Z, Z1, Z2, Z3 với người vận hành quan sát. Không sửa CFG, không restart, không SAVE_CONFIG hoặc triển khai. Live vòng QGL tinh dùng `METHOD=scan HORIZONTAL_MOVE_Z=2`, tolerance 0,010 mm, 10 retry; khác Git nên giữ nguyên.

Kết quả: cả bốn motor tạo chuyển động đúng chiều. Z2 sau phải có đáp ứng tại điểm QGL yếu hơn (bước +0,20/−0,20 mm cho +0,065/−0,105 mm; lặp ±0,40 mm cho +0,229/+0,246 và −0,219/−0,212 mm). LDC khi đứng yên dao động range 0,021–0,057 mm trong 2 giây, trung vị 0,0415 mm, cao hơn tolerance live. Bốn TMC không báo GSTAT fault sau thử. Log QGL cho thấy dao động/đảo dấu qua vòng, chưa chỉ ra một motor đấu sai. Ưu tiên điều tra đường đo LDC hoặc khe hở coil–bàn; kiểm tra cơ khí Z2 bằng đồng hồ so độc lập để xác nhận nghi vấn thứ hai. Chi tiết và dữ liệu raw: `extras/diagnostics/2026-11-29-qgl-z-motor/REPORT.vi.md`.

Một lượt chuyển đến điểm đo ban đầu bị timeout trong khi toolchanger báo `changing`; lượt đó chưa kích riêng motor. Chờ trạng thái `ready` và T0 active/detected ổn định rồi mới chạy bài thử. Cuối lượt Klipper ready, T0 active/detected, XYZ homed, QGL chưa áp dụng, X174 Y168 Z10, heater target 0. Không thử QGL nóng do sai số đo hiện tại và lỗi MCU digital-output còn mở.
