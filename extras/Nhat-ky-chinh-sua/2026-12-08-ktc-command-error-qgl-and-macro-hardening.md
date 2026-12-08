# 08/12/2026 — In nối bản ABS, tìm nguyên nhân KTC `uninitialized`, mở QGL cho shuttle rỗng và gia cố toàn bộ macro

## 1. Sự cố dừng bản in & kết quả in nối

- **Sự cố:** Trong bản in `Boxturtle_ABS_4h44m.gcode` (25 layer, cao `5,04 mm`), lúc `19:55:55` người vận hành bấm nhầm `CLEAN_NOZZLE`. Macro từ chối bằng `action_raise_error("CLEAN_NOZZLE is allowed only while print state is idle or starting")`.
- **Nguyên nhân gốc trong KTC-Easy (`toolchanger.py`, dòng 82 & 139–142):** `Toolchanger` đăng ký event `"gcode:command_error"` gọi `_handle_command_error()`, đặt `status = 'uninitialized'`, `active_tool = None` và xóa `gcode_transform.tool = None` mỗi khi phát sinh bất kỳ `gcode.CommandError` nào. Do lệnh từ UI không hủy ngay SD print và `T0` có offset `0/0/0`, bản in chạy thêm 26 phút tới dòng `538560` (`T2`, Layer 23 `Z=4,64 mm`, Prime Tower `X=181,733 Y=40,599`) lúc `20:22:07` thì báo `Cannot select tool, toolchanger status is uninitialized` và `virtual_sdcard` tự gọi `CANCEL_PRINT`.
- **In nối thành công:** Vì `CANCEL_PRINT` bỏ qua di chuyển khi KTC `uninitialized` và người vận hành giữ nhiệt bàn `100 °C` (XYZ còn homed, QGL còn hiệu lực, motor XYZ còn khóa), đã nâng tạm `idle_timeout` lên `7200 s`, chạy `INITIALIZE_TOOLCHANGER` + `VERIFY_TOOL_DETECTED T=0` (0 chuyển động), tạo file `Boxturtle_ABS_4h44m_RESUME_L23.gcode` nối chính xác từ dòng `538560` (nạp `Besh_Mesh_PETG_80` bù `+0,134 mm` so với `+0,160 mm` ban đầu tại prime tower, nhấc an toàn `Z=15 mm` trước khi đổi `T2`). Bản in nối hoàn tất 100% (`8872,8 mm` nhựa, `44,2` phút, `PRINT_END` cất `T2` và đỗ shuttle rỗng thành công). Đã xóa file resume tạm khỏi `gcodes/` sau khi xong để tránh bấm nhầm file không `G28`.

## 2. Đánh giá góc nhìn mới & các thay đổi đã áp dụng

- **Chống reset KTC khi bấm nhầm nút lúc đang in/pause:** Đổi toàn bộ 25 macro bảo trì/chuẩn bị/hiệu chuẩn/chẩn đoán sang kiểm tra `print_busy` đầu tiên và từ chối mềm bằng `RESPOND TYPE=error` (không `action_raise_error`), đồng thời giữ nguyên `action_raise_error` trong pha `starting` của `PRINT_START`:
  - `config/toolchanger/toolchanger-config.cfg`: bọc guard cho `TOOL_ALIGN_START`, `TOOL_ALIGN_TEST`, `TOOL_ALIGN_DONE`, `TOOL_BED_MESH_CALIBRATE` (trước đây chưa chặn khi đang in/pause).
  - `config/Printer-Setup/print-macros.cfg`: `G32`, `QUAD_GANTRY_LEVEL`, `PRINT_START`, `EXCLUDE_OBJECT`, `RESUME`.
  - `config/Printer-Setup/nozzle-clean.cfg`: `CLEAN_NOZZLE` (bảo vệ `PURGE_AND_CLEAN`) và `_CLEAN_NOZZLE_PURGE/_WIPE_PATH/_PARK`.
  - `config/Printer-Setup/prime-lines.cfg`: `PRIME_LINES` và `_PRIME_LINES_TOOL`.
  - `config/Printer-Setup/filament-dryer.cfg`: `START_DRYER` (đưa `print_active` lên đầu, bỏ kiểm tra `max_temp` trùng lặp, kiểm tra khớp cảm biến tool khi `has_detection` trước `PARK=1`).
  - `config/Printer-Setup/calibration-probe.cfg`: `CALIBRATE_MOVE_OVER_PROBE`, `CALIBRATE_COARSE_Z_OFFSETS`, `CALIBRATE_ALL_OFFSETS`, `CALIBRATE_NOZZLE_PROBE_OFFSET`, `_SAVE_TOOL_OFFSET`, `_SAVE_Z_TOOL_OFFSET`.
  - `config/Printer-Setup/test-speed.cfg` & `tool-temp-bench.cfg`: `TEST_SPEED`, `TEST_Z_SPEED`, `MEASURE_TOOL_HEATUP`.
