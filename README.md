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
| E | Tương tác, nhặt đồ, đạp cửa bị kẹt, lên / xuống xe |
| Chuột trái / phải | Bắn (giữ để bắn liên thanh với súng trường) / giữ để ngắm |
| F | Nhấn liên tục để gạt zombie khi bị chộp tay cắn |
| G / H | Ném lựu đạn / đổi loại lựu đạn |
| R | Nạp đạn |
| 1 2 3 4 | Rút / cất súng chính 1, súng chính 2, súng lục, dao |
| B | Bảng xây dựng. Khi đang đặt: chuột trái đặt, R xoay, chuột phải thôi |
| N | Bảng cộng đồng: xem và giao việc cho thành viên |
| T | Bật / tắt đèn pin |
| M | Mở / đóng bản đồ lớn. Chọn loại dấu rồi nhấn chuột trái để đặt, chuột phải để xóa, lăn để phóng to, kéo để xem chỗ khác. Dấu căn cứ và điểm đến chỉ hướng trên la bàn và bản đồ nhỏ |
| K | Tắt / bật tiếng |
| X | Tháo dỡ công trình đang nhìn, hoàn lại nửa vật liệu |
| C | Dời tủ, kệ, bàn, giường, két... đang nhìn, kể cả công trình đã xây: chuột trái đặt, R xoay, chuột phải thôi. Đồ bên trong đi theo; đồ nằm bên trên thì phải lấy ra trước |
| Tab | Mở / đóng túi đồ (chuột trái: dùng, mặc, tháo; chuột phải: bỏ ra) |
| F5 / F9 | Lưu / tải bản lưu mới nhất |
| F11 | Đổi giữa toàn màn hình và cửa sổ |
| Esc | Bảng tạm dừng: lưu, tải, chơi mới, thoát |

Khi lái xe: W S ga và lùi, A D bẻ lái, Space phanh, V đổi góc nhìn, E xuống xe. Vẫn bắn súng được.

Gắn phụ kiện súng: mở túi (Tab), nhấn chuột trái vào phụ kiện để gắn lên khẩu đang cầm; nhấn vào ô phụ kiện để tháo.

Khi mở rương: chuột trái chuyển cả ô giữa túi và kho, chuột phải chuyển 1 món.

## Cách chơi

Bắt đầu với một con dao trong căn hộ rộng ở tầng 4; trên bàn có balo (20 ô), áo dài tay và túi đeo chéo (4 ô). Ngoài hành lang có một cảnh sát zombie: hạ nó để lấy súng lục, hoặc trèo cửa sổ ra ban công rồi buông xuống từng tầng. Trong căn hộ còn có một két sắt khóa mã: nhập 05112012 để lấy khẩu M4A1 vô hạn đạn gắn đủ phụ kiện, bánh mì, chai nước và băng gạc dùng mãi không hết. Lục nhà, tủ, xe hỏng để tìm đồ; chốt quân sự, xác xe tăng và nửa chiếc máy bay rơi trong thành phố có súng tốt nhất nhưng zombie lính canh dày. Tháp đồng hồ và tháp phát sóng giúp định hướng.

Mỗi lần chơi là một bản đồ khác: các khu phố đổi chỗ cho nhau, tám vùng quanh thành phố đổi chỗ và xoay hướng, đồ lục, cửa kẹt và zombie cũng khác. Một nửa bản đồ là sa mạc, nửa kia là đồng bằng; biển gỗ ở mép vùng cho biết sắp vào đâu.

| Nửa sa mạc | Nửa đồng bằng |
|---|---|
| Khu quân sự: súng và giáp tốt nhất, đông zombie lính nhất | Rừng thông: súng săn, súng bắn tỉa, gỗ |
| Khu công nghiệp: vật liệu, dụng cụ; tháp làm mát là mốc nhìn từ xa | Nông trại: đồ ăn, dụng cụ, xăng; có cối gió |
| Sân bay | Ngoại ô: nhà dân, thức ăn |
| Mỏ đá: kẻ cướp chiếm giữ | Đầm lầy: xóm chài, tàu đắm |

Số bản đồ hiện lên lúc vào game. Muốn chơi lại đúng bản đồ đó: `godot --path . -- map=12345`, hoặc đặt `map_seed` của node City trong `scenes/city/city.tscn`.

Mỗi ô trang bị có nhiều món để chọn. Đồ nặng (giáp nặng, balo quân đội, mũ chống bạo động) chặn đòn hoặc chứa được nhiều hơn nhưng làm chậm bước; đồ nhẹ thì ngược lại.

Tường phá được từng mảng: vách trong nhà dùng dao (rất lâu), rìu hoặc súng; tường gạch ngoài cần rìu hoặc búa tạ. Tiếng đập gọi zombie tới, và con to (brute) cũng biết đập tường.

Trong thành phố còn có: kẻ cướp (đeo khăn đỏ) giữ tiệm súng, ngân hàng và một trại riêng; hạ họ thì lấy được vũ khí họ cầm. Xây giường và rương kho, rồi tìm 5 người sống sót (chấm xanh dương trên bản đồ) để lập căn cứ.

