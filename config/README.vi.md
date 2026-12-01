# Payload cấu hình Klipper active

[English](README.md) | [Tiếng Việt](README.vi.md) | [Tổng quan](../README.vi.md)

Đây là payload Git triển khai vào `~/printer_data/config`. `scripts/install.sh` loại Markdown và dữ liệu hiệu chuẩn sinh tự động, giữ runtime riêng của máy, kiểm tra idle trước khi ghi. `SAVE_CONFIG` live có thể khác Git; phải đối chiếu trước deploy.

## Chuỗi include và quyền sở hữu

`printer.cfg` nạp include readonly KTC-Easy, rồi `Printer-Setup/calibration-probe.cfg`, `hardware.cfg`, `fans-leds.cfg`, `input-shaper.cfg`, `nozzle-clean.cfg`, `prime-lines.cfg`, `print-macros.cfg`, `filament-dryer.cfg` và `tool-crash.cfg`. Các include tùy chọn `oxplow_runtime.cfg`, `test-speed.cfg`, `tool-temp-bench.cfg` mặc định tắt. Chỉ bật phần cần dùng và restart khi máy idle.

| Đường dẫn | Chủ sở hữu |
| --- | --- |
| `printer.cfg` | Git/người vận hành: include, giới hạn chuyển động, hiệu chuẩn đã lưu |
| `Printer-Setup/*.cfg` | Git/người vận hành: phần cứng, đầu dò và macro |
| `toolchanger/toolchanger-config.cfg`, `toolchanger/tools/T*.cfg` | Git/người vận hành: chu trình tool, board và dock |
| `toolchanger/readonly-configs/` | KTC-Easy; không sửa tay |
| `scripts/` | Git/người vận hành: triển khai và điền CAN cục bộ |
| `moonraker.conf` | Mẫu công khai chỉ nghe loopback; installer giữ file live |

Axiscope là dịch vụ ngoài repository để đo XY bằng camera và Z tương đối sơ bộ qua PF2 có người giám sát. Klipper native LDC1612 trên I²C3 Manta `PA8`/`PC9`, thermistor `PC5`, quản lý Z home, QGL, mesh và tap. Tháo giá PF2 khi G28, QGL, mesh và in. Kiểm tra `QUERY_ENDSTOPS` trước `CALIBRATE_COARSE_Z_OFFSETS CONFIRM=1`; kết quả chỉ sơ bộ. Z cuối cần lớp đầu. Axiscope không tự ghi offset; helper XYZ cũ đã bị chặn.

Lưới gốc trong Git là 55 × 55, `PRINT_START` yêu cầu vùng adaptive. Live tại lần kiểm tra 01/12 là 15 × 15. Tap offset, QGL và offset XY của tool cũng từng khác Git. Không xem một bản là giá trị hiện tại của bản kia. Hệ số bù xoắn X/Y lưu ngày 01/12 nằm trong `printer.cfg`; [giới hạn phép đo](../KNOWN_ISSUES.md) vẫn áp dụng.

## Triển khai và hiệu chuẩn

Xem [hướng dẫn thích nghi máy](../extras/docs/machine-adaptation.md) và [chia sẻ CFG lẻ](../extras/docs/sharing-cfg-files.md). Xem trước bằng `VORON_DEPLOY_DRY_RUN=1 bash config/scripts/install.sh` trên host idle. Installer sao lưu file live, giữ link KTC-Easy/dữ liệu runtime riêng và mặc định từ chối `SAVE_CONFIG` live khác. `VORON_ALLOW_CALIBRATION_REPLACE=1` chỉ dùng khi đã xét duyệt việc thay thế.

CFG phần cứng/tool công khai dùng chỗ điền `@VORON_CAN_*@`. Installer lấy CAN từ CFG cục bộ của máy và tạo payload tạm riêng tư. Lần cài đầu cần đặt `VORON_IDENTITIES_FILE` đến file JSON ngoài Git chứa các khóa `MAIN`, `T0`, `T1`, `T2`, `T3`, `T4`, mỗi giá trị CAN gồm 12 ký tự hex và không trùng nhau. Không nạp trực tiếp CFG mẫu công khai vào Klipper. Installer không chép `moonraker.conf`; đặt mạng và quyền truy cập cục bộ trên máy.

Đồ thị ShakeTune sinh trong `Generated-Data/` vẫn ở máy, không theo Git. `oxplow_runtime.cfg` cung cấp `_OXPLOW_CHECK` 2.3.2 tùy chọn cho [bộ Oxplow](../extras/Printables-Package/README.md); bật include và restart khi idle trước khi chạy G-code sinh ra.

Sau deploy, kiểm tra Klipper ready, `CALIBRATION_STATUS`, `CHECK_OFFSETS`, cảm biến tool, heater và quạt. G28, QGL, tap, pickup và in cần kiểm tra cơ khí riêng có người giám sát.
