extends StaticBody3D
## Tủ, kệ, xe hỏng... lục được. Đồ bên trong được quyết định lúc mở lần đầu.

@export var display_name := "Tủ"
@export var table: LootTable
@export var opening_data: OpeningData

## Chờ cánh cửa mở ra rồi mới hiện bảng đồ.
const REVEAL_SECONDS := 0.4
## Trong lúc chờ mà người chơi đi khỏi chỗ bấm xa hơn mức này thì thôi.
const WALK_AWAY := 2.5

var is_searched := false

var _opening: Opening

@onready var _inventory: Inventory = $Inventory


func _ready() -> void:
	$Interactable.prompt = "Lục " + display_name
	$Interactable.interacted.connect(_on_interacted)


func _on_interacted(by: Node3D) -> void:
	var player := by as Player
	if player == null:
		return
	if not is_searched:
		is_searched = true
		if table:
			table.fill(_inventory)
	$Interactable.prompt = "Mở %s (đã lục)" % display_name
	if _opening or opening_data == null:
		_show_contents(player, player.global_position)
		return
	# Mở rồi để nguyên như vậy, nhìn từ xa cũng biết chỗ này đã lục.
	_opening = Opening.attach($Mesh, opening_data)
	_opening.swing(true)
	Sfx.play_at(self, "container", global_position + Vector3.UP * 0.5)
	var tween := create_tween()
	tween.tween_interval(REVEAL_SECONDS)
	tween.tween_callback(_show_contents.bind(player, player.global_position))


func save_state() -> Variant:
	return {"items": _inventory.pack()} if is_searched else null


func load_state(state: Dictionary) -> void:
	is_searched = true
	_inventory.unpack(state["items"])
	$Interactable.prompt = "Mở %s (đã lục)" % display_name
	if opening_data:
		_opening = Opening.attach($Mesh, opening_data)
		_opening.swing(true)


func _show_contents(player: Player, opened_from: Vector3) -> void:
	if player.global_position.distance_to(opened_from) > WALK_AWAY or not player.can_open_menu():
		return
	player.open_storage(_inventory, display_name[0].to_upper() + display_name.substr(1) + (" (trống)" if _inventory.is_empty() else ""))
