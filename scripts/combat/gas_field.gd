class_name GasField
extends Node3D
## Khí độc tràn ngập một căn phòng, không bao giờ tan. Không đeo mặt nạ phòng độc thì mất thể lực và máu.
## Gốc tọa độ ở giữa sàn phòng. Khác HazardZone: hình hộp, và sinh vật trong hầm đã quen nên không sao.

const DAMAGE := 3.0

@export var size := Vector3(10, 3, 10)

var _tick_left := 0.0
var _hurt_left := 0.0


func _ready() -> void:
	var cloud := Effects.plume(self, Color(0.55, 0.72, 0.25, 0.32), 1.0, 2.6, 6.0, 48, 0.05)
	cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	cloud.emission_box_extents = Vector3(size.x / 2.0 - 0.8, size.y / 3.0, size.z / 2.0 - 0.8)
	cloud.position.y = size.y / 3.0
	cloud.preprocess = 6.0


func covers(body: Node3D) -> bool:
	var at := to_local(body.global_position)
	return absf(at.x) < size.x / 2.0 and absf(at.z) < size.z / 2.0 and at.y > -0.5 and at.y < size.y


func _physics_process(delta: float) -> void:
	_tick_left -= delta
	_hurt_left -= delta
	if _tick_left > 0.0:
		return
	_tick_left = HazardZone.TICK
	var player: Player = get_tree().get_first_node_in_group("player")
	if player == null or not covers(player) or not HazardZone.choke_player(player):
		return
	if _hurt_left <= 0.0:
		_hurt_left = HazardZone.PLAYER_TICK
		player.stats.take_damage(DAMAGE, true, false)
