# Độ lặp Z với OptoTap sau hành trình Z và đổi tool

## Điều kiện và cách đo

Ngày 03/12/2026, người vận hành xác nhận PEI đã lắp, bàn trống, giá PF2 tháo, T0 gắn chắc và cả năm dock thông thoáng. Thử với heater tắt, bàn khoảng 25,5–26,0 °C. Lượt QGL LDC ngay trước khi chuyển profile dừng khi range tăng, thấp nhất 0,012111 mm với ngưỡng 0,0075 mm.

Sao lưu `printer.cfg` rồi nạp profile OptoTap tạm. Profile giữ cảm biến nhận diện KTC ở cả năm tool. Module tạm cấp riêng cực tính endstop cho PB6 của T0 và thêm lệnh nâng riêng Z2. Kiểm tra offline nạp cấu hình đến pha MCU nhưng từ điển mô phỏng không khớp phần cứng. Trên máy, xác minh bằng tay OptoTap báo kích hoạt khi ấn và mở khi nhả. KTC nhận lại T0 sau khi nhả. Sau đó home bằng OptoTap.

Mỗi vòng QGL dùng ba chạm mỗi điểm, lấy trung vị ở bốn tọa độ production. Độ cao di chuyển QGL 10 mm, ngưỡng 0,0075 mm. Số đo độc lập mỗi góc cũng là trung vị ba lần chạm. Phép đo độc lập hạ từ Z5. Sau lần vượt dung sai chạm, dùng `PROBE_ACCURACY` để giữ và ghi số đo ở mọi mẫu.

## Kết quả

| Bài thử | Đo riêng trước QGL (mm) | Các vòng QGL (mm) | Đo riêng sau QGL (mm) |
| --- | ---: | --- | ---: |
| QGL làm mốc | | 0,377598 → 0,030575 → 0,019425 → 0,010449 → **0,005425**, đạt | 0,001551 |
| 20 chu kỳ Z10 ↔ Z35 ở 25 mm/s | 0,019598 | 0,013425 → **0,006976**, đạt | 0,006575 |
| Nâng riêng motor Z2 +0,150 mm ở 0,5 mm/s | 0,074976 | 0,088402 → **0,005551**, đạt | 0,025425 |
| Hai vòng T0 → T1 → T2 → T3 → T4 → T0 | 0,035024 | 0,025425 → 0,014402 → 0,014976 → **0,024575**, hủy | **0,016402** |

- Sau 20 chu kỳ, cao độ tiếp xúc tại Z0 đổi −0,022 mm so với mốc. QGL đạt lại sau một lần chỉnh. Lượt nâng riêng Z2 làm cao độ tiếp xúc tại điểm X330 Y280 đổi −0,088769 mm. Đó là số đo trên mặt bàn tại điểm trong góc, còn lệnh +0,150 mm áp lên motor Z2 qua chính hàm chỉnh motor của QGL. QGL đạt chỉ tiêu trong vòng đo. Lần đo độc lập kế tiếp lại đọc 0,025425 mm.
- KTC xác nhận đúng tool ở cả 10 lần đổi. Trước khi QGL, sau khi T0 quay lại, trung vị bốn điểm đổi lần lượt −0,054, −0,030, −0,034 và −0,020 mm so với lượt trước đổi. Trong lần đo đầu, ba chạm ở Z2 là 0,076029, 0,090029 và 0,098029 mm. Range 0,022 mm vượt giới hạn chạm 0,020 mm nên lệnh dừng. Sau khi nhấc Z để nhả OptoTap và xác minh lại T0, `PROBE_ACCURACY` giữ đủ ba kết quả mỗi điểm. Range lặp tại Z2 trước QGL là 0,016 mm.
- Sau QGL bị hủy, đo độc lập bốn điểm còn chênh 0,016402 mm. Mười chạm tại chỗ sau đó có range 0,010 mm ở Z2 và 0,006 mm ở Z0. Riêng trung vị Z2 đổi từ 0,114051 lên 0,165051 mm giữa hai lần ghé, khi không có lệnh chỉnh riêng motor. Hai lượt dùng cùng kiểu chạm tại chỗ với số mẫu khác nhau.

## Đánh giá

Bốn motor Z có thể cân gantry và hồi sau sai lệch Z2 được tạo có chủ ý. Kết quả đo OptoTap cũng cho thấy hình học đo được thay đổi giữa các lượt, đặc biệt sau đổi tool. Hai nguồn còn cần tách là cụm T0/OptoTap trên shuttle và khe hở cơ khí giữa gantry với bàn theo hành trình. Lượt này chưa xác định một motor Z cụ thể bị trượt, cũng chưa loại trừ toàn bộ yếu tố cơ khí khỏi các lỗi QGL. Chỉ thử ở nhiệt độ phòng.

Đã đưa T0 lên Z50 tại tâm và khôi phục nguyên bản `printer.cfg` theo SHA-256. Module và profile tạm đã được gỡ khỏi máy. Klipper `ready` với LDC1612 mức 19, nhận T0, heater tắt. XYZ và QGL chưa được áp dụng sau restart. Các log QGL, mẫu từng điểm và log 10 lần đổi tool lưu cục bộ trong `extras/diagnostics/2026-12-03-opto-z-recovery/`.
