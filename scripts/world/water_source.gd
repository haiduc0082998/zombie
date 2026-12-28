class_name WaterSource
extends StaticBody3D
## Chỗ múc nước: hồ, đầm, giếng, đài phun. Không chặn đường, chỉ để nhìn vào và nhấn E khi có chai rỗng.
## Bản đồ dựng sẵn không biết chỗ nào là nước, nên City đặt các node này theo LIST lúc vào game.

enum Kind { WELL, POND, LAKE, SWAMP, OILY, RAIN }

const GROUP := "water_sources"
const EMPTY_BOTTLE: ItemData = preload("res://resources/items/empty_bottle.tres")
const RAW_WATER: WaterData = preload("res://resources/items/raw_water.tres")
const NAMES: Dictionary[Kind, String] = {
	Kind.WELL: "nước giếng", Kind.POND: "nước hồ cảnh", Kind.LAKE: "nước hồ", Kind.SWAMP: "nước đầm",
	Kind.OILY: "nước loang dầu", Kind.RAIN: "nước mưa",
}
## Độ đục, vi khuẩn, hóa chất.
const QUALITY: Dictionary[Kind, Vector3] = {
	Kind.WELL: Vector3(12, 30, 4), Kind.POND: Vector3(35, 70, 18), Kind.LAKE: Vector3(45, 60, 5),
	Kind.SWAMP: Vector3(80, 90, 12), Kind.OILY: Vector3(70, 80, 62), Kind.RAIN: Vector3(8, 12, 3),
}
## [loại, ô gốc, vị trí trong ô, bán kính]; tọa độ lúc dựng, xem WorldLayout.
const LIST: Array[Array] = [
	[Kind.POND, Vector2i(0, 0), Vector3(0, 0.52, 0), 2.2],
	[Kind.POND, Vector2i(2, 2), Vector3(-5.8, 0.06, -6.4), 2.5],
	[Kind.LAKE, Vector2i(0, -6), Vector3(0, 0.09, 0), 10.7],
	[Kind.WELL, Vector2i(4, 0), Vector3(9, 0.87, 7), 0.9],
	[Kind.WELL, Vector2i(6, 1), Vector3(9, 0.87, -7), 0.9],
	[Kind.POND, Vector2i(4, -1), Vector3(-5, 0.62, 3), 0.9],
	[Kind.POND, Vector2i(3, -1), Vector3(-6, 0.57, 6), 0.9],
	[Kind.POND, Vector2i(7, 1), Vector3(-6, 0.57, 6), 0.9],
	[Kind.SWAMP, Vector2i(4, -6), Vector3(0, 0.09, 8.5), 4.4],
	[Kind.SWAMP, Vector2i(5, -5), Vector3(0, 0.09, 8.5), 4.4],
	[Kind.SWAMP, Vector2i(6, -4), Vector3(0, 0.09, 8.5), 4.4],
	[Kind.SWAMP, Vector2i(7, -6), Vector3(0, 0.09, -2), 9.8],
	[Kind.SWAMP, Vector2i(3, -3), Vector3(0, 0.09, -2), 9.8],
	[Kind.OILY, Vector2i(5, -7), Vector3(0, 0.09, 0), 11.2],
	[Kind.OILY, Vector2i(3, -5), Vector3(0, 0.09, 0), 11.2],
	[Kind.OILY, Vector2i(7, -4), Vector3(0, 0.09, 0), 11.2],
]

var kind := Kind.LAKE
var radius := 1.0


static func place_all(city: Node3D, layout: WorldLayout) -> void:
	for entry: Array in LIST:
		var source := WaterSource.new()
		source.kind = entry[0]
		source.radius = entry[3]
		var cell: Vector2i = entry[1]
		source.transform = layout.transform_of(cell) * Transform3D(Basis.IDENTITY,
				Vector3(cell.x, 0, cell.y) * WorldLayout.SIZE + entry[2])
		city.add_child(source)


func _init() -> void:
	# Lớp item: tia tương tác thấy, còn người và zombie đi xuyên qua.
	collision_layer = 4
	collision_mask = 0


func _ready() -> void:
	add_to_group(GROUP)
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 0.06
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)
	var interactable := Interactable.new()
	interactable.prompt = "Múc %s" % NAMES[kind]
	interactable.interacted.connect(func(by: Node3D) -> void: fill_bottle(by as Player, QUALITY[kind]))
	add_child(interactable)


## Đổi một chai rỗng lấy một chai nước. Trả về false nếu không có chai.
static func fill_bottle(player: Player, quality: Vector3) -> bool:
	if player == null:
		return false
	if player.inventory.take(EMPTY_BOTTLE, 1) == 0:
		player.notified.emit("Cần một chai rỗng (uống hết nước đóng chai thì giữ lại vỏ)")
		return false
	var water := RAW_WATER.with_quality(quality)
	player.give(water, 1)
	Sfx.play(player, "pickup")
	player.notified.emit("Múc được một chai: %s. Mở túi, nhấn vào chai để xử lý" % water.state_text().to_lower())
	return true
