# Profile Production OrcaSlicer

Start G-code của máy luôn gửi riêng `T0_PURGE_TEMP` và `T0_MATERIAL` từ preset
filament của T0 để vệ sinh trước mỗi bản in, kể cả khi T0 không in. Preset này phải
khớp cuộn đang nạp ở T0. Các `Tn_TEMP` vẫn chỉ truyền khi tool dùng để in, nên
metadata vệ sinh không làm T0 bị prime thêm. Bản in cũ dùng tool khác và thiếu
nhiệt purge T0 sẽ dùng nhánh lau khô. Slice lại bằng preset hiện tại để purge
theo đúng nhựa đang nạp ở T0.

[English](README.md) | [Tiếng Việt](README.vi.md) | [Tổng quan dự án](../README.vi.md)

Thư mục này là bản công khai đã lọc của profile OrcaSlicer trong `%APPDATA%\OrcaSlicer\user`. ID profile, địa chỉ máy in và credential chỉ ở AppData cục bộ. Sau khi nhập preset máy, đặt lại host trong OrcaSlicer trên máy của bạn.

## Danh sách active

Machine:

- `Voron Stealthchanger.json`

Process:

- `0.20mm ABS.json`
- `0.20mm ABS no hole.json`
- `0.20mm Multicolor PetG.json`
- `0.20mm PETG.json`

Danh sách đối chiếu ngày 2026-12-12 gồm 25 preset JSON, với một máy, bốn process và hai mươi filament. Bản sao khi đồng bộ được giữ ngoài Git.

Filament:

- `ABS Tpoimns Black.json`
- `ABS Tpoimns Cyan.json`
- `ABS Tpoimns Pink.json`
- `ABS Tpoimns Purple.json`
- `ABS-Pro Tinmory Black.json`
- `PETG Bambu Basic Black.json`
- `PETG Bambu Basic White.json`
- `PETG Kabber Blue.json`
- `PETG Luminous.json`
- `PETG Noname Antums.json`
- `PETG Starber Cyan.json`
- `PETG Starber Purple.json`
- `PETG Tinmory Black.json`
- `PETG Tinmory.json`
- `PETG TPoimns Black.json`
- `PETG TPoimns Gray.json`
- `PETG TPoimns Orange.json`
- `PETG TPoimns Red.json`
- `PETG TPoimns White.json`
- `PETG TPoimns Yellow.json`

Sáu preset cũ chỉ còn trong repository đã bị loại trong đợt rà soát 2026-09-20 sau khi xác nhận không profile active nào kế thừa chúng. Byte gốc chỉ còn trong backup riêng tư trước rà soát.

## Thay đổi vừa đồng bộ

- `Voron Stealthchanger.json`: đổi Z-hop của cả năm tool sang `0,20 mm`, `Auto Lift`, `All Surfaces`; giữ `retract_restart_extra=0` và thời gian phát quạt sớm `0,5 s`.
- Bốn preset process bật nhãn object để quét adaptive. G-code thiếu nhãn chuyển sang quét toàn vùng mesh. Macro `EXCLUDE_OBJECT` từ chối thao tác exclude đa tool.
- Đợt đồng bộ 2026-12-12 thêm năm preset nhựa, cập nhật retract/wipe của ABS Tpoimns Black và các giá trị hot plate trong Bambu Basic Black/White, Kabber Blue và TPoimns Red PETG.
- Bổ sung cooling override đang active cho PETG Bambu Basic Black/White, Kabber Blue và TPoimns Red.
- Các giá trị retraction/tool-change và preset `PETG Bambu Basic White.json` từ baseline 2026-09-26 tiếp tục được giữ.
- `Voron Stealthchanger.json`: tiếp tục giữ `retract_restart_extra` của cả năm tool ở 0 và phát quạt sớm 0,5 giây.
- `PETG Kabber Blue.json`: giảm số lớp khóa quạt kế thừa từ 3 xuống 2 để lớp vật lý 3 có cooling overhang.
- `0.20mm Multicolor PetG.json`: bật xử lý small perimeter với threshold 5 mm và tốc độ 30 mm/s.
- Reslice cô lập `RoboOctopus_4Color.3mf` bằng OrcaSlicer 2.4.2 đã xác nhận toàn bộ 88 restart lớp 3 của Arm1–Arm8 dùng `E0.5` thay cho `E0.7`, đồng thời T1 có cooling 10%/90%.
- Hai alias trong `extras/Orcasilcer setting/` phản chiếu `Voron Stealthchanger.json` và `0.20mm Multicolor PetG.json`.

## Đồng bộ

Đồng bộ để review, không commit/push:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass `
  -File ".\Orca Config\Sync-OrcaProfiles.ps1"
```

Đồng bộ, commit đúng phạm vi và push bằng một lần nhấp:

```text
Orca Config\Sync-OrcaProfiles.cmd
```

Script chọn profile Orca được sửa gần nhất nếu không truyền `-ProfileId`. Nó parse JSON, từ chối tên đích trùng, xóa trường host/credential trước khi ghi Git, sao lưu bản cũ ngoài repository và ghi nhật ký không chứa đường dẫn hay ID cá nhân. G-code/log thô không được đồng bộ.

| Switch | Hành vi |
| --- | --- |
| `-ProfileId <id>` | Chọn thư mục Orca user cụ thể |
| `-SkipAnalysisAliases` | Không cập nhật hai file trong `extras/Orcasilcer setting/` |
| `-IncludeDiagnostics` | Bị từ chối vì dữ liệu thô có thể chứa thông tin riêng |
| `-Commit` | Chỉ stage đường dẫn do đồng bộ sở hữu và commit |
| `-Push` | Tự bật `-Commit`, sau đó push nhánh hiện tại |

Script cố ý không xóa JSON trong repository khi file biến mất khỏi AppData. Phải kiểm tra inheritance và reference trước khi retire preset bằng tay.

## Khôi phục vào OrcaSlicer

Đóng OrcaSlicer. Chép machine JSON vào `machine`, process JSON vào `process` và filament JSON vào `filament` dưới đúng profile ID:

```powershell
$profile = Join-Path $env:APPDATA 'OrcaSlicer\user\<profile-id>'
Copy-Item '.\Orca Config\Voron Stealthchanger.json' (Join-Path $profile 'machine')
Copy-Item '.\Orca Config\0.20mm Multicolor PetG.json' (Join-Path $profile 'process')
Copy-Item '.\Orca Config\PETG Bambu Basic Black.json' (Join-Path $profile 'filament')
```

Sau khi mở OrcaSlicer, kiểm tra printer, process, mapping năm filament, số tool, start G-code và prime tower trước khi slice job production.
