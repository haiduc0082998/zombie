extends StaticBody3D
## Bia tập bắn: hết máu thì ngã ra sau rồi tự dựng lại. Gốc tọa độ là chân bia.

@export var max_health := 50.0
@export var reset_seconds := 3.0

var is_down := false

var _health := 0.0

@onready var _collision: CollisionShape3D = $Collision


func _ready() -> void:
	_health = max_health
	$Damageable.damaged.connect(_on_damaged)


func _on_damaged(amount: float, _by: Node3D) -> void:
	if is_down:
		return
	_health -= amount
	if _health > 0.0:
		return
	is_down = true
	_collision.set_deferred("disabled", true)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "rotation:x", deg_to_rad(-85.0), 0.25)
	tween.tween_interval(reset_seconds)
	tween.tween_property(self, "rotation:x", 0.0, 0.4)
	tween.tween_callback(_stand_up)


func _stand_up() -> void:
	is_down = false
	_health = max_health
	_collision.disabled = false
