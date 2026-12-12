---
name: voron-live-diagnostics
description: Điều tra nguyên nhân gốc và đối chiếu chuẩn live với Git bằng Moonraker GET và log cùng phiên. Dùng cho mất tool, KTC uninitialized, MCU/CAN/TMC, lỗi nhiệt, QGL, Cartographer, drift cấu hình và hợp đồng Orca.
---

# Chẩn đoán live Voron 5 Tool

Đọc [AGENTS.md](../../../AGENTS.md). Dùng các truy vấn GET. Phân tích lỗi theo dữ liệu cùng phiên và giữ máy ở trạng thái người vận hành đang sử dụng. Các bước xác nhận cần nhiệt, G-code hoặc thao tác trên máy chuyển sang sổ tay chuyên môn và [quy trình nghiệm thu](../voron-release-and-commissioning/SKILL.md).

## 1. Chốt phạm vi và thu bằng chứng tối thiểu

Ghi triệu chứng, thời điểm/múi giờ, phiên khởi động, job/material, tool, trạng thái máy và thay đổi gần nhất. Dùng `/printer/info` lấy Klipper state và version, `/server/info` lấy tình trạng Moonraker, `/printer/objects/list` để biết object đang có. `ready` là trạng thái Klippy. Máy vẫn có thể đang in. Object hoặc field thiếu phải được ghi là chưa biết. KTC có thể `uninitialized` sau restart trước khi có thao tác init, cần xem bối cảnh.

| Triệu chứng | Object và dữ liệu cần lấy |
| --- | --- |
| Pha tác vụ và interlock | `print_stats.state`, `pause_resume.is_paused`, `idle_timeout.state`, `toolchanger.status`, `_PRINT_STATE`, `_TOOL_RECOVERY`, `_DRYER_STATUS`, `_TOOL_HEATUP_VARS` nếu được nạp. |
| Tool/crash/runout | Tool active, detected và registry từ `toolchanger`, `toolhead.extruder`, `tool_crash` nếu có, cảm biến `filament_switch_sensor filament_sensor_Tn`. Presence tool và filament là hai tín hiệu riêng. |
| Nhiệt và làm mát | Actual/target/power của `heater_bed`, `extruder`–`extruder4`, chamber, fan liên quan và cùng đoạn Stats trong log. Ghi tương quan nhiệt, PWM, mốc đổi target và lỗi verify. |
| CAN/TMC và timing | `mcu`, `mcu EBB0`–`mcu EBB4`, `mcu cartographer`; `last_stats`, version, CAN bus stats nếu được công bố, shutdown và log driver. Thu mẫu trước/sau hoặc lấy Stats liền kề từ log. |
| QGL/mesh/Z | `quad_gantry_level.applied`, `bed_mesh`, trạng thái Cartographer nếu có, `toolhead.homed_axes`, `gcode_move` và `configfile`. Đối chiếu phiên model, nhiệt, scan/touch, active/detected tool và tình trạng gá PF2. |

### Mẫu truy vấn PowerShell

