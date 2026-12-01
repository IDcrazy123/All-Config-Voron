# QGL kém: đo đáp ứng riêng bốn motor Z — 29/11/2026

## Nguồn và điều kiện

- Đọc `Voron 5 Tool/AGENTS.md`, cấu hình Git và live Moonraker `PRINTER_HOST:7125`, log `klippy.log` live, cùng báo cáo LDC ngày 25/11. Không sửa cấu hình production.
- Live trước thử: Klipper `ready`, `print_stats=cancelled`, không pause, XYZ homed, QGL `applied=false`, T0 được phát hiện. Bàn nguội tự nhiên từ khoảng 89°C; mọi heater target 0. Người vận hành xác nhận đang quan sát và vùng chuyển động trống, không có giá PF2.
- Một lệnh đưa về điểm đo bị timeout khi toolchanger tạm báo `changing`; **không có FORCE_MOVE trong lượt đó**. Sau khi máy về `ready`, T0 active/detected và vị trí đứng yên qua hai lần đọc, mới chạy bài thử motor.
- Live QGL: `METHOD=scan HORIZONTAL_MOVE_Z=2`, `retry_tolerance=0.01`, `retries=10`. Git vẫn có vòng tinh dùng phương thức mặc định và tolerance 0,0075. Không triển khai Git vì sẽ ghi đè thiết lập live khác.

## Phương pháp

Tại từng XY của QGL (coil ở Y+35), đưa Z lệnh về 2,5 mm. Đo raw LDC 400 Hz trong 2 giây khi đứng yên. Cho cả bốn Z tăng 0,20 mm làm mốc thang đo, hồi vị, rồi `FORCE_MOVE` riêng motor tương ứng +0,20 → 0 → −0,20 → 0 mm ở 0,5 mm/s. So kết quả khi motor lệch với **trung bình hai mốc 0 trước/sau** để giảm trôi chậm. Mỗi motor được hồi vị trước khi chuyển góc. Vì Z2 khác ba góc, lặp Z2 hai vòng ở ±0,40 mm. Script và gói `ldc-captures.zip` chứa 37 CSV raw nằm cùng thư mục; `results.json` và `z2-repeat.json` lưu median. Phép đo là khoảng cách Eddy tại điểm QGL, **không phải hành trình đo trực tiếp ngay trục motor**.

| Motor / góc | Bốn Z +0,20 | Riêng +0,20 | Riêng −0,20 | Mốc đầu → cuối sau hồi vị |
| --- | ---: | ---: | ---: | ---: |
| Z3 trước phải | +0,192 mm | +0,164 mm | −0,154 mm | −0,054 mm |
| Z2 sau phải | +0,169 mm | +0,065 mm | −0,105 mm | −0,069 mm |
| Z1 sau trái | +0,184 mm | +0,118 mm | −0,117 mm | −0,013 mm |
| Z trước trái | +0,200 mm | +0,144 mm | −0,153 mm | 0,000 mm |

Lặp Z2 với bước riêng ±0,40 mm, sau hiệu chỉnh tuyến tính bằng hai mốc hồi vị liền kề:

| Vòng | +0,40 | −0,40 |
| --- | ---: | ---: |
| 1 | +0,229 mm | −0,219 mm |
| 2 | +0,246 mm | −0,212 mm |

Z2 **có chuyển động đúng chiều ở cả hai hướng**. Đáp ứng tại điểm đo thấp hơn các góc còn lại, đặc biệt lượt +0,20 đầu. Ở bước ±0,40, đáp ứng tăng gần tỷ lệ với lệnh nhưng còn thấp so với Z3. Mốc Z2 sau các lần hồi vị trong lượt lặp trôi từ 2,591 xuống 2,491 mm; không thể gán riêng phần này cho motor vì bàn và coil đang nguội, tín hiệu LDC trôi và chưa có đồng hồ so độc lập. Không có bằng chứng đủ để đổi thứ tự motor, sửa `rotation_distance` hay tăng dòng driver.

