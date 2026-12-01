# LDC1612 đứng yên 60 giây tại bốn góc QGL — 29/11/2026

## Mục đích và điều kiện

Đánh giá độ ổn định số đo LDC1612 khi đầu không nhận lệnh di chuyển tại từng XY góc QGL. Theo yêu cầu người vận hành, thử cả bàn giữ 80°C bằng PID và bàn nguội với heater OFF. Người vận hành xác nhận đang quan sát máy, vùng bốn góc và đường di chuyển trống. Trợ lý không sửa CFG, chạy QGL hay kích riêng motor trong phép đo này.

Trước phép thử: Klipper `ready`, máy idle, T0 active/detected, XYZ homed, QGL chưa applied. Mỗi lượt đưa đầu qua Z10 đến góc rồi xuống Z2,5, chờ đứng yên 20 giây, ghi raw LDC khoảng 400 mẫu/giây trong 60 giây, đồng thời ghi nhiệt bàn, công suất heater và nhiệt coil khoảng 2 giây/lần, sau đó nâng về Z10. Thứ tự Z2 sau phải (X330 Y280), Z1 sau trái (X20 Y280), Z trước trái (X20 Y10), Z3 trước phải (X330 Y10). CSV gốc được nén trong `hot80/captures.zip` và `cold/captures.zip`; `summary.json` từng điều kiện là kết quả từ `analyze.py`. Tọa độ Z là số đo Eddy quy đổi theo model live; chỉ so sự biến thiên theo thời gian tại cùng một góc, không so giá trị Z tuyệt đối giữa các góc.

## Bàn giữ 80°C

Trước bốn lượt, bàn ở dải 79,5–80,5°C liên tục ít nhất 60 giây. Trong từng cửa sổ đo, bàn ở 79,96–80,06°C. Mỗi lượt có 23.988–24.024 mẫu trong khoảng 60 giây, lỗi đọc và overflow đều bằng 0. Nhiệt coil thay đổi khác nhau theo góc và thứ tự đo; bù nhiệt coil live đang tắt, nên phần trôi chậm không thể quy hoàn toàn cho LDC điện tử hoặc dịch chuyển cơ khí.

| Góc | Nhiệt bàn trong 60 s | Coil đầu→cuối | Z đầu 5 s→cuối 5 s | Z p5–p95 | Dao động sau bỏ xu hướng | Nhịp lặp / biên độ |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Z2 sau phải | 79,96–80,04°C | +0,274°C | −104,1 µm | 98,2 µm | 6,7 µm RMS | 12,76 s / 7,9 µm |
| Z1 sau trái | 79,97–80,06°C | +0,034°C | −50,9 µm | 64,9 µm | 5,7 µm RMS | 13,11 s / 6,3 µm |
| Z trước trái | 79,97–80,03°C | +0,996°C | −57,5 µm | 57,7 µm | 6,5 µm RMS | 13,47 s / 7,9 µm |
| Z3 trước phải | 79,97–80,04°C | +1,359°C | −66,7 µm | 78,6 µm | 6,8 µm RMS | 13,35 s / 7,8 µm |

Nhịp 12,76–13,47 giây có trong tần số raw LDC và sau quy đổi Z tại **cả bốn góc**; fit trên trung vị mỗi giây sau bỏ xu hướng bậc ba giải thích khoảng 63–76% phương sai còn lại. Biên độ là biên độ một phía, tương ứng khoảng 12,6–15,9 µm đỉnh–đỉnh, gần hoặc vượt tolerance QGL live 10 µm ngay cả khi bỏ trôi chậm. Nhiệt bàn ở cùng chu kỳ chỉ có biên độ fit khoảng 0,002–0,011°C và tương quan thấp; công suất heater cũng không cho cùng chu kỳ rõ ràng. Đây là phép fit thăm dò trên 60 giây, không phải nhận dạng chắc chắn nguồn dao động. Tại Z1 coil chỉ đổi +0,034°C trong 60 giây mà Z vẫn trôi −50,9 µm; một hệ số nhiệt coil tuyến tính đơn giản theo số đo nhiệt hiện tại không giải thích đủ bốn lượt.

