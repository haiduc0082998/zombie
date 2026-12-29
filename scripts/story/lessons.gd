class_name Lessons
extends RefCounted
## Các bài Maya dạy, theo thứ tự, và lời dặn để đọc lại (hỏi cô ấy bằng E, sau này nằm trong sổ tay L).
## Bài mới: thêm một dòng vào LIST và một nhánh vào is_done().

## [mã, lời Maya nói, việc cần làm hiện trên màn hình]
const LIST: Array[Array] = [
	[&"hello", "Bạn tỉnh rồi! Mình là Maya. Ngoài kia toàn zombie, nhưng cứ theo mình, mình chỉ cho cách sống sót.", "Lại gần Maya, nhấn E để nói chuyện"],
	[&"pack", "Trên bàn cạnh két sắt có balo. Lấy đi, tay không thì chẳng mang được gì đâu.", "Nhặt balo trên bàn (E), rồi mở túi (Tab) và nhấn vào balo để đeo"],
	[&"knife", "Bạn có sẵn con dao. Cầm lên, lát nữa cần tới nó.", "Rút dao: phím 4"],
	[&"police", "Ngoài hành lang có một cảnh sát đã hóa zombie. Bạn mở cửa rồi nhắm vào đầu, mình bắn yểm trợ phía sau.", "Cùng Maya hạ zombie cảnh sát ngoài hành lang (chuột trái: đánh)"],
	[&"pistol", "Giỏi lắm! Anh ta còn khẩu súng lục và ít đạn. Bạn giữ lấy. Nhớ là súng nổ thì cả phố nghe thấy.", "Nhặt súng lục, phím 3 để rút, R để nạp đạn"],
	[&"food", "Giờ kiếm cái ăn. Tủ lạnh, tủ bếp, xe hỏng, chỗ nào có nắp là lục được.", "Lục tủ bằng E, lấy ít nhất một món ăn hoặc nước"],
	[&"body", "Để ý cơ thể mình nhé: đói, khát, thiếu muối, thiếu ngủ đều làm bạn yếu đi.", "Nhấn J xem bảng Cơ thể"],
	[&"map", "Xem bản đồ đi. Mình đã đánh dấu khoảng sân bên hông chung cư, tối nay mình dựng trại ở đó.", "Nhấn M mở bản đồ, tìm dấu căn cứ"],
	[&"camp", "Xuống dưới xem chỗ dựng trại nào. Cầu thang ở cuối hành lang, coi chừng còn mấy con lảng vảng.", "Đi tới dấu căn cứ dưới sân"],
	[&"build", "Tối nay và tối mai mình lo hàng rào, giường, bếp lửa. Bạn cũng tập đi: kiếm gỗ với sắt vụn là xây được.", "Nhấn B mở bảng xây dựng"],
	[&"sleep", "Trời tối thì chúng chạy nhanh hơn. Ở trong rào với mình, buồn ngủ thì cứ ngủ, 22 giờ hay có bầy kéo qua.", "Sống qua đêm đầu tiên"],
	[&"water", "Đừng uống nước lã. Lấy chai rỗng ra hồ hoặc giếng múc, rồi lọc cho trong và đun cho sạch.", "Múc một chai nước (E khi có chai rỗng), nhấn vào nó trong túi để xử lý"],
	[&"exam", "Thấy khó ở thì đừng uống thuốc bừa. Khám đã, nhiều bệnh giống nhau lắm.", "Nhấn J rồi chọn Khám"],
	[&"craft", "Bàn chế tạo để ghép đồ: lõi lọc, băng, vũ khí. Bấm vào sổ công thức là nó tự xếp.", "Mở bàn chế tạo trong trại (E)"],
	[&"lab", "Cái này mình thích nhất: bàn thí nghiệm. Đừng tin mắt, cũng đừng tin mình. Đo trước, xử lý, rồi đo lại.", "Đo một mẫu bất kỳ ở bàn thí nghiệm trong trại (E)"],
	[&"notebook", "Đo xong thì ghi lại. Sau này không có mình, cuốn sổ sẽ nhắc bạn.", "Nhấn L mở sổ tay"],
	[&"people", "Còn người sống ngoài kia, chấm xanh trên bản đồ. Có giường trống là họ theo. Ai ốm thì cho nằm riêng.", "Nhấn N xem bảng cộng đồng"],
	[&"moon", "Cứ ba đêm lại có trăng máu, cả bầy biết chỗ bạn. Gom đạn, vá rào, ở sát mình.", "Sống qua đêm trăng máu đầu tiên (đêm 3)"],
]
## [tên, lời dặn]
const TOPICS: Dictionary[StringName, Array] = {
	&"fight": ["Đánh nhau", "Nhắm vào đầu, trúng đầu đau gấp mấy lần. Bị chộp thì nhấn F liên tục. Một con thấy bạn là cả nhóm biết, nên đánh ở cửa hẹp, đừng đứng giữa đường. Súng nổ và tiếng chạy đều gọi chúng tới."],
	&"food": ["Ăn uống", "Rê chuột vào món ăn để xem có gì trong đó. Ăn mãi một thứ thì thiếu chất. Tên vàng là sắp ôi, tên đỏ thì bỏ đi. Đồ hộp và đồ khô để lâu được."],
	&"water": ["Nước", "Nước trong chưa chắc sạch. Lọc bớt đục và hóa chất, đun thì diệt vi khuẩn, viên khử trùng chỉ tốt khi nước đã trong. Không chắc thì mang ra bàn thí nghiệm mà đo."],
	&"sick": ["Bệnh và thuốc", "Bị cắn thì băng ngay và bôi cồn. Sốt có thể do vết thương, phổi hoặc bụng: nhấn J, chọn Khám rồi hãy uống thuốc. Uống dồn thuốc là trúng độc. Nằm nghỉ, giữ ấm thì mau khỏi."],
	&"camp": ["Căn cứ", "Nhấn B để xây, X để tháo, C để dời đồ. Rào có thể bị phá nên nhớ vá. Lửa để sưởi và đun nước, giường để ngủ, thùng hứng mưa đặt ngoài trời."],
	&"lab": ["Thí nghiệm", "Mỗi lần chỉ đổi một thứ rồi đo lại, như vậy mới biết cái gì có tác dụng. Nhấn vào chai rỗng ngoài trời để lấy đất. Ghi cả những lần sai."],
	&"moon": ["Trăng máu", "Đêm 3, 6, 9... trời đỏ, từ 19 giờ bầy mắt đỏ kéo thẳng tới chỗ bạn, 6 giờ sáng thì tan. Đêm đó không ngủ được. Sau mỗi lần, chúng mạnh thêm."],
	&"people": ["Con người", "Người sống sót cần giường và đồ ăn, nhấn N để giao việc. Bọn đeo khăn đỏ là cướp, chúng bắn trước rồi mới nói. Trạm buôn đổi đồ và giao nhiệm vụ."],
	&"road": ["Đi xa", "Nửa bản đồ là sa mạc: trưa nắng đừng mặc áo dày. Tìm được xe thì đổ xăng mà đi. F5 để lưu trước khi vào chỗ nguy hiểm."],
}