## Đối chiếu nguyên nhân QGL

- Trong **37 cửa sổ đứng yên 2 giây**, range LDC là **0,021–0,057 mm**, trung vị **0,0415 mm**; không có lỗi mẫu/overflow. Riêng dao động này đã gấp khoảng 2–6 lần tolerance QGL live 0,010 mm. Dữ liệu 25/11 còn thấy nhịp tần số thô khoảng 14 giây khi toàn bộ motor tắt, kể cả khi thay riêng bo LDC. Vì vậy motor Z không thể là nguồn duy nhất của nhịp đo đã xác nhận.
- Log QGL gần nhất có các vòng tinh 0,012–0,028 mm, lúc cao lúc thấp đổi góc qua các vòng; nhiều điều chỉnh liên tiếp đảo dấu. Phân tích 56 chuyển tiếp QGL có đủ bốn lệnh motor cho hệ số đáp ứng cùng chiều khoảng 0,82 (so độ đổi bốn điểm sau bỏ dịch chung với lệnh); thông báo Klipper `Possibly Z motor numbering is wrong` là cảnh báo chung khi range tăng, không chứng minh đấu nhầm motor.
- Sau bài thử, cả bốn TMC2209 trả `GSTAT=00000000`, `DRV_STATUS=80190000`, không báo fault trong thanh ghi đọc khi đứng yên. Thanh ghi không loại trừ trượt đai/pulley khi có tải.

**Ưu tiên cao nhất:** đường đo LDC1612/coil/dây, nguồn hoặc I²C trên Manta, hoặc khe hở coil–bàn dao động thực. Probe dao động đủ lớn để QGL không hội tụ ngay cả khi bốn Z đáp ứng đúng chiều. **Ưu tiên cơ khí thứ hai:** cụm Z2 sau phải vì đáp ứng riêng nhỏ hơn và mốc hồi vị trôi nhiều; kiểm tra căng đai, vít khóa pulley, trục/hộp số, khớp treo gantry, giắc motor. Chỉ kết luận Z2 trượt/bỏ bước nếu đồng hồ so hoặc thước đo cơ khí độc lập gần góc sau phải tái hiện sai lệch khi kích riêng; phép Eddy hiện tại không đủ tách hai nguồn.

Không chạy lại QGL để cố đạt ngẫu nhiên hoặc nới tolerance. Phép tiếp theo có giá trị nhất là đặt đồng hồ so từ khung tới gantry tại Z2, đo đồng thời khi kích ±0,2/0,4 mm; sau đó đo đứng yên coil với mốc khoảng cách độc lập hoặc thay coil+dây bằng bộ đã biết ổn định. Lỗi MCU `Missed scheduling of next digital out event` ở các QGL nóng vẫn cần xử lý riêng trước lượt thử nóng dài.

Cuối lượt: Klipper `ready`, `print_stats=cancelled`, không pause, T0 active/detected, XYZ homed, QGL chưa áp dụng, đầu tại X174 Y168 Z10, mọi heater target 0. Không in hoặc triển khai cấu hình trong lượt này.

## Lượt lặp với bàn giữ 80°C — cùng ngày

Theo yêu cầu mới của người vận hành, đặt bàn 80°C, không gia nhiệt các extruder. Người vận hành xác nhận đang quan sát và vùng di chuyển trống. Chờ bàn ở 79,5–80,5°C liên tục 90 giây rồi chạy lại cùng quy trình. `heated-80/captures.zip` chứa log nhiệt trong thời gian chờ và sáu CSV raw LDC; `context.jsonl` ghi nhiệt trước/sau từng cửa sổ; `shutdown-context.txt` trích log lỗi MCU. Không ghi đè dữ liệu lượt đầu.