Tần số raw trong loạt nóng là khoảng **11,588–11,605 MHz**. Báo cáo 25/11 đã đối chiếu giới hạn `f_SENSOR` 10 MHz và bộ lọc 10 MHz của Klipper hiện tại; điểm làm việc vượt dải này vẫn tồn tại và là nghi vấn chung cho mọi góc, nhưng chưa chứng minh riêng nó tạo nhịp 13 giây. Cùng báo cáo 25/11 đã thấy nhịp khoảng 14 giây khi heater và stepper OFF, kể cả sau khi thay riêng bo LDC1612 cùng loại mà giữ coil/dây. Vì vậy không quy nhịp hiện tại cho motor hoặc SSR bàn một cách đơn độc. Xem `../2026-11-25-qgl-mesh-root-cause/REPORT.vi.md`.

Nếu chia thành 30 cửa sổ không chồng nhau dài 2 giây cho mỗi góc, trung vị range Z lần lượt là 11,2 / 10,2 / 10,7 / 11,9 µm ở Z2 / Z1 / Z / Z3; phân vị 90% là 19,7 / 16,1 / 18,7 / 21,1 µm. Đây là range của mẫu raw, không đồng nhất với độ lệch QGL sau xử lý probe; nó cho thấy một cửa sổ ngắn cũng thường có biến thiên ngang tolerance 10 µm.

## Bàn nguội, heater OFF

Trong khi chờ nguội, người vận hành chạy một bản in 105°C; tiến trình chờ tự dừng khi `print_stats` rời idle. Bản in hoàn tất và tự thả T0. Không dùng log chờ bị gián đoạn làm chứng cứ bàn ổn định. Sau khi người vận hành xác nhận đã lấy sản phẩm, đường bốn góc trống và muốn tiếp tục, gắp lại T0; tool active/detected, Klipper ready, XYZ homed, heater target/power 0. Đo lại cửa sổ ổn định 180 giây: bàn khoảng 31,26–31,53°C (span 0,31°C), coil khoảng 32,18–32,28°C (span 0,11°C). `cold/captures.zip` gồm log nguội trước lúc bản in chen vào, log ổn định mới, tám CSV của bốn góc; kết quả chỉ dùng cửa sổ ổn định **sau bản in**. Cấu hình idle timeout được tạm đặt 7.200 giây để tránh tắt motor trong lúc chờ đầu, rồi trả về 1.800 giây sau bản in; không sửa CFG.

Trong bốn cửa sổ nguội, heater luôn target/power 0, bàn ở 30,63–31,25°C. Mỗi lượt có 23.988–24.000 mẫu trong khoảng 60 giây, không lỗi/overflow. Nhiệt coil đầu→cuối mỗi lượt đổi −0,073 đến −0,172°C.

| Góc | Nhiệt bàn trong 60 s | Coil đầu→cuối | Z đầu 5 s→cuối 5 s | Z p5–p95 | Dao động sau bỏ xu hướng | Nhịp lặp / biên độ |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Z2 sau phải | 31,10–31,25°C | −0,172°C | −84,0 µm | 90,2 µm | 5,7 µm RMS | 13,63 s / 6,6 µm |
| Z1 sau trái | 30,97–31,18°C | −0,163°C | −52,3 µm | 61,1 µm | 5,6 µm RMS | 12,97 s / 6,5 µm |
| Z trước trái | 30,78–31,05°C | −0,134°C | −63,1 µm | 60,7 µm | 5,4 µm RMS | 13,48 s / 6,6 µm |
| Z3 trước phải | 30,63–30,87°C | −0,073°C | −60,5 µm | 67,5 µm | 5,0 µm RMS | 13,48 s / 6,0 µm |

Trung vị range raw ở cửa sổ 2 giây lần lượt là 11,7 / 10,6 / 9,1 / 9,7 µm (Z2 / Z1 / Z / Z3), phân vị 90% là 16,2 / 16,2 / 15,6 / 14,6 µm. Nhịp trên tần số raw có biên độ 441–497 Hz; `R²` của fit Z sau bỏ xu hướng là 0,656–0,749. Tần số raw toàn loạt 11,602–11,613 MHz, vẫn vượt dải 10 MHz đã ghi trong báo cáo 25/11.

