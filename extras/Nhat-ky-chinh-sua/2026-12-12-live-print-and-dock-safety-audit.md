# Đối chiếu bản in thực tế và rà đường park/dock

Ngày 2026-12-12, giờ Việt Nam.

## Bản in sau lần nạp gói lúc 16:12

- Đối chiếu Moonraker ở chế độ chỉ đọc. Sáu file macro trên máy khớp từng byte với gói đã nạp. `printer.cfg` khớp từng byte với bản sao trước khi nạp, gồm khối `SAVE_CONFIG`. Klipper báo `ready`, không có cảnh báo cấu hình hoặc thay đổi `SAVE_CONFIG` chờ ghi.
- Job PETG bắt đầu lúc 17:37:42. G-code có khai báo object, chọn T3 ở 225 °C với bàn 80 °C, và truyền nhiệt purge riêng cho T0 theo nhựa ABS ở 260 °C. Console ghi purge T0 rồi hạ về 150 °C. QGL trên T0 đạt độ chênh khoảng 0,0065 mm với ngưỡng 0,0075 mm. Máy dùng mesh adaptive rồi chuyển sang T3, số tool KTC và cảm biến đều báo 3 khi đang in.
- G-code gọi `PRINT_END`. Console ghi T3 về dock lúc 18:00:17 và KTC báo `Tool unselected` lúc 18:00:24. Moonraker ghi `completed` lúc 18:00:33. Sau đó `_PRINT_STATE` báo `idle`, KTC `ready` với cả hai số tool bằng −1, target bàn và T3 bằng 0. Đoạn log cuối không có dấu hiệu shutdown, lỗi giới hạn chuyển động hoặc lệnh từ chối park. Lần đọc sau khi in xong tiếp tục xác nhận `printer.cfg` nguyên từng byte.
- Bản in này kiểm tra nhánh có object và có nhiệt purge T0. Nhánh G-code không nhãn, nhánh lau khô vì thiếu nhiệt T0, PF2 và các đường chuyển động vừa sửa chỉ được kiểm tra offline trong đợt này.

## Sửa trong Git

- `PRINT_END` và `CANCEL_PRINT` chờ KTC trả tool xong, đọc lại trạng thái rồi lấy lại Z an toàn trước khi park ngang nếu dock thấp hơn chi tiết. Nếu shuttle đang cao hơn Z park, máy vẫn đi XY trước rồi mới hạ ở phía sau. Replay gồm trường hợp chi tiết Z345, dock Z331 và đích Z347.
- `START_DRYER` chờ các chuyển động thả tool xong. Macro park kiểm tra cả tool logic và tool mà KTC đọc từ cảm biến trước khi đi ngang, kể cả trường hợp logic rỗng nhưng cảm biến vẫn báo T0.
- Các macro căn dock dùng tọa độ máy khi tiếp cận và thử dock, xóa mesh và offset lúc bắt đầu, giữ điểm dock hiện có ở Y0,5 hợp lệ, rồi kiểm tra lại tool trước khi lưu. `TOOL_ALIGN_TEST` tự bật và thoát docking mode theo hợp đồng KTC-Easy `v0.0.0-258`, nên người vận hành vẫn dùng `START → TEST → DONE`. Nguồn đối chiếu tại [`toolchanger.py` đúng revision](https://github.com/jwellman80/klipper-toolchanger-easy/blob/e881fe40949a3999b0d63f59c22df589474eae9b/klipper/extras/toolchanger.py#L236-L256) và [tọa độ Klipper](https://www.klipper3d.org/Code_Overview.html#coordinate-systems).
- Đồng bộ comment và tài liệu vận hành với `PRINT_START`, các lệnh PF2 và kiểm tra KTC đang dùng. Nội dung công khai cũng gồm các macro đã ổn định trong lần nạp 16:12 và cập nhật preset Orca đã đối chiếu ở lượt trước.

## Xác minh

- Bộ kiểm thử cấu hình chạy 88 ca, 80 qua và 8 bỏ qua do phụ thuộc hoặc nhánh đời cũ. Các ca hồi quy mới cho park cuối in và căn dock đều qua. JSON Orca được parse và Git index được kiểm tra privacy.

## Nghiệm thu có giám sát gói c088c09 với T3

Ngày 2026-12-12, máy chạy Klipper `v0.14.0-17` và KTC-Easy `v0.0.0-258`. Người vận hành có mặt, xác nhận đường đi trống và quan sát từng chặng chuyển động. [Gói đã nghiệm thu](https://github.com/IDcrazy123/All-Config-Voron/commit/c088c09d9f0d14caa0d7ad402620afdeda2b3807)

| Hạng mục | Kết quả trên T3 |
| --- | --- |
| Park cuối in, 19:44:31 | Chạy `PRINT_END` nguội trên bàn trống từ Z329,695 mm để mô phỏng kết thúc bản in cao. T3 về dock và cảm biến báo shuttle rỗng. Telemetry ghi nhận shuttle nâng đến Z339,695 mm trước khi chạy ngang về X174 Y316. Người vận hành xác nhận chuyển động êm. |
| Dryer, 19:46–19:47 | Đặt chu trình một phút với bàn 38 °C và quạt 40%. T3 về dock trước khi shuttle park ở X175 Y310 Z319. Nhiệt bàn đo được cao nhất 38,97 °C. Timer tự đưa nhiệt mục tiêu, công suất bàn và tốc độ quạt về 0. |
| Căn dock, 19:54–19:56 | `TOOL_ALIGN_START` đưa T3 đến trước dock. `TOOL_ALIGN_TEST` tại tọa độ hiện có X247 Y0,5 Z331 ghi nhận T3 nhả rồi gắp lại qua cảm biến. Người vận hành xác nhận T3 ngồi chắc. `TOOL_ALIGN_DONE` đưa shuttle về Y120, trả tốc độ dock về 900 mm/phút và chỉ tạo các mục chờ ghi cho đúng ba tọa độ cũ của T3. |

Sau khi trả T3 về dock, nạp lại Klipper để bỏ các mục chờ ghi do `DONE` tạo. Lúc 19:56:17, Klipper báo `ready`, máy ở `standby`, shuttle rỗng và đủ 7 MCU. Không có cảnh báo cấu hình hoặc mục `SAVE_CONFIG` chờ ghi. Toàn bộ `printer.cfg`, gồm khối `SAVE_CONFIG`, khớp từng byte với bản trước nghiệm thu.

Các phép thử còn mở gồm park với chi tiết cao thật, nhánh `CANCEL_PRINT` trên máy, các dock T0/T1/T2/T4 và chu trình sấy đầy đủ có cuộn nhựa.
