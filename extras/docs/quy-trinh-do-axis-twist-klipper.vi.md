# Quy trình đo bù xoắn trục bằng Klipper — Voron 5 Tool

## Mục tiêu và phạm vi

`[axis_twist_compensation]` so số đo đầu dò với vị trí đầu phun chạm giấy tại **cùng điểm trên bàn**, rồi hiệu chỉnh sai lệch theo X hoặc Y của số đo probe. Nó không đo trực tiếp độ thẳng ray, độ rơ, độ căng đai hay chuyển động của từng motor Z. Nếu sai lệch lớn, kiểm tra cơ khí trước khi dùng bù phần mềm. Phép đo chỉ đủ sức quy lỗi cho trục khi kết quả lặp lại và một mốc đo độc lập loại được sai số đầu dò, giấy, nhiệt và bàn.

Nguồn Klipper: [hướng dẫn Axis Twist](https://www.klipper3d.org/Axis_Twist_Compensation.html), [tham chiếu cấu hình](https://www.klipper3d.org/Config_Reference.html#axis_twist_compensation), [lệnh G-code](https://www.klipper3d.org/G-Codes.html#axis_twist_compensation), [thử giấy](https://www.klipper3d.org/Bed_Level.html#the-paper-test), [đầu dò Eddy](https://www.klipper3d.org/Eddy_Probe.html), [kiểm tra sai lệch probe](https://www.klipper3d.org/Probe_Calibrate.html#location-bias-check).

## Cấu hình của máy này

- Đầu dò LDC1612 cố định trên shuttle, lệch `X=0, Y=+35` so với đầu phun T0. Cảnh báo của Klipper về dockable probe không áp dụng cho đầu dò cố định này; T0 vẫn phải gắp và nhận diện để thử giấy.
- Các tọa độ sau là **tọa độ đầu phun**: X tại `(30,168)`, `(174,168)`, `(318,168)` nếu ba mẫu; Y tại `(174,50)`, `(174,165)`, `(174,280)` nếu ba mẫu. Khi đo probe, Klipper tự trừ offset Y 35, nên vị trí đầu phun khi đọc probe thấp hơn Y ghi trên 35 mm. Cả đầu phun và đầu dò phải nằm trên mặt bàn ở mọi điểm.
- Section production trong `config/Printer-Setup/calibration-probe.cfg` khai báo giới hạn trên. Hệ số `z_compensations` cho X và `zy_compensations` cho Y chỉ được Klipper ghi qua `SAVE_CONFIG` vào `config/printer.cfg` **sau khi đo**. Không điền hệ số phỏng đoán.
- Lỗi main MCU `Missed scheduling of next digital out event` lúc giữ bàn nóng và đọc LDC vẫn mở. Chỉ làm phép thử nguội ở đây; không tự chạy QGL nóng, tap nóng hay gia nhiệt để tìm hệ số. QGL sau một `RESTART` chưa áp dụng không phải bằng chứng cơ khí bị lệch.

## Chuẩn bị

1. Đọc `AGENTS.md`, trạng thái live `print_stats`, `pause_resume`, `toolchanger`, `toolhead.homed_axes`, `quad_gantry_level`, `configfile` và heater target. Dừng nếu máy đang in, pause, sấy, đổi tool, Klipper không `ready`, hoặc một nguồn trạng thái không rõ. So section live với Git; sao lưu file live trước sửa. Kiểm tra log lỗi gần nhất.
2. Người vận hành xác nhận bàn và đường đi trống, giá và dây PF2 nằm ngoài hành trình, T0 nằm đúng dock hoặc gắn chắc trên shuttle, đầu phun và bàn sạch. Chuẩn bị **một** mẩu giấy thường dùng xuyên suốt. Giữ bàn và T0 ở nhiệt phòng, heater target 0. Người vận hành ở cạnh máy, sẵn sàng dừng chuyển động.
3. Nạp section tọa độ khi máy idle; `RESTART` sẽ xóa trạng thái home/QGL. Sau restart phải xác nhận Klipper `ready`, không warning, tọa độ đã nạp, rồi `G28`. Với T0 ở dock, gắp `T0` sau khi home; xác nhận active và detected đều 0. Nếu T0 đang gắn sau restart, xác nhận bằng mắt rồi `G28` để KTC khởi tạo lại.
4. Đo nền tại tâm: đưa đầu phun đến `X174 Y133 Z10` để coil ở `X174 Y168`, chạy `PROBE_ACCURACY SAMPLES=10`. Ghi từng giá trị, range, standard deviation, thời gian, nhiệt bàn/coil và heater target. Lặp tại cùng chỗ nếu có trôi. Klipper nêu ví dụ sai lệch vị trí probe trên 0,025 mm có thể làm probe không phù hợp cho bed leveling thông thường; không dùng ngưỡng này như một phép chẩn đoán trục cơ khí tự động.

## Đo X rồi Y

1. Chạy `AXIS_TWIST_COMPENSATION_CALIBRATE AXIS=X SAMPLE_COUNT=3`. Klipper tự nâng tới Z5, đọc probe, đưa đầu phun tới đúng điểm vừa đọc và mở `manual_probe`.
2. Tại **mỗi** điểm, người vận hành đặt giấy dưới đầu phun. Gửi `TESTZ Z=-1` khi còn cách xa; khi gần bàn dùng `-0.1`, `-0.05`, rồi `-0.01` mm. `TESTZ` dương nâng đầu phun; `Z=+`/`Z=-` chia đôi hai mức đã thử. Chỉ gửi `ACCEPT` khi giấy có lực cọ nhẹ và nhất quán với các điểm khác. Nếu chạm mạnh, vị trí lạ, tiếng động bất thường hoặc mất nhận diện T0, dùng `ABORT`/dừng khẩn theo tình huống. **Chỉ một người gửi lệnh Z** trong wizard.
3. Lưu từ console: probe Z tại từng điểm, Z giấy khi `ACCEPT`, các `offsets` và `mean z_offset` cuối lượt. Theo mã Klipper, offset lưu là trung bình của `(probe Z - Z giấy)` trừ đi giá trị từng điểm; nó hiệu chỉnh **kết quả probe**, không uốn ray hay di chuyển đầu phun.
4. Chạy lại X cùng tọa độ, giấy và nhiệt độ. So từng hệ số và biên độ đầu–cuối. Việc bắt đầu wizard X xóa hệ số X trong RAM trước khi lấy mẫu mới; chưa `SAVE_CONFIG` cho tới khi đã so lượt lặp và độ nhiễu probe. Nếu giữa hai lượt có `SAVE_CONFIG`, phải home lại và xác nhận lại T0 sau restart.
5. Nếu cần kiểm tra Y, chạy `AXIS_TWIST_COMPENSATION_CALIBRATE AXIS=Y SAMPLE_COUNT=3` rồi lặp tương tự. Hệ số X đang hoạt động ở `X174` cộng một hằng số vào cả ba điểm Y; phép trừ trung bình loại hằng số lý tưởng, nhưng tốt nhất ghi rõ trạng thái hệ số X và kiểm tra bằng lượt đo lặp.

## Ra quyết định và xác minh

- **Không lưu** hệ số nếu range/trôi probe cùng mức với xu hướng X/Y, các lượt lặp đảo dấu hoặc khác rõ, hoặc lực cọ giấy không lặp lại. `RESTART` sẽ bỏ hệ số mới chỉ nằm trong RAM; nếu đã `SAVE_CONFIG`, xóa riêng ba khóa hệ số của trục nghi ngờ trong block SAVE_CONFIG của `printer.cfg` sau khi sao lưu, rồi restart. Giữ tọa độ hiệu chuẩn.
- Nếu hệ số ổn định và kiểm tra cơ khí xác nhận không có lỗi rõ, `SAVE_CONFIG` ghi hệ số rồi restart. Sau restart kiểm tra hệ số live, home, xác nhận T0; xác minh lại mốc Z, QGL, mesh và lớp đầu có người quan sát trước khi coi bản in đã xác minh. Klipper bỏ qua bù axis twist đối với probe đầu phun `METHOD=tap`; không tự đổi `tap_z_offset` chỉ vì đã bật bù twist. Chỉ chỉnh Z offset nếu phép thử riêng chứng minh cần chỉnh. Không dùng riêng trạng thái `ready` để kết luận.
- Để phân biệt ray xoắn với đầu dò LDC, đo cùng lúc một mốc cơ khí độc lập (đồng hồ so/đầu dò tiếp xúc ổn định) dọc cùng đường X/Y, kiểm tra gá coil và offset X/Y, rồi so với dữ liệu probe và giấy. Nếu chỉ LDC trôi khi cơ khí đứng yên, ưu tiên xử lý đầu dò/nguồn/coil và môi trường đo; nếu sai lệch cơ khí lặp theo vị trí và cả hai dụng cụ thấy, kiểm tra ray, gá và gantry.
- Chụp trạng thái cuối: Klipper, print, T0 active/detected, XYZ home, QGL, vị trí, heater target, hệ số đang nạp. Ghi kết quả và bất định vào nhật ký tiếng Việt; đồng bộ Git với **các giá trị đã được quyết định giữ**, không triển khai toàn bộ Git đè các thay đổi live khác.