- **Cho phép QGL với shuttle rỗng (lỗi ngày 05–06/12):** Log `2026-12-05` và `2026-12-06` ghi 3 lần `QGL requires a registered tool mounted and detected` khi chạy QGL trên shuttle rỗng (`active None`) sau `PRINT_END`. Đổi `_CARTOGRAPHER_REQUIRE_MOUNTED_TOOL` thành `_CARTOGRAPHER_REQUIRE_QGL_TOOL_STATE`, chấp nhận shuttle rỗng (`active == detected == -1`) hoặc bất kỳ tool `T0`–`T4` khớp cảm biến khi KTC `ready`; vẫn từ chối khi lệch cảm biến hoặc trạng thái lỗi.
- **Bảo vệ `PAUSE` / `RESUME` / `[idle_timeout]` / hết nhựa (từ log 07/12):**
  - Thêm `gcode:` cho `[idle_timeout]`: khi đang `is_paused`, chỉ tắt nhiệt tất cả đầu phun và đặt `RESUME.idle_state = True`, giữ bàn nhiệt và motor XYZ để không mất home/bong chi tiết; khi không pause vẫn `TURN_OFF_HEATERS` + `M84`.
  - Cải thiện `RESUME` / `_RESUME_AFTER_TOOL_CHECK` / `_RESUME_FINALIZE`: tách rõ lỗi mất home XYZ, sai tool và hết nhựa qua `RESPOND TYPE=error` + hộp thoại Mainsail thay vì `action_raise_error`.
  - `_FILAMENT_RUNOUT_PAUSE`: đổi tọa độ đỗ từ `Y=10` sang `Y=120` (`params_safe_y`) tránh chạm dock T2 trên chi tiết cao.
  - `PAUSE`: bỏ qua khi máy idle; nếu `toolchanger.status != "ready"` (kể cả `uninitialized`) chuyển sang `_TOOL_CRASH_SAFE_PAUSE`.
- **Đồng bộ Git theo live đã duyệt:** Đồng bộ `PRINT_START` (`METHOD=scan`, `TEMPERATURE_WAIT` trước touch & prime), `calibration-probe.cfg` (`speed: 200`, `probe_count: 21, 21`, `[axis_twist_compensation]`) và `input-shaper.cfg` (`43,6 Hz / 0,124` X; `33,4 Hz / 0,080` Y). Cập nhật `AGENTS.md`, `KNOWN_ISSUES.md`, `README.md`, `README.vi.md` và các tài liệu hướng dẫn trong `extras/docs/`.

## 3. Sao lưu, triển khai & kiểm tra sau restart

- **Sao lưu trước sửa:**
  - Cục bộ ngoài Git: `extras/backups/macro-safety-hardening-20261208-205329/` (kèm `README.md` và SHA-256 Git/live).
  - Trên máy in: `~/printer_data/config_backups/macro-safety-hardening-20261208-213100/`.
