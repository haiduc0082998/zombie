class_name MapPanel
extends PanelContainer
## Bản đồ lớn (M): cả thế giới, hướng Bắc ở trên. Lăn chuột phóng to, giữ chuột trái kéo để xem chỗ khác,
## nhấn chuột trái đặt dấu, chuột phải xóa dấu.

## Nửa cạnh thế giới, tính bằng mét: 15 ô mỗi chiều.
const HALF := WorldLayout.SIZE * WorldLayout.AREA * 1.5
const AREA_SIZE := WorldLayout.SIZE * WorldLayout.AREA
const BLOCK := 26.0
const MAX_ZOOM := 6.0
const REDRAW_INTERVAL := 0.1
## Rê chuột ít hơn mức này thì vẫn tính là nhấn.
const DRAG_START := 6.0
const PICK_RADIUS := 13.0
const DESERT := Color(0.42, 0.36, 0.26)
const PLAINS := Color(0.27, 0.34, 0.22)
const STREET := Color(0.17, 0.18, 0.19)
const BLOCK_COLOR := Color(0.27, 0.28, 0.28)
const AREA_NAMES: Dictionary[Vector2i, String] = {
	Vector2i(0, 1): "Khu công nghiệp", Vector2i(-1, 1): "Khu quân sự", Vector2i(-1, 0): "Sân bay", Vector2i(-1, -1): "Mỏ đá",
	Vector2i(0, -1): "Rừng thông", Vector2i(1, -1): "Đầm lầy", Vector2i(1, 0): "Nông trại", Vector2i(1, 1): "Ngoại ô",
}
## Chung cư nơi bắt đầu, tọa độ lúc dựng.
const HOME := Vector3(-34, 0, -4)

var kind := MapMarks.Kind.BASE

var _player: Player
var _city: City
var _view := Control.new()
var _hint := Label.new()
var _buttons: Array[Button] = []
## Điểm thế giới ở giữa khung.
var _middle := Vector2.ZERO
var _zoom := 1.0
var _pressed_at := Vector2.INF
var _is_dragging := false
var _redraw_left := 0.0


func _init() -> void:
	visible = false
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(0.08, 0.09, 0.1, 0.97)
	frame.set_corner_radius_all(8)
	frame.set_content_margin_all(12)
	add_theme_stylebox_override("panel", frame)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	add_child(rows)
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 8)
	rows.add_child(tools)
	var title := Label.new()
	title.text = "Bản đồ   |   Đánh dấu:"
	tools.add_child(title)
	var group := ButtonGroup.new()
	for i in MapMarks.NAMES.size():
		var button := Button.new()
		button.text = "      " + MapMarks.NAMES[i]
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = i == kind
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size.y = 32
		button.pressed.connect(func() -> void: kind = i as MapMarks.Kind)
		button.draw.connect(func() -> void: MapMarks.draw(button, i as MapMarks.Kind, Vector2(17, button.size.y / 2.0), 8.0))
		tools.add_child(button)
		_buttons.append(button)
	_view.clip_contents = true
	_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_view.mouse_filter = Control.MOUSE_FILTER_STOP
	_view.draw.connect(_draw_map)
	_view.gui_input.connect(_on_view_input)
	rows.add_child(_view)
	_hint.text = "Chuột trái: đặt dấu   |   Chuột phải: xóa dấu   |   Lăn: phóng to   |   Kéo: xem chỗ khác   |   M: đóng"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 13)
	rows.add_child(_hint)


func button_for(wanted: MapMarks.Kind) -> Button:
	return _buttons[wanted]


## Trả về false nếu chỗ này không có bản đồ (phòng mẫu).
func open(player: Player) -> bool:
	_player = player
	_city = player.get_tree().get_first_node_in_group(City.GROUP)
	if _city == null:
		return false
	_zoom = 1.0
	_middle = Vector2.ZERO
	_pressed_at = Vector2.INF
	_is_dragging = false
	show()
	_view.queue_redraw()
	return true


