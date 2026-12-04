# 04/12/2026 — Đo lại PF2 150 °C và chuẩn bị Oxplow ABS

## Điều kiện và trạng thái

- Đọc AGENTS.md hiện hành, `print_stats`, toolchanger, homing, `configfile`, model Cartographer và log live trước khi chạy. Ban đầu máy `ready/standby`, chưa home, shuttle rỗng, mọi heater target 0. Người vận hành xác nhận bàn và đường đi trống, ở cạnh máy; tháo gá PF2 trước G28. Sau `INITIALIZE_TOOLCHANGER`, G28 bằng Cartographer và nâng Z15, người vận hành lắp gá PF2 ở X81/Y−7. `QUERY_ENDSTOPS` xác nhận nhả 0, nhấn 1, nhả 0.
- Người vận hành đổi phạm vi từ bài Oxplow T0/T2 sang đo PF2 cho cả T0–T4 trước. Tất cả đầu phun được xác nhận sạch, dock thông thoáng. Macro `CALIBRATE_COARSE_Z_OFFSETS CONFIRM=1` đo 5 mẫu/tool ở 150 °C, bàn không gia nhiệt. Chạy ba lượt liên tiếp trong cùng frame home; macro trả về T0 ở Z15, tắt tất cả heater và về phase `idle` sau mỗi lượt. Không QGL/mesh trong khi gá PF2 lắp.
- Một phép kiểm tra T0 riêng trước ba lượt cho trigger 2,0478 / 2,0596 / 2,0632 mm. Các trigger tuyệt đối của frame này không so trực tiếp với lịch sử sau G28 khác.

## Kết quả PF2 tương đối T0 (mm)

| Tool | Lượt 1 | Lượt 2 | Lượt 3 | Dải | Trung vị | Z live cũ | Z sơ bộ mới |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| T0 trigger tuyệt đối | 2,0488 | 2,0480 | 2,0468 | 0,0020 | — | 0 | 0 |
| T1 | −0,1644 | −0,1864 | −0,1884 | 0,0240 | −0,1864 | −0,3913 | −0,1864 |
| T2 | −0,2152 | −0,2296 | −0,2232 | 0,0144 | −0,2232 | −0,2902 | −0,2232 |
| T3 | −0,3196 | −0,3184 | −0,2992 | 0,0204 | −0,3184 | −0,3344 | −0,3184 |
| T4 | −0,1580 | −0,1544 | −0,1592 | 0,0048 | −0,1580 | −0,1943 | −0,1580 |

Chọn trung vị ba lượt để tránh một lần gắp lệch. T1 mới cao hơn giá trị cũ 0,2049 mm, lớn hơn nhiều so với dải giữa ba lượt; cần kiểm tra mặt ghép/ngàm và lớp đầu trước khi in T1. T2 cao hơn 0,0670 mm, vượt nửa dải Oxplow ±0,040 mm cũ, nên profile T2 phải tái tạo với guard mới. PF2 chỉ cho Z tương đối sơ bộ; T0 cần lớp đầu để xác định mốc tuyệt đối.

## Thay đổi cấu hình và kiểm tra live

- Backup Git và file live trước sửa tại `extras/backups/pf2-five-tool-z-20261204-155428/` (cục bộ, bỏ qua Git). Dry run của ứng viên live chỉ đổi bốn dòng `gcode_z_offset` trong `SAVE_CONFIG` cho T1–T4. T0 giữ 0; mọi offset X/Y, model scan/touch và CFG khác giữ nguyên. Cũng bật include runtime Oxplow 2.3.2 trong `printer.cfg`; bản runtime live khớp byte với Git. Backup trước include tại `extras/backups/oxplow-abs-t0-t2-20261204-153216/`.
- Live khác Git ở X/Y của T1–T4, hai model Cartographer `default` chỉ nằm trong live `SAVE_CONFIG`, UUID CAN được giữ riêng tư, và live `print-macros.cfg` có thêm chờ nhiệt bàn/đầu phun cùng thứ tự scan trước gia nhiệt purge. Không tải toàn bộ `printer.cfg` hoặc `print-macros.cfg` từ Git lên máy; chỉ dùng file live đã patch và so diff.
- Người vận hành tháo gá PF2 sau đo. Deploy khi `standby`, phase `idle`, mọi heater target 0; restart Klipper `ready`. Sau restart: runtime Oxplow 2.3.2 nạp, scan/touch model `default`, `configfile.warnings=[]`, `save_config_pending=false`, runtime Z T0–T4 khớp bảng trên. Kiểm tra `_OXPLOW_CHECK VERSION=2.3.2 STAGE=install` không chuyển động/gia nhiệt.

## G-code ABS và việc cần xác minh

- Profile mới ABS T0/T2 dùng 250 °C đầu phun, 100 °C bàn, ramp 51 dòng từ Z0,280 đến Z0,200, nominal Z0,240, T0/T2 in riêng. T2 dùng guard Z đã lưu −0,2232 mm nhưng không cộng lại vào G-code Z. T0 chỉ là tool tham chiếu Z0. Hai file đã qua audit 106 chuyển động/51 dòng, hash G-code khớp report và live `validate` cho `profile_matches_printer=true`, `prerequisites_satisfied=true`.
- Upload hai file Oxplow ABS lên Moonraker và kiểm SHA-256 sau download. Bài T0 đã hoàn tất: `print_stats=complete`, QGL applied, mesh adaptive, T0 đạt 250 °C khi in, bàn 100 °C; `PRINT_END` trả tool về dock, phase `idle`, heater target 0. Hai ảnh người vận hành gửi cho thấy dải bám thành một miếng. Người vận hành chọn vùng đẹp ở giữa dải, xấp xỉ dòng 25 của report: Z0,240 mm, delta 0,000 mm; giữ T0 Z=0. Đây là vùng ước lượng, chưa phải chỉ số dòng đếm chính xác. Sau khi mẫu T0 được bóc và bàn sạch, bài T2 cũng đã hoàn tất (`print_stats=complete`, T2 được nhận diện, QGL/mesh applied, 250/100 °C khi in, tool về dock và heater target 0). Người vận hành cũng chọn vùng giữa dải T2, xấp xỉ dòng 25: delta 0,000 mm; giữ T2 Z=−0,2232 mm.
- Tạo hai file xác nhận riêng cho T0/T2 với `ramp_range=0`, cả 51 dòng ở Z0,240 mm. Profile/file/report nằm cục bộ trong `extras/Printables-Package/local/confirm-20261204/`; audit 106 chuyển động, hash report khớp G-code, live validation đạt và hai file upload lên Moonraker đã được kiểm hash sau download. Người vận hành xác nhận đã bóc mẫu T2 và bàn sạch; bài xác nhận T0 bắt đầu.
- Người vận hành yêu cầu **ngừng kiểm tra** khi bài xác nhận T0 vẫn đang `PRINT_START` (chưa in miếng cố định). Lệnh hủy thông thường qua Moonraker không ngắt được macro đang chạy và hết thời gian chờ; khi máy vẫn đang QGL, dùng emergency stop để chấm dứt chuyển động/gia nhiệt. `print_stats=error`, Klipper `shutdown`; sau đó firmware restart chỉ để đưa máy về trạng thái an toàn: `ready`, `standby`, toolchanger `uninitialized`, shuttle rỗng, XYZ chưa home, tất cả heater target 0, `configfile.warnings=[]`. Không chạy lại file T0 hoặc T2, không có kết quả bài xác nhận. Một phản hồi “đều và kín” được gửi trước khi dải cố định in xong, nên không coi là đánh giá bài xác nhận.
