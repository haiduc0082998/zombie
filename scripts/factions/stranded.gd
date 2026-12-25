class_name Stranded
extends StaticBody3D
## Người bị kẹt trong nhiệm vụ giải cứu: hạ hết zombie vây quanh rồi nói chuyện để đưa họ đi.

signal rescued

const LEAVE_SECONDS := 6.0

var guards: Array[Zombie] = []

var _is_safe := false


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	var shape := CollisionShape3D.new()
	var body := CapsuleShape3D.new()
	body.radius = 0.3
	body.height = 1.8
	shape.shape = body
	shape.position.y = 0.9
	add_child(shape)
	var model := TradePost.figure(&"stranded", Color(0.85, 0.75, 0.35), Color(0.3, 0.3, 0.36))
	model.get_node("ArmLeft").rotation.x = 2.7
	model.get_node("ArmRight").rotation.x = 2.7
	add_child(model)
	var interactable := Interactable.new()
	interactable.name = "Interactable"
	interactable.prompt = "Giúp người bị kẹt"
	interactable.interacted.connect(_on_interacted)
	add_child(interactable)


func guards_left() -> int:
	return guards.filter(func(guard: Variant) -> bool:
		return is_instance_valid(guard) and guard.state != Zombie.State.DEAD).size()


func _on_interacted(by: Node3D) -> void:
	var player := by as Player
	if player == null or _is_safe:
		return
	if guards_left() > 0:
		player.notified.emit("\"Còn %d con quanh đây, hạ chúng trước đã!\"" % guards_left())
		return
	_is_safe = true
	$Interactable.queue_free()
	player.notified.emit("\"Cảm ơn! Tôi tự về trạm được.\"")
	rescued.emit()
	create_tween().tween_callback(queue_free).set_delay(LEAVE_SECONDS)