Chạy tại gốc repo. Đoạn lệnh in một tập field giới hạn và chỉ báo loại lỗi nếu truy vấn thất bại. Đọc thêm [Printer APIs](https://moonraker.readthedocs.io/en/latest/external_api/printer/) và [File Management APIs](https://moonraker.readthedocs.io/en/latest/external_api/file_manager/) khi cần trường khác.

```powershell
$entry = Get-Content -LiteralPath '.machine.local.env' |
    Where-Object { $_ -match '^\s*VORON_MOONRAKER_URL\s*=' } |
    Select-Object -First 1
if (!$entry) { throw 'Set VORON_MOONRAKER_URL in .machine.local.env first.' }
$printerUri = (($entry -split '=', 2)[1]).Trim().Trim([char]34, [char]39).TrimEnd('/')
try {
    $info = (Invoke-RestMethod -Method Get -Uri "$printerUri/printer/info" -TimeoutSec 6).result
    $fields = 'print_stats=state&pause_resume=is_paused&idle_timeout=state&toolchanger=status,tool_number,detected_tool_number&gcode_macro%20_PRINT_STATE=state&gcode_macro%20_TOOL_RECOVERY=required&gcode_macro%20_DRYER_STATUS=is_drying&gcode_macro%20_TOOL_HEATUP_VARS=is_running&configfile=save_config_pending'
    $sample = Invoke-RestMethod -Method Get -Uri "$printerUri/printer/objects/query?$fields" -TimeoutSec 6
    [ordered]@{
        captured_at = [DateTimeOffset]::Now.ToString('o')
        eventtime = $sample.result.eventtime
        klippy = $info.state
        klipper_version = $info.software_version
        status = $sample.result.status
    } | ConvertTo-Json -Depth 5
} catch {
    Write-Output ('Moonraker read failed: ' + $_.Exception.GetType().Name)
}
```

Với log, tìm `GET /server/files/list?root=logs` rồi tải file cần thiết qua `/server/files/logs/<name>`. Fallback cho host cũ là `/server/files/klippy.log` và `/server/files/moonraker.log`. Lưu capture thô chỉ ở vùng cục bộ đã ignore. Giảm tần suất lấy mẫu nếu các lần GET nặng hoặc không cần thiết.

## 2. Đối chiếu ba trạng thái

1. **Đang nạp:** Tra section/field cụ thể trong `configfile.config` và `configfile.settings`. Đối chiếu warning, `save_config_pending` và phiên Klipper. Giữ raw JSON trong bộ nhớ hoặc thư mục cục bộ đã ignore vì có thể chứa định danh.
2. **Trên máy, sẽ dùng ở lần nạp tiếp theo:** Tải file liên quan qua `GET /server/files/config/<đường-dẫn-đã-encode>`. Theo include graph thực tế. Phân biệt file ngoài luồng, file vừa upload chưa restart, symlink do KTC sở hữu và phần `SAVE_CONFIG`.
3. **Payload Git:** Chốt commit/branch và dùng bản repo đang được rà. Chuẩn hóa BOM và CRLF/LF. Ánh xạ UUID của đúng MCU sang token tương ứng sau khi kiểm tra mapping cục bộ. Tách phần thân `printer.cfg` tại marker `#*# <` và so phần sinh tự động riêng. Chỉ báo hash/khớp và các khóa khác biệt đã lọc. Không công bố nội dung bí mật trong diff.

Nếu máy đã được vận hành ổn định hơn payload Git, lấy giá trị đang nạp làm điểm xuất phát. Mỗi chênh lệch được ghi theo owner và quyết định: cần bảo toàn khi deploy, cần xác nhận ở máy, hoặc là ứng viên chuyển vào repo dưới dạng đã làm sạch. Chênh lệch tự nó chưa chứng minh lỗi. Nếu không kết nối được, nêu rõ chỉ có Git và lịch sử làm bằng chứng.

## 3. Lần theo sự cố cùng phiên

- Xác định mốc đầu phiên `Start printer at`, version, thời điểm rename/restart nếu có, thời điểm virtual-SD bắt đầu và sự kiện đầu tiên. Dùng 50–150 dòng trước lỗi làm cửa sổ khởi đầu rồi mở rộng nếu cần.
- Ghép trình tự lệnh/macro, traceback, shutdown, KTC reset, pause/cancel và Stats liền kề. Lỗi đổi tool xuất hiện sau reset có thể là hậu quả. Tìm command_error trước đó. Đối chiếu Klipper `eventtime` với timestamp log qua một sự kiện chung trước khi so log hai dịch vụ.
- Với CAN xem chênh lệch `bytes_retransmit`, `bytes_invalid`, sequence, queue, trạng thái bus và khởi động lại. Giá trị tích lũy khác 0 có thể thuộc lúc trước. Counter bằng 0 ở một lần chụp chưa loại trừ lỗi gián đoạn. Với `Timer too close`, so tải CM4, `mcu_awake`, MCU task, queue và sự kiện đồng thời trước khi quy lỗi cho nguồn hoặc bus.
- Xác nhận runtime thực đang dùng khi liên quan KTC, Cartographer, Axiscope, `tool_crash` hay Klipper PTY. Đối chiếu version/hash, link hoặc marker trên host được cấp quyền. `klipper-pty-client-gate.patch` chỉ xử lý cổng xuất PTY, còn `tool_crash-active-tool-validation.patch` xử lý lọc theo tool active. Không suy ra bản vá đã áp dụng chỉ vì file tồn tại trong Git.

## 4. Ma trận khoanh vùng

| Lớp | Câu hỏi phân biệt | Bằng chứng ưu tiên |
| --- | --- | --- |
| 1. Cơ khí | Sai lệch đi theo góc bàn, tool hay vị trí gập dây? | Kiểm tra seating, đai 4-Z, nozzle và giá PF2; đo lặp cùng điểm và nhiệt. Lệch riêng một tool cần tách dock/offset khỏi lỗi toàn gantry. |
| 2. Điện và cảm biến | Mất nguồn, lỗi đường CAN, sai cực tính hay NTC/SSR? | Mẫu theo vị trí và tải; đối chiếu đầu nối, jumper, nguồn, termination, pin live và phản hồi công tắc. Nhiệt thực tăng khi target bằng 0 cần dừng và xử lý tại máy. |
| 3. Firmware và plugin | Lỗi đầu tiên là shutdown/timing, command error hay reset trong lifecycle? | Traceback, Stats, phiên firmware/host, runtime patch và event trước mất tool. Gắn lỗi với phiên cụ thể. |
| 4. Cấu hình và macro | Định nghĩa nào thắng? Trạng thái/transform nào có hiệu lực ở bước lỗi? | Include, configfile, drift, `SAVE_CONFIG`, replay Jinja và chuỗi helper. Kiểm tra biến đã cập nhật sau lệnh trước hay còn snapshot cũ. |
| 5. Slicer và vật liệu | G-code đã truyền nội dung/giá trị gì? | Đầu G-code, header nhiệt/retract/tool selection, object definitions trước START và hành vi của bài test PA/flow. Thiếu object chọn full-bed mesh trên macro hiện hành. Giữ riêng kiểm tra vật liệu/soak. |

Báo cáo tiếng Việt gồm triệu chứng và số đo, nguyên nhân đã chứng minh hoặc giả thuyết kèm phép thử phân biệt, owner của thay đổi và tiêu chí xác nhận. Giữ log/JSON thô trong `extras/diagnostics/`. Đặt báo cáo đã biên tập vào đường dẫn tracked thích hợp, chạy privacy trên bản được chọn phát hành và cập nhật `KNOWN_ISSUES.md` nếu trạng thái thay đổi.
