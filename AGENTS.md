# Chuẩn kỹ sư AI Agent cho Voron 5 Tool

Nguồn quy trình duy nhất của workspace. Đọc file này trước khi phân tích hoặc sửa dự án. Tài liệu trong `../.agents/` là lịch sử. Các đường dẫn dưới đây tính từ gốc repo `Voron 5 Tool`.

## Hệ thống đang vận hành

**Chuẩn vận hành là cấu hình đang nạp trên máy**, theo xác nhận của người vận hành ngày 2026-12-12. Bảng dưới dựa trên trạng thái và cấu hình Moonraker chỉ đọc. Sau lần nạp gói macro lúc 16:12 cùng ngày, dùng [nhật ký đối chiếu bản in](extras/Nhat-ky-chinh-sua/2026-12-12-live-print-and-dock-safety-audit.md) để phân biệt những nhánh đã thấy chạy thực tế và thay đổi mới trong Git. Kiểm tra lại mục liên quan khi bắt đầu tác vụ mới.

| Phân hệ | Baseline và vị trí tra cứu |
| --- | --- |
| Host và MCU | CM4 + Manta M8P V2.0, 5 EBB36 V1.2 và Cartographer V3 trên `can0`. Klipper live báo v0.14.0 với working tree runtime đã sửa. Identifiers Git là các placeholder `@VORON_CAN_*@`. |
| CoreXY / 4-Z | Voron 2.4 350 mm. `hardware.cfg` sở hữu pin, công tắc XY, TMC2209 và giới hạn X 0..348, Y −10..336, Z −5..347 mm. `printer.cfg` đặt XY 350 mm/s, 7000 mm/s², Z 80/1000 và SCV 5. |
| Nhiệt | Bàn AC 1000 W qua SSR, NTC và `verify_heater` trong `hardware.cfg`. Trần cấu hình 120 °C cho bàn, 290 °C cho mỗi hotend. Quạt và bảo vệ tản nhiệt trong `fans-leds.cfg` và các file tool. |
| StealthChanger | KTC-Easy sở hữu runtime và liên kết `readonly-configs/`. `toolchanger-config.cfg` và `tools/T*.cfg` sở hữu hook, dock, tool và fan. T0 là mốc offset. Watchdog trong `tool-crash.cfg` chuyển vào pause phục hồi khi mất tool. |
| Đầu dò và XY/Z | Cartographer cố định trên shuttle, coil lệch Y +35 mm. Nó cung cấp Z home, QGL, scan mesh và touch. QGL chấp nhận shuttle rỗng hoặc tool đã khớp cảm biến. Axiscope camera đo XY. PF2 tháo rời chỉ đo Z tương đối sơ bộ. Lớp đầu có giám sát chốt Z. |
| Khởi động bản in | `PRINT_START` home, xác minh T0, ổn định nhiệt, QGL, lau T0, touch, scan mesh rồi prime. Dùng `METHOD=scan ADAPTIVE=1` khi có object đã khai báo, dùng `METHOD=scan` toàn vùng mesh khi không có. Orca và `PRIME_LINES` dùng cùng toolchange retract 5 mm. |

Cảm biến hết nhựa T0 dùng `^EBB0:PB8` theo cấu hình đang nạp. `SAVE_CONFIG` chỉ thuộc máy. Installer đưa khối live vào payload tạm khi cập nhật từ Git. [KNOWN_ISSUES.md](KNOWN_ISSUES.md) ghi drift và hạng mục còn chờ xác minh.

## Nguồn bằng chứng và quyền sở hữu

Dùng schema, sơ đồ đúng revision và phép đo để trả lời câu hỏi về phần cứng. Dùng trạng thái, log cùng phiên và cấu hình đang nạp để trả lời máy đã làm gì. Dùng file live trên đĩa và Git để trả lời lần nạp tiếp theo sẽ dùng gì và repo định phát hành gì. File vừa upload có thể chưa nạp. Nhật ký và backup chỉ xác lập lịch sử.