- **Kiểm tra offline:** `check_public_privacy.py` đạt; `test_render_identities.py` đạt; harness Klipper/Jinja2 biên dịch sạch toàn bộ 67 macro + `[idle_timeout]`, xác nhận 25/25 macro đã bảo vệ chỉ xuất đúng 1 dòng `RESPOND TYPE=error` khi gọi trong lúc in/pause, QGL nhận shuttle rỗng và `T0`–`T4` đồng thời chặn lệch cảm biến, `[idle_timeout]` giữ bàn/XYZ khi pause.
- **Triển khai & xác minh live (khi máy đã hoàn tất in, `print_stats=complete`, `_PRINT_STATE=idle`, mọi heater target `0`):**
  - Chạy dry-run diff cho 9 file (8 file đổi, `input-shaper.cfg` trùng live; `calibration-probe.cfg` giữ nguyên CAN UUID thật trên máy; `printer.cfg` không chạm tới, SHA-256 trước/sau cùng `906a3863a08cc6dadd4ad15c3ccf8407cd8bbf3ead6b0e84eacb384a27511e31`).
  - Thay file nguyên tử và gọi `POST /printer/restart`.
  - Sau restart: `printer/info = ready`, `configfile.warnings = []`, `save_config_pending = False`, `print_stats.state = standby`, đã nạp `_CARTOGRAPHER_REQUIRE_QGL_TOOL_STATE`, `[idle_timeout]` có `gcode`, `TOOL_ALIGN_START` / `TOOL_BED_MESH_CALIBRATE` / `CLEAN_NOZZLE` đã có guard `print_busy`.
- **Việc còn cần xác minh cơ khí thực tế:** Chạy thử `QUAD_GANTRY_LEVEL` trên bàn trống với shuttle rỗng và với `T1`–`T4` có người quan sát; xác minh lớp đầu cho `T1`/`T3`/`T4`.

## 4. Rà soát vòng 2 (góc nhìn người mới) & đồng bộ nốt tài liệu

- **Sao lưu trước sửa vòng 2:**
  - Cục bộ ngoài Git: `extras/backups/macro-audit-pass2-20261208-213751/`.
  - Trên máy in: `~/printer_data/config_backups/macro-audit-pass2-20261208-213900/`.
- **Các lỗi biên phát hiện & đã sửa ở vòng 2 (5 file CFG):**
  - `config/toolchanger/toolchanger-config.cfg`:
    - `TOOL_ALIGN_START`, `TOOL_ALIGN_TEST`, `TOOL_ALIGN_DONE` bổ sung chặn khi đang chạy sấy nhựa (`is_drying`) hoặc đo gia nhiệt (`tool_temp_bench`), đồng thời yêu cầu `toolchanger.status == "ready"` và có tool gắn khớp cảm biến (`tool_number >= 0` và `tool_number == detected_tool_number`) — tránh lỗi `printer[None]` trong `_TOOL_ALIGN_START` hoặc `SAVE_TOOL_PARAMETER` trên shuttle rỗng.
    - `TOOL_BED_MESH_CALIBRATE` bổ sung kiểm tra sấy nhựa/bench, kiểm tra `"xyz" in homed_axes` và kiểm tra `cartographer scan_model default` trước khi gọi `BED_MESH_CALIBRATE` (giúp không bật `PRINT_STATE=calibrating` treo khi chưa home hoặc thiếu scan model).
  - `config/Printer-Setup/filament-dryer.cfg`: `STOP_DRYER` kiểm tra `is_drying != 1` trước khi tắt nhiệt/quạt; khi không ở chế độ sấy sẽ báo trạng thái và thoát thay vì gửi `M140 S0` làm nguội nhầm bàn đang làm nóng thủ công.
  - `config/Printer-Setup/fans-leds.cfg`: `BED_FAN_ON` và `BED_FAN_OFF` hủy bộ đếm `bed_fan_off_delay` (`DURATION=0`) để timer tắt quạt sau in 3 phút không tự tắt quạt vừa bật tay.
  - `config/Printer-Setup/calibration-probe.cfg`: `CALIBRATE_MOVE_OVER_PROBE` yêu cầu thêm `toolchanger.status == "ready"` và `tool_number == detected_tool_number` trước khi di chuyển đầu phun lên công tắc `PF2`.
  - `config/Printer-Setup/print-macros.cfg`: cập nhật comment ví dụ `_CLIENT_VARIABLE` (`variable_custom_park_y: 120.0` khớp `params_safe_y`) và bổ sung hướng dẫn dùng `CANCEL_PRINT` trong thông báo `_REQUIRE_MOTION_PREPARATION` nếu cờ `calibrating` bị kẹt.
