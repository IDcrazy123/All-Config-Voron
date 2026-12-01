# Hoàn tất thử bốn motor Z khi bàn giữ 80°C — 29/11/2026

Người vận hành `FIRMWARE_RESTART` sau MCU shutdown, xác nhận chưa chỉnh tay Z3 và vẫn quan sát vùng trống. Đã hồi riêng Z3 +0,20 mm theo bước âm cuối, G28 khi heater tắt thành công, rồi thử bốn motor với bàn PID giữ 80°C. Một đối chứng tắt heater trong cả lượt Z2 bị loại vì bàn giảm hơn 1°C; lượt hợp lệ dùng đoạn đọc LDC ngắn 0,7 giây, chỉ kích +0,20 mm rồi hồi vị từng motor, chờ bàn ổn định trước mỗi góc. Không chạy QGL, không sửa CFG, không reload.

Đáp ứng đo tại điểm góc sau trừ trôi trước/sau: Z2 sau phải +0,084012; Z1 sau trái +0,106454; Z trước trái +0,137357; Z3 trước phải +0,142450 mm cho lệnh motor +0,20 mm. Cả bốn hồi vị; TMC GSTAT=0. Bàn trong 12 đoạn đo 79,99–80,26°C, nhưng LDC đứng yên vẫn có range 0,01573–0,03331 mm (trung vị 0,02510 mm), lớn hơn tolerance QGL live 0,010 mm. Z2 tiếp tục yếu nhất, song cần đồng hồ so độc lập để chứng minh lỗi cơ khí; đường đo LDC/khe hở coil–bàn là nguyên nhân trực tiếp khiến QGL khó hội tụ. MCU digital-output shutdown ở lượt dài trước đó vẫn chưa được sửa.

Cuối lượt máy `ready`, `standby`, T0 active/detected, XYZ homed, QGL chưa applied, X174 Y168 Z10, mọi heater target 0. Dữ liệu raw, nhiệt, log và giới hạn suy luận: `extras/diagnostics/2026-11-29-qgl-z-motor/REPORT.vi.md`.
