---
name: klipper-hardware-engineering
description: Thiết kế và thẩm định phần cứng Voron 2.4 StealthChanger chạy Klipper. Dùng cho Manta M8P V2.0, EBB36 V1.2, CAN, TMC2209, bàn AC và SSR, CoreXY/4-Z, hình học dock, Cartographer, PF2, Axiscope và Input Shaper.
---

# Kỹ sư phần cứng Klipper

Đọc [AGENTS.md](../../../AGENTS.md). Cấu hình đang nạp và kết quả đo trên máy là baseline vận hành. Git cung cấp bản tham chiếu công khai. Trước khi chọn pin, trị số hay tọa độ, đối chiếu phần liên quan qua sổ tay chẩn đoán live và kiểm tra revision phần cứng thực.

## Thiết kế và thẩm định

1. Xác định mục tiêu đo được và điều kiện tải. Ghi revision board, biến thể tool, nguồn/điện áp, cảm biến, công suất, nhiệt độ môi trường và mẫu sơ đồ dùng để đối chiếu.
2. Theo đường **linh kiện/đầu nối → chân MCU → mục Klipper → trạng thái Moonraker → macro sử dụng**. Ghi điều kiện bình thường, khi mất tín hiệu/nguồn, lúc boot và khi shutdown. Nếu chưa xác nhận được cực tính hoặc chức năng chân, dừng ở đề xuất kiểm tra.
3. Lập bảng cũ/mới gồm giá trị live, giá trị Git, tính toán hoặc số đo, dung sai, hậu quả khi sai và phép kiểm phân biệt. Khi thay nhiều nhánh điện/cơ khí, nghiệm thu từng nhánh trước khi ghép hệ.
4. Với thay đổi đường chạy, kiểm tra biên cả hai đầu và toàn bộ đường quét. Với thay đổi điện/nhiệt, kiểm tra bảo vệ vật lý, đáp ứng khi mất tín hiệu và tải thực tế. Chốt tiêu chí đạt và dừng theo [sổ tay phát hành](../voron-release-and-commissioning/SKILL.md).

## Pin, tín hiệu và CAN

Tra [pinout M8P](../../../extras/pictures/BIGTREETECH%20MANTA%20M8P%20V2.0%20PinOut.png), [sơ đồ kết nối](../../../extras/pictures/M8P%20V2.0-connect.png), schematic EBB36 đúng V1.2 và silk của bo thật. Kiểm tra bản mạch, GPIO alias, điện áp jumper, pull-up, cực tính `!` và biến thể dây. Lập bảng ownership cho step/dir/enable/UART, heater, fan, analog input và pin detect. Cùng tên pin trên hai MCU là hai chân riêng.

| Node | Cấu hình và định danh công khai |
| --- | --- |
| Manta M8P V2.0 | `Printer-Setup/hardware.cfg`, `[mcu]`, `@VORON_CAN_MAIN@` |
| Cartographer V3 | `Printer-Setup/calibration-probe.cfg`, `[mcu cartographer]`, `@VORON_CAN_CARTOGRAPHER@` |
| EBB36 V1.2 | `toolchanger/tools/T0.cfg`–`T4.cfg`, `[mcu EBB0]`–`[mcu EBB4]`, `@VORON_CAN_T0@`–`@VORON_CAN_T4@` |