| Phạm vi | Quy tắc |
| --- | --- |
| `config/` và `Orca Config/` | Payload công khai của repo. Chỉ sửa phần tự quản lý. Giữ `print_host` rỗng và giữ loopback trong mẫu `config/moonraker.conf`. So chuỗi include từ `config/printer.cfg`. |
| `config/toolchanger/readonly-configs/` | KTC-Easy quản lý symlink live. Dùng `toolchanger-config.cfg` và các module `Printer-Setup/` nạp sau để tùy biến. |
| `SAVE_CONFIG` và file riêng của máy | Máy sở hữu PID, model Cartographer, twist, offset và mesh sinh ra, cùng `moonraker.conf` live. Tách phần thân `printer.cfg` và khối sinh tự động khi đối chiếu. Payload công khai chỉ có phần thân. Installer giữ khối live và dừng nếu thiếu dữ liệu hiệu chuẩn. Payload riêng chứa khối khác chỉ được thay sau khi duyệt và bật `VORON_ALLOW_CALIBRATION_REPLACE=1`. |
| Dữ liệu cục bộ | Đọc `VORON_MOONRAKER_URL` từ `.machine.local.env`. Giữ UUID, token, địa chỉ nội bộ, đường dẫn profile cá nhân, URL chia sẻ chat, capture thô, backup và đặc tả riêng ngoài Git. Dùng vùng đã ignore như `extras/backups/`, `extras/diagnostics/` và `extras/docs/superpowers/`. |
| Cấu hình ngoài phạm vi | CFG còn sót ở workspace cha, backup, cấu hình retired và thử nghiệm LDC1612 chỉ dùng làm tham chiếu khi có lý do. |

## Luật cứng

1. **Máy bận hoặc chưa rõ trạng thái:** Chỉ đọc qua Moonraker khi điều tra. Ghi live, deploy, restart, hành động nhiệt/chuyển động thử và lưu calibration thuộc phiên có người vận hành xác nhận. Ngay trước bước ghi, kiểm tra `print_stats`, `pause_resume`, `idle_timeout`, `toolchanger`, `_PRINT_STATE`, dryer, benchmark và recovery. `ready` từ Klipper có thể đồng thời với máy đang in.
2. **Điện và nhiệt:** Giữ trần bàn 120 °C và `verify_heater`. Kiểm tra đúng revision bo, đường điện và phản hồi cảm biến trước khi đổi pin, cực tính, giới hạn, dòng driver hay tham số heater. Phần điện lưới/SSR cần người có chuyên môn tại máy, đã cô lập và xác minh mất điện trước khi thao tác.
3. **Cơ khí:** Xác nhận homing, tool thực tế và hệ tọa độ đang dùng trước khi di chuyển. Kiểm tra cả đường vào/ra dock, đầu dò, nozzle, kẹp bàn và đồ gá, ở mọi chặng kể cả sau offset/transform. Giữ giá và dây PF2 chắc chắn, ngoài đường đi. Các mốc Y an toàn 120 và Z transit 15 thuộc quy trình tương ứng trong CFG.
4. **KTC và `gcode:command_error`:** Handler KTC có thể reset trạng thái, tool active và transform khi Klipper phát `gcode:command_error`. Nút bảo trì/hiệu chuẩn bị gọi nhầm lúc in hoặc pause phải kết thúc bằng `RESPOND TYPE=error`, trước mọi lệnh đổi tool, chuyển động, nhiệt hoặc thay trạng thái. Giữ đường gọi nội bộ của `PRINT_START` và phân biệt với lệnh UI. Đọc sổ tay macro trước khi đổi guard.
5. **Crash và pause:** Khi `_TOOL_RECOVERY.required=1`, PAUSE/END/CANCEL giữ nhánh không park/dock XYZ. Người vận hành kiểm tra tool và seating trước `RESUME`. `CANCEL_PRINT` phải kết thúc job và tắt nhiệt an toàn. Idle timeout khi pause chỉ tắt hotend, giữ bàn và motor XYZ.
6. **Mức bằng chứng:** Test hợp đồng offline chỉ xác nhận logic, cấu hình và hợp đồng phần mềm trong phạm vi mô phỏng. Chuyển động thật, lực giữ dock, tiếp xúc nozzle, phản hồi CAN và tải nhiệt cần nghiệm thu tại máy.
7. **Ngôn ngữ:** Chat, sổ tay và nhật ký tiếng Việt. Comment CFG, code test, README tiếng Anh và commit message dùng tiếng Anh. Giữ các bản dịch hiện có.

