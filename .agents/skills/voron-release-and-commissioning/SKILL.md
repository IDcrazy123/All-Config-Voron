---
name: voron-release-and-commissioning
description: Chuẩn bị phát hành Voron 5 Tool, sao lưu, kiểm thử hợp đồng, privacy, đối chiếu Git với chuẩn live, dry-run install.sh, rollback và nghiệm thu có giám sát. Dùng khi sửa repo, chuẩn bị commit/push hoặc triển khai lên máy.
---

# Phát hành và nghiệm thu Voron 5 Tool

Đọc [AGENTS.md](../../../AGENTS.md). Chọn cổng kiểm chứng theo phạm vi thay đổi. Tài liệu và thử nghiệm offline có thể hoàn tất trong khi máy in. Thao tác live cần yêu cầu của người vận hành, trạng thái thực được xác minh và kế hoạch khôi phục.

| Phạm vi | Việc cần làm |
| --- | --- |
| Tài liệu/sổ tay | Rà link, frontmatter, guard và nhận định với live/code; kiểm tra diff và privacy trước khi phát hành. |
| CFG, preset, script, test | Sao lưu, đối chiếu cấu hình live liên quan, chạy bộ test hợp đồng và rà phạm vi, privacy. |
| Deploy lên máy | Các bước trên, baseline đang nạp, idle, drift, dry-run, backup trên host, xác minh sau deploy và phương án rollback. |
| Thay đổi tác động vật lý | Nghiệm thu các bậc liên quan với người vận hành có mặt. Ghi điều kiện đạt và điều kiện dừng trước khi bắt đầu. |

## 1. Chụp nguyên trạng và khóa phạm vi

- Kiểm tra `git status --short --branch`, staged diff, revision đích và thay đổi local. Dựa trên file thực đang sửa. Sao lưu giữ nguyên cấu trúc vào `extras/backups/pre-<slug>-YYYYMMDD-HHMMSS/`, kèm README tiếng Anh ghi timestamp, nguồn, danh sách file và mục đích. Xác nhận `git check-ignore` cho nơi lưu riêng.
- Với chuẩn hóa repo từ máy, lấy file đang nạp/file live theo [sổ tay chẩn đoán](../voron-live-diagnostics/SKILL.md), lấy phần ứng viên theo owner. Khử CAN UUID về đúng placeholder, giữ mẫu Moonraker loopback và preset Orca không có host. Giá trị live có thể là lựa chọn đã ổn định hoặc cấu hình riêng của đúng máy. Ghi quyết định từng mục trước khi tạo payload công khai.
- Trước khi ghi live, có backup nguyên trạng cho file sắp chạm, phần sinh tự động và runtime nếu đổi bản vá. Dùng bản trên host để rollback và giữ capture offline đã kiểm tra theo nhu cầu. Chỉ lưu raw ngoài Git.

## 2. Kiểm chứng offline và quyền riêng tư

