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
- Công thức chế tạo: thêm một dòng vào `Recipes.LIST` (`scripts/crafting/recipes.gd`); hình không được trùng công thức khác, kể cả khi lật ngang.
- Tầng thử nghiệm (`TestLab`, y = -26) nằm dưới hầm trú ẩn, dựng cùng `tools/build_base.gd`. Mỗi phòng một mesh và một lớp vẽ riêng để chỉ nhận đèn của phòng đó. Boss dùng mô hình trong `models/` (ghi đè `_build_look`, `_animate`, `_fall` của `Zombie`). Phòng ngập khí độc: đặt `GasField`. Sát thương không do va đập (khí, lửa) gọi `take_damage` với `is_hit = false` để không văng máu.
- AI đi săn: `Zombie` chia hướng vây trong `_join_pack()`/`_chase_point()`, lùng trong `_search()`; lớp con ghi đè `_perceive`, `_next_direction` thì phải gọi `super`. `Raider.tactic` là việc đang làm trong `COMBAT` (đánh, vòng sườn, nấp). Xe boss chỉ biết `last_seen`, chọn ngã rẽ bằng `_cost_of()`. Sửa xong chạy `ai_test`, `zombie_test`, `raider_test`, `mutant_test`, `war_test`, `base_test`.
- Mô hình súng mới, hầm và tiếng chiến tranh: `tools/make_war_meshes.gd`, `tools/build_base.gd`, `tools/make_war_sounds.gd`.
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
- Bệnh (`Illness`, dùng chung cho `SurvivalStats.illness` và `Survivor.illness`): mỗi nguyên nhân một thang (`infection`, `cold`, `gut` qua `swallow()`, `airway` qua `inhale()`, `upset` qua `irritate()`). Người chơi chỉ được thấy triệu chứng (`symptoms()`), không hiện tên bệnh thật trước khi khỏi: câu báo `worsened`, HUD, `Examination` đều chỉ tả dấu hiệu. Bệnh mới: thêm vào `causes()`, `symptoms()`, `fever()`, `Diagnosis.CAUSES` và `Examination`. Số mới cần lưu: thêm vào cuối `state`. Thuốc mới: đặt `is_antiseptic`, `is_antibiotic`, `cures_cold` hoặc `relief_seconds` trong `.tres`, thêm vào `ExamPanel.MEDICINES`. Test tắt nhiễm trùng ngẫu nhiên bằng `is_scratch_safe`. Giữ ở mức luật chơi, không ghi liều lượng thật.
- Cơ thể: mỗi mảng một module `RefCounted` trong `scripts/survival/` (`Hydration`, `BodyHeat`, `Nutrition`, `Rest`, `Immunity`), `SurvivalStats.advance()` cho chạy và nối chúng. Chỉ số mới: thêm vào `body_state` (thêm ở cuối, bản lưu cũ ngắn hơn phải tải được). Tình trạng mới: thêm một dòng vào `BodyReport.TEXTS` và `active()`, HUD, thông báo và bảng J tự hiện. Đồ ăn: đặt `salt_restore`, `protein_restore`, `vitamin_restore`.
- Món có tình trạng riêng: `FoodData`, `WaterData`, `WeaponData` ghi đè các hàm ở cuối `ItemData` (`can_stack`, `split`, `blend`, `age`, `pack_state`...). Hỏi "có phải món này không" thì dùng `is_kind()`, đừng so `==`. Tạo món để đưa vào thế giới thì gọi `make_instance()`, đừng sửa tài nguyên đã `load`. Đồ cũ đi theo giờ là do `ItemAging`; kho mới thì vào nhóm `BaseResources.STORAGE_GROUP` hoặc mở qua `Player.open_storage()`.
- Nước: chỗ lấy nước ở `WaterSource.LIST` (tọa độ theo ô gốc lúc dựng), cách xử lý ở `WaterData`. Hóa chất: đặt `hazards` trong `.tres`, luật phản ứng ở `Chemistry`; giữ ở mức luật chơi, không ghi chất hay liều lượng thật.
- `ItemData` được mọi thứ dùng tới: đừng cho nó hay `Chemistry` nhắc tới `Player` hoặc scene, sẽ thành vòng phụ thuộc.
- Giường ngủ được: gắn node `SleepSpot` tên `Interactable`. Thứ đốt nhiên liệu hay chạy theo giây mà vẫn phải trôi khi người chơi ngủ: vào nhóm `Sleep.TIME_GROUP` và viết `pass_time(seconds)`.
- Trăng máu (`BloodMoon`): giai đoạn tính thẳng từ ngày giờ (`stage_at`), không lưu riêng. Độ mạnh theo giai đoạn và danh sách đột biến ở `scripts/ai/mutation.gd`; loại đột biến mới là scene kế thừa `zombie.tscn`, script trong `scripts/ai/mutants/`, thêm một dòng vào `Mutation.LIST` (không cần vào `types`). Zombie do `ZombieSpawner` thả nằm dưới Node thường: gắn hiệu ứng vào `_world()`, đừng dùng `get_parent()`.
- Thân zombie (`ZombieBody`) là lưới có xương nướng sẵn trong `assets/characters/zombies/` từ hai mô hình trong `models/`, mọi loại chung một bộ xương và động tác. Loại mới, kể cả đột biến: thêm một dòng vào `LOOKS` trong `tools/make_zombies.gd` (tên trùng tên scene) rồi chạy lại công cụ đó. Đừng thêm hộp vào scene zombie. Động tác chỉ chạy khi `_animate()` gọi `advance()`.
- Người (kẻ cướp, người sống sót) do `CharacterLook` dựng lúc chạy bằng `MeshMerger.loft()`; `raider.tscn` có tay chân riêng vì `zombie.tscn` không còn tay chân. Sửa hình dáng xong thì chạy `look_test`.
- Tán cây, bụi: script dựng vẫn đặt hộp, `tools/leaf_rounder.gd` đổi hộp lá thành khối nhiều mặt (nhận ra bằng màu xanh và tỉ lệ cao/rộng 0.75, 0.7, 0.6). `build_city.gd` tự gọi; chạy riêng được mà không phải dựng lại thành phố.
- Hình nhà, xe và đồ đạc: sửa trong `tools/build_city.gd`, `tools/vehicle_shapes.gd`, `tools/war_shapes.gd` (xe boss), `tools/furniture_shapes.gd`, `tools/kit.gd` rồi chạy `tools/build_models.gd` (khoảng 1–2 phút). Nó chỉ ghi lại mesh, scene ba nhà nhỏ, mái nhà nhìn từ xa, xe jeep, xe boss và giường tự đóng; bản đồ, đồ lục, navmesh giữ nguyên. Đổi tường, cửa hay va chạm thì vẫn phải chạy `build_city.gd`.
- Mặt tường, mái và kính vẽ bằng `shaders/facade.gdshader`: alpha của màu đỉnh nói chất liệu (`Kit.LOOK_*`), không phải độ trong suốt. Màu mới dùng cho nhà mà không cần chất liệu thì để alpha = 1. Nhà lặp lại nhiều (chung cư) bỏ mặt khuất bằng tham số `hidden` của `add_box`; tường phá được thì không được bỏ mặt nào.
- Mô hình tạm dựng bằng `tools/make_meshes.gd`; sửa ở đó rồi chạy lại, đừng sửa file mesh bằng tay.
- Tiếng động: `call_group("zombies", "hear_noise", vị_trí, bán_kính)`.
- Trong `_input` và `_unhandled_input`, kiểm tra kiểu sự kiện trước khi đọc thuộc tính: `event is InputEventKey and event.pressed`.
- CSG chỉ dùng để dựng thử; thay bằng mesh khi làm bản đồ thật.

## Trước khi báo xong
- Chạy mọi file `tests/*_test.gd` (lệnh trong `README.md`) và báo đúng kết quả.
- Thêm kiểm tra cho hành vi mới, cập nhật `docs/ROADMAP.md`.
