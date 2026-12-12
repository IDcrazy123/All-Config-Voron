# 2026-12-12 — PRINT_START: mesh toàn bàn khi G-code không có EXCLUDE_OBJECT_DEFINE

## Bối cảnh & Bằng chứng
- Lúc 09:48:49 và 09:51:35, file `pressure_advance_test_PETG_6m34s.gcode` (bài hiệu chuẩn Pressure Advance sinh từ OrcaSlicer) bị `cancelled` sau 0,03–0,04 s và không đùn ra nhựa.
- `klippy.log`: `Error evaluating 'gcode_macro PRINT_START:gcode': gcode.CommandError: PRINT_START requires EXCLUDE_OBJECT_DEFINE before adaptive bed mesh ...`, theo sau là `Exiting SD card print (position 0)`. `on_error_gcode = CANCEL_PRINT` được kích hoạt. KTC bị reset về `uninitialized` (bẫy `gcode:command_error`).
- Trong G-code không có dòng `EXCLUDE_OBJECT_DEFINE` nào, dù cấu hình nhúng ghi `exclude_object = 1` và `gcode_label_objects = 1`: mẫu hiệu chuẩn của Orca không gắn nhãn object.
- Đã loại trừ lỗi cơ khí, điện và CAN: mọi MCU có `bytes_retransmit=0`, `bytes_invalid=0`, CAN `active`, không có shutdown; nhiệt bình thường; `_TOOL_RECOVERY.required=0`.

## Thay đổi thực hiện (Cũ → Mới)
- `config/Printer-Setup/print-macros.cfg` → `PRINT_START`:
  - Cũ: `printer.exclude_object.objects|length == 0` → `action_raise_error(...)`, bản in bị hủy.
  - Mới: tính `ADAPTIVE_MESH`. Nếu G-code có object thì giữ `BED_MESH_CALIBRATE METHOD=scan ADAPTIVE=1`. Nếu không có object thì báo `RESPOND TYPE=echo` và chạy `BED_MESH_CALIBRATE METHOD=scan` trên toàn vùng `[bed_mesh]` (`20,45 → 320,325`, `21×21`).
- `extras/tests/Test-ProductionCfg.ps1`: thêm `test_print_start_mesh_is_adaptive_with_objects_and_full_bed_without` (đã đi đúng chu kỳ RED → GREEN).

## Kết quả kiểm chứng offline
- `Test-ProductionCfg.ps1`: 77 test, OK, 15 skipped (cần Bash/Linux), exit 0.
- Trước khi sửa, test mới báo RED với đúng thông điệp lỗi production.

## Đối chiếu trạng thái Live vs Git
- `print-macros.cfg` live trùng hash với bản Git trước khi sửa (không có drift).
- Triển khai lúc 10:04, khi máy idle (`print_stats=complete`, phase `idle`, mọi heater target 0). Upload riêng `Printer-Setup/print-macros.cfg` qua Moonraker; bản tải lại từ máy có SHA-256 khớp file của commit. `RESTART` xong máy về `ready`, `configfile.warnings=[]`, `save_config_pending=false`, và `PRINT_START` đang nạp đúng logic `ADAPTIVE_MESH` (guard cũ đã bị gỡ). KTC ở `uninitialized` sau restart là bình thường. Bản live cũ được giữ trong backup cục bộ.

## Hạng mục chưa xác minh vật lý
- Cartographer có thực sự scan toàn bàn khi không truyền `ADAPTIVE` hay không, và thời gian scan thực tế.
- In thử bài PA test PETG có giám sát: xác nhận mesh toàn bàn, sau đó `PRIME_LINES` và bản in chạy bình thường.

## Tác động lên `KNOWN_ISSUES.md`
- Giữ nguyên (đây là lỗi hợp đồng slicer/macro, đã sửa xong trong phiên này).