Trong sáu cửa sổ hoàn tất ở góc Z3, bàn 79,99–80,10°C, target 80°C, PWM khoảng 0,147–0,268; nhiệt cuộn tăng khoảng 54,34→55,2°C khi đầu ở Z2,5. LDC đứng yên vẫn có range **0,0332–0,0606 mm trong 2 giây**, trung vị khoảng **0,0416 mm**, 0 lỗi/overflow; giữ nhiệt bàn không loại sai số lớn hơn tolerance QGL 0,010 mm. Bước cả bốn Z +0,20 mm cho LDC +0,177 mm; riêng Z3 +0,20 mm cho khoảng +0,149 mm sau đối chiếu hai mốc hồi vị. Lệnh Z3 −0,20 mm tiếp theo cho median 2,333 mm, thấp hơn mốc hồi vị 2,485 mm khoảng 0,152 mm; chưa có mốc hồi vị sau bước âm.

Ngay sau bước âm Z3, main MCU shutdown `Missed scheduling of next digital out event`. Stats sát lỗi: bàn 80,0°C, PWM 0,147, coil khoảng 55,2°C, `mcu_awake=0.503`; CAN rx/tx/retry đều 0. Không có lệnh QGL. Power bàn về 0, nhiệt thực tế bắt đầu giảm; `target=80` còn trong status shutdown nên không coi đó là heater vẫn đang cấp điện. Script dừng trước Z2/Z1/Z và không thể gửi bước hồi vị Z3. G-code store và log ghi lệnh cuối `FORCE_MOVE STEPPER=stepper_z3 DISTANCE=-0.200`; CSV cuối xác nhận đầu đã đi xuống. **Z3 nhiều khả năng còn thấp hơn mốc đầu khoảng 0,20 mm**, dù tọa độ `toolhead.position.z=2.5` không phản ánh FORCE_MOVE. Máy để nguyên shutdown, không reset, home, QGL hay di chuyển thêm. Cần kiểm tra cơ khí/góc Z3 và phục hồi có người quan sát sau khi xử lý lỗi MCU; không tin tọa độ/homing cũ.

Sau lỗi, script thử nóng được bổ sung chốt `TEST_HOT_ACK=1` và thông báo rõ offset có thể chưa hồi vị khi Klipper ngừng hoạt động; không chạy lại khi lỗi MCU còn mở.

Kết luận cập nhật: bàn giảm nhiệt trong lượt đầu **không phải điều kiện cần** để thấy LDC dao động quá tolerance. Cuộn LDC vẫn nóng lên khi đầu được đưa gần bàn, nên lượt này chưa tách được trôi coil khỏi nhiễu điện/khe hở thật. Lỗi digital-output của main MCU tái hiện ngay ở 80°C và cắt ngang phép thử motor; ưu tiên điều tra lỗi này trước mọi lượt gia nhiệt/đo chuyển động dài tiếp theo. Ba motor còn lại chưa được lặp ở bàn 80°C.

## Tiếp tục sau restart: thử đủ bốn motor khi bàn giữ 80°C

Người vận hành tự `FIRMWARE_RESTART`, xác nhận chưa chỉnh tay Z3 và vẫn quan sát vùng chuyển động trống. Trạng thái sau restart: `ready`, XYZ chưa home, T0 detected nhưng toolchanger uninitialized, heater target 0. Trợ lý gửi lại bước riêng Z3 +0,20 mm theo bước −0,20 mm cuối trước shutdown, rồi `G28` khi heater tắt; Klipper và T0 active/detected đều ready, XYZ homed, QGL chưa applied. Do không có mốc cơ khí độc lập, đây là hồi vị theo lệnh trước/sau, không chứng minh độ cao tuyệt đối của từng góc.

Thử tắt heater suốt một chu kỳ Z2: khi target bàn được đặt 0, nhiệt rơi từ 80,12 xuống 79,06°C trong ba đoạn đo. Z2 vẫn đi và hồi vị đúng chiều (đáp ứng +0,086 mm), nhưng lượt này **không đạt điều kiện giữ nhiệt**, nên không dùng để so sánh. Dữ liệu ở `heated-80-pwm-off/`.

