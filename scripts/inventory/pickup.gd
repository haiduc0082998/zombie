class_name Pickup
extends StaticBody3D
## Vật phẩm nằm trong thế giới, nhặt bằng phím tương tác. Gốc tọa độ là mặt đáy.

@export var item: ItemData
@export_range(1, 99) var count := 1

## Đồ được đặt ra trong lúc chơi (đồ rơi, đồ vứt lại); SaveGame lưu riêng những món này.
static var spawned: Array = []

var _last_place := Transform3D.IDENTITY
var _first_count := 1

@onready var _interactable: Interactable = $Interactable


## Đặt một chồng vật phẩm ra thế giới.
static func spawn(parent: Node, new_item: ItemData, amount: int, at: Vector3) -> Pickup:
	var pickup: Pickup = load("res://scenes/items/pickup.tscn").instantiate()
	pickup.item = new_item
	pickup.count = amount
	parent.add_child(pickup)
	pickup.global_position = at
	spawned.append(pickup)
	if spawned.size() % 100 == 0:
		spawned = spawned.filter(func(other: Variant) -> bool: return is_instance_valid(other))
	return pickup


## Vị trí trong thế giới, kể cả khi ô chứa nó đang được cất đi.
func place() -> Transform3D:
	return global_transform if is_inside_tree() else _last_place


func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE:
		_last_place = global_transform


func save_state() -> Variant:
	return null if count == _first_count else {"count": count}


func load_state(state: Dictionary) -> void:
	count = state["count"]
	_update_prompt()


func _ready() -> void:
	item = item.make_instance()
	_first_count = count
	var tilt := Basis.from_euler(item.rest_rotation_degrees * PI / 180.0)
	var bounds := Transform3D(tilt) * item.mesh.get_aabb()
	var center := Vector3(0.0, bounds.size.y / 2.0, 0.0)
	var mesh_node: MeshInstance3D = $Mesh
	mesh_node.mesh = item.mesh
	mesh_node.basis = tilt
	mesh_node.position = center - bounds.get_center()

	# Vùng ngắm rộng hơn hình một chút để đồ nhỏ dễ nhặt.
	var shape := BoxShape3D.new()
	shape.size = bounds.size + Vector3(0.04, 0.0, 0.04)
	var collision: CollisionShape3D = $Collision
	collision.shape = shape
	collision.position = center

	_interactable.interacted.connect(_on_interacted)
	_update_prompt()


func _on_interacted(by: Node3D) -> void:
	var player := by as Player
	if player == null or is_queued_for_deletion():
		return
	var left := player.pick_up(item, count)
	if left < count:
		Sfx.play(player, "pickup")
	if left == 0:
		queue_free()
	else:
		player.notified.emit("Túi đồ đã đầy")
		count = left
		_update_prompt()


func _update_prompt() -> void:
	_interactable.prompt = "Nhặt " + item.display_name + (" x%d" % count if count > 1 else "")
