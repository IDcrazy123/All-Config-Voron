# Cấu hình Klipper

[English](README.md) · [Tổng quan](../README.vi.md)

[`printer.cfg`](printer.cfg) là điểm vào. File nạp include KTC-Easy rồi đến [đầu dò, phần cứng và macro](Printer-Setup/). Repository quản lý [cấu hình từng tool và đường dock](toolchanger/). KTC-Easy quản lý các symlink readonly. Oxplow, kiểm tra tốc độ và benchmark nhiệt là include tùy chọn.

## Triển khai

1. Cài các module Klipper cần dùng và kiểm tra link KTC-Easy. Cartographer V3 CAN dùng [plugin Cartographer](../extras/docs/cartographer-v3-can-commissioning.vi.md). Xem [hướng dẫn thích nghi máy](../extras/docs/machine-adaptation.md) để rà đủ phụ thuộc.
2. Từ gốc repo trên host máy in đang idle, chạy `VORON_DEPLOY_DRY_RUN=1 bash config/scripts/install.sh`. Xem kết quả và đối chiếu `SAVE_CONFIG` live, gồm model scan/touch và offset tool.
3. Chạy installer khi máy idle, restart dịch vụ liên quan rồi kiểm tra Klipper ready và nhận diện tool. Installer sao lưu file, giữ cấu hình mạng Moonraker và chép nguyên khối `SAVE_CONFIG` của máy vào payload tạm. Nếu máy chưa có khối này, chuẩn bị `printer.cfg` đã hiệu chuẩn và giữ riêng. Chỉ đặt `VORON_ALLOW_CALIBRATION_REPLACE=1` khi đã duyệt khối thay thế trong payload riêng. [Script cài đặt](scripts/install.sh)

Installer điền `@VORON_CAN_*@` từ CFG cục bộ. Lần cài đầu, đặt `VORON_IDENTITIES_FILE` đến file JSON riêng chứa `MAIN`, `CARTOGRAPHER` và `T0` đến `T4`, mỗi giá trị là UUID hex 12 ký tự và không trùng. Dùng file đã điền với Klipper và giữ JSON ngoài Git.

Khi máy idle, cập nhật qua mục All-Config-Voron trong Mainsail hoặc [script cập nhật từ archive](scripts/update.sh).

[Phụ thuộc khi dùng CFG lẻ](../extras/docs/sharing-cfg-files.md) · [Kiểm tra trước khi chạy máy](../extras/docs/huong-dan-he-thong-stealthchanger.md)
