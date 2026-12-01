# Voron 2.4 StealthChanger: dự án production năm tool

[**English — full guide**](README.md) · [Chi tiết cấu hình](config/README.vi.md) · [Hướng dẫn vận hành](extras/docs/README.vi.md) · [Lỗi còn mở](KNOWN_ISSUES.md)

Repository này chứa **mẫu công khai** cho cấu hình Klipper đang chạy, tích hợp KTC-Easy năm tool, preset OrcaSlicer đã lọc, script triển khai, bộ kiểm tra lớp đầu, hướng dẫn và report chẩn đoán đã che thông tin riêng của máy **Voron 2.4 CoreXY 350 mm**. Định danh CAN và cấu hình mạng chỉ giữ cục bộ, được điền hoặc bảo toàn khi cài. Máy đã hoàn tất các bản in thực tế; [danh sách lỗi](KNOWN_ISSUES.md) nêu phần còn cần kiểm chứng cơ khí.

> **Trước khi dùng một giá trị cho máy:** đối chiếu checkout này với `configfile` live của Klipper. Tap, QGL, mesh và offset tool trên máy từng khác Git. README mô tả dự án và chu trình; trạng thái live mới quyết định thao tác production.

## Mục lục

- [Tổng quan hệ thống](#tổng-quan-hệ-thống)
- [Phần cứng và bản đồ tool](#phần-cứng-và-bản-đồ-tool)
- [Bố cục repository](#bố-cục-repository)
- [Cấu trúc cấu hình](#cấu-trúc-cấu-hình)
- [Chu trình in và hiệu chuẩn](#chu-trình-in-và-hiệu-chuẩn)
- [OrcaSlicer và bộ kiểm tra lớp đầu](#orcaslicer-và-bộ-kiểm-tra-lớp-đầu)
- [Cài đặt và cập nhật](#cài-đặt-và-cập-nhật)
- [Chẩn đoán, lịch sử và giới hạn hiện tại](#chẩn-đoán-lịch-sử-và-giới-hạn-hiện-tại)
- [Dùng dự án cho máy khác](#dùng-dự-án-cho-máy-khác)

## Tổng quan hệ thống

```mermaid
flowchart LR
    Orca[Preset OrcaSlicer] --> Gcode[PRINT_START / G-code]
    Gcode --> Klipper[Klipper trên CM4 + Manta M8P V2.0]
    Klipper --> KTC[KTC-Easy: gắp/thả T0–T4]
    Klipper --> LDC[LDC1612 native: Z home, QGL, tap, mesh]
    Klipper --> Axiscope[Axiscope: camera XY + PF2 đo Z sơ bộ]
    Klipper --> Macros[Vệ sinh, prime, sấy, quạt, LED, recovery]
    KTC --> EBB[Năm EBB36 CAN]
```

| Hệ thống | Cấu hình của máy này | File nguồn |
| --- | --- | --- |
| Host và điều khiển | BTT CM4 trên Manta M8P V2.0; CAN `can0` đến năm EBB36 V1.2 | [Hardware](config/Printer-Setup/hardware.cfg), [tool](config/toolchanger/tools/) |
| Chuyển động | CoreXY, bốn truyền động Z dây đai; giới hạn Git XY 350 mm/s và 7000 mm/s², Z 80 mm/s và 1000 mm/s² | [Printer](config/printer.cfg), [hardware](config/Printer-Setup/hardware.cfg) |
| Đổi tool | KTC-Easy, năm dock, cảm biến hiện diện từng tool; đường đi do người dùng quản lý tách khỏi file readonly KTC | [Toolchanger](config/toolchanger/toolchanger-config.cfg) |
| Mốc bàn | Klipper native LDC1612 trên I²C3 Manta `PA8`/`PC9`, thermistor `PC5`, offset coil X0/Y+35; nozzle tap sau QGL | [Probe và mesh](config/Printer-Setup/calibration-probe.cfg) |
| XY/Z của tool | Camera Axiscope đo XY; công tắc `^PF2` tháo rời tại X81/Y-7 đo Z tương đối sơ bộ; lớp đầu chốt Z cuối | [Hiệu chuẩn](config/Printer-Setup/calibration-probe.cfg) |
| Bàn và buồng | Bàn AC qua SSR `PA5`, sensor `PB0`, giới hạn Git 120 °C; sensor buồng `PB1` | [Hardware](config/Printer-Setup/hardware.cfg) |
| Quạt và đèn | Quạt controller/bàn/buồng trên Manta; dải WS2812B và LED từng tool | [Fans/LEDs](config/Printer-Setup/fans-leds.cfg) |
| Chống rung | Klipper input shaper, ADXL345 ở T0 và tích hợp Shake&Tune | [Input shaper](config/Printer-Setup/input-shaper.cfg) |

### Phần cứng và bản đồ tool

Bảng dưới là **giá trị trong Git**, không khẳng định tool đang gắn hoặc offset live. Cả năm file tool đều khai báo nozzle 0,4 mm và filament 1,75 mm. Offset XYZ đã lưu ở `printer.cfg` và có thể khác trên máy.

| Tool | Extruder Klipper | Chỗ điền CAN công khai | Dock X/Y/Z trong Git (mm) |
| --- | --- | --- | --- |
| T0 | `extruder` | `@VORON_CAN_T0@` | 30,70 / 0 / 333 |
| T1 | `extruder1` | `@VORON_CAN_T1@` | 102 / 0 / 330 |
| T2 | `extruder2` | `@VORON_CAN_T2@` | 175 / 0 / 331 |
| T3 | `extruder3` | `@VORON_CAN_T3@` | 247 / 0,5 / 331 |
| T4 | `extruder4` | `@VORON_CAN_T4@` | 319,5 / 0,5 / 332 |

Mỗi [file T0–T4](config/toolchanger/tools/) sở hữu pin EBB, heater/extruder, quạt, LED, sensor filament, tín hiệu hiện diện và dock của tool đó. T3 vẫn [thay đổi cao độ sau pickup](KNOWN_ISSUES.md); việc lưu offset chưa chứng minh độ lặp cơ khí.

## Bố cục repository

| Thư mục | Vai trò |
| --- | --- |
| [`config/`](config/README.vi.md) | Payload Klipper/Moonraker production, cấu hình chẩn đoán tùy chọn, script cài/cập nhật có guard |
| [`Orca Config/`](Orca%20Config/README.vi.md) | Preset máy/process/filament và script đồng bộ Windows |
| [`extras/Printables-Package/`](extras/Printables-Package/README.md) | Nguồn Oxplow 2.3.2, profile máy, ví dụ G-code và report |
| [`extras/docs/`](extras/docs/README.vi.md) | Hướng dẫn vận hành, hiệu chuẩn, thích nghi và deploy |
| [`extras/diagnostics/`](extras/diagnostics/) | Report đã che thông tin riêng; dữ liệu thô ở máy cục bộ |
| [`extras/Nhat-ky-chinh-sua/`](extras/Nhat-ky-chinh-sua/) | Nhật ký kỹ thuật gần đây theo ngày |
| [`extras/backups/`](extras/backups/README.md) | Bản trước sửa cục bộ, không theo Git |
| [`extras/history/2026-12-01/`](extras/history/2026-12-01/README.vi.md) | Tổng hợp sự cố cũ và manifest phục hồi từng file từ Git |

## Cấu trúc cấu hình

`config/printer.cfg` là điểm vào Klipper. File này nạp Mainsail, include readonly của KTC-Easy rồi đến các module do dự án quản lý. `config/moonraker.conf` trong Git là mẫu công khai an toàn; installer giữ nguyên cấu hình mạng và quyền truy cập live của máy thay vì ghi đè.

| Đường dẫn | Vai trò |
| --- | --- |
| [`calibration-probe.cfg`](config/Printer-Setup/calibration-probe.cfg) | LDC1612, mesh, helper tap native, bù xoắn trục, Axiscope/PF2 và guard hiệu chuẩn |
| [`hardware.cfg`](config/Printer-Setup/hardware.cfg) | MCU chính, CoreXY/Z, TMC, bàn nhiệt, sensor buồng |
| [`fans-leds.cfg`](config/Printer-Setup/fans-leds.cfg) | Quạt điện tử/bàn, LED buồng/tool và hiển thị trạng thái in |
| [`input-shaper.cfg`](config/Printer-Setup/input-shaper.cfg) | Chống rung, điểm đo ADXL345 và Shake&Tune |
| [`nozzle-clean.cfg`](config/Printer-Setup/nozzle-clean.cfg) | Xô xả T0 và pad silicone vệ sinh nozzle |
| [`prime-lines.cfg`](config/Printer-Setup/prime-lines.cfg) | Prime sát mép trước cho các tool thật sự dùng trong file slice |
| [`print-macros.cfg`](config/Printer-Setup/print-macros.cfg) | `PRINT_START/END`, G32, wrapper QGL/mesh, pause/resume/cancel, runout |
| [`filament-dryer.cfg`](config/Printer-Setup/filament-dryer.cfg) | Sấy bằng bàn/buồng và bàn giao quyền điều khiển cho bản in |
| [`tool-crash.cfg`](config/Printer-Setup/tool-crash.cfg) | Phát hiện mất tool và pause không di chuyển XYZ |
| [`config/toolchanger/`](config/toolchanger/) | Chu trình KTC và T0–T4; `readonly-configs/` thuộc KTC-Easy |
| [`config/scripts/`](config/scripts/) | Cài/cập nhật có guard, bảo trì và patch runtime đã xem xét |

`oxplow_runtime.cfg`, `test-speed.cfg`, `tool-temp-bench.cfg` là **include tùy chọn**, mặc định được comment trong `printer.cfg`. Chỉ bật module cần dùng và restart khi máy idle. Các file trong [`config/diagnostics/`](config/diagnostics/) là profile chẩn đoán riêng, không thuộc chuỗi include production.

`printer.cfg` có block `SAVE_CONFIG` do Klipper sinh: hiệu chuẩn probe, hệ số bù xoắn, PID và offset tool. Hãy coi đó là hiệu chuẩn thuộc máy. CFG phần cứng/tool công khai chứa chỗ điền CAN; [installer](config/scripts/install.sh) lấy giá trị từ CFG live hoặc file riêng tư được chỉ định. Không nạp trực tiếp mẫu công khai vào Klipper. File ShakeTune và dữ liệu runtime không theo Git, không được installer chép đè. Xem [quyền sở hữu cấu hình](config/README.vi.md) và [chia sẻ CFG lẻ](extras/docs/sharing-cfg-files.md).

**Khác biệt Git/live quan sát ngày 01/12/2026:** mesh gốc trong Git là 55 × 55 và `tap_z_offset` -0,06 mm, trong khi `configfile` live báo 15 × 15 và -0,05 mm. Ví dụ có ngày này giải thích vì sao phải đọc live lại trước deploy; nó không cho phép tự thay một trong hai giá trị. Cần so riêng block `SAVE_CONFIG`, QGL và offset tool.

`config/KlipperScreen.conf` và `config/crowsnest.conf` chứa cấu hình giao diện/camera trên host. `config/moonraker.conf` là mẫu công khai và không được installer triển khai. Các file này không phải file `[include]` của Klipper.

## Chu trình in và hiệu chuẩn

### Một bản in từ OrcaSlicer

Start G-code chuẩn nằm trong [`Voron Stealthchanger.json`](Orca%20Config/Voron%20Stealthchanger.json). Nó truyền `TOOL`, `BED_TEMP`, nhiệt tool đầu, `Tn_TEMP` chỉ cho tool dùng để in, cùng `T0_PURGE_TEMP` và `T0_MATERIAL` cho nhựa đang lắp thật ở T0. Hai tham số T0 vẫn cần ngay cả khi model chỉ in bằng T1–T4, vì T0 được vệ sinh trước lúc dò. Sau khi đổi hợp đồng này, cần slice lại G-code cũ.

`PRINT_START` trong [`print-macros.cfg`](config/Printer-Setup/print-macros.cfg) đi theo các pha:

1. Kiểm tra hiệu chuẩn LDC scan/tap đã lưu, nhãn object cho adaptive mesh, tool/nhiệt yêu cầu, sensor filament, trạng thái pause/recovery và giới hạn bàn.
2. Khởi tạo toolchanger, xóa mesh/offset cũ, làm nóng trước, rồi home đủ trục **trước khi** chọn T0.
3. Chọn T0 ở Z an toàn, xả và lau nozzle; chờ bàn và hoàn tất thời gian ngâm nhiệt đã chọn.
4. Chạy QGL khi bàn giữ nhiệt, lau lại T0, tap nozzle native, rồi rapid-scan mesh adaptive theo vùng object.
5. Trả nhiệt bàn/tool về mức in, prime từng tool được dùng, giữ tool đầu trên shuttle và bật phát hiện crash.

`PRINT_END` quản lý tắt heater/quạt và chỉ dock/park khi trạng thái tool đủ tin cậy. Pause/resume thường kiểm tra tool đang gắn và filament. Khi mất tool, crash handler pause mà không park XYZ để người vận hành kiểm tra cơ khí trước. Runout có lọc nhấp nháy. Exclusion nhiều tool được guard vì Klipper từng dùng chung trạng thái đùn không đúng; nhãn object vẫn cần để tạo adaptive mesh. Xem [giới hạn hiện tại](KNOWN_ISSUES.md) trước khi dựa vào một nhánh recovery.

| Công việc | Điểm vào |
| --- | --- |
| Vòng đời in | `PRINT_START`, `PRINT_END`, `PAUSE`, `RESUME`, `CANCEL_PRINT`, `G32` |
| Vệ sinh/prime | `CLEAN_NOZZLE`, `PURGE_AND_CLEAN`, `PRIME_LINES` |
| Sấy | `START_DRYER`, `DRYER_STATUS`, `STOP_DRYER` |
| Trạng thái hiệu chuẩn | `CALIBRATION_STATUS`, `CHECK_OFFSETS`, `QUERY_ENDSTOPS` |
| Chẩn đoán chuyển động/nhiệt | Các module tùy chọn `TEST_SPEED`, `TEST_Z_SPEED`, `MEASURE_TOOL_HEATUP` |

### Offset tool, PF2 và bù xoắn

Camera Axiscope đo XY của các tool. Công tắc PF2 phía trước tháo rời chỉ cho **Z tương đối sơ bộ** bằng `CALIBRATE_COARSE_Z_OFFSETS CONFIRM=1` có người quan sát; tháo giá trước G28, QGL, tap, mesh hoặc in. Xác nhận hai trạng thái nhả/nhấn bằng `QUERY_ENDSTOPS`, kiểm tra đường chạy trước khi đo. Kết quả công tắc không thay thế test lớp đầu. Axiscope không tự ghi CFG và các lệnh gộp XYZ đời cũ bị chặn. Xem [quy trình StealthChanger](extras/docs/huong-dan-he-thong-stealthchanger.md).

Klipper native LDC1612 tạo mốc bàn. [Hướng dẫn scan/tap/mesh](extras/docs/huong-dan-ldc1612-scan-tap-mesh.vi.md) trình bày các bước hiệu chuẩn và xác nhận riêng. Ngày 01/12/2026, hai lượt wizard giấy có người quan sát đã lưu hệ số `[axis_twist_compensation]` X/Y; [báo cáo đo](extras/diagnostics/2026-12-01-axis-twist/REPORT.vi.md) giải thích vì sao xu hướng đó chưa chứng minh ray cong hay motor Z hỏng. Đọc [quy trình bù xoắn](extras/docs/quy-trinh-do-axis-twist-klipper.vi.md) trước khi sửa hệ số.

## OrcaSlicer và bộ kiểm tra lớp đầu

[`Orca Config/`](Orca%20Config/README.vi.md) chứa preset JSON đã lọc và script đồng bộ Windows. `print_host` trong preset công khai được để trống; đặt host cục bộ trong OrcaSlicer. Preset máy định nghĩa năm extruder và tham số `PRINT_START`; process có ABS/PETG. Kiểm tra inheritance, nhiệt, tool, nhãn object và prime tower trước khi slice. Script đồng bộ xóa host/credential, để backup ngoài Git và không deploy Klipper.

[`extras/Printables-Package/`](extras/Printables-Package/README.md) tích hợp bộ kiểm tra lớp đầu Oxplow 2.3.2 đã phát hành. Nguồn upstream được giữ riêng với profile máy này, G-code, ảnh SVG và report đã sinh. Bật include `oxplow_runtime.cfg` tùy chọn và restart khi idle trước khi chạy G-code Oxplow. Dùng report của **đúng file G-code**, bắt đầu bằng bản in một tool có người quan sát, sinh lại khi nozzle, nhựa, prime hoặc offset thay đổi. Bộ này không tự ghi offset tool.

## Cài đặt và cập nhật

### Điều kiện cần

- Host Klipper/Moonraker đã thiết lập cho máy này, đủ năm board CAN và dây dẫn đã kiểm tra.
- KTC-Easy tương thích với sáu symlink readonly do installer của nó quản lý; Axiscope và `tool_crash` cài như runtime ngoài. Dự án còn có section Shake&Tune. [Moonraker update manager](config/moonraker.conf) theo dõi các checkout ngoài.
- Trên host cần Bash, Python 3, `rsync`, `patch` và API Moonraker truy cập được của **chính máy sẽ nhận cấu hình**. Không đưa payload sang máy khác trước khi [thích nghi phần cứng và hiệu chuẩn](extras/docs/machine-adaptation.md).

### Triển khai có guard

Máy in có thể dùng shallow sparse checkout để không kéo blob lịch sử vào working tree:

```bash
git clone --depth=1 --filter=blob:none --sparse \
  https://github.com/IDcrazy123/All-Config-Voron.git ~/All-Config-Voron
cd ~/All-Config-Voron
git sparse-checkout set config
VORON_DEPLOY_DRY_RUN=1 bash config/scripts/install.sh
```

Xem kết quả dry run và `configfile` live. Chỉ khi máy đã xác nhận idle, chạy `bash config/scripts/install.sh` không có biến dry run. Installer từ chối khi đang in, pause, đổi tool, sấy/benchmark hoặc không đọc được trạng thái; kiểm tra `SAVE_CONFIG` live; xác nhận link readonly KTC và patch `tool_crash`; lưu backup có timestamp ở máy; chép file do repository quản lý mà không dùng `rsync --delete`. File riêng ở đích, dữ liệu sinh tự động và runtime Axiscope/KTC ngoài repo được giữ. `VORON_ALLOW_CALIBRATION_REPLACE=1` chỉ dành cho trường hợp đã xem xét rõ việc thay hiệu chuẩn live.

Installer lấy `@VORON_CAN_MAIN@` và `@VORON_CAN_T0@` đến `@VORON_CAN_T4@` từ CFG live, điền vào payload tạm riêng tư rồi xóa khi thoát. Máy cài mới chưa có CFG live cần file JSON riêng với khóa `MAIN`, `T0` … `T4`, mỗi giá trị là 12 ký tự hex; truyền đường dẫn tuyệt đối bằng `VORON_IDENTITIES_FILE`. Giữ file đó ngoài Git. `moonraker.conf` tracked chỉ là ví dụ loopback, **không được installer chép lên máy**; cấu hình mạng Moonraker được quản lý cục bộ.

Sau khi xem các file đã chép, restart dịch vụ liên quan **khi máy idle** và kiểm tra Klipper ready, registry/cảm biến tool, `CALIBRATION_STATUS`, `CHECK_OFFSETS`, heater, quạt. G28, QGL, tap, pickup và lớp đầu đều cần kiểm chứng vật lý riêng có người quan sát; parse offline hoặc trạng thái `ready` chưa đủ.

Cập nhật thông thường qua **Mainsail → Settings → Machine → Update Manager → All-Config-Voron → Update** khi idle. [Script cập nhật bằng archive](config/scripts/update.sh) là đường nguồn khác: tải archive tạm rồi gọi cùng installer có guard.

## Chẩn đoán, lịch sử và giới hạn hiện tại

Repository giữ [nhật ký kỹ thuật gần đây](extras/Nhat-ky-chinh-sua/), [report chẩn đoán đã che](extras/diagnostics/), [hướng dẫn](extras/docs/README.vi.md) và [quy tắc backup cục bộ](extras/backups/README.md). Dữ liệu máy thô và bản sao cấu hình ở máy cục bộ, không theo Git. [Tổng hợp lịch sử 01/12/2026](extras/history/2026-12-01/README.vi.md) gom các sự cố cũ; manifest của nó chỉ mục file đã nghỉ hưu trong backup riêng tư. Nhánh `main` công khai bắt đầu từ cây file đã rà soát. Xem [ghi chú quyền riêng tư](extras/docs/privacy-and-security.md) về giới hạn của việc xóa lịch sử.

[Lỗi còn mở](KNOWN_ISSUES.md) gồm: main MCU `Missed scheduling of next digital out event` khi LDC hoạt động lúc nóng; LDC drift và QGL tinh chưa ổn định; chưa xác định nguyên nhân cơ khí của xu hướng bù xoắn; T3 rít và đổi cao độ sau pickup; tap/lớp đầu còn cần nghiệm thu. Hệ số đã lưu, một lượt QGL đạt hoặc Klipper `ready` không tự chứng minh phần cứng đã ổn.

## Dùng dự án cho máy khác

Đây **không phải** profile Voron dùng chung. Trước khi tái sử dụng, phải ánh xạ MCU/CAN, dây, vùng in, định mức motor/heater, dock, hình học probe/công tắc, nozzle/filament, mảng tool trong slicer và toàn bộ hiệu chuẩn đã lưu sang máy đích. Tự tạo lại PID, model/tap LDC, mesh, offset tool, input shaper và bù xoắn trên máy đó. File readonly KTC phải do installer của máy nhận quản lý. [Hướng dẫn thích nghi](extras/docs/machine-adaptation.md) và [chia sẻ CFG lẻ](extras/docs/sharing-cfg-files.md) ghi rõ quyền sở hữu và điều kiện cần.

Nền tảng dự án: [Voron Design](https://vorondesign.com/), [StealthChanger](https://stealthchanger.com/), [KTC-Easy](https://github.com/jwellman80/klipper-toolchanger-easy), [Axiscope](https://github.com/nic335/Axiscope), [Klipper Eddy Probe](https://www.klipper3d.org/Eddy_Probe.html), [Mainsail](https://mainsail.xyz/) và [Klippain Shake&Tune](https://github.com/Frix-x/klippain-shaketune).