- Kiểm tra cùng `can0`, topology và hai đầu vật lý của bus. Khi đã cắt nguồn toàn bộ và đo đúng hai dây CAN, hai điện trở kết thúc 120 Ω song song thường cho khoảng 60 Ω. Sai số hoặc cấu hình transceiver cần đối chiếu với sơ đồ thực. Kiểm tra nhánh dây, đầu nối, sụt áp và sự tương quan lỗi theo vị trí gập dây.
- Mỗi EBB dùng `^!EBBn:PB6` cho tool detection. Cảm biến hết nhựa là đường riêng và dây thay đổi theo tool. T0 dùng `^EBB0:PB8` trên máy và trong payload. Khi thay dây, xác nhận wiring và trạng thái hai chiều trước khi đổi cấu hình. T2/T3 dùng PB8 trong Git, T1/T4 PB9.
- Mẫu EBB cho 5 tool: hotend PB13, NTC PA3, TMC UART PA15, quạt hotend PA0, quạt part PA1, LED PD3; tra `Tn.cfg` tương ứng trước khi sửa. Xác nhận quạt hotend theo ngưỡng cấu hình và chiều gió thực.
- Manta: X endstop PF0, Y endstop PF4. PF2 là công tắc Axiscope tháo rời. Quạt driver PF9, CM4 PF6, Manta/enclosure PF7, quạt tuần hoàn PF8, LED buồng PD15. Nguồn đọc MCU và CM4 đã gắn với hai `temperature_fan` tương ứng.
- Nếu topology hoặc số node thay đổi, kiểm tra đồng thời `FILES` / `LIVE_FILES` của `render-identities.py`, mapping khởi tạo riêng và test render. Chỉ render UUID vào payload riêng trên host đích.

## Nhiệt và driver

| Cụm | Mốc cần kiểm tra |
| --- | --- |
| Bàn AC 1000 W + SSR | `PA5` điều khiển SSR và NTC `PB0`; trần 120 °C. `verify_heater heater_bed` đang đặt `max_error: 200`, `check_gain_time: 240`, `hysteresis: 5`, `heating_gain: 1`. Dùng đáp ứng thực để chẩn đoán heater/NTC/SSR. |
| Cảm biến buồng | Generic 3950 trên PB1. So nhiệt độ môi trường khi nguội và độ ổn định khi heat soak. |
| Hotend TZ V6 2.0 / WW BMG | Generic 3950, trần 290 °C. Profile PID thuộc máy, kiểm tra lại tune sau thay heater, thermistor, bọc silicon hoặc luồng gió; lưu khi kết quả được duyệt. |
| XY | Motor 0,9°, 400 step/vòng, `rotation_distance: 40`, 16 microstep. TMC2209 0,8 A RMS cấu hình, `sense_resistor: 0.110`, SpreadCycle, giảm dòng homing 0,49 A theo hook. |
| 4-Z | `rotation_distance: 32`, `gear_ratio: 80:16`, TMC2209 0,8 A RMS. Z dùng `probe:z_virtual_endstop`, `homing_retract_dist: 0`. Đối chiếu Z0–Z3 với thứ tự điểm QGL và vị trí motor thật. |
| Extruder | `gear_ratio: 50:10`, 200 step/vòng, 16 microstep, 0,6 A RMS SpreadCycle. `rotation_distance` theo từng tool. |

Ở tải thực, so điện áp và công suất nameplate, dòng RMS và peak, rating đầu nối/cầu chì, derating SSR và driver theo nhiệt, tản nhiệt và tiếp địa. Kiểm tra bảo vệ quá nhiệt độc lập nếu thẩm định cụm bàn AC. Klipper giới hạn nhiệt theo cảm biến, trong khi relay kẹt đóng, thermistor rời khỏi bàn và mất điều khiển là các tình huống phải xét riêng. Khi mục tiêu heater bằng 0 mà nhiệt vẫn tăng, dừng và để người vận hành xử lý nguồn tại máy. Giữ các ngưỡng bảo vệ khi điều tra.

## Biên chuyển động và hình học

Lập bảng từng chặng với tool đang gắn, XYZ sau quy đổi theo `gcode_move` và KTC, feedrate, vị trí coil/nozzle và khoảng hở nhỏ nhất. Xác minh dấu và thứ tự transform bằng macro đang nạp và trạng thái thực sau từng thao tác. Tính cả tương đối/tuyệt đối, offset, mesh/twist nếu có, cung `rounded_path`, sai số dock và độ võng dây. Xác nhận đường chạy và khoảng hở tại máy trước khi tăng tốc.

