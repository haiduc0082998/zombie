class_name BuildMenu
extends PanelContainer
## Danh sách công trình kèm vật liệu đang có / cần.

signal chosen(data: BuildingData)

var _player: Player

@onready var _list: VBoxContainer = %List


func bind(player: Player) -> void:
	_player = player


func open() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for data in _player.builder.catalog:
		_list.add_child(_make_button(data))
	show()


func _make_button(data: BuildingData) -> Button:
	var costs: PackedStringArray = []
	for item in data.cost:
		costs.append("%s %d/%d" % [item.display_name, BaseResources.total_of(_player, item), data.cost[item]])
	var button := Button.new()
	button.text = "%s   (%s)\n%s" % [data.display_name, ", ".join(costs), data.description]
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(460, 56)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 14)
	button.disabled = not BaseResources.can_afford(_player, data)
	button.pressed.connect(chosen.emit.bind(data))
	return button
