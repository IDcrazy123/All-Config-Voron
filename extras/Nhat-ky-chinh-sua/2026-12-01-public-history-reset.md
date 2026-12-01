# Làm sạch lịch sử công khai — 01/12/2026

## Mục tiêu

Loại CAN ID, địa chỉ máy/mạng, đường dẫn profile cá nhân, liên kết chia sẻ và bản sao cấu hình/log thô khỏi lịch sử có thể duyệt từ nhánh `main` công khai. Giữ khả năng phục hồi riêng tư trước khi thay lịch sử.

## Thực hiện

- Sao lưu mirror Git đầy đủ tại kho cục bộ ngoài repository, kiểm tra `git fsck` và đối chiếu HEAD trước khi sửa. File untracked của checkout gốc được giữ nguyên.
- Giữ cây file đã che ở commit công khai gần nhất, cập nhật tài liệu phục hồi để chỉ đến backup riêng tư, bỏ script cleanup cũ phụ thuộc commit trước khi viết lại lịch sử.
- Tạo commit gốc mới từ cây file đã rà soát. Nhánh `main` công khai không còn nối với commit cũ; mirror riêng tư vẫn giữ toàn bộ lịch sử để phục hồi có kiểm soát.
- Không sửa, triển khai hoặc restart cấu hình production trong quá trình máy đang in.

## Kiểm tra và giới hạn

- Chạy bộ quét quyền riêng tư trên toàn bộ file tracked, test renderer CAN, installer preflight và kiểm tra cú pháp shell/PowerShell trước khi push.
- Xác minh `main` trên remote trỏ đến commit gốc mới sau khi push. Các clone, fork, pull request ref và cache cũ có thể vẫn giữ object cũ; không merge hoặc push lại nhánh lịch sử cũ.
- Checkout của máy in và các clone khác cần tạo lại hoặc reset có kiểm soát khi máy idle, trước lần cập nhật sau. Moonraker live và hiệu chuẩn Klipper không bị thay đổi bởi thao tác GitHub này.