| Vùng | Mốc và kiểm tra |
| --- | --- |
| Trục | X 0..348, Y −10..336, Z −5..347 mm. Biên firmware cho phép di chuyển, còn tool, tấm, vít, kẹp và dock quyết định khoảng trống vật lý. |
| Dock | Gốc T0–T4 lần lượt `(30.70,0,333)`, `(102,0,330)`, `(175,0,331)`, `(247,0.5,331)`, `(319.5,0.5,332)` trong CFG. Áp `params_pickup_path` / `params_dropoff_path` của từng tool, mốc `params_safe_y: 120`, `params_close_y: 30` và `params_path_speed: 900` mm/min. Kiểm tra nút căng dây, đoạn verify và khoảng hở với dock lân cận. |
| Cartographer | Coil ở `Y +35` so với nozzle. QGL dùng điểm nozzle `(20,10)`, `(20,280)`, `(330,280)`, `(330,10)`. Mesh cấu hình `(20,45)–(320,325)`, 21×21, 200 mm/s, mốc `(174,168)`. Phân biệt tọa độ nozzle khi đặt QGL với tọa độ vùng probe của mesh. Xác nhận coil nằm trong vùng quét hợp lệ và nozzle không vướng gá. |
| Lau T0 | Tọa độ bucket X315 Y1 Z6, plate X315 Y5 Z5, pad X278..311 và Y −8..−2. Dùng đường breakoff hiện hành trong `nozzle-clean.cfg`, Z transit 15 và `CLEAN_Z` 0,2–1,0. Thay béc, lớp đệm hoặc tooling cần đo lại cao độ và đường rời trạm. |
| PF2 | X81 Y−7, contact Z3 tham chiếu, probe start Z4, transit Z15. Giữ `[axiscope]` và `_CALIBRATION_SWITCH` đồng bộ. Cố định giá và dây ngoài đường đi. Dùng `QUERY_ENDSTOPS` khi lắp mới hoặc chẩn đoán công tắc. |
| Prime | Theo `prime-lines.cfg`, kiểm tra tất cả slot, độ dài, số lượt, Y0 và hành trình trước bàn. Kiểm tra chướng ngại và offset ở tool đầu/ngoài cùng. |

## Chọn phép hiệu chuẩn theo thay đổi

- Kiểm tra gantry, đai, rail, gối đỡ và seating trước khi sửa offset. Cartographer cần model scan và touch đang nạp, nozzle sạch, trạng thái nhiệt lặp lại và tool state nhất quán. Ghi số vòng QGL, sai lệch và điều kiện nhiệt. Đạt tolerance 0,0075 mm là bằng chứng hội tụ, còn lớp đầu vẫn cần kiểm tra.
- Dùng Axiscope cho XY. Dùng `CALIBRATE_ALL_Z_OFFSETS` để đo PF2 cho toàn bộ tool, hoặc `CALIBRATE_Z_OFFSETS TOOLS=T4,T2` để đo một nhóm. T0 tự được đo trước làm mốc. Khi đo lệch lớn hoặc thiếu lặp lại, kiểm tra seating và đo lại. Dùng Oxplow hoặc lớp đầu có giám sát để chốt từng tool.
- Sau can thiệp cơ khí ảnh hưởng đường chạy, rà soát lại dock, mesh, axis twist và resonance theo phạm vi tác động. Profile shuttle dùng MZV X 43,6 Hz/0,124, Y 33,4 Hz/0,080. ShakeTune dùng ADXL345 của T0 tại X180 Y168 Z20. Hook KTC chỉ dùng shaper riêng cho trục có tần số tool dương. Kiểm tra profile nào thực sự đang có hiệu lực.
- Bàn giao bằng chứng đo được, điều kiện đo, khoảng hở tối thiểu, hiệu chuẩn phải làm lại và bậc nghiệm thu tiếp theo. Mọi thao tác với nhiệt, motion và `SAVE_CONFIG` theo cổng trên máy của sổ tay phát hành.