Ngày dài 3 phút, đêm 2 phút. Ban đêm zombie nhìn kém hơn nhưng chạy nhanh hơn, và 22 giờ có một bầy kéo tới chỗ bạn, đông dần theo ngày. Bật đèn pin thì trời tối hay sương mù không giấu được bạn nữa. Sương mù (ở nửa sa mạc là bão cát) che mắt zombie, mưa và bão át tiếng động. Radio báo tin lúc 7 giờ; cứ hai ngày một lần, 10 giờ có thùng tiếp tế thả dù, tìm cột khói đỏ hoặc chấm đỏ trên bản đồ.

Dưới 25 máu thì màn hình mờ, nhạt màu, rìa đỏ và nghe tiếng tim đập, càng ít máu càng nặng; băng bó hoặc hồi máu là hết.

Đêm và mưa bão làm bạn mất thân nhiệt. Lạnh quá thì run (thể lực hồi chậm, máu không tự hồi), cạn hẳn thì mất máu. Giữ ấm bằng áo khoác, quần dài, giày, vào trong nhà, hoặc dựng đống lửa (B, 3 gỗ) và thêm gỗ cho cháy tiếp; mưa làm lửa ngoài trời mau tàn.

Trạm buôn của The Scavengers nằm gần chỗ bạn bắt đầu (chấm cam trên bản đồ). Bán đồ lục được lấy điểm đổi rồi mua thứ mình cần; hàng mới về lúc 6 giờ sáng. Lúc 9 và 14 giờ radio giao việc nếu bạn đang rảnh, hoặc tới trạm bấm "Xin việc": tìm đồ mang về, dọn sạch một khu, hoặc cứu người bị zombie vây. Chỗ cần tới là hình thoi vàng trên bản đồ. Mỗi việc xong được điểm đổi và 1 uy tín, mỗi uy tín giảm giá 5% (tối đa 25%).

Game tự lưu lúc 6 giờ sáng, riêng với bản lưu tay bằng F5. Chết thì tải lại được bản lưu mới nhất. File lưu nằm trong thư mục `saves` của dữ liệu game (`%APPDATA%/Godot/app_userdata/`).

Từ ngày thứ 2, lúc 13 hoặc 16 giờ có thể có trực thăng địch bay tới tấn công; nấp trong nhà hoặc bắn rơi nó. Vũ khí chống tăng: AT-4 (bắn một lần), RPG-7, Javelin (giữ ngắm để khóa mục tiêu rồi mới bắn). Lựu đạn có bốn loại: nổ, hơi cay, choáng, molotov.

Khu quân sự là căn cứ có hai xe jeep lái được và ba boss do zombie điều khiển: trực thăng chiến đấu, BTR và T-90A. Đạn thường gần như không xuyên được xe tăng. Hạ được trực thăng địch hay boss nào thì một hòm kỹ thuật văng ra cạnh xác (khói xanh, chấm xanh trên bản đồ): súng bên trong đã lắp phụ kiện và đầy đạn. Hòm của xe tăng có Javelin và PKM, của BTR có RPG-7, AK-103 và SPAS-12, của trực thăng chiến đấu có Barrett M82 và hai ống AT-4, của trực thăng thường có SIG MCX và AT-4; hòm nào cũng có hộp cứu thương và thêm một phần ngẫu nhiên. Cũng ở đó có thang máy xuống Hầm trú ẩn số 3, nơi đặc công zombie canh giữ; chỉ đặc công mới rơi dao CO2, và đội trưởng thì chắc chắn có.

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
godot --headless --fixed-fps 60 --path . --script res://tests/attachment_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/opening_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/furniture_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/map_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/weather_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/warmth_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/mission_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/sound_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/zombie_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/equipment_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/building_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/zombie_types_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/community_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/city_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/wild_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/war_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/base_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/save_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/region_test.gd
godot --headless --fixed-fps 60 --path . --script res://tests/layout_test.gd
```

`region_test` chạy lâu; muốn chạy riêng hoặc song song từng vùng thì thêm tên vùng vào cuối, ví dụ `-- farm swamp`. Các tên: `forest farm airport industry quarry swamp military suburb`.

`layout_test` thử một bản đồ xáo trộn; thêm số để thử bản đồ khác, ví dụ `-- 4242`. Chia ra chạy song song: `-- 4242 links`, `-- 4242 loot`, `-- 4242 spawns`. Các test còn lại dùng bản đồ số 0, đúng như lúc dựng.

Project phải được mở trong editor ít nhất một lần trước đó, hoặc chạy `godot --headless --path . --import`.

## Tài liệu

- [docs/GDD.md](docs/GDD.md): thiết kế game
- [docs/ROADMAP.md](docs/ROADMAP.md): lộ trình và tiến độ
- [AGENTS.md](AGENTS.md): quy tắc cho AI khi sửa code
