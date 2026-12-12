# 2026-12-12 — Rà soát guard và chuỗi lệnh Klipper

## Phát hiện và thay đổi

- `PRIME_LINES` lấy slot, tổng số tool và tool cần làm nóng tiếp từ cùng một danh sách. Bản cũ tìm tool kế tiếp theo số tool, có thể chọn sai với registry thưa hoặc được sắp xếp khác. Tool in đầu tiên vẫn được prime cuối. Các điều kiện từ chối phần chuẩn bị khi paused được tính một lần trên mỗi lần render.
- `RESUME` kiểm tra cảm biến filament của client trước khi khôi phục nhiệt. Khi cảm biến cạn hoặc vắng, macro báo lý do trong prompt Mainsail. Sau chờ nhiệt, macro đọc lại trạng thái, xác minh tool và mới gọi `RESUME_BASE`.
- `START_DRYER` ghi trạng thái running một lần sau bước dock/park và thiết lập chu kỳ. Ca dock lỗi dừng trước khi cấp nhiệt và trước khi ghi trạng thái. Gọi start lặp bị từ chối mềm.
- QGL dùng chung một guard kiểm tra KTC và xác minh tool. Cleaner bỏ các phép kiểm trạng thái lặp trong cùng snapshot. Các helper chạy sau chuyển động, đổi tool và chờ nhiệt vẫn tự kiểm tra ở thời điểm thực thi.
- `TOOL_BED_MESH_CALIBRATE` và các lệnh PF2 thủ công có phản hồi mềm khi gọi nhầm trong lúc bắt đầu in hoặc pause. Hook đổi tool dùng cùng điều kiện tần số dương cho ba thông số của mỗi trục input shaper. Tần số bằng 0 hoặc âm dùng profile chung.

## Đối chiếu và kiểm chứng

Sáu file CFG được đối chiếu chỉ đọc qua Moonraker, khớp `HEAD` trước sửa sau khi chuẩn hóa định danh. Bản làm việc giữ các thay đổi PF2 và `PRINT_START` đã làm trong lượt trước. Test ban đầu tái hiện lỗi thứ tự prime, dryer kẹt trạng thái, resume gia nhiệt sớm và lỗi cảm biến client bị thiếu. Ca shaper riêng tái hiện tần số âm được truyền sang `SET_INPUT_SHAPER`.

Suite có Git Bash chạy 85 ca, 77 đạt, 8 skip, 0 lỗi. So sánh thêm 25 tình huống prime theo thứ tự production và lau đầu phun hợp lệ cho cùng chuỗi G-code với bản trước đợt rà soát. Kiểm tra privacy dùng Git index tạm. Nghiệm thu vật lý còn mở cho các hành vi liên quan đến dock, resume và hiệu chuẩn PF2. Máy chỉ được truy vấn đọc.
