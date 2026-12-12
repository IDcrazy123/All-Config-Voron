# 2026-12-12 — Quy trình kỹ sư AI Agent theo chuẩn live

## Bối cảnh và bằng chứng

Người vận hành xác nhận cấu hình trên máy đã được hiệu chỉnh và là chuẩn vận hành. Đã đối chiếu chỉ đọc bằng Moonraker trong khi máy đang in. Klipper báo `ready`, KTC `ready`, `_PRINT_STATE=printing`, recovery bằng 0 và `save_config_pending=false`.

So 16 file cấu hình với `cdeea40` trên `origin/main`, sau khi chuẩn hóa xuống dòng và ánh xạ UUID sang placeholder. 14 file khớp, gồm `PRINT_START`, đường lau T0, prime, dryer, tool-crash, cấu hình probe, phần cứng và T1–T4. Thân `printer.cfg` khớp. Hai file có phần khác biệt:

- Live đang dùng `^EBB0:PB8` ở cảm biến hết nhựa T0, cả trong runtime lẫn file live. Git ghi `^EBB0:PB9`.
- `SAVE_CONFIG` live khác ở model scan/touch, backlash Cartographer, axis twist, offset tool và mesh đã lưu. Runtime có hai model Cartographer và axis twist. Các giá trị riêng của máy được giữ tại máy.

Runtime `PRINT_START` đã nạp cả nhánh scan adaptive với object và scan toàn vùng khi thiếu object. Baseline live có vùng mesh từ `(20,45)` tới `(320,325)`, lưới 21×21, tốc độ 200 mm/s và QGL tolerance 0,0075 mm.

## Thay đổi quy trình

- Rút `AGENTS.md` thành chuẩn lõi, định tuyến bốn sổ tay phần cứng, macro, chẩn đoán và phát hành. Sổ tay phát hành phân phạm vi tài liệu, offline, deploy và nghiệm thu. Sổ tay chẩn đoán tách cấu hình đang nạp, file sẽ được nạp ở lần restart kế tiếp và payload Git.
- Đồng bộ các con trỏ ở workspace cha và `.cursorrules` của repo. Lịch sử ở `.agents/` của workspace cha được lưu tại chỗ.
- Cài Superpowers cho Codex từ marketplace và ánh xạ các skill phương pháp vào đúng phạm vi. Đồng bộ mô tả mesh trong README và hướng dẫn vận hành song ngữ với macro live.

## Kiểm chứng offline

- `Test-ProductionCfg.ps1` có Git Bash chạy 77 ca, 0 lỗi và 8 skip. Skip gồm các assertion lịch sử đã có ca thay thế, test cần baseline Klipper cục bộ và test cần PTY Linux/POSIX.
- Thay đổi trong phiên này thuộc tài liệu, sổ tay và hướng dẫn. Chẩn đoán live dùng GET, không thực hiện deploy hoặc nghiệm thu vật lý.

## Mục còn mở

`KNOWN_ISSUES.md` ghi drift của T0 và calibration để không làm mất chuẩn live khi phát hành. Đường mesh toàn bàn đã được nạp và có test offline. Việc quan sát bài hiệu chuẩn Orca không có object chạy hết mesh và prime vẫn cần người vận hành xác nhận.
