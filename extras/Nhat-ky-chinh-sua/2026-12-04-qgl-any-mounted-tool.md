# 04/12/2026 — Cho QGL chạy với tool đang gắn

## Bằng chứng và phạm vi

- Log 16:53 cho thấy KTC nhận T4, còn `_CARTOGRAPHER_REQUIRE_T0` trong `config/Printer-Setup/print-macros.cfg` chặn QGL. Guard này thuộc cấu hình dự án và bản live giống Git; không nằm trong file homing read-only của KTC-Easy. Cartographer gắn cố định trên shuttle. KTC `homing.cfg` đã cho G28 Z khi đang giữ T1–T4; `PRINT_START` cũng ghi rõ điều đó.
- Trước thay đổi, Klipper `ready`, `print_stats=printing`, toolchanger `ready`, active/detected T0, XYZ homed, `configfile.warnings=[]`. Live `print-macros.cfg` có thay đổi khác so với Git; ứng viên deploy được tạo bằng đúng hai thay thế trên bản live để giữ nguyên các thay đổi đó. Không đụng tới `printer.cfg`, tọa độ XYZ, model Cartographer hay file read-only của KTC.

## Thay đổi và xác minh

- QGL vẫn gọi `_REQUIRE_TOOL_STATE`, buộc KTC `ready`, tool đang chọn khớp cảm biến và `VERIFY_TOOL_DETECTED` khi có tool. Đổi guard T0 thành `_CARTOGRAPHER_REQUIRE_MOUNTED_TOOL`: chấp nhận mọi tool đã đăng ký T0–T4; chặn shuttle rỗng hoặc số tool ngoài danh sách. `PRINT_START` vẫn chọn T0 cho chu trình lau/purge/touch riêng của nó.
- Backup Git/live trước sửa tại `extras/backups/qgl-any-mounted-tool-20261204-170731/` (cục bộ, bỏ qua Git). Dry-run diff ứng viên live chỉ gồm lệnh gọi guard và định nghĩa guard. Jinja parser theo delimiter của Klipper chấp nhận ba macro liên quan; render guard nhận T0–T4, từ chối −1 và 5. Render `_REQUIRE_TOOL_STATE` giữ `VERIFY_TOOL_DETECTED` cho từng tool và từ chối trạng thái chưa khởi tạo/nhận diện không khớp. `git diff --check` sạch. Đây là xác minh logic; chưa chạy QGL thực tế với T1–T4.
- Lúc chuẩn bị, máy đang in và gia nhiệt nên không deploy/restart. Sau khi `print_stats=complete`, `_PRINT_STATE=idle`, KTC `ready`, idle timeout `Ready`, mọi heater target 0, so lại hash live không đổi. Triển khai ứng viên bằng thay file nguyên tử sau khi kiểm tra trạng thái và hai hash ngay trên Pi; giữ bản live trước thay đổi trong `printer_data/config_backups/qgl-any-mounted-tool-20261204-170731/`. Restart Klipper qua Moonraker khi vẫn idle.
- Sau restart: Klipper `ready/standby`, `configfile.warnings=[]`, `save_config_pending=false`, macro mới `_CARTOGRAPHER_REQUIRE_MOUNTED_TOOL` được nạp, macro T0 cũ không còn. Hash live của `print-macros.cfg` đúng ứng viên `49631714709457e7ccdb5e07cf9f0a9cc61a646456c87566078f6e1f74da31ba`. Restart xóa home và đặt KTC `uninitialized`, active/detected −1; không chạy G28/QGL khi mẫu in còn trên bàn. Bước xác minh vật lý với T1–T4 cần bàn trống, mũi phun sạch và người vận hành quan sát.
