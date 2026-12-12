---
name: klipper-macro-engineering
description: Viết và rà soát Klipper G-code/Jinja2, KTC-Easy và hợp đồng OrcaSlicer cho Voron 5 Tool. Dùng cho include/override, trạng thái in, pause và crash, quy trình khởi động/in xong, dryer, cleaner, prime, park, dock và calibration.
---

# Kỹ sư macro Klipper và KTC-Easy

Đọc [AGENTS.md](../../../AGENTS.md). Xác định nút gọi trên UI, macro gọi lồng, hook KTC và G-code slicer trước khi sửa. So định nghĩa đang nạp với file live và Git. Khi cùng một tên được khai báo nhiều lần, rà theo thứ tự nạp, `rename_existing` và những option được kế thừa.

## Cây include đang dùng

1. `config/printer.cfg` → `mainsail.cfg` → `toolchanger/readonly-configs/toolchanger-include.cfg`.
2. Include KTC hiện nạp `homing.cfg`, `toolchanger.cfg`, `toolchanger-macros.cfg`, `calibrate-offsets.cfg`, `crash-detection.cfg`, `../tools/T*.cfg`, rồi `../toolchanger-config.cfg`. File readonly Git chỉ để tham chiếu. Kiểm tra link và phiên bản KTC live nếu hợp đồng thay đổi.
3. `calibration-probe.cfg` → `hardware.cfg` → `fans-leds.cfg` → `input-shaper.cfg` → `nozzle-clean.cfg` → `prime-lines.cfg` → `print-macros.cfg` → `filament-dryer.cfg`.
4. `tool-crash.cfg` nạp sau KTC để sở hữu `START_CRASH_DETECTION` và `STOP_CRASH_DETECTION`. `oxplow_runtime.cfg` đang bật. `test-speed.cfg` và `tool-temp-bench.cfg` mặc định tắt.

Giữ hợp đồng `Sharing scope` khi sửa module dùng riêng. Các test chạy với tool thưa như T0/T7 và khi thiếu phụ thuộc tùy chọn. Duyệt registry `printer.toolchanger.tool_numbers` và ghép `tool_names` theo chỉ số của registry. Kiểm tra `is defined` ở biên tích hợp optional. Phần preset `PRINT_START` của máy hiện chủ đích nhận tham số T0–T4.

## Trạng thái và hành vi cho phép

| Trạng thái | Hợp đồng cần giữ |
| --- | --- |
| `_PRINT_STATE.state` | `idle` → `starting` → `printing` ↔ `paused` → `idle`. `drying` và `calibrating` giữ quyền vận hành riêng. LED chỉ hiển thị trạng thái. |
| `paused_tool`, `used_tool_count` | Giữ tool gốc qua PAUSE lặp; `-1` biểu thị chưa biết. Số tool của job dùng cho guard `EXCLUDE_OBJECT`. Giữ truy vấn và RESET có giá trị; `RESET=` rỗng giữ ngữ nghĩa native. |
| `print_stats`, `pause_resume` | virtual-SD báo `printing` trước khi `PRINT_START` đổi phase. Lệnh start đầu tiên và helper chuẩn bị nội bộ có guard phù hợp. Các đường UI phải tính cả cờ pause thật. |
| `_TOOL_RECOVERY.required` | Khi mất tool, không park, home hoặc dock tự động. Hiện `tool_crash` poll 0,5 s với ngưỡng hai lần, kiểm tra tool active. Lệnh đã vào hàng đợi có thể chạy xong trước pause. |
| `_DRYER_STATUS.is_drying`, `_TOOL_HEATUP_VARS.is_running` | Kiểm tra chủ sở hữu heater/fan. `_DRYER_HANDOFF_TO_PRINT` chuyển quyền mà không bật/tắt bàn giữa chừng. END/CANCEL tắt heater và hủy timer nền trước cleanup tùy chọn. |

### Từ chối mềm và lỗi thật

