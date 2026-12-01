# Lịch sử đã gộp và chỉ mục phục hồi — 01/12/2026

Tài liệu này gộp tình trạng của các backup, nhật ký, thử nghiệm, ảnh và hướng dẫn cũ đã rời khỏi checkout. Đây là **lịch sử theo thời điểm**, không phải lệnh vận hành cho máy hiện tại. Manifest đường dẫn và hash của đợt dọn cũ nằm trong bản sao lưu Git riêng tư; repository công khai bắt đầu lại từ cây file đã rà soát. File untracked của người vận hành được giữ nguyên.

## Quy mô và phân nhóm

Đợt dọn 01/12 đã gỡ 1.032 file tracked, tổng 107,81 MiB khỏi checkout: ảnh cũ 44,96 MiB; fork Axiscope-Cartographer nghỉ hưu 37,41 MiB; đồ thị ShakeTune sinh tự động 9,90 MiB; backup cũ 7,12 MiB; thí nghiệm cũ 5,52 MiB; nhật ký cũ 1,16 MiB; báo cáo theo ngày 1,30 MiB; diagnostics cũ 0,31 MiB; Oxplow 2.0.0 và guide cũ 0,14 MiB. Manifest chi tiết chỉ nằm trong backup riêng tư.

Đợt dọn 12/10/2026 đã chuyển nhiều snapshot/backup và log chưa được Git theo dõi vào kho phục hồi cục bộ. Manifest của đợt đó nằm trong bản sao lưu riêng tư. Kho cục bộ có thể chứa file không có trong Git.

## Những giai đoạn đã xảy ra

| Giai đoạn | Tình trạng đã ghi nhận | Trạng thái hiện nay |
| --- | --- | --- |
| 05–08/2026: Cartographer, ToolVision và ảnh cơ khí | Các ảnh lắp M8P, dock, đầu dò, vệ sinh đầu phun; hiệu chuẩn/cấu hình nhiều lần. Một số nhật ký khi đó dùng tọa độ và offset đã thay. | Ảnh phiên cũ và cấu hình gốc ở bản sao lưu riêng tư; không dùng tọa độ/offset cũ cho production. Giữ ảnh pinout và sơ đồ kết nối M8P trong checkout. |
| 09/2026: kTAMV/TKC và fork Axiscope-Cartographer | Nhiều vòng thử camera, bù XY/Z, cache, hủy lệnh và recovery. TKC từng thiếu import `time` khiến Klippy shutdown; nhánh thử sau sửa. Fork Axiscope-Cartographer phục vụ Cartographer đời cũ. | TKC/kTAMV và fork Cartographer đã nghỉ hưu. Axiscope hiện hành được quản lý bên ngoài repository; Klipper native LDC1612 làm Z. Không triển khai mã fork cũ. |
| 09/2026: ShakeTune và TEST_SPEED | Đồ thị T0–T4 được sinh ở `config/Generated-Data/ShakeTune`; báo cáo cũ ghi profile tham chiếu X `mzv 43,6 Hz`, Y `mzv 33,4 Hz` thời điểm đó. | Đồ thị sinh tự động rời Git; profile đang chạy phải đọc từ `config/Printer-Setup/input-shaper.cfg` và live. ShakeTune tiếp tục tự ghi vào thư mục runtime, được installer loại trừ. |
| 10/2026: hardening CFG, dryer, tool crash, runout | Đã sửa nhiều nhánh startup, tool recovery, callback dryer, sensor runout và guard `PRINT_START`; một số phép thử chỉ offline hoặc idle. Backup trước sửa và audit theo ngày đã ghi đầy đủ. | Logic active nằm trong `config/`; kiểm tra cơ khí/nhiệt vẫn theo `KNOWN_ISSUES.md`. Không lấy trạng thái “Klipper ready” trong nhật ký cũ làm chứng cứ chấp nhận cơ khí. |
| 10–11/2026: bàn nhiệt/NTC và QGL Cartographer | Từng có mẫu nhiệt nhảy phi lý; người vận hành thay cảm biến bàn 11/11. Cartographer cũ nhiều lần khó hội tụ và từng không có mẫu mesh hợp lệ. | Cảm biến bàn mới chưa chứng minh độ bền lâu dài. Cartographer đã tháo khỏi cấu hình active 21/11; những QGL/mesh cũ không là dữ liệu hiệu chuẩn LDC mới. |
| 11/2026: bảo trì tool/dock | T1 từng lỗi cảm biến nhiệt rồi thay cùng loại 13/11. Máy tạm giảm số tool, sau đó khôi phục năm tool. Dock T0–T4 được căn lại; offset Z PF2 vẫn sơ bộ. | T3 còn rít và thay đổi độ cao sau gắp; T1/T4 cũng cần lớp đầu xác nhận. Xem `KNOWN_ISSUES.md` và nhật ký 27/11 còn giữ. |
| 11/2026: chuyển LDC1612 native | Từ 21/11, coil LDC1612 trên Manta I²C3 thay Cartographer cho home Z, QGL, mesh/tap. Nhiều report đo drift và nhịp raw, đồng thời main MCU lỗi digital output khi giữ nhiệt và đo. | Bằng chứng mới 22/11–01/12 vẫn giữ trong `extras/diagnostics/` và nhật ký gần đây. Lỗi LDC/MCU vẫn mở; không tự chạy thử nóng để “xác nhận” bằng may rủi. |
| 01/12/2026: bù xoắn X/Y | Hai lượt giấy mỗi trục cho xu hướng probe–nozzle lặp, nhưng `PROBE_ACCURACY` tại một điểm có range khoảng 38 µm. | Hệ số bù đã lưu theo yêu cầu; chưa chứng minh ray/motor lỗi. Report và quy trình vẫn giữ trong checkout. |

