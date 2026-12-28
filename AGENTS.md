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
- Phụ kiện mới: `.tres` kiểu `AttachmentData`; súng nhận loại nào thì bật ở `accepts` và đặt `*_mount`. Đọc chỉ số súng qua hàm (`recoil()`, `capacity()`, `noise()`...), đừng đọc thẳng thuộc tính gốc.
- Chỗ lục đồ mới phải có `OpeningData` (cánh, nắp hoặc ngăn kéo); lúc đóng chỉ là một mesh. `opening_test` kiểm tra mọi scene trong `scenes/city/containers/`.
- Giờ, trời và ánh sáng do `WorldClock` đặt lúc chơi (đổi màu gốc trong `tools/build_city.gd`); sự kiện theo giờ thêm vào `WorldEvents`. Test đứng yên ở 8 giờ sáng, trời quang, vì `test_case.gd` tắt đồng hồ.
- Lưu game (`SaveGame`): vật trong ô có trạng thái đổi được thì viết `save_state()` và `load_state()`; vật ngoài ô thì thêm vào `capture()`/`restore()`. Bản lưu chỉ ghi kiểu dữ liệu thường, đồ vật ghi bằng `id`. Đừng đổi `id` hay đường dẫn node trong ô vì bản lưu cũ dựa vào đó. Test tự lưu vào `user://test_saves/`.
- Vũ khí nổ dùng `Blast`, đạn bay dùng `Rocket`, vùng khói lửa dùng `HazardZone`; lựu đạn mới là `.tres` kiểu `ThrowableData`.
- Xe địch và boss kế thừa `WarMachine` (lớp va chạm 5, bitmask 16); đồ rơi khai báo trong `loot`, nằm trong hòm `TechCrate`.
- Đồ có sẵn dời được (`Builder.lift`): món lục được dài tối đa 2,5 m, `CodeSafe` và `Furniture` (scenes/city/furniture). Dời rồi thì nó rời ô, vào nhóm `moved_furniture`, được `SaveGame` lưu riêng. Sửa căn hộ thì chạy `tools/build_home.gd`, không cần dựng lại cả thành phố. Căn cứ, hầm và boss do `MilitaryBase` đặt; hầm nằm ở y = -16, có navmesh riêng không nối với mặt đất.
- Đừng `preload` scene zombie trong script mà `City` hay `SaveGame` dùng tới (vòng lặp nạp); dùng `load()` lúc chạy.
- Mô hình xe, súng mới, hầm và tiếng chiến tranh: `tools/make_war_meshes.gd`, `tools/build_base.gd`, `tools/make_war_sounds.gd`.
- Âm thanh: sửa công thức trong `tools/make_sounds.gd` rồi chạy lại; phát bằng `Sfx.play()` (trong tai) hoặc `Sfx.play_at()` (trong thế giới). Zombie không nghe `Sfx`, vẫn phải gọi `hear_noise`.
- Vật phẩm mới: đồ thường và đạn thêm giá vào `TradePrices`; súng, đồ mặc, phụ kiện tự có giá.
- Nhiệm vụ mới: thêm vào `Missions.Kind`. Chỗ trống ngoài trời lúc chơi tìm bằng `WorldEvents.open_ground()`.
- Icon vật phẩm tự render từ `mesh`, không cần vẽ riêng.
- Bản đồ đi lại của zombie là navmesh nướng sẵn; vật cản mới phải vào group `nav_source`. Phòng mẫu: chọn node `Navigation` rồi nhấn Bake NavigationMesh. Thành phố: chạy lại `tools/build_city.gd`, mỗi ô một navmesh.
- Đồ mặc mới: `.tres` kiểu `GearData`, đặt `kind` theo `ItemData.Kind`. Đổi trang bị luôn qua `Player` để số ô túi và giáp được cập nhật.
- Công trình mới: scene có body gốc kèm `Mesh`, `Damageable`, `BuildingPiece`; file `.tres` kiểu `BuildingData` trong `resources/buildings/`; thêm vào `catalog` trong `scenes/player/builder.tscn`.
- Thành phố do `tools/build_city.gd` sinh ra. Chạy lại sẽ ghi đè mọi chỉnh tay trong `scenes/city/` và `assets/city/`; muốn đổi bố cục thì sửa script.
- Thành phố chia ô 34 m (`ChunkStreamer`), scene ở `scenes/city/chunks/`. Ô ở xa bị gỡ khỏi cây cảnh nhưng không giải phóng: đừng đọc `global_position` của node có thể nằm trong ô đã cất. Thứ phải luôn chạy thì đặt trực tiếp dưới `City`.
- Thế giới 510 x 510 m, 15 x 15 ô, chia 9 vùng 5 x 5 ô (`AREAS` trong `tools/build_city.gd`). `tools/build_wild.gd` dựng rừng và nông trại, `tools/build_outskirts.gd` dựng 6 vùng còn lại, phần chung ở `tools/region_builder.gd`; đều do `build_city.gd` gọi sau cùng, đừng chạy riêng. Mỗi ô là một chữ cái trong bố cục của vùng.
- Mỗi lần chơi một bản đồ: `WorldLayout` đổi chỗ các khu phố trong thành phố, đổi chỗ và xoay 8 vùng ngoài. Tọa độ trong `tools/` và trong test là tọa độ lúc dựng (bản đồ số 0); lúc chơi phải qua `layout.transform_of()` hoặc `map_point()`. Trong ô dùng `global_position`, đừng dùng `position` như tọa độ thế giới.
- Vì ô đổi chỗ được: không đặt gì lấn qua mép ô, đồ trên đường phố dùng `_lane()`, thứ nối hai ô (dây điện, đường vành đai, vách đá) vào `_frame`. Vách đá không được vào `nav_source`. Chữ trên biển không nói hướng.
- Bốn vùng khô (`WorldLayout.DESERT`) luôn liền nhau, dùng `_add_desert_growth()`; bốn vùng xanh (`PLAINS`) dùng `_add_flowers()`. Màu cát, cỏ trên đường thành phố do `shaders/street.gdshader` tính lúc chơi.
- Đồ trong mỗi ô ngoài thành phố nằm trong khoảng ±13 m quanh tâm; dải ngoài để đi lại và thả zombie. Chạy `region_test` và `layout_test` (vài số khác nhau) sau khi đổi bố cục.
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