- **Đồng bộ nốt các tài liệu `.md` còn lệch lịch sử (5 file):**
  - `extras/docs/machine-adaptation.md`: sửa `PAUSE X=180 Y=10` cũ thành `Y=120`, bổ sung mô tả `[idle_timeout]` an toàn khi pause và cơ chế từ chối mềm.
  - `extras/docs/danh-sach-doi-chieu-va-huong-dan-update-mainsail.md`: viết lại từ bản cũ `2026-09-21` (SexBolt/`[tools_calibrate]`) sang quy trình thực tế `2026-12-08` (Cartographer V3 CAN + Axiscope + KTC-Easy).
  - `extras/docs/sharing-cfg-files.md`: cập nhật trạng thái `2026-12-08` phản ánh bộ guard mềm khi đang in, QGL shuttle rỗng, `TOOL_ALIGN_*`/`TOOL_BED_MESH_CALIBRATE` và `STOP_DRYER`.
  - `Orca Config/README.md` & `Orca Config/README.vi.md`: làm rõ `PRINT_START` cần `EXCLUDE_OBJECT_DEFINE` (`gcode_label_objects`) cho adaptive scan mesh, còn macro bọc `EXCLUDE_OBJECT` trên Klipper chặn an toàn thao tác loại trừ vật thể khi chạy đa đầu phun.
- **Kiểm tra & triển khai vòng 2:**
  - Offline: `check_public_privacy.py` đạt; harness Jinja2/configparser biên dịch sạch toàn bộ 89 macro trong 9 file và đạt toàn bộ kiểm thử hành vi vòng 2.
  - Live (máy production, trạng thái nghỉ): giữ nguyên CAN UUID trong `calibration-probe.cfg` và không chạm `printer.cfg`, thay nguyên tử 5 file CFG, gọi `POST /printer/restart`.
  - Sau restart: `printer/info = ready`, `configfile.warnings = []`, `save_config_pending = False`, xác nhận đã nạp toàn bộ 6 kiểm tra runtime mới (`STOP_DRYER`, `BED_FAN_ON/OFF`, `TOOL_ALIGN_START`, `TOOL_BED_MESH_CALIBRATE`, `CALIBRATE_MOVE_OVER_PROBE`).

## 5. Áp dụng đùn trụ đứng + gạt bằng ống gió trái A4T cho `CLEAN_NOZZLE`

- **Bối cảnh & cơ sở đo đạc:** Tham khảo video đùn trụ đứng + gạt khỏi mép trước tấm PEI. Trên đầu in A4T của `T0`, ảnh đo CAD xác nhận khoảng cách 2 đầu ống gió là `32,660 mm` (`32,66 / 2 = 16,33 mm` mỗi bên tính từ tâm mũi bép), vùng phía trước `X315, Y5` và dịch phải thoáng hoàn toàn (tránh đi sát kịch hành trình `Xmax=348` và `Ymin=-10`).
- **Sao lưu trước sửa:** `extras/backups/nozzle-clean-pillar-kick-20261208-215733/` (`nozzle-clean.cfg` SHA-256 `243d34dd618f2ecdfcc0ea9f77febb77bb6e3678726157330bcc94f507207a6d`).
- **Thay đổi trong `config/Printer-Setup/nozzle-clean.cfg`:**
  - `_CLEAN_NOZZLE_PURGE` (khi `PILLAR=1`, mặc định theo `kick_enabled: 1`): hạ xuống `Z=0,8 mm`, đùn mồi đế (`min(35%, 14 mm)`), rồi nâng Z tuyến tính theo 10 bước lên tới `Z=8,6 mm` (giới hạn `6,0..9,0 mm`, tự tính `F_z` theo tỷ lệ `dz/de` giữ đúng tốc độ đùn `200 mm/min`), tăng quạt làm mát `0,5 → 1,0`, retract `0,8 mm`, giữ nguội `2,5 s` ở quạt `100%` rồi giật nhanh lên `Z=15 mm` tách khỏi đỉnh trụ.
  - Bổ sung `_CLEAN_NOZZLE_KICK_BLOB`: sau khi làm nguội mũi bép về `≤ 170 °C` (quạt `100%` làm cứng trụ), dịch ở `Z≥15` tới `X=331,3` (`315,0 + 16,3`, cách `Xmax=348` tới `16,7 mm`), `Y=25,0` (phía sau trụ), hạ `Z=1,5 mm`, quét thẳng về `Y=-4,0` (`F7200`, cách `Ymin=-10` tới `6,0 mm`) để chân ống gió trái A4T húc trụ nhựa rơi thẳng xuống khay xả phía trước mà mũi bép không chạm nhựa; sau đó nhấc `Z≥15` rồi vào `_CLEAN_NOZZLE_WIPE_PATH` (`BREAKOFF=0`) lau silicone như bình thường.
  - Hỗ trợ `KICK=0` để quay về hành lang `BREAKOFF=1` cũ bất cứ lúc nào; giữ nguyên từ chối mềm (`RESPOND TYPE=error`) khi đang in/pause và kiểm tra biên `X/Y/Z` an toàn.
