# Đối chiếu và Cập nhật qua Mainsail

Tài liệu này mô tả thực trạng máy hiện hành (cập nhật 2026-12-08): **Cartographer V3 CAN** trên shuttle + **Axiscope** đo XY + **KTC-Easy** năm tool (`T0`–`T4`).

## Nguồn sở hữu

| Nhóm | Nguồn chuẩn | Ghi chú |
| --- | --- | --- |
| Config production | `config/` trong repository | Được `config/scripts/install.sh` triển khai khi máy idle |
| KTC readonly | `~/klipper-toolchanger-easy/` | Symlink trong `toolchanger/readonly-configs/`; không sửa từ repository |
| Cartographer V3 CAN | Plugin `cartographer3d-plugin` v1.11.0 | Quản lý Z home, QGL (chấp nhận shuttle rỗng hoặc tool `T0`–`T4` khớp cảm biến), scan mesh `21×21`, touch |
| Axiscope | `~/axiscope` + `[axiscope]` trên PF2 | Đo XY bằng camera và Z tương đối sơ bộ qua `CALIBRATE_ALL_Z_OFFSETS`. Giữ giá và dây PF2 chắc chắn ngoài hành trình. |
| Generated data | `Generated-Data/`, `ShakeTune_results/` | Giữ cục bộ, không bị rsync xóa |
| Hiệu chuẩn & `SAVE_CONFIG` | `printer.cfg` live trên Pi | PID, offset T1–T4, `cartographer scan_model/touch_model default`, `axis_twist_compensation`, `z_backlash`, `bed_mesh` — phải đối chiếu live trước khi deploy |

## Kiểm tra trước Update

1. Máy đang **idle hoàn toàn** (`print_stats` không `printing`/`paused`, `_PRINT_STATE=idle`, không sấy, không benchmark, mọi heater target `0`, không đổi tool).
2. Commit đã được review và push lên `origin/main`.
3. `git status` ở checkout `/home/voron/All-Config-Voron` trên máy sạch, đồng bộ với `origin/main`.
4. Các symlink KTC readonly trong `toolchanger/readonly-configs/` tồn tại và không gãy.
5. Chạy trước `VORON_DEPLOY_DRY_RUN=1 bash config/scripts/install.sh` và đối chiếu `SAVE_CONFIG` live (installer mặc định từ chối ghi đè nếu `SAVE_CONFIG` khác).

## Update

Trong Mainsail chọn **Settings → Machine → Update Manager → All-Config-Voron → Update** (hoặc chạy `config/scripts/update.sh` khi máy idle).

Script `install.sh` thực hiện:

- từ chối chạy nếu máy đang bận, link KTC readonly hỏng, hoặc `SAVE_CONFIG` live khác chưa được duyệt;
- điền `@VORON_CAN_*@` từ CFG live hiện có (không ghi UUID thật vào Git);
- sao lưu `~/printer_data/config` vào `~/printer_data/config_backups/config-install-<timestamp>`;
- triển khai các file do repository sở hữu, giữ `moonraker.conf` live, runtime data và link KTC.

## Xác nhận sau Update

1. Restart Klipper (và Moonraker nếu có thay đổi host config) khi máy vẫn idle.
2. Kiểm tra `printer/info = ready`, `configfile.warnings = []`, `save_config_pending = false`, không có duplicate section.
3. Chạy `CALIBRATION_STATUS` và `CHECK_OFFSETS`; xác nhận `printer.cfg` `SAVE_CONFIG` live còn nguyên.
4. Kiểm tra heater/fan ở trạng thái an toàn (`target = 0`).
5. Khi bàn và đường đi trống: home có giám sát, thử `INITIALIZE_TOOLCHANGER`, kiểm tra nhận diện tool và QGL trước khi in.

*(Ghi chú lịch sử: thử nghiệm SexBolt / `[tools_calibrate]` ngày 2026-09-21 đã dừng và được lưu trong [chỉ mục lịch sử](../history/2026-12-01/README.vi.md).)*