## So sánh và giới hạn kết luận

Giữ bàn 80°C **không loại bỏ** sai số: cả nóng và nguội đều có nhịp raw gần 13 giây tại cả bốn góc. Biên độ Z nguội 6,0–6,6 µm chỉ thấp hơn vừa phải so với nóng 6,3–7,9 µm. Vì heater OFF vẫn có nhịp, riêng PWM/SSR bàn không thể là điều kiện cần của nó. Tín hiệu trôi âm −52 đến −104 µm trong 60 giây ở mọi góc và cả hai điều kiện; coil đo được tăng ở đa số lượt nóng nhưng giảm ở mọi lượt nguội, nên không thể giải thích trôi bằng một hệ số tuyến tính đơn giản của nhiệt coil đang hiển thị. Đầu đứng yên trong cửa sổ, do đó lệnh motor liên tục cũng không phải điều kiện cần. Z2 có độ trôi lớn nhất trong hai loạt, nhưng luôn được đo đầu tiên và các góc có cơ học khác nhau; phép này không chứng minh lỗi riêng motor Z2.

Đây là **hai loạt không chạy liên tiếp**: giữa chúng người vận hành đã chạy một bản in 105°C, QGL/tap và thay đổi trạng thái gá T0. Do vậy mức nóng–nguội không phải một ước lượng nhân quả chính xác về riêng heater. Bằng chứng mạnh là sự tồn tại của cùng nhịp khi heater OFF, phù hợp phép thử độc lập 25/11 với stepper OFF và bo LDC1612 thay thế. Không có lỗi/overflow chỉ loại lỗi đọc được bộ đếm báo, không xác nhận tín hiệu đo chính xác. Tần số LC vượt 10 MHz là sai lệch điều kiện vận hành có bằng chứng và là ưu tiên kiểm tra; chưa chứng minh nó tạo chu kỳ 13 giây.

**Ưu tiên điều tra:** coil và dây đang dùng chung qua các lần thay bo, mạch LC/tần số vận hành và đường nguồn/I²C trên Manta; đo một mốc khe hở coil–bàn độc lập cùng lúc với raw LDC để tách dao động điện khỏi chuyển động cơ khí thật. Kiểm tra Z2 riêng bằng đồng hồ so gần góc sau phải vì bài thử motor trước cho đáp ứng nhỏ nhất, nhưng không điều chỉnh motor hoặc tolerance QGL từ dữ liệu Eddy đơn lẻ. Trợ lý không chạy thêm QGL nóng hay in lại để thử ngẫu nhiên; lỗi main MCU `Missed scheduling of next digital out event` trước đó vẫn mở. Xem `../2026-11-29-qgl-z-motor/REPORT.vi.md`.

Cuối lượt: Klipper `ready`, bản in trước đã `complete`, T0 active/detected, XYZ homed, QGL `applied=true` từ bản in chen giữa, đầu X174 Y168 Z10, heater bàn và các extruder target 0, bàn khoảng 30,6°C. Không sửa CFG hay triển khai production.

## Bổ sung: điều kiện QGL của bản ABS (105°C / T0 150°C)

Người vận hành yêu cầu thử điều kiện in ABS. Đối chiếu `PRINT_START` live và gcode store của bản ABS gần nhất: **lúc QGL**, bàn target 105°C, T0 target 150°C và `bed_fan` 50%; T0 chỉ được nâng lên nhiệt in 260°C **sau QGL và mesh**. Vì mục tiêu là QGL, thử ở 105/150°C với quạt 50%. Trước thử máy ready/idle, T0 active/detected, XYZ homed, heater OFF, đường đi đã được người vận hành xác nhận trống. Bàn/T0 ở ±0,5/±1°C quanh target liên tục 90 giây sau khi quạt bật trước góc đầu. Dữ liệu raw và nhiệt trong `abs105qgl/captures.zip`, thống kê trong `summary.json`; `shutdown-raw.log` là trích đoạn log Klipper tại lỗi.

