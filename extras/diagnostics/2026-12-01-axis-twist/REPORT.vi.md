# Đo axis twist X/Y nguội bằng Klipper — 01/12/2026

## Phạm vi và trạng thái trước đo

Người vận hành yêu cầu thêm `axis_twist_compensation` và đo để kiểm tra nghi vấn trục. Đã đọc `AGENTS.md`, Git và live qua Moonraker `PRINTER_HOST:7125`. Trước sửa: `print_stats=standby`, Klipper `ready`, KTC `ready` nhưng shuttle trống, XYZ homed và QGL applied từ phiên trước, heater target 0. Live đã có section `[axis_twist_compensation]` rỗng, Git còn comment; cả hai chưa có hệ số. Probe live là LDC1612 cố định trên shuttle với X0/Y+35. Live khác Git ở `tap_z_offset` -0,05/-0,06 mm, `bed_mesh.probe_count` 15×15/55×55, QGL tolerance 0,010/0,0075 mm và các hiệu chuẩn lưu trong `printer.cfg`; không chép đè các giá trị live này.

Người vận hành xác nhận T0 đúng dock, bàn/đường chạy trống, giá PF2 đã tháo và ở cạnh máy để thử giấy. Đã sao lưu file CFG trước sửa tại `extras/backups/pre-axis-twist-20261201/`. Chỉ thêm tọa độ hiệu chuẩn X30–318 Y168 và Y50–280 X174 vào section active; **không thêm hệ số trước đo**. Live file được upload riêng, xác minh hash, `RESTART` lúc idle. Klipper nạp section, không warning. Sau đó G28 nguội và gắp T0; KTC active/detected đều 0. Không gia nhiệt hoặc chạy QGL nóng.

## Nhiễu nền LDC tại tâm

Đầu phun X174 Y133 đặt coil tại X174 Y168. `PROBE_ACCURACY SAMPLES=10` dùng phương pháp mặc định ở nhiệt phòng:

| Lượt | Min–max (mm) | Range (mm) | Std (mm) | Ghi chú |
| --- | ---: | ---: | ---: | --- |
| Trước X | 0,022271–0,060402 | 0,038131 | 0,011697 | 10 lần trong khoảng 16 s; heater off |
| Sau X, trước Y | -0,015924–0,022496 | 0,038420 | 0,011653 | G28/restart và hệ số X đã đổi giữa hai lượt |

Range tại **cùng một điểm** khoảng 38 µm lặp hai lần. Hai trung bình khác nhau không phải ước lượng thuần của drift vì giữa chúng có G28 và hệ số X mới. LDC đã có nhịp raw và trôi tại bốn góc trong báo cáo 29/11; dữ liệu hiện tại phù hợp việc probe chưa ổn định đủ cho dung sai QGL 10 µm, nhưng chưa tách điện tử với chuyển động cơ khí thật.

## Wizard giấy X/Y

Người vận hành trực tiếp gửi `TESTZ` và `ACCEPT` tại từng điểm bằng cùng phương pháp cảm nhận giấy. Trợ lý không gửi lệnh Z song song. Sau mỗi wizard, người vận hành gửi `SAVE_CONFIG`, Klipper restart; G28 được chạy lại trước lượt sau. Các hệ số là **điều chỉnh kết quả probe**, không phải lượng dịch chuyển vật lý của ray.

| Trục/lượt | Điểm 1 | Điểm 2 | Điểm 3 | Chênh điểm 3–1 |
| --- | ---: | ---: | ---: | ---: |
| X1, X30/174/318 | -0,032491 | -0,012795 | +0,045287 | +0,077778 |
| X2, X30/174/318 | -0,026572 | -0,014010 | +0,040581 | +0,067153 |
| Y1, Y50/165/280 | -0,009032 | -0,008399 | +0,017430 | +0,026462 |
| Y2, Y50/165/280 | -0,010827 | -0,008594 | +0,019420 | +0,030247 |

X2 khác X1 tối đa 0,005919 mm tại một điểm; Y2 khác Y1 tối đa 0,001990 mm. Hai trục cho xu hướng cùng chiều trong hai lượt. Vì wizard luôn đi từ đầu đến cuối theo cùng thứ tự, trôi LDC theo thời gian có thể tạo xu hướng giả lặp theo tọa độ. Giấy, mặt bàn, gá coil, offset XY probe và thay đổi gantry khi G28 cũng có thể tham gia. **Không kết luận ray X/Y hay motor Z hỏng từ số này.** Cần lượt đảo thứ tự điểm và mốc cơ khí độc lập để quy nguyên nhân.

Người vận hành đã lưu hệ số lượt hai vào live `printer.cfg`: X `-0.026572, -0.014010, 0.040581` tại X30–318; Y `-0.010827, -0.008594, 0.019420` tại Y50–280. Git chỉ đồng bộ block axis twist này, giữ các sai khác calibration live khác. Mã Klipper bỏ qua bù axis twist đối với probe kiểu nozzle `METHOD=tap`, nhưng QGL/scan/mesh mặc định dùng kết quả probe đã bù; vẫn cần thử lớp đầu trước khi coi đường in đã xác minh.

## QGL nguội do người vận hành chạy sau đo

Người vận hành tự G28 rồi chạy QGL với hệ số X/Y đã lưu, bàn và T0 heater target 0. Lượt đầu: vòng thô 0,135861 mm; vòng tinh retry 0–10 dao động 0,011122–0,021590 mm và kết thúc ở 0,018896 mm, **không đạt** tolerance live 0,010 mm. Người vận hành chọn chạy tiếp; lượt hai: vòng thô 0,012106 mm, vòng tinh 0,015096 → 0,012771 → **0,009204 mm tại retry 2**, QGL applied. Một lần thành công sau một lần hết retry không chứng minh hệ số axis twist giải quyết vấn đề QGL hoặc lỗi motor. Không có phép so đối chứng cùng trạng thái nhưng tắt bù.

## Kết luận và việc cần làm

Có sai lệch probe–đầu phun **theo vị trí** lặp lại trong hai lượt X và Y, đủ để lưu một mô hình bù thử nghiệm theo yêu cầu. Chưa phân biệt chắc xoắn cơ khí với thiên lệch probe/gá hoặc drift theo thời gian; nhiễu 38 µm tại một điểm vẫn mở. Hệ số đang hoạt động có thể làm thay đổi QGL/mesh, nên cần xác minh bằng mốc cơ khí độc lập và lớp đầu có người quan sát trước khi coi production đã đạt. Không dùng hệ số để che lỗi chính MCU `Missed scheduling of next digital out event`, lỗi LDC raw hoặc T3 pickup.

Bước chẩn đoán tiếp: (1) đo cùng các điểm bằng đồng hồ so hoặc mốc tiếp xúc độc lập; (2) đo lại probe/nozzle theo thứ tự điểm đảo chiều hoặc xen kẽ để phân biệt vị trí với trôi thời gian; (3) kiểm tra độ chắc gá coil và offset X0/Y35; (4) so probe accuracy trước/sau cùng một phiên không restart, cùng nhiệt; (5) chỉ sau khi probe ổn định mới so QGL/mesh và lớp đầu với bù bật/tắt ở điều kiện tương đương. Không tự chạy phép thử nóng khi lỗi MCU chưa xử lý.

Raw console và ảnh chụp trạng thái nằm trong `gcode-store.json`, `selected-live-config-during-y2.json`, `state-after-qgl.json`. Quy trình đầy đủ tại `extras/docs/quy-trinh-do-axis-twist-klipper.vi.md`.
