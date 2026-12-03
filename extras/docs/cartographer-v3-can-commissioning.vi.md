# Chuẩn bị Cartographer V3 CAN cho Voron 5 Tool

## Phạm vi

Profile này dùng để xác nhận kết nối CAN, hiệu chuẩn scan trên PEI và kiểm tra Z home, QGL, mesh. Phần đổi tool KTC, firmware của Manta/EBB, Axiscope và dữ liệu PID/offset tool tiếp tục lấy từ cấu hình của máy. Cartographer gắn với shuttle là giả định của profile. Nếu đầu dò được gắn trên một tool tháo rời, cần xem lại luồng home G28 trước khi nạp.

Dùng plugin chính thức [cartographer3d-plugin v1.11.0](https://github.com/Cartographer3D/cartographer3d-plugin/releases/tag/v1.11.0), với `[mcu cartographer]` và `[cartographer]`. Phần mềm Cartographer cũ và các model cũ không được dùng cho profile này. Kiểm tra bo V3 dùng firmware **V2/V3 CAN** và tốc độ bus phù hợp trước khi cân nhắc cập nhật riêng bo Cartographer. [Tài liệu nhận diện phiên bản](https://docs.cartographer3d.com/cartographer-probe/which-version/)

## Dữ liệu cần có khi lắp xong

- Lắp cứng Cartographer vào shuttle. Hãng hướng dẫn tâm coil cao hơn mũi vòi khoảng 2,6–3,0 mm. Bo dùng nguồn 5 V và đường CAN H/L theo sơ đồ V3. [Hướng dẫn lắp của hãng](https://docs.cartographer3d.com/cartographer-probe/installation-and-setup/probe-installation/)
- Đo `x_offset` và `y_offset` từ mũi T0 đến tâm coil theo chiều tọa độ máy. X dương về phải, Y dương về sau. Các giá trị đã dùng cho coil LDC chỉ là mốc tham khảo.
- Khi đấu nối xong và máy bật, xác nhận Klipper idle và tất cả heater target bằng 0. Dò thiết bị mới trên `can0` bằng `~/klippy-env/bin/python ~/klipper/scripts/canbus_query.py can0`. Xác nhận UUID mới không trùng Manta hoặc EBB. Nếu không hiện UUID, kiểm tra dây, kết thúc bus và firmware của bo trước khi làm bước tiếp theo. [Hướng dẫn cấu hình CAN](https://docs.cartographer3d.com/cartographer-probe/installation-and-setup/software-configuration/klipper-setup/#finding-the-serial-or-uuid)

## Tạo bản cấu hình riêng

Chạy script với bản sao mới của cây CFG live. Dùng UUID đã xác minh và các offset có dấu đã đo. Thư mục đầu ra phải là thư mục riêng chưa tồn tại.

```bash
python3 prepare-cartographer-v3.py --source /path/to/live-config-copy \
  --output /path/to/new-private-staging-directory \
  --can-uuid "$CARTO_CAN_UUID" --x-offset "$CARTO_X_OFFSET" --y-offset "$CARTO_Y_OFFSET"
```

Script tạo `printer-cartographer-v3.cfg` và hai include mới trong `Printer-Setup/`. Nó loại phần LDC, mesh và axis twist cũ khỏi profile tạo ra, giữ các mục autosave của heater và tool, tính lại XY của bốn điểm QGL và giới hạn mesh theo tầm với với offset mới. Duyệt tọa độ in ra và xác nhận chúng nằm trên PEI. Đây là profile commissioning nên `PRINT_START` sẽ báo dừng cho đến khi chuẩn bị và xác minh bản in production riêng.

Trước khi triển khai, lưu CFG live và rà các module Cartographer/Scanner tồn dư trên host. Cài plugin theo tài liệu hãng. Đặt hai include mới vào cây config cùng tên, giữ bản gốc có thể khôi phục, rồi dùng file entry point đã chuẩn bị làm `printer.cfg`. Xác minh lựa chọn backend trong `configfile` sau restart. Bản gốc còn dùng LDC1612 nên tránh G28 Z trên bản gốc khi đầu dò đã tháo.

## Kiểm tra trên máy

1. Xác nhận Klipper `ready` và đúng MCU Cartographer V3 CAN bằng `CARTOGRAPHER_QUERY FIELD=mcu`. Khi máy đứng yên, dùng `CARTOGRAPHER_STREAM ACTION=start`, đọc `CARTOGRAPHER_QUERY FIELD=mcu` để xem mẫu mới, rồi chạy `CARTOGRAPHER_STREAM ACTION=stop` để lưu mẫu. Kiểm tra firmware nếu plugin báo lỗi phiên bản. Chỉ probe sau khi kiểm tra mount, tấm PEI, khoảng hở đầu phun, đường đi và tháo giá PF2.
2. Với T0 đã gắn và nozzle sạch, home XY bằng `G28 X Y`. Chạy `CARTOGRAPHER_SCAN_CALIBRATE MODEL=default` và dùng cữ 0,1 mm tại tâm. Khi chấp nhận phép đo, plugin tự chạy qua các cao độ để dựng model. Lưu bằng `SAVE_CONFIG` sau khi đối chiếu kết quả. [Scan calibration](https://docs.cartographer3d.com/cartographer-probe/installation-and-setup/software-configuration/scan-calibration/)
3. Có người quan sát, thử `G28` bằng scan, `PROBE_ACCURACY` ở tâm, rồi `QUAD_GANTRY_LEVEL` với T0. Kiểm tra coil vẫn nằm trong vùng PEI ở cả bốn điểm. Profile giới hạn bước chỉnh QGL tối đa 2 mm để dùng cho lần thử đầu. Sau khi QGL đạt, thử `BED_MESH_CALIBRATE METHOD=scan` và xem dữ liệu mesh.
4. Chỉ chuẩn bị touch và nối lại `PRINT_START` sau khi scan đạt. Touch cần kiểm chứng riêng trên cụm T0/shuttle vì phép đo OptoTap sau đổi tool từng thay đổi. [So sánh scan và touch](https://docs.cartographer3d.com/cartographer-probe/classic-vs-survey-touch/)

## Nhật ký 03/12/2026

Chuẩn bị profile riêng từ cấu hình đang dùng LDC1612. Lần đối chiếu này Moonraker và SSH chưa phản hồi. Cấu hình Git và bản lưu gần nhất chỉ được dùng để thử script. Chờ UUID, offset thực và đối chiếu cấu hình live trước khi kích hoạt. Cấu hình đang chạy chưa được cập nhật và phép thử LDC1612 đã tạm dừng.