| Góc | Thời gian/mẫu | Bàn | T0 | Coil đầu→cuối | Z đầu 5 s→cuối 5 s | Nhịp / biên độ | Trạng thái |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| Z2 sau phải | 60,0 s / 24.000 | 105,09–105,17°C | 149,76–150,95°C | +2,922°C | −56,7 µm | 13,23 s / 6,9 µm | hoàn tất, lỗi/overflow 0 |
| Z1 sau trái | 60,0 s / 24.012 | 105,00–105,11°C | 149,57–150,86°C | +2,129°C | −28,9 µm | 13,30 s / 9,0 µm | hoàn tất, lỗi/overflow 0 |
| Z trước trái | **31,9 s / 12.741** | 105,01–105,05°C | 149,53–150,72°C | +0,838°C | −51,7 µm | không suy chu kỳ chắc từ đoạn ngắn | **main MCU shutdown** |
| Z3 trước phải | — | — | — | — | — | — | **chưa đo** |

Trong hai lượt đủ 60 giây, chu kỳ gần 13 giây vẫn tồn tại khi bàn đạt 105°C; giữ nhiệt không loại lỗi tín hiệu. Cuộn nóng lên 2–3°C/60 giây khi đầu sát bàn, làm trôi chậm dễ bị nhiễu bởi lịch sử nhiệt. Không dùng số Z ở các góc để kết luận motor nào sai. Cửa sổ Z chỉ dài 31,9 giây vì phần mềm ngừng raw khi máy đổi trạng thái; không xếp ngang với lượt 60 giây.

Tại khoảng giây 32 của raw góc Z, main MCU báo **`Missed scheduling of next digital out event`** (klippy.log dòng 191522 và 191727). Stats ngay trước lỗi: bàn 105,0–105,1°C, PWM 0,297–0,349, T0 149,4–150,9°C, `mcu_awake=0.890`, `sysload=0.19–0.34`. Trích 263 Stats 1 Hz trong `abs105qgl/mcu-stats.csv` (được nén cùng `captures.zip`) cho thấy main MCU `mcu_awake=0.002` ở 38 giây trước stream, nhưng giữ 0,887–0,890 trong đoạn giữa của từng stream LDC raw 400 Hz; khi ngừng stream chỉ số trở về gần 0,002. Đây là tương quan rất mạnh giữa việc thu raw và tải main MCU, không tự chứng minh driver LDC là lỗi duy nhất; báo cáo 25/11 cũng thấy sáu trên bảy shutdown tương tự có `mcu_awake` khoảng 0,89 khi thu Eddy. Dump có `queue_digital_out oid=31 ... on_ticks=18115128`; với clock main MCU khoảng 520 MHz và chu kỳ PWM bàn live 0,1 giây, duty suy ra 0,348, khớp PWM bàn 0,349 ở Stats. Đây là **bằng chứng mạnh nhưng gián tiếp** rằng sự kiện digital out bị thiếu lịch thuộc SSR bàn PA5; chưa biết tác nhân gốc khiến hàng đợi cập nhật trễ. Lỗi này cũng từng xảy ra ở 80°C; bài thử ABS cho thấy vẫn chưa khắc phục. Không tự gia nhiệt lại hay cố đo Z3 ở 105°C.

Người vận hành tự `FIRMWARE_RESTART`, xác nhận chưa chạm/chỉnh cơ khí và đường đi trống. Sau restart Klipper ready, heater và quạt target 0, toolchanger `uninitialized`, T0 được cảm biến phát hiện, XYZ chưa home, QGL chưa applied; vị trí phần mềm về 0 và không phản ánh vị trí vật lý trước lỗi. Khi bàn xuống khoảng 80°C, đã chạy `G28` với đường trống được xác nhận; macro nâng Z trước khi home Y/X/Z, kết thúc thành công. Cuối lượt: Klipper `ready`, `print_stats=standby`, T0 active/detected, XYZ homed, QGL chưa applied, X175 Y172 Z10, bàn khoảng 79,3°C và tiếp tục nguội, toàn bộ heater target/power và quạt bàn bằng 0. Không sửa production CFG. Homing thành công không chứng minh QGL nóng an toàn hoặc lỗi MCU đã hết.