Đổi sang phép thử ngắn riêng từng motor. Trước mỗi góc, PID giữ bàn gần 80°C ít nhất 30 giây; trong cả ba đoạn đọc 0,7 giây và hai bước FORCE_MOVE, heater giữ target 80°C. Mỗi motor chỉ đi +0,20 mm rồi hồi vị −0,20 mm, giảm nguy cơ để góc thấp nếu MCU ngắt. Sau từng motor, tắt heater, đưa đầu về X174 Y168 Z10 và kiểm tra Klipper ready trước lượt tiếp. `heated-80-short/captures.zip` chứa 12 CSV raw LDC và bốn log nhiệt; `context.jsonl` lưu nhiệt và kết quả từng đoạn; bốn JSON riêng lưu median. Mỗi đoạn có 276 mẫu, không ghi lỗi/overflow.

| Motor / góc | Bàn trong ba đoạn | LDC trước → +0,20 → hồi vị (mm) | Đáp ứng +0,20 sau trừ trôi (mm) |
| --- | ---: | ---: | ---: |
| Z2 sau phải | 79,99–80,02°C | 2,454080 → 2,535133 → 2,448162 | **+0,084012** |
| Z1 sau trái | 80,20–80,26°C | 2,485402 → 2,587405 → 2,476501 | **+0,106454** |
| Z trước trái | 80,14–80,21°C | 2,573471 → 2,707674 → 2,567162 | **+0,137357** |
| Z3 trước phải | 80,12–80,14°C | 2,570320 → 2,711191 → 2,567162 | **+0,142450** |

Đáp ứng được tính bằng số đo tại bước dương trừ trung bình hai mốc trước/sau. Trong toàn bộ **12 đoạn đứng yên**, bàn 79,99–80,26°C, nhiệt cuộn 47,60–50,71°C qua bốn lượt; range LDC **0,01573–0,03331 mm**, trung vị **0,02510 mm**. Giữ nhiệt bàn loại được giả thuyết rằng chỉ riêng việc bàn nguội trong lượt đầu tạo sai số QGL; đường đo LDC hoặc khe hở coil–bàn vẫn dao động lớn hơn tolerance live 0,010 mm. Cuộn còn nóng lên khi đưa gần bàn nên chưa tách được hiệu ứng nhiệt cuộn khỏi nhiễu điện/cơ khí.

Z2 vẫn là góc có đáp ứng nhỏ nhất ở cả hai điều kiện nhiệt, song các điểm đo không nằm đúng trên trục motor và không có đồng hồ so để xác định chính xác hệ số truyền. Không đổi mapping motor, dòng TMC hay `rotation_distance`. Sau thử, cả bốn TMC2209 cho `GSTAT=00000000`, `DRV_STATUS=80190000`; điều này không loại được trượt đai/pulley dưới tải. Log shutdown trước đó có `queue_digital_out oid=31 ... on_ticks=7630694`; với chu kỳ PWM mặc định 0,1 s và clock MCU khoảng 520 MHz, duty suy ra ~0,147, khớp PWM bàn 0,147 ở Stats. Đây là **suy luận mạnh** rằng sự kiện output thiếu lịch thuộc đường điều khiển SSR bàn PA5; chưa xác định vì sao host/MCU không nạp kịp lệnh tiếp theo. Lượt ngắn hoàn tất không sửa được lỗi shutdown, nên không dùng nó để tuyên bố QGL nóng/in an toàn.

Cuối lượt Klipper `ready`, `standby`, T0 active/detected, XYZ homed, QGL chưa applied, X174 Y168 Z10, mọi heater target 0. Cần đồng hồ so tham chiếu khung để kiểm tra Z2, và điều tra đường LDC/coil/dây/I²C cùng lịch output của heater trước khi chạy QGL nóng dài.
