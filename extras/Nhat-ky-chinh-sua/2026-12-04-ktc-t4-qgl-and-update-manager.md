# 04/12/2026 — QGL bị chặn khi nhận T4 và sửa Update Manager

## Hiện tượng và kết luận

- Log Klipper lúc 16:53 ghi `toolchanger initialized, active tool T4`, rồi macro `_CARTOGRAPHER_REQUIRE_T0` chặn QGL bằng `QGL requires T0 mounted and detected`. Đây là guard của cấu hình hiện hành: QGL yêu cầu cả tool đang chọn và cảm biến hiện diện cùng xác nhận T0. `T0` lúc toolchanger `uninitialized` cũng bị KTC từ chối. Không có bằng chứng từ đoạn log rằng Cartographer/QGL hỏng hay tọa độ XYZ mới gây ra lỗi nhận diện tool.
- Hai dòng Cartographer `z=476.799897` và `z=511.506840` xuất hiện trong chuỗi G28 sau restart; không dùng chúng làm mốc Z cơ khí hoặc hiệu chuẩn. Sau sự kiện, API báo Klipper `ready`, toolchanger `ready`, active/detected T0, XYZ homed, `configfile.warnings=[]`. Chưa xác minh bằng mắt tool nào thực sự gắn trên shuttle tại đúng 16:53. Nếu tái diễn khi T0 thực sự gắn hoặc shuttle rỗng, cần kiểm tra cảm biến/tool latch và log KTC tại thời điểm lỗi.

## Sửa mục invalid

- Moonraker `[update_manager All-Config-Voron]` trỏ tới `/home/voron/All-Config-Voron`. Checkout này sạch nhưng ở commit `55317b3`, thuộc nhánh lịch sử cũ không còn merge base với `origin/main`; Moonraker báo `Repo has diverged from remote`, `is_valid=false`. Trước sửa, GitHub `main` là `f2ba3eb`.
- Xác minh `/home/voron/printer_data/config` là thư mục riêng, không liên kết tới checkout trên; các symlink KTC trong đó trỏ vào `klipper-toolchanger-easy`. `git status` của checkout sạch, không có file untracked. Sao lưu nhánh cũ ở `archive/pre-updater-repair-20261204` và bundle đầy đủ `/home/voron/All-Config-Voron-pre-updater-20261204.bundle` (đã `git bundle verify`). Fetch rồi chuyển checkout sang `origin/main=f2ba3eb`. Không chạy `install.sh`, không deploy CFG/CONF và không restart dịch vụ.
- Gọi riêng API `POST /machine/update/refresh` cho `All-Config-Voron`: `is_valid=true`, `is_dirty=false`, `anomalies=[]`, current và remote cùng `f2ba3eb`, behind 0. Hash SHA-256 của `printer.cfg` live trước/sau cùng `0851cd2c9389d6d27e8855418da5405251349e739b670299dfcbbe0a24091309`; `moonraker.conf` cùng `1988945f6805553791b9afbb791b7f5103b7ec35366b6ea3baa3c949c0e20c3f`. Tọa độ XYZ và model Cartographer live không bị ghi đè.
- Khi kiểm tra cuối, máy đã chuyển sang `print_stats=printing`; không làm thêm thao tác live. Việc QGL yêu cầu T0 vẫn còn nguyên và cần tuân thủ trong lần chạy sau.
