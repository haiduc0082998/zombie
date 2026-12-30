class_name CodeSafe
extends StaticBody3D
## Két sắt khóa bằng mã số. Nhập đúng thì tay quay xoay, cánh cửa bật mở và lộ món đồ bên trong.

signal opened

const DOOR_DEGREES := -118.0

@export var code := "05112012"
## Khẩu súng trong két, được cho đạn vô hạn.
@export var prize: WeaponData
## Khẩu huyền thoại dựng cạnh khẩu đầu, cũng vô hạn đạn.
@export var legend: WeaponData
## Phụ kiện gắn sẵn trên cả hai khẩu.
@export var parts: Array[AttachmentData] = []
## Đồ bày trên sàn két, theo thứ tự các chỗ trong SPOTS.
@export var extras: Array[ItemData] = []

const SPOTS: Array[Vector3] = [
	Vector3(0.2, 0.07, 0.12), Vector3(0.27, 0.07, -0.1), Vector3(-0.02, 0.07, 0.17),
	Vector3(0.09, 0.07, -0.02), Vector3(-0.27, 0.07, -0.12)]

var is_open := false

@onready var _door: Node3D = $Door
@onready var _wheel: Node3D = $Door/Wheel
@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	_interactable.interacted.connect(_on_interacted)


func _on_interacted(by: Node3D) -> void:
	var player := by as Player
	if player and not is_open:
		player.open_keypad("Két sắt khóa mã", try_code)


## Trả về true nếu mã đúng và két đang mở ra.
func try_code(entered: String) -> bool:
	if is_open or entered != code:
		return false
	Sfx.play_at(self, "unlock", global_position + Vector3.UP)
	_unlock()
	_place_prize()
	var tween := create_tween()
	tween.tween_property(_wheel, "rotation:z", -TAU, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_door, "rotation:y", deg_to_rad(DOOR_DEGREES), 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(opened.emit)
	return true


func _unlock() -> void:
	is_open = true
	_interactable.queue_free()
	$DoorShape.set_deferred("disabled", true)
	$Lamp.show()


## Đồ bên trong là Pickup nên được lưu riêng, xem SaveGame.
func save_state() -> Variant:
	return {"legend": true} if is_open else null


func load_state(state: Dictionary) -> void:
	_unlock()
	_door.rotation.y = deg_to_rad(DOOR_DEGREES)
	# Két đã mở từ bản lưu cũ, hồi chưa có khẩu này: vẫn được nhận.
	if not state.has("legend"):
		_place_gun(legend, $LegendRack)


# Súng dựng đứng, nòng hướng lên, tựa vào vách sau của két; đồ dùng mãi không hết bày dưới sàn.
func _place_prize() -> void:
	_place_gun(prize, $Rack)
	_place_gun(legend, $LegendRack)
	for i in extras.size():
		var extra := Pickup.spawn(self, extras[i], 1, global_transform * SPOTS[i])
		extra.global_rotation.y = global_rotation.y


func _place_gun(kind: WeaponData, rack: Node3D) -> void:
	var gun: WeaponData = kind.make_instance()
	for part in parts:
		gun.attach(part)
	gun.make_endless()
	var pickup := Pickup.spawn(self, gun, 1, rack.global_position)
	pickup.global_transform = rack.global_transform
