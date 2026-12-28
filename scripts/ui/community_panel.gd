class_name CommunityPanel
extends PanelContainer
## Danh sách thành viên: tình trạng và công việc. Bấm nút để đổi việc.

## Muốn khám một người.
signal exam_requested(member: Survivor)

const REFRESH_INTERVAL := 0.5

var _refresh_left := 0.0

@onready var _summary: Label = %Summary
@onready var _members: VBoxContainer = %Members


func _process(delta: float) -> void:
	_refresh_left -= delta
	if visible and _refresh_left <= 0.0:
		_refresh()


func open() -> void:
	show()
	_refresh()


func _refresh() -> void:
	_refresh_left = REFRESH_INTERVAL
	var members := Community.members(get_tree())
	_summary.text = "Dân số: %d   |   Giường: %d" % [members.size(), get_tree().get_nodes_in_group(Community.BEDS).size()]
	if members.is_empty():
		_summary.text += "\nChưa có ai. Xây giường, rồi tìm người sống sót (chấm xanh dương trên bản đồ)."
	# Giữ nguyên các dòng cũ để không mất cú nhấp chuột đang diễn ra.
	while _members.get_child_count() > members.size():
		var extra := _members.get_child(-1)
		_members.remove_child(extra)
		extra.queue_free()
	while _members.get_child_count() < members.size():
		_members.add_child(_make_row(_members.get_child_count()))
	for i in members.size():
		var member := members[i]
		var row := _members.get_child(i)
		(row.get_child(0) as Label).text = "%s (giỏi: %s)\nMáu: %d   No: %d   Tinh thần: %d%s%s" % [
				member.display_name, Survivor.JOB_NAMES[member.skill].to_lower(), ceili(member.health),
				member.hunger, member.morale, _illness_text(member), _bond_text(member, members)]
		(row.get_child(1) as Button).text = Survivor.JOB_NAMES[member.job] + (" (ốm)" if member.is_bedridden() else "")


func _illness_text(member: Survivor) -> String:
	var symptoms := member.symptoms_text()
	return "\nTriệu chứng: " + symptoms if symptoms else ""


func _bond_text(member: Survivor, members: Array[Survivor]) -> String:
	var friends: PackedStringArray = []
	var rivals: PackedStringArray = []
	for other in members:
		if other == member:
			continue
		if member.bond_with(other) >= Survivor.CLOSE_BOND:
			friends.append(other.display_name)
		elif member.bond_with(other) <= -Survivor.CLOSE_BOND:
			rivals.append(other.display_name)
	var text := ""
	if friends:
		text += "\nThân với: " + ", ".join(friends)
	if rivals:
		text += "\nGhét: " + ", ".join(rivals)
	return text


func _make_row(index: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.custom_minimum_size = Vector2(320, 48)
	row.add_child(label)
	var button := Button.new()
	button.custom_minimum_size = Vector2(150, 40)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(_next_job.bind(index))
	row.add_child(button)
	var exam := Button.new()
	exam.text = "Khám"
	exam.custom_minimum_size = Vector2(80, 40)
	exam.focus_mode = Control.FOCUS_NONE
	exam.pressed.connect(_examine.bind(index))
	row.add_child(exam)
	return row


func _examine(index: int) -> void:
	var members := Community.members(get_tree())
	if index < members.size():
		exam_requested.emit(members[index])


func _next_job(index: int) -> void:
	var members := Community.members(get_tree())
	# Có thể vừa có người chết hoặc bỏ đi trước khi bảng kịp làm mới.
	if index >= members.size():
		_refresh()
		return
	var member := members[index]
	member.set_job((member.job + 1) % Survivor.Job.size() as Survivor.Job)
	_refresh()
