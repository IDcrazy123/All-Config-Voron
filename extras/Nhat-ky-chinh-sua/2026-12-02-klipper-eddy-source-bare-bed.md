# Đọc mã Klipper và đo LDC1612 sau khi tháo PEI

## Klipper dùng tín hiệu Eddy như thế nào

Máy chạy Klipper host tại commit `c9559fa04ec6b11fb1a9a1610903546319fcf310`. Các file Eddy kiểm tra không có sửa đổi cục bộ. Main MCU báo firmware `2f05309d5`. Nội dung `src/sensor_ldc1612.c` giống nhau ở hai commit. Đây là các nhánh thực thi có liên quan trực tiếp.

1. LDC1612 đo tần số cộng hưởng của mạch LC. Vật dẫn gần coil làm thay đổi tần số. MCU đọc `STATUS`, `DATA0_MSB` và `DATA0_LSB` qua I²C, gửi mẫu kênh 0 cho host và chuyển số đếm cũng cho bộ kích hoạt homing. Host đổi số đếm thành Hz theo clock, bộ chia và hệ số 28 bit. Mã nguồn đặt tốc độ 400 mẫu/s và mặc định I²C 400 kHz. [Driver MCU](https://github.com/Klipper3d/klipper/blob/2f05309d5/src/sensor_ldc1612.c#L136-L176) · [Driver host](https://github.com/Klipper3d/klipper/blob/c9559fa04ec6b11fb1a9a1610903546319fcf310/klippy/extras/ldc1612.py#L76-L127)
2. `EddyCalibration.apply_calibration()` nội suy tuyến tính giữa hai điểm gần nhất trong bảng tần số–Z. Endpoint phát cột `frequency_hz` gốc cùng cột `z_mm` đã tính. Giá trị `99.9` báo ngoài bảng ở phía xa. Dữ liệu ở ngoài bảng không cung cấp khoảng cách hoặc độ lặp tính bằng mm. [Bảng quy đổi và cách xử lý ngoài dải](https://github.com/Klipper3d/klipper/blob/c9559fa04ec6b11fb1a9a1610903546319fcf310/klippy/extras/probe_eddy_current.py#L61-L99)
3. G28 Z gọi probe mặc định `EddyDescend`. Host đổi `descend_z=0,5` mm thành ngưỡng **11.786.834,953 Hz**, xấp xỉ **65.916.759 count**. Firmware so mẫu với ngưỡng `gt`. Sau khi dừng, host lấy trung bình tần số trong cửa sổ 50–150 ms sau trigger, quy đổi cao độ rồi đặt gốc Z. Cấu hình live dùng vị trí tối thiểu Z−5 và tốc độ home 8 mm/s. [EddyDescend](https://github.com/Klipper3d/klipper/blob/c9559fa04ec6b11fb1a9a1610903546319fcf310/klippy/extras/probe_eddy_current.py#L715-L770) · [Cập nhật gốc Z](https://github.com/Klipper3d/klipper/blob/c9559fa04ec6b11fb1a9a1610903546319fcf310/klippy/extras/homing.py#L251-L285)
4. QGL live dùng `METHOD=scan` ở Z2. Với thông số mặc định, mỗi điểm chờ 50 ms rồi lấy trung bình 100 ms. Cửa sổ 100 ms giữ gần như toàn bộ biên độ của sóng chu kỳ khoảng 13 s. Độ dốc đường cong quanh Z2 khoảng 73,8 kHz/mm, nên dao động ±437–525 Hz tương đương khoảng **±6–7 µm**, tức **12–14 µm đỉnh–đỉnh**, trước khi tính drift chậm. Hai góc đo lệch pha có thể vượt ngưỡng QGL 10 µm. Cảnh báo đánh số motor được sinh khi phạm vi bốn điểm đo tăng qua nhiều vòng. [Cửa sổ scan](https://github.com/Klipper3d/klipper/blob/c9559fa04ec6b11fb1a9a1610903546319fcf310/klippy/extras/probe_eddy_current.py#L921-L979) · [Điều kiện hủy retry](https://github.com/Klipper3d/klipper/blob/c9559fa04ec6b11fb1a9a1610903546319fcf310/klippy/extras/z_tilt.py#L88-L124)

## Tín hiệu bàn trần tại tâm home

Người vận hành xác nhận bàn trống, tấm PEI và giá PF2 đã tháo, đang quan sát máy. T0 gắn, heater tắt, bàn khoảng 34 °C. Giữ mốc Z từ lần home trên PEI và đo tại shuttle X174/Y168, coil X174/Y203. Đầu dừng ở từng nấc. Bản raw 60 giây tại Z2,5 và bản 6 giây ở mỗi nấc còn lại.

| Z lệnh theo mốc cũ (mm) | Raw trung vị (Hz) | Raw cao nhất (Hz) | Mẫu vượt ngưỡng G28 |
| ---: | ---: | ---: | ---: |
| 4,00 | 11.480.018 | 11.481.462 | 0 |
| 2,50 | 11.516.766 | 11.518.623 | 0 |
| 1,50 | 11.550.635 | 11.551.406 | 0 |
| 0,75 | 11.586.621 | 11.587.863 | 0 |

Ở Z0,75, mẫu cao nhất còn thiếu **198.972 Hz** so với ngưỡng home. Tại Z4 và Z2,5, tất cả mẫu nằm ngoài dải đường cong PEI và trả Z=99,9. Phép thử dừng ở bước kiểm tra tần số vì chưa đo được điểm kích hoạt với khoảng hở cơ khí an toàn. G28 Z vẫn dùng ngưỡng cũ trong khi bàn đã đổi bề mặt. Bộ đếm Klipper báo **0 lỗi mẫu, 0 overflow** trên 31.236 mẫu. Đã đưa T0 về X174 Y168 Z50. Raw và kết quả lưu cục bộ trong `extras/diagnostics/2026-12-02-bare-bed-eddy/`.

## Nguyên nhân đã thu hẹp

Tại cùng tọa độ lệnh Z2,5, trung vị giảm khoảng **83,7 kHz** sau khi tháo tấm PEI. Tuy vậy dao động raw vẫn có chu kỳ **13,56 s**, biên độ một phía **437 Hz** sau khi tách xu hướng chậm. So với phép có PEI gần nhất, chu kỳ và biên độ tương ứng là **13,41 s** và **511 Hz**. Hai phép khác nhiệt bàn và thay đổi khoảng hở đến bề mặt kim loại, nên mức giảm trung vị bao gồm cả hình học lẫn vật liệu. Thử nghiệm thermistor trước đó cũng thấy dao động tương tự khi PC5 không được cấu hình.

Thành phần ~13 s đã có trong Hz trước khi Klipper quy đổi Z. Thuật toán scan truyền sai số đó vào kết quả QGL do cửa sổ lấy mẫu ngắn. Ba lượt QGL OptoTap đạt sau vòng đổi đủ năm tool. Các phép đo này ưu tiên điều tra đường cộng hưởng và đọc LDC. Một sai lệch đã xác nhận là raw khoảng **11,5–11,8 MHz** trong khi driver đặt bộ lọc deglitch **10 MHz**, cũng là giới hạn tần số cảm biến công bố của TI. `max_sensor_hz=12 MHz` đặt bộ chia của driver và không thay đổi tần số vật lý của coil. Cần kiểm chứng riêng tần số và biên độ dạng sóng LC rồi đối chứng với coil hoạt động trong dải đặc tả để biết sai lệch dải có tạo ra chu kỳ 13 s hay không. Khe hở cơ khí thực vẫn có thể góp phần vào raw. [Cấu hình thanh ghi trong driver Klipper](https://github.com/Klipper3d/klipper/blob/c9559fa04ec6b11fb1a9a1610903546319fcf310/klippy/extras/ldc1612.py#L196-L223) · [Datasheet TI LDC1612, mục Electrical Characteristics và Input Deglitch Filter](https://www.ti.com/lit/ds/symlink/ldc1612.pdf)
