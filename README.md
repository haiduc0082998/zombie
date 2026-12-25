# After the Fall (tên tạm)

Game sinh tồn zombie góc nhìn thứ nhất, 3D low-poly, làm bằng Godot 4.8 (GDScript). Singleplayer trước, multiplayer sau.

## Chạy game

Mở `project.godot` bằng Godot 4.8 rồi nhấn F5.

| Phím | Hành động |
|---|---|
| W A S D | Di chuyển |
| Shift | Chạy (tốn thể lực). Chạy lấy đà húc vào cửa bị kẹt để mở |
| Space | Nhảy; đứng sát tường thấp, mái nhà hay cửa sổ thì leo qua |
| Chuột | Nhìn |
| E | Tương tác, nhặt đồ, đạp cửa bị kẹt |
| Chuột trái / phải | Bắn (giữ để bắn liên thanh với súng trường) / giữ để ngắm |
| F | Nhấn liên tục để gạt zombie khi bị chộp tay cắn |
| R | Nạp đạn |
| 1 2 3 4 | Rút / cất súng chính 1, súng chính 2, súng lục, dao |
| B | Bảng xây dựng. Khi đang đặt: chuột trái đặt, R xoay, chuột phải thôi |
| N | Bảng cộng đồng: xem và giao việc cho thành viên |
| X | Tháo dỡ công trình đang nhìn, hoàn lại nửa vật liệu |
| Tab | Mở / đóng túi đồ (chuột trái: dùng, mặc, tháo; chuột phải: bỏ ra) |
| Esc / click chuột | Thả / bắt lại con trỏ |

Khi mở rương: chuột trái chuyển cả ô giữa túi và kho, chuột phải chuyển 1 món.

## Cách chơi

Bắt đầu với một con dao trong căn hộ rộng ở tầng 4; trên bàn có balo (20 ô), áo dài tay và túi đeo chéo (4 ô). Ngoài hành lang có một cảnh sát zombie: hạ nó để lấy súng lục, hoặc trèo cửa sổ ra ban công rồi buông xuống từng tầng. Lục nhà, tủ, xe hỏng để tìm đồ; thùng quân sự ở góc tây nam, xác xe tăng và nửa chiếc máy bay rơi có súng tốt nhất nhưng zombie lính canh dày. Tháp đồng hồ (giữa thành phố) và tháp phát sóng (đông nam) giúp định hướng.

Hết đường phố phía bắc là rừng thông: chòi canh và nhà thợ săn có súng săn, súng bắn tỉa; xưởng cưa có nhiều gỗ. Phía đông là nông trại: nhiều đồ ăn, dụng cụ, xăng; cối gió nhìn thấy từ xa.

Tường phá được từng mảng: vách trong nhà dùng dao (rất lâu), rìu hoặc súng; tường gạch ngoài cần rìu hoặc búa tạ. Tiếng đập gọi zombie tới, và con to (brute) cũng biết đập tường.

Trong thành phố còn có: kẻ cướp (đeo khăn đỏ) giữ tiệm súng, ngân hàng và một trại ở phía nam; hạ họ thì lấy được vũ khí họ cầm. Xây giường và rương kho, rồi tìm 5 người sống sót (chấm xanh dương trên bản đồ) để lập căn cứ.

Muốn thử nhanh từng hệ thống: mở `scenes/world/test_room.tscn` và nhấn F6.

## Chạy test

```
godot --headless --fixed-fps 60 --path . --script res://tests/smoke_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/survival_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/door_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/melee_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/grapple_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/climb_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/raider_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/wall_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/chunk_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/weapon_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/zombie_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/equipment_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/building_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/zombie_types_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/community_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/city_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/wild_test.gd
```

Project phải được mở trong editor ít nhất một lần trước đó, hoặc chạy `godot --headless --path . --import`.

## Tài liệu

- [docs/GDD.md](docs/GDD.md): thiết kế game
- [docs/ROADMAP.md](docs/ROADMAP.md): lộ trình và tiến độ
- [AGENTS.md](AGENTS.md): quy tắc cho AI khi sửa code