static func count() -> int:
	return LIST.size()


## Bài chỉ bắt đầu khi đã có đủ đồ để làm theo; chưa đủ thì Maya chờ.
static func can_start(id: StringName, story: MayaStory) -> bool:
	match id:
		&"craft":
			return story.has_built(&"crafting_table")
		&"lab", &"notebook":
			return story.has_built(&"lab_bench")
	return true


static func is_done(id: StringName, player: Player, story: MayaStory) -> bool:
	var hud: HUD = player.get_node("HUD")
	match id:
		&"hello":
			return story.has_talked
		&"pack":
			return player.equipment.item_in(Equipment.Slot.BACKPACK) != null
		&"knife":
			return player.weapon.equipped != null
		&"police":
			return story.is_police_down()
		&"pistol":
			return player.equipment.item_in(Equipment.Slot.SIDEARM) != null
		&"food":
			for slot in player.inventory.capacity:
				var item := player.inventory.item_at(slot)
				if item and (item.hunger_restore > 0.0 or item.thirst_restore > 0.0):
					return true
			return false
		&"body":
			return hud.body_panel.visible
		&"map":
			return hud.map_panel.visible
		&"camp":
			return player.global_position.distance_to(story.camp_center()) < 9.0
		&"build":
			return hud.build_menu.visible or player.builder.current != null
		&"sleep":
			return story.day() >= 2 and story.hour() >= WorldClock.DAWN
		&"water":
			return hud.water_panel.visible
		&"exam":
			return hud.exam_panel.visible
		&"craft":
			return hud.crafting_panel.visible
		&"lab":
			return player.notebook.entries.any(func(entry: Dictionary) -> bool: return entry["kind"] == LabNotebook.Kind.SAMPLE)
		&"notebook":
			return hud.notebook_panel.visible
		&"people":
			return hud.community_panel.visible
		&"moon":
			return story.day() >= 4
	return true