func _process(delta: float) -> void:
	_redraw_left -= delta
	if visible and _redraw_left <= 0.0:
		_redraw_left = REDRAW_INTERVAL
		_view.queue_redraw()


func _scale() -> float:
	return minf(_view.size.x, _view.size.y) / (HALF * 2.0) * _zoom


## Từ (x, z) của thế giới ra điểm trong khung bản đồ, và ngược lại.
func to_view(point: Vector2) -> Vector2:
	return (point - _middle) * _scale() + _view.size / 2.0


func to_world(point: Vector2) -> Vector2:
	return (point - _view.size / 2.0) / _scale() + _middle


## Vị trí trên màn hình của một điểm thế giới, dùng cho test.
func screen_point(point: Vector2) -> Vector2:
	return _view.get_global_transform_with_canvas() * to_view(point)


func _on_view_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _pressed_at.is_finite():
		_is_dragging = _is_dragging or event.position.distance_to(_pressed_at) > DRAG_START
		if _is_dragging:
			_move_to(_middle - event.relative / _scale())
		return
	var button := event as InputEventMouseButton
	if button == null:
		return
	if button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_pressed_at = button.position
			_is_dragging = false
		else:
			if _pressed_at.is_finite() and not _is_dragging:
				_place(button.position)
			_pressed_at = Vector2.INF
	elif button.pressed and button.button_index == MOUSE_BUTTON_RIGHT:
		var found := _mark_at(button.position)
		if found >= 0:
			_player.marks.remove_at(found)
			Sfx.play(_player, "beep", -8.0, 0.03)
	elif button.pressed and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		# Chỗ dưới con trỏ đứng yên khi phóng.
		var under := to_world(button.position)
		_zoom = clampf(_zoom * (1.25 if button.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8), 1.0, MAX_ZOOM)
		_move_to(under - (button.position - _view.size / 2.0) / _scale())
	_view.queue_redraw()


func _move_to(middle: Vector2) -> void:
	var limit := HALF * (1.0 - 1.0 / _zoom)
	_middle = middle.clamp(Vector2.ONE * -limit, Vector2.ONE * limit)
	_view.queue_redraw()


# Nhấn lên dấu có sẵn thì đổi loại của nó.
func _place(at: Vector2) -> void:
	var point := to_world(at)
	if maxf(absf(point.x), absf(point.y)) > HALF:
		return
	var found := _mark_at(at)
	if found >= 0:
		_player.marks[found]["kind"] = kind
	elif _player.marks.size() >= MapMarks.MAX_MARKS:
		_player.notified.emit("Đã đủ %d dấu, xóa bớt rồi mới đặt thêm được" % MapMarks.MAX_MARKS)
		return
	else:
		_player.marks.append({"kind": kind, "at": point})
	Sfx.play(_player, "beep", -8.0, 0.03)


func _mark_at(at: Vector2) -> int:
	var best := -1
	var nearest := PICK_RADIUS
	for i in _player.marks.size():
		var distance := to_view(_player.marks[i]["at"]).distance_to(at)
		if distance < nearest:
			nearest = distance
			best = i
	return best


# --- Vẽ ---