## Chọn sổ tay theo việc

| Khi tác vụ chạm tới | Đọc trước khi làm |
| --- | --- |
| Pin, nguồn, CAN, trị số TMC, SSR, cảm biến, dock, động học hoặc hiệu chuẩn phần cứng | [klipper-hardware-engineering](.agents/skills/klipper-hardware-engineering/SKILL.md) |
| Macro, KTC hooks, Jinja, pause/crash, cleaner, dryer, mesh, Oxplow runtime hoặc hợp đồng Orca | [klipper-macro-engineering](.agents/skills/klipper-macro-engineering/SKILL.md) |
| Lỗi live, log, telemetry, bản cài đang chạy hoặc drift | [voron-live-diagnostics](.agents/skills/voron-live-diagnostics/SKILL.md) |
| Sửa và kiểm chứng repo, backup, privacy, Git, deploy, rollback hoặc nghiệm thu tại máy | [voron-release-and-commissioning](.agents/skills/voron-release-and-commissioning/SKILL.md) |

Mở các sổ tay giao thoa khi ranh giới thay đổi đi qua nhiều phân hệ. Công cụ mở thư mục cha đi theo con trỏ về file này. Khi mở `Voron 5 Tool` làm workspace, Antigravity có thể tự tìm các thư mục `.agents/skills/`. Khi mở workspace cha hoặc công cụ không tự tìm skill, dùng con trỏ và các đường dẫn trong bảng.

## Vòng làm việc

1. **Khoanh phạm vi.** Xác định đang điều tra, thiết kế, sửa offline, phát hành hay nghiệm thu. Kiểm tra `git status --short --branch`, đường include, phần thay đổi đang có và quyền sở hữu file.
2. **Chốt bằng chứng.** Ghi revision Git, phiên Klipper, file/options liên quan, drift, điều kiện xuất hiện và tiêu chí đạt. Khi live không truy cập được, tiếp tục phần offline có dữ liệu và ghi giới hạn bằng chứng.
3. **Thiết kế và sao lưu.** Chọn thay đổi nhỏ có thể đảo ngược. Với thay đổi tác động vật lý, ghi sai số, điều kiện vận hành, bước kiểm chứng và dừng. Sao lưu nguyên trạng file sắp sửa, gồm nội dung local chưa commit nếu có.
4. **Sửa và kiểm thử.** Bảo toàn hợp đồng gọi, hỗ trợ module độc lập và trạng thái an toàn khi thất bại. Tái hiện lỗi logic offline khi có thể. Chạy suite tương ứng, đọc skip và xem diff.
5. **Chốt hoặc triển khai.** Quét privacy trên nội dung chọn phát hành. Với deploy, đọc lại trạng thái, đối chiếu drift, chạy dry-run tại host đích, chuẩn bị backup/rollback và chỉ ghi khi đã được xác nhận.
6. **Bàn giao.** Nhật ký nêu bằng chứng, cũ/mới, test thực chạy, drift, tình trạng `KNOWN_ISSUES.md` và các bậc nghiệm thu còn mở. Ghi riêng revision Git, revision đã nạp và kết quả vật lý khi có.

## Superpowers

Áp dụng `systematic-debugging` khi có lỗi, `brainstorming` và `writing-plans` cho thiết kế nhiều bước, `test-driven-development` khi có lỗi logic tái hiện được và `verification-before-completion` trước bàn giao. Dùng workflow tương ứng theo phạm vi công việc. Giữ đặc tả/kế hoạch có dữ liệu máy trong thư mục cục bộ đã ignore.

Quyền ghi lên máy, thay calibration và publish đến từ yêu cầu của người vận hành và các cổng ở trên. Skill phương pháp có thể được nạp từ môi trường agent. Bốn sổ tay trong Git vẫn là nguồn quy trình đặc thù của dự án.
