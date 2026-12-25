# Quy tắc cho AI làm việc trong repo này

## Phạm vi
- Chỉ làm giai đoạn đang mở trong `docs/ROADMAP.md`. Không tạo trước thư mục, file hay hệ thống cho giai đoạn sau.
- Không xóa hoặc thay đổi hệ thống đã hoàn thành nếu người dùng chưa duyệt.
- Thay đổi lớn về kiến trúc hoặc thiết kế: đề xuất trước, chờ duyệt.

## Kỹ thuật
- Godot 4.8, GDScript có khai báo kiểu, Jolt Physics.
- Renderer Compatibility. Máy phát triển có khoảng 8 GB RAM và card đồ họa tích hợp: low-poly, ít đèn động, không hậu kỳ nặng.
- Scene ở `scenes/`, script ở `scripts/`, chia theo hệ thống.
- Tên trong code bằng tiếng Anh; chú thích và chữ trên giao diện bằng tiếng Việt.
- Lớp va chạm: 1 = `world`, 2 = `player`, 3 = `item` (không chặn người chơi).
- Vật tương tác được: thêm node `Interactable` làm con trực tiếp của physics body, rồi nghe signal `interacted`. Không thêm trường hợp riêng vào `player.gd`.
- Vật phẩm mới: thêm file `.tres` kiểu `ItemData` trong `resources/items/`, đặt ra thế giới bằng `scenes/items/pickup.tscn`.
- Súng mới: file `.tres` kiểu `WeaponData`. Vật nhận sát thương: thêm node `Damageable` làm con trực tiếp của physics body ở lớp `world`.
- Icon vật phẩm tự render từ `mesh`, không cần vẽ riêng.
- CSG chỉ dùng để dựng thử; thay bằng mesh khi làm bản đồ thật.

## Trước khi báo xong
- Chạy mọi file `tests/*_test.gd` (lệnh trong `README.md`) và báo đúng kết quả.
- Thêm kiểm tra cho hành vi mới, cập nhật `docs/ROADMAP.md`.