Từ gốc repo, dùng Python có Jinja2 theo yêu cầu runner. Kiểm tra kết quả `unittest`, exit code, số pass/skip và lý do skip. Ca skip ảnh hưởng đúng nhánh sửa cần chạy trong môi trường hỗ trợ trước khi kết luận đạt nhánh đó.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File extras/tests/Test-ProductionCfg.ps1
```

Trên Windows, tham số `-Bash <đường-dẫn-Git-Bash>` bật test Bash của installer trên fixture cục bộ. PTY thật vẫn cần Linux/POSIX. Các test patch cấu trúc cũng có ca cần baseline `gcode.py` cục bộ. Test fixture kiểm tra một số điều kiện installer và canary, còn hành vi thực phụ thuộc host.

Kiểm tra đầu ra fixture, diff và `git diff --check`. Stage chính xác file đã rà hoặc dùng index tạm nếu cần giữ index đang có. Chạy privacy trên index đã chứa **nội dung định phát hành**, vì script đọc blob Git, không đọc bản working tree.

```powershell
python extras/tests/check_public_privacy.py
git diff --cached --check
git diff --cached --stat
```

Script quét mẫu dữ liệu riêng thông dụng. Rà thủ công nội dung mới, nhất là debug dump, ảnh, preset và bản ghi log mà regex không phủ. `git add -A` có thể đưa cả log, backup và thử nghiệm vào phát hành khi worktree bẩn.

## 3. Chuẩn bị và chạy deploy có xác nhận

1. Từ Moonraker đúng máy xác minh Klipper `ready`, `print_stats` không print/pause, `pause_resume.is_paused=false`, `idle_timeout` không `Printing`, KTC không đổi hoặc init tool, `_PRINT_STATE=idle`, dryer và benchmark không chạy. Xem cờ recovery, heater target, tác vụ hiệu chuẩn và trạng thái tại máy. Thiếu object bắt buộc hoặc trạng thái chưa rõ thì giữ thao tác ở mức chỉ đọc. Sau chờ lâu hoặc thay đổi trạng thái, kiểm tra lại ngay trước ghi.
2. Đối chiếu payload đích với chuẩn live và xử lý sai lệch vận hành trước deploy. Với payload Git, installer lấy nguyên khối `SAVE_CONFIG` của `printer.cfg` tại đích và ghép trong staging riêng. Nếu thiếu khối, chuẩn bị file hiệu chuẩn riêng trước khi triển khai. Khi dùng payload riêng có sẵn khối và muốn thay calibration, duyệt từng mục trước khi dùng `VORON_ALLOW_CALIBRATION_REPLACE=1`.
3. Chốt commit/archive thật sẽ triển khai. Trên host đích phù hợp Bash/Linux, kiểm tra `python3`, `rsync`, `patch`, đường dẫn tuyệt đối của config/backup, Moonraker đúng máy và override cần thiết. `update.sh` mặc định tải `main` bằng archive. Dùng checkout/archive đã rà nếu cần tái lập đúng revision.
4. Từ gốc payload trên host đích chạy:

   ```bash
   VORON_DEPLOY_DRY_RUN=1 bash config/scripts/install.sh
   ```

   Installer kiểm trạng thái, drift, sáu symlink KTC readonly, runtime `tool_crash.py` và khả năng áp patch. Nó render CAN identities vào staging riêng từ cấu hình live hoặc `VORON_IDENTITIES_FILE`, rồi cho `rsync` itemize ở dry-run. Dry-run có staging tạm, giữ nguyên config đích, backup và runtime. Rà từng file sẽ cập nhật và nhu cầu backup. Live `moonraker.conf` cùng dữ liệu riêng được loại khỏi payload.
5. Khi đã được người vận hành xác nhận và máy vẫn idle, chạy chế độ thật theo phương án đã duyệt. Ghi revision, danh sách file và đường dẫn backup do script báo. Với upload có phạm vi chỉ một file, kiểm tra cùng cổng trạng thái, sao lưu, đối chiếu hash và nêu rõ phần kiểm tra khác với installer đầy đủ.
6. Đối chiếu hash hoặc nội dung đã chuẩn hóa trên đích. Sau restart cần thiết, xác minh Klipper `ready`, warning, `save_config_pending`, định nghĩa đang nạp, phiên/patch liên quan và trạng thái tool. Installer chỉ chép/patch, restart là bước riêng có kiểm soát.

### Nếu thất bại giữa các bước

Giữ log và backup đã tạo. Kiểm tra bước nào đã ghi config, bước nào đã sửa runtime và restart đã xảy ra chưa. Đối chiếu file đích trước khi retry. Khi cần rollback, phục hồi các file bị tác động và runtime tương ứng từ đúng snapshot đã duyệt. Giữ quyền sở hữu symlink KTC, Moonraker network/auth và calibration, tránh đồng bộ xóa file đích. Sau rollback, xác nhận đường include và trạng thái đang nạp từ đầu.

## 4. Nhật ký và Git

Ghi nhật ký tiếng Việt tại `extras/Nhat-ky-chinh-sua/YYYY-MM-DD-<slug>.md` khi thay đổi hành vi hoặc quyết định vận hành. Gồm triệu chứng/mục tiêu, bằng chứng cùng phiên, thay đổi cũ → mới, kết quả test và skip, live drift, rollback và các bậc nghiệm thu còn mở. Chỉ biên tập dữ liệu đã khử thông tin riêng. Cập nhật `KNOWN_ISSUES.md` khi có trạng thái mở mới, đổi điều kiện tái hiện hoặc có bằng chứng đóng.

Chọn file theo phạm vi, đọc staged diff, kiểm tra status và dùng commit message tiếng Anh. Push khi phát hành/đồng bộ remote đã được yêu cầu, kiểm tra đúng branch và remote, và xác minh kết quả. Các con trỏ ở workspace cha có thể nằm ngoài Git của repo con, báo nơi đã cập nhật riêng.

## 5. Nghiệm thu có giám sát

Áp dụng các bậc liên quan theo thứ tự tăng rủi ro. Xác nhận với người vận hành cách dừng chuyển động hoặc ngắt nguồn trước khi có nhiệt/motion. Mọi bước tiếp theo phụ thuộc bậc trước đạt.

| Bậc | Phép kiểm và điều kiện đạt | Dừng nếu |
| --- | --- | --- |
| 0. Tĩnh | Config/runtime đúng revision, `ready`, log và warning rõ, calibration/model/offset hiện diện theo mục đích. | Phát hiện drift chưa duyệt, thiếu model, sai version/link, thiếu công tắc bảo vệ. |
| 1. Tín hiệu | Kiểm tra nút/cảm biến ở hai trạng thái với thao tác có giám sát. Xác minh tool detect, filament, NTC nguội và hướng quạt theo thiết kế. | Logic đảo, tín hiệu không lặp, MCU hoặc dây chập chờn, nhiệt độ sai khi nguội. |
| 2. Chuyển động | Xác nhận vùng chạy trống, gồm khoảng hở của gá và dây PF2, rồi home theo quy trình. Kiểm tra chậm từng chặng, seating đúng tool và độ lặp. QGL đạt tolerance trên bố trí đã chọn. | Sai hướng, dừng bất thường, mất home/tool, hụt khoảng hở, QGL lệch lặp cùng góc. |
| 3. Nhiệt và extrusion | Tăng nhiệt theo quy trình, xác minh track target, quạt và heater đáp ứng đúng. Purge/prime tại trạm đã rà khi đạt `min_extrude_temp`. Mốc 150 °C của touch/standby chỉ dùng đúng mục đích. | Temp tăng sau tắt, verify lỗi, quạt hỏng, thermal runaway, purge vướng cơ khí. |
| 4. Lớp đầu hoặc in thử | Dùng G-code và vật liệu phù hợp. Xác minh mesh đúng nhánh (adaptive/toàn vùng), prime liên tục, giữ đúng tool, lớp đầu đều và END/CANCEL an toàn. Oxplow hoặc test lớp đầu dùng để chốt offset Z từng tool. | Mất tool, va chạm, thiếu nhựa, layer bất thường, heat hoặc chuyển động ngoài dự kiến. |

Ghi ngày, revision runtime, tool, điều kiện nhiệt, kết quả pass/abort và mục còn thiếu. Kịch bản đã viết và test offline là bằng chứng riêng với việc máy đã thực hiện kịch bản.