func _draw_map() -> void:
	if _city == null or not is_instance_valid(_player):
		return
	var pixels := _scale()
	_draw_ground(pixels)
	for footprint in _city.footprints:
		_view.draw_rect(_to_view_rect(footprint), Minimap.BUILDING)
	_draw_names()
	for group in Minimap.BLIPS:
		for node: Node3D in get_tree().get_nodes_in_group(group):
			_view.draw_circle(to_view(_flat(node.global_position)), 3.5, Minimap.BLIPS[group])
	for drop: Node3D in get_tree().get_nodes_in_group(SupplyDrop.GROUP):
		_view.draw_circle(to_view(_flat(drop.global_position)), 5.0, Minimap.SUPPLIES)
	for crate: TechCrate in get_tree().get_nodes_in_group(TechCrate.GROUP):
		if not crate.is_searched:
			_view.draw_circle(to_view(_flat(crate.global_position)), 5.0, Minimap.TECH_CRATE)
	var missions: Missions = get_tree().get_first_node_in_group(Missions.GROUP)
	var goal := missions.marker(_player) if missions else Vector3.INF
	if goal.is_finite():
		var at := to_view(_flat(goal))
		_view.draw_colored_polygon([at + Vector2(0, -8), at + Vector2(6, 0), at + Vector2(0, 8), at + Vector2(-6, 0)], Minimap.MISSION)
	var here := _flat(_player.global_position)
	for mark in _player.marks:
		var at := to_view(mark["at"])
		MapMarks.draw(_view, mark["kind"], at, 9.0)
		_write("%d m" % roundi(here.distance_to(mark["at"])), at + Vector2(0, 22), 12, MapMarks.COLORS[mark["kind"]])
	var turn := Transform2D(-_player.global_rotation.y, to_view(here))
	_view.draw_colored_polygon(turn * PackedVector2Array([Vector2(0, -12), Vector2(8, 9), Vector2(0, 4), Vector2(-8, 9)]), Color.WHITE)
	_view.draw_polyline(turn * PackedVector2Array([Vector2(0, -12), Vector2(8, 9), Vector2(0, 4), Vector2(-8, 9), Vector2(0, -12)]), MapMarks.OUTLINE, 1.5, true)
	# Ở góc, để không đè lên tên vùng.
	var north := Vector2(_view.size.x - 24.0, 20.0)
	_view.draw_colored_polygon([north + Vector2(0, -14), north + Vector2(7, 2), north + Vector2(-7, 2)], Color.WHITE)
	_write("Bắc", north + Vector2(0, 17), 13, Color.WHITE)


func _draw_ground(pixels: float) -> void:
	for area in WorldLayout.RING:
		var slot := Vector2(_city.layout.area_slot(area)) * AREA_SIZE
		var color := DESERT if WorldLayout.DESERT.has(area) else PLAINS
		_view.draw_rect(_to_view_rect(Rect2(slot - Vector2.ONE * AREA_SIZE / 2.0, Vector2.ONE * AREA_SIZE)), color)
		_view.draw_rect(_to_view_rect(Rect2(slot - Vector2.ONE * AREA_SIZE / 2.0, Vector2.ONE * AREA_SIZE)), Color(0, 0, 0, 0.25), false, maxf(pixels, 1.0))
	_view.draw_rect(_to_view_rect(Rect2(Vector2.ONE * -AREA_SIZE / 2.0, Vector2.ONE * AREA_SIZE)), STREET)
	for x in range(-2, 3):
		for y in range(-2, 3):
			_view.draw_rect(_to_view_rect(Rect2(Vector2(x, y) * WorldLayout.SIZE - Vector2.ONE * BLOCK / 2.0, Vector2.ONE * BLOCK)), BLOCK_COLOR)


func _draw_names() -> void:
	for area in WorldLayout.RING:
		var slot := Vector2(_city.layout.area_slot(area)) * AREA_SIZE
		_write(AREA_NAMES[area], to_view(slot - Vector2(0, AREA_SIZE * 0.42)), 15, Color(1, 1, 1, 0.85))
	_write("Chung cư của bạn", to_view(_flat(_city.layout.map_point(HOME))) + Vector2(0, 4), 11, Color(1.0, 0.93, 0.7))


func _to_view_rect(rect: Rect2) -> Rect2:
	return Rect2(to_view(rect.position), rect.size * _scale())


func _write(text: String, at: Vector2, font_size: int, color: Color) -> void:
	var font := get_theme_default_font()
	var from := at - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x / 2.0, 0)
	_view.draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, Color(0, 0, 0, 0.8))
	_view.draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


static func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)
