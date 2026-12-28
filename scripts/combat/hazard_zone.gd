class_name HazardZone
extends Node3D
## Vùng khói cay hoặc lửa cháy trên mặt đất. Khói làm zombie và người mù, chậm; lửa đốt mọi thứ đứng trong đó.

enum Kind { GAS, FIRE }

const TICK := 0.25
const HEIGHT := 2.5
const DAZE := 0.8
const PLAYER_GAS_DAMAGE := 2.0
const PLAYER_FIRE_DAMAGE := 9.0
const PLAYER_TICK := 0.75
const NOISE := 12.0
## Hít chừng ba giây thì bắt đầu ho, xem Illness.airway.
const SMOKE_PER_SECOND := 10.0

var kind := Kind.GAS
var data: ThrowableData
var thrower: Node3D
## Khí do zombie nhả ra thì không làm choáng zombie.
var spares_zombies := false

var _left := 0.0
var _tick_left := 0.0
var _player_left := 0.0
var _plume: CPUParticles3D


static func create(parent: Node3D, at: Vector3, new_kind: Kind, item: ThrowableData, by: Node3D) -> HazardZone:
	var zone := HazardZone.new()
	zone.kind = new_kind
	zone.data = item
	zone.thrower = by
	parent.add_child(zone)
	zone.global_position = at
	return zone


func _ready() -> void:
	_left = data.seconds
	if kind == Kind.GAS:
		_plume = Effects.plume(self, Color(0.82, 0.84, 0.7, 0.55), data.radius * 0.6, 2.2, 3.0, 40, 0.15)
		Sfx.play_at(self, "gas_hiss", global_position)
	else:
		_plume = Effects.plume(self, Color(1.0, 0.5, 0.12, 0.85), data.radius * 0.75, 0.75, 0.8, 48, 2.2)
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.6, 0.25)
		light.light_energy = 2.0
		light.omni_range = data.radius * 3.0
		light.position.y = 0.8
		add_child(light)
		Sfx.play_at(self, "glass_break", global_position, 2.0)
		Sfx.loop_on(self, "fire", 2.0, 25.0).play()


func _physics_process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	_tick_left -= delta
	_player_left -= delta
	if _tick_left <= 0.0:
		_tick_left = TICK
		_affect()
	if _left <= 0.0:
		_plume.emitting = false
		create_tween().tween_callback(queue_free).set_delay(_plume.lifetime)
		if has_node("Sound"):
			$Sound.stop()


func _covers(body: Node3D) -> bool:
	var to := body.global_position - global_position
	return absf(to.y) < HEIGHT and Vector2(to.x, to.z).length() <= data.radius


func _affect() -> void:
	var by := thrower if is_instance_valid(thrower) else self as Node3D
	for body: Node3D in get_tree().get_nodes_in_group("zombies") + get_tree().get_nodes_in_group("raiders"):
		if not _covers(body) or (spares_zombies and body is Zombie):
			continue
		if kind == Kind.GAS:
			body.daze(DAZE)
		else:
			Damageable.find_on(body).apply_damage(data.damage * TICK, by)
	var player: Player = get_tree().get_first_node_in_group("player")
	if player == null or player.vehicle or not _covers(player):
		return
	if kind == Kind.GAS:
		if not choke_player(player):
			return
	else:
		player.scorch()
	if _player_left <= 0.0:
		_player_left = PLAYER_TICK
		player.stats.take_damage(PLAYER_GAS_DAMAGE if kind == Kind.GAS else PLAYER_FIRE_DAMAGE, kind == Kind.GAS, false)


## Gọi mỗi TICK giây khi người chơi hít phải khí. Trả về false nếu có mặt nạ phòng độc.
static func choke_player(player: Player) -> bool:
	if player.has_gas_mask():
		return false
	player.stats.stamina = maxf(player.stats.stamina - 25.0 * TICK, 0.0)
	player.stats.illness.inhale(SMOKE_PER_SECOND * TICK)
	player.choke()
	return true
