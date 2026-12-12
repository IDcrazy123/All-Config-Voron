# 2026-12-12 — Chuẩn bị cập nhật macro sau bản in và đồng bộ nhựa Orca

## Macro

- Rà lại các bước đã sửa ở PF2, `PRINT_START`, QGL, cleaner, prime, dryer, resume và hook input shaper. Cập nhật comment quanh các điểm cần snapshot mới và các điều kiện chặn chuyển động.
- G-code cũ dùng tool khác và thiếu `T0_PURGE_TEMP` đi theo nhánh lau khô. Nhiệt purge đã truyền và nằm ngoài 170–280 °C vẫn bị từ chối khi dùng đến. Lau khô giữ các guard cơ khí và nhiệt hiện có. T0 chỉ được prime khi có nhiệt in riêng cho T0.
- Phạm vi trên máy gồm sáu file macro thuộc sở hữu project. Các profile Orca được cập nhật ở bộ preset public của repo từ AppData, nơi người vận hành đang dùng các bản mới.

## Profile nhựa

Thêm ABS Tpoimns Cyan/Purple, PETG Luminous và PETG Starber Cyan/Purple. Đồng bộ retraction và wipe của ABS Tpoimns Black cùng nhiệt hot plate của PETG Bambu Basic Black/White, Kabber Blue và TPoimns Red. Bộ public có 20 filament, 4 process và 1 machine. Các preset còn lại tiếp tục nằm trong repo.

## Kiểm chứng và lịch

Suite với Git Bash chạy 86 ca, 78 đạt, 8 skip, 0 lỗi. Kiểm tra tám tình huống cập nhật giả lập, gồm kiểm tra máy rảnh, bảo toàn khối hiệu chuẩn và khôi phục sau lỗi upload. Sáu file live được chụp và đối chiếu trước khi chuẩn bị. Kiểm tra phát hành dùng index Git tạm; ID bản in, endpoint, UUID, backup và payload đã điền nằm ở local.

Lịch chỉ áp dụng cho đúng bản in đang chạy khi đặt lịch, sau khi lịch sử Moonraker xác nhận hoàn tất và máy kiểm tra đủ điều kiện rảnh. Script cập nhật có phạm vi hẹp, kiểm tra hash, nạp lại Klipper một lần rồi đối chiếu trạng thái và macro đang nạp. Nghiệm thu thao tác PF2, dock và lớp đầu vẫn cần người vận hành tại máy.

## Đã áp dụng theo yêu cầu khi máy rảnh

Lúc 16:12 ngày 2026-12-12, Klipper báo ready, bản in trước ở trạng thái cancelled, virtual SD không chạy, máy không pause, hàng đợi trống và mọi heater target bằng 0. Không có recovery, dryer, benchmark hoặc hiệu chuẩn chờ lưu. Đã kiểm tra gói đúng hash và lưu bản sao nguyên trạng trước khi áp dụng.

Đã upload và đối chiếu SHA-256 của sáu file CFG, sau đó nạp lại Klipper một lần. Kiểm tra sau nạp xác nhận Klipper ready, bản in ở standby, đủ 7 MCU, không có config warning và không có SAVE_CONFIG chờ ghi. Lệnh `PRINT_START`, `CALIBRATE_ALL_Z_OFFSETS` và `CALIBRATE_Z_OFFSETS` đều được đăng ký. Hai model Cartographer mặc định hiện diện. `printer.cfg` cùng khối `SAVE_CONFIG` giống hệt từng byte so với trước khi áp dụng. KTC ở trạng thái uninitialized sau nạp lại. Chưa chạy thử chuyển động, gia nhiệt hoặc in.