KTC-Easy `toolchanger.py::_handle_command_error` có thể đưa toolchanger về `uninitialized`, xóa active tool và `gcode_transform.tool` khi Klipper phát `gcode:command_error`. Ngày 2026-12-08, một lần gọi nhầm cleaner gây reset, và bản in hỏng ở lần đổi tool sau.

- Với hành động UI bị chặn lúc in/pause, nhánh guard đầu tiên chỉ xuất `RESPOND TYPE=error`. Kiểm tra toàn chuỗi helper để tránh phát `G0/G1/G28`, Tn, cấp nhiệt, quạt, extrusion, mutation trạng thái hay lỗi phụ. `RESPOND TYPE=error` là thông báo G-code.
- Lấy guard từ entry point cùng mục đích. Các helper nội bộ của `PRINT_START` cho phép phase `starting` dù virtual-SD đã báo `printing`. Giữ giới hạn đặc thù của QGL, cleaner, prime và các guard bổ sung cho dryer, calibration, benchmark, recovery. `starting` tự thân chưa chứng minh caller được phép.
- Với điều kiện hỏng thật trong bước chuẩn bị cần dừng chuỗi lệnh, giữ đường abort trước hành động không an toàn. Nếu helper từ chối mềm mà caller dự kiến tiếp tục motion, sửa hợp đồng gọi để caller cũng dừng. So tác động của lỗi thô từ Klipper/KTC và `on_error_gcode` khi quyết định dùng `action_raise_error`.
- Khi RESUME chưa đạt điều kiện thường gặp, giữ pause, phản hồi và prompt phù hợp. Kiểm tra tool gốc đã gắn chắc, `tool_number == detected_tool_number == paused_tool`, XYZ homed, mapping extruder, filament và `can_extrude`. `_RESUME_FINALIZE` kiểm tra lại sau khi chờ nhiệt và trước khi xóa recovery, rearm, gọi `RESUME_BASE`.
- Sau crash, giữ nhánh không park của PAUSE/END/CANCEL. `CANCEL_PRINT_BASE` và tắt nhiệt phải hoàn tất trước phần dock/park có thể lỗi. Kiểm tra thứ tự xóa recovery theo entry point và `after_change_gcode` khi rà các đường ghi. Dùng `RESUME` hoặc `CANCEL_PRINT` theo quyết định vận hành.

## Jinja và tọa độ

- Klipper render một macro thành G-code trước khi thực thi lệnh đầu. Cùng snapshot sẽ thấy trạng thái cũ sau `G28`, `Tn`, `INITIALIZE_TOOLCHANGER`, `M109`, `M400` và `SET_GCODE_VARIABLE`. Tách hàm con được gọi sau lệnh và lấy lại trạng thái tại đó. Ví dụ `PRINT_START` → `_PRINT_START_SELECT_T0` hoặc `RESUME` → `_RESUME_AFTER_TOOL_CHECK` → `_RESUME_FINALIZE`.
- Kiểm tra tham số, range vật lý, registry và giới hạn nhiệt trước khi macro render các lệnh có tác dụng. Rà mặc định của Jinja `|int`/`|float` khi người dùng nhập ký tự, thiếu giá trị hoặc có đơn vị sai.
- Đọc `gcode_move.position`, `gcode_position`, `homing_origin`, `toolhead.axis_minimum/maximum`, tool transform và mode `G90/G91`, `M82/M83`. Chọn khung rõ ràng cho từng tính toán. Dùng state save/restore cho đúng phạm vi và kiểm tra cờ MOVE, vì restore có thể tự di chuyển.
- Với đường kết thúc và sấy, clear mesh và `SET_GCODE_OFFSET X=0 Y=0 Z=0` đúng vị trí trong chuỗi, dùng `UNSELECT_TOOL RESTORE_AXIS=` khi trả tool rồi đánh giá lại tọa độ trong helper sau dock. Tính Z sau transform, kẹp theo biên và kiểm tra cả tool offset âm/dương. Xác nhận khung tọa độ trong từng helper nếu chia sẻ sang máy khác.

