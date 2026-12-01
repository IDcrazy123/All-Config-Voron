# Nhật ký tinh gọn repository — 01/12/2026

Người vận hành yêu cầu giữ file quan trọng, gộp tình trạng cũ và sửa comment lỗi thời. Điểm vào hiện hành là `AGENTS.md`; trước khi sửa đã đối chiếu Git với `configfile`/trạng thái live tại `PRINTER_HOST:7125`. Máy đang in, nên lượt này **chỉ sửa repository**, không chạy lệnh máy, không deploy/restart.

## Thay đổi

- Gỡ 1.032 file **tracked** cũ (107,81 MiB) khỏi checkout theo [tổng hợp lịch sử](../history/2026-12-01/README.vi.md); bản gốc chỉ còn trong backup riêng tư trước khi viết lại lịch sử. Nhóm gồm ảnh lịch sử, fork Axiscope-Cartographer nghỉ hưu, đồ thị ShakeTune sinh tự động, backup/nhật ký/diagnostics cũ, thí nghiệm và báo cáo theo ngày. Giữ payload active, Orca, Oxplow 2.3.2, ảnh pinout M8P, report đã che LDC/MCU/PF2/bù xoắn gần đây. File untracked có sẵn không bị xóa.
- Gộp các giai đoạn/sự cố cũ vào [tổng hợp lịch sử](../history/2026-12-01/README.vi.md), giữ danh sách lỗi hiện hành trong `KNOWN_ISSUES.md` ngắn hơn. Rút gọn `AGENTS.md`.
- Cập nhật README gốc, README cấu hình, chỉ mục tài liệu và hướng dẫn StealthChanger. Sửa các chỗ ghi Cartographer, tọa độ PF2 và trạng thái hiệu chuẩn cũ. Lịch sử Git trước khi lọc được giữ trong backup riêng tư, không còn làm nguồn phục hồi công khai.
- Chỉ sửa comment trong `config/printer.cfg`, `config/Printer-Setup/calibration-probe.cfg`, `config/toolchanger/toolchanger-config.cfg`; không đổi section, option, macro hay giá trị. Bản trước sửa nằm trong `extras/backups/pre-comment-refresh-20261201/`.

## Khác biệt live/Git quan sát trước sửa

Live đang dùng mesh 15 × 15, Git 55 × 55; tap offset, QGL và offset XY tool cũng khác nhau. Hệ số bù xoắn X/Y đã lưu trong cả hai theo đợt đo trước. Đợt tinh gọn này không đồng bộ hoặc ghi đè bất kỳ giá trị live nào. Khi máy idle và muốn deploy thay đổi sau này, cần đối chiếu `configfile` mới và xem dry run trước.