- **Thử nghiệm video lần 1 & tinh chỉnh v2 (theo bằng chứng khung hình thực tế):**
  - Quan sát video thử lần 1 cho thấy: (a) đường gạt ống gió trái A4T tại `X=331,3`, `Y=25 → -4` căn rất chuẩn khe trống bên phải miếng silicone và thả thẳng vào hộp rác tím, không chạm miếng silicone hay khung; (b) tuy nhiên `z_start=0,8 mm` quá cao so với bàn nguội `~53 °C` nên đế trụ không bám mặt PEI mà bị kéo treo lơ lửng theo bép khi nhấc thẳng đứng `F1500` và chờ nguội `170 °C` mất ~30 giây trước khi gạt.
  - Tinh chỉnh v2 trong `config/Printer-Setup/nozzle-clean.cfg` (backup live `nozzle-clean-pillar-v2-20261208-221837`):
    - Hạ `purge_pillar_z_start` xuống `0,40 mm` và tắt quạt (`0.0`) trong pha đùn đế để ép chân đế bám phẳng vào mặt PEI; giữ đỉnh trụ gọn chắc hơn (`z_max=7,5 mm`, `z_per_mm=0,27`, đạt `7,42 mm` ở `PURGE=40`).
    - Đổi pha tách khỏi đỉnh trụ sang rút nhựa nhanh `1,2 mm` ở `F1800`, làm nguội `1,5 s`, rồi **tách ngang chéo nhanh** (`+8 mm X`, `+1,5 mm Z` ở `F9000`) để cắt đứt sợi tơ mà không kéo nhấc trụ khỏi bàn.
    - Chuyển `_CLEAN_NOZZLE_KICK_BLOB` chạy **ngay sau khi làm cứng trụ** (không chờ 30 s hạ nhiệt về `170 °C` vì ống gió nhựa A4T nguội hoàn toàn), hạ `kick_z` từ `1,5 → 1,0 mm` và tăng `kick_f` từ `7200 → 9000 mm/min`, sau đó mới đỗ về khay `X315, Y1` làm nguội về `170 °C`/`150 °C` và lau silicone.
  - Sau restart v2: `state = ready`, `configfile.warnings = []`.
- **Kết quả thử nghiệm v2 & hoàn tác về quy trình cũ:**
  - Chạy thử thực tế v2 (`G28` → `QUAD_GANTRY_LEVEL` → `PURGE_AND_CLEAN PURGE_TEMP=250` → `M104 S0`). Người vận hành đánh giá cách đùn trụ + gạt ống gió không làm sạch đầu phun tốt bằng cách cũ (`PURGE` tại `X315 Y5 Z5` + `BREAKOFF=1` gạt thẳng sang miếng silicone khi hạ nhiệt).
  - Đã khôi phục nguyên bản `config/Printer-Setup/nozzle-clean.cfg` về đúng bản đã gia cố an toàn trước đó (SHA-256 `243d34dd618f2ecdfcc0ea9f77febb77bb6e3678726157330bcc94f507207a6d`, giữ đầy đủ cơ chế từ chối mềm khi đang in/pause), triển khai lên máy nghỉ và xác minh Klipper `ready`, không warning.
