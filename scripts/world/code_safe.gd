class_name CodeSafe
extends StaticBody3D
## Két sắt khóa bằng mã số. Nhập đúng thì tay quay xoay, cánh cửa bật mở và lộ món đồ bên trong.

signal opened

const DOOR_DEGREES := -118.0

@export var code := "05112012"
## Khẩu súng trong két, được cho đạn vô hạn.
@export var prize: WeaponData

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
	is_open = true
	Sfx.play_at(self, "unlock", global_position + Vector3.UP)
	_interactable.queue_free()
	$DoorShape.set_deferred("disabled", true)
	$Lamp.show()
	_place_prize()
	var tween := create_tween()
	tween.tween_property(_wheel, "rotation:z", -TAU, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_door, "rotation:y", deg_to_rad(DOOR_DEGREES), 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(opened.emit)
	return true


# Súng dựng đứng, nòng hướng lên, tựa vào vách sau của két.
func _place_prize() -> void:
	var gun: WeaponData = prize.make_instance()
	gun.infinite_ammo = true
	gun.rounds_loaded = gun.magazine_size
	gun.display_name += " (vô hạn đạn)"
	var pickup := Pickup.spawn(self, gun, 1, $Rack.global_position)
	pickup.global_transform = $Rack.global_transform
