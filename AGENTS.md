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
- Lớp va chạm: 1 = `world`, 2 = `player`, 3 = `item` (không chặn người chơi), 4 = `enemy`. Trong file `.tscn`, `collision_layer` là bitmask: lớp 3 ghi là `4`, lớp 4 ghi là `8`.
- Vật tương tác được: thêm node `Interactable` làm con trực tiếp của physics body, rồi nghe signal `interacted`. Không thêm trường hợp riêng vào `player.gd`.
- Vật phẩm mới: thêm file `.tres` kiểu `ItemData` trong `resources/items/`, đặt ra thế giới bằng `scenes/items/pickup.tscn`.
- Súng mới: file `.tres` kiểu `WeaponData`. Vật nhận sát thương: thêm node `Damageable` làm con trực tiếp của physics body ở lớp `world` hoặc `enemy`.
- Icon vật phẩm tự render từ `mesh`, không cần vẽ riêng.
- Bản đồ đi lại của zombie là navmesh nướng sẵn; vật cản mới phải vào group `nav_source`. Phòng mẫu: chọn node `Navigation` rồi nhấn Bake NavigationMesh. Thành phố: chạy lại `tools/build_city.gd`, mỗi ô một navmesh.
- Đồ mặc mới: `.tres` kiểu `GearData`, đặt `kind` theo `ItemData.Kind`. Đổi trang bị luôn qua `Player` để số ô túi và giáp được cập nhật.
- Công trình mới: scene có body gốc kèm `Mesh`, `Damageable`, `BuildingPiece`; file `.tres` kiểu `BuildingData` trong `resources/buildings/`; thêm vào `catalog` trong `scenes/player/builder.tscn`.
- Thành phố do `tools/build_city.gd` sinh ra. Chạy lại sẽ ghi đè mọi chỉnh tay trong `scenes/city/` và `assets/city/`; muốn đổi bố cục thì sửa script.
- Thành phố chia ô 34 m (`ChunkStreamer`), scene ở `scenes/city/chunks/`. Ô ở xa bị gỡ khỏi cây cảnh nhưng không giải phóng: đừng đọc `global_position` của node có thể nằm trong ô đã cất. Thứ phải luôn chạy thì đặt trực tiếp dưới `City`.
- Rừng (phía bắc) và nông trại (phía đông) do `tools/build_wild.gd` dựng, được `build_city.gd` gọi sau cùng; đừng chạy riêng. Mỗi ô là một chữ cái trong `FOREST` và `FARM`. Vùng mới: thêm `Rect2i` ô vào `build_city.gd`, và vách đá phải kín (`wild_test` kiểm tra).
- Khối tròn, nón, thân cây: `Kit.frustum()` trong `tools/kit.gd`.
- Tường phá được: `Kit.wall()` với `wall_kind` (`BreakableWalls.Kind`, hoặc `Kit.SOLID` nếu không cho phá). Sức phá của vũ khí: `wall_damage`, `breaks_brick`; của zombie: `wall_damage`.
- Trang trí thành phố dùng `_decor_random`, không dùng `_random`, để không làm đổi vị trí nhà cửa.
- Máy chủ đường đi nối ô ở luồng phụ theo giờ thật; test cần chờ bằng điều kiện, không đếm khung hình.
- Không đặt sẵn đồ ngoài đường trong thành phố: mọi thứ phải nằm trong chỗ lục được, dùng bảng đồ ở `resources/loot/`.
- Kẻ cướp: `scenes/raiders/raider.tscn`, đổi `weapon` để đổi súng cầm và súng rơi ra. Zombie rơi đồ: đặt `drops` và `drop_counts`.
- Leo trèo dò bằng tia trong `scripts/player/climber.gd`, bản đồ không cần đánh dấu gì. Cửa sổ phải có khe cao ít nhất 0,8 m.
- Loại zombie mới: scene kế thừa `scenes/zombies/zombie.tscn`, rồi thêm vào `types` và `weights` trong `tools/build_city.gd`.
- Mô hình tạm dựng bằng `tools/make_meshes.gd`; sửa ở đó rồi chạy lại, đừng sửa file mesh bằng tay.
- Tiếng động: `call_group("zombies", "hear_noise", vị_trí, bán_kính)`.
- Trong `_input` và `_unhandled_input`, kiểm tra kiểu sự kiện trước khi đọc thuộc tính: `event is InputEventKey and event.pressed`.
- CSG chỉ dùng để dựng thử; thay bằng mesh khi làm bản đồ thật.

## Trước khi báo xong
- Chạy mọi file `tests/*_test.gd` (lệnh trong `README.md`) và báo đúng kết quả.
- Thêm kiểm tra cho hành vi mới, cập nhật `docs/ROADMAP.md`.