## Cách phục hồi một file cũ

Tra đường dẫn và SHA-256 trong manifest của bản mirror Git riêng tư đã tạo trước khi viết lại lịch sử, hoặc trong kho phục hồi cục bộ. Khôi phục vào thư mục kiểm tra riêng, đối chiếu hash và cấu hình live; không đưa CFG, offset, G-code hay mã backend đã nghỉ hưu trở lại production chỉ vì có trong backup. Repository công khai không chứa lịch sử phục hồi này.

## Điều chỉnh quyền riêng tư sau khi gộp

Các backup, audit và bản đo thô từng còn trong checkout sau đợt gộp nay đã được bỏ khỏi Git index và giữ cục bộ dưới thư mục bị ignore. Chỉ các report đã che còn được theo dõi. Lịch sử `main` công khai được thay bằng một commit gốc sạch; bản sao lưu lịch sử cũ chỉ giữ cục bộ. Fork, clone và cache cũ nằm ngoài phạm vi kiểm soát của repository; xem [quy tắc công khai](../../docs/privacy-and-security.md).

## Còn giữ trong checkout

- `config/`: entrypoint, cấu hình/macro/script deploy active và profile chẩn đoán có chủ đích; `config/Generated-Data/` không còn được theo dõi.
- `Orca Config/`: preset đang dùng.
- `extras/Printables-Package/`: Oxplow 2.3.2 đang dùng; bản `legacy-v2.0.0` chỉ có trong backup riêng tư.
- `extras/docs/`: hướng dẫn vận hành/cấu hình còn dùng; báo cáo theo ngày cũ tra qua manifest và backup riêng tư.
- `extras/diagnostics/` và `extras/Nhat-ky-chinh-sua/` từ 21–22/11 trở đi: report đã che và nhật ký liên quan LDC/MCU/QGL, PF2 và axis twist.
- `extras/backups/`: chỉ README được Git theo dõi; bản phục hồi nằm cục bộ và bị ignore.

Xem `AGENTS.md` cho quy tắc hiện hành, `KNOWN_ISSUES.md` cho sự cố còn mở. Các file untracked tồn tại trước đợt này không nằm trong manifest và không bị đụng tới.