## Hợp đồng in hiện tại

- `PRINT_START` lấy `TOOL`, `TOOL_TEMP`, `BED_TEMP`, `Tn_TEMP`, tham số T0 purge/material và các giá trị soak từ preset Orca. Cần Cartographer scan/touch đã lưu trên máy. Init/verify, home XYZ trước khi đổi sang T0. Cleaner dùng purge theo vật liệu nếu T0 có filament, rồi QGL sau khi bàn ổn định, lau lần cuối và touch tại ngưỡng 150 °C của quy trình.
- `ADAPTIVE_MESH` dựa trên danh sách `printer.exclude_object.objects` khi macro bắt đầu. Có object thì `BED_MESH_CALIBRATE METHOD=scan ADAPTIVE=1`. Thiếu object, kể cả bài PA/flow của Orca, thì báo echo và chạy `BED_MESH_CALIBRATE METHOD=scan` trên toàn vùng mesh. `FULL_BED` là đầu vào heat soak, độc lập với cờ adaptive.
- Sau scan, khôi phục nhiệt bàn và tool prime đầu tiên. `PRIME_LINES` dùng toolchange retract 5,0 mm khớp preset và final retract 0,6 mm. Prime tool in đầu tiên sau cùng để giữ nó trên shuttle. So G-code thực, tham số trong design của Orca và template `PRINT_START`.
- QGL chạy được với shuttle rỗng khi `active == detected == -1`, hoặc với một tool đăng ký khớp cảm biến khi KTC `ready`. Helper chặn mismatch, khớp pha và homes Z sau QGL.
- Sau khi trả tool ở cuối bản in hoặc trước khi sấy, helper phải đọc lại vị trí và cảm biến. Đường park phải lấy lại khoảng hở Z trước khi cắt ngang chi tiết nếu dock thấp hơn Z an toàn. Lấy tọa độ căn dock theo trục máy khi mesh và offset đã xóa, rồi xác nhận tool khớp cảm biến trước khi lưu.
- Cleaner hiện dùng chuỗi breakoff plate trong `nozzle-clean.cfg` đã khôi phục sau thử nghiệm A4T. Lấy tọa độ và sequence từ live/CFG hiện hành. Nếu đổi purge hoặc vị trí pad, đọc sổ tay phần cứng.
- `EXCLUDE_OBJECT` chặn loại object trên job đa tool/không rõ khi dùng runtime hiện tại. Kiểm tra nhánh query, `RESET=1` và native extrusion-state behavior trước khi thay guard.

## Kiểm chứng

Dùng `CurrentContracts` trong `extras/tests/Test-ProductionCfg.ps1`, `test_individual_cfg.py` và `test_portability.py`. Với lỗi logic, tái hiện bằng test nhắm đúng hành vi trước khi sửa nếu harness hỗ trợ. Dùng `assert_soft_rejected(...)` trong harness, đọc thêm output để phát hiện side effect mới. Chọn ca theo nhánh sửa:

- In hoặc pause, phase `starting`, idle và tác vụ cạnh tranh như dryer/bench, kể cả gọi helper trực tiếp khi nó có thể được đăng ký thành lệnh.
- QGL rỗng và có tool, mismatch, tool registry thưa, thiếu module optional và trạng thái vừa thay sau lệnh con.
- Start có/không object, nhiều tool, thiếu nhiệt, tham số ngoài giới hạn, và thứ tự home → xác minh tool → touch → mesh → prime.
- Recovery với tool sai/mất homing, cleanup không XYZ, heater/timeout và timer nền. Kiểm tra lần gọi lặp và lần thất bại ở giữa.
- Đường park/dock với offset âm/dương, mesh/homing origin, hai đầu biên Z và tool khác nhau.

Chạy suite theo [sổ tay phát hành](../voron-release-and-commissioning/SKILL.md). Nghiệm thu vật lý chỉ chọn bậc liên quan sau khi các guard offline đã đạt.
