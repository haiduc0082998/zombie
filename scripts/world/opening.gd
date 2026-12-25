class_name Opening
extends Node3D
## Cánh tủ, nắp thùng, ngăn kéo đang mở của một món đồ. Tạo lúc mở lần đầu, xem OpeningData.

const SECONDS := 0.45

var _data: OpeningData
var _mesh: MeshInstance3D
var _closed_mesh: Mesh
var _leaves: Array[MeshInstance3D] = []
var _tween: Tween


static func attach(mesh: MeshInstance3D, data: OpeningData) -> Opening:
	var opening := Opening.new()
	opening.name = "Opening"
	opening._data = data
	opening._mesh = mesh
	opening._closed_mesh = mesh.mesh
	for i in data.leaves.size():
		var leaf := MeshInstance3D.new()
		leaf.mesh = data.leaves[i]
		leaf.position = data.pivots[i]
		leaf.visibility_range_end = mesh.visibility_range_end
		opening.add_child(leaf)
		opening._leaves.append(leaf)
	mesh.get_parent().add_child(opening)
	opening.transform = mesh.transform
	return opening


func swing(open: bool) -> void:
	if _tween:
		_tween.kill()
	_show_parts(true)
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_BACK if open else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for i in _leaves.size():
		var turn := _data.turns[i] * PI / 180.0 if open else Vector3.ZERO
		_tween.tween_property(_leaves[i], "rotation", turn, SECONDS)
		_tween.tween_property(_leaves[i], "position", _data.pivots[i] + (_data.slides[i] if open else Vector3.ZERO), SECONDS)
	if not open:
		# Đóng xong thì về lại một mesh duy nhất.
		_tween.chain().tween_callback(_show_parts.bind(false))


func _show_parts(shown: bool) -> void:
	visible = shown
	_mesh.mesh = _data.frame if shown and _data.frame else _closed_mesh
