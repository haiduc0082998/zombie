class_name Survivor
extends CharacterBody3D
## Người sống sót: gặp trong thành phố, tuyển về căn cứ rồi giao việc.

enum Job { REST, WOOD, SCRAP, FOOD, GUARD }
## Điều kiện để đồng ý gia nhập (ngoài một chiếc giường trống).
enum Personality { FRIENDLY, HUNGRY, WARY }

const GROUP := "survivors"
const JOB_NAMES: Dictionary[Job, String] = {
	Job.REST: "Nghỉ ngơi", Job.WOOD: "Kiếm gỗ", Job.SCRAP: "Kiếm sắt vụn", Job.FOOD: "Kiếm đồ ăn", Job.GUARD: "Canh gác",
}
const HUNGRY_FOOD_COST := 2
const WARY_FENCES := 4
const THINK_INTERVAL := 1.0
const WORLD_MASK := 1
## Kẹt chừng này giây (ví dụ sau hàng rào) thì trèo qua tới điểm kế tiếp trên đường.
const STUCK_SECONDS := 4.0
const FLEE_SECONDS := 2.0
const FLEE_DISTANCE := 7.0
const GUARD_HELP_RANGE := 25.0
const ALERT_COOLDOWN := 10.0
## Tình cảm từ mức này trở lên là bạn thân, từ âm mức này trở xuống là ghét.
const CLOSE_BOND := 40.0
const RESCUE_BOND := 15.0
const SCRATCH_RISK := 0.12
const CLOTHES := 0.3
const SHIVERING := 35.0

@export var display_name := "Người lạ"
## Việc làm giỏi, năng suất gấp đôi.
@export var skill := Job.WOOD
@export var personality := Personality.FRIENDLY
@export var shirt_color := Color(0.3, 0.42, 0.55)

@export_group("Nhịp sống")
@export var walk_speed := 2.6
## Chậm hơn zombie thường một chút: chạy được một lúc chứ không thoát mãi.
@export var run_speed := 2.9
@export var max_health := 100.0
@export var heal_per_second := 0.5
@export var hunger_per_second := 0.15
## Bao lâu thì mang đồ về một lần.
@export var work_seconds := 60.0
@export var guard_range := 14.0
@export var guard_damage := 25.0

var bed: Node3D
var job := Job.REST
var hunger := 80.0
var morale := 60.0
var health := 0.0
var is_dead := false
## Cùng luật bệnh với người chơi, xem Illness.
var illness := Illness.new()
var temperature := BodyHeat.new()

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _work_left := 0.0
var _think_left := randf()
var _wait_left := 0.0
var _walk_phase := 0.0
var _stuck_time := 0.0
var _flee_left := 0.0
var _alert_left := 0.0
## Con zombie gần đây nhất đuổi mình; ai hạ nó thì được quý.
var _last_threat: Zombie
var _chill := 0.0
var _is_near_fire := false
var _was_shivering := false
## Tình cảm (-100 tới 100) dành cho người khác, theo instance id.
var _bonds: Dictionary[int, float] = {}

@onready var _agent: NavigationAgent3D = $Agent
@onready var _interactable: Interactable = $Interactable


func _ready() -> void:
	add_to_group(Sleep.TIME_GROUP)
	add_to_group(GROUP)
	health = max_health
	_agent.target_position = global_position
	_work_left = work_seconds
	_interactable.prompt = "Nói chuyện với " + display_name
	_interactable.interacted.connect(_on_interacted)
	illness.worsened.connect(func(message: String) -> void: _notify("%s: %s (N: khám)" % [display_name, message.to_lower()]))
	illness.recovered.connect(func(message: String) -> void: _notify("%s: %s" % [display_name, message.to_lower()]))
	illness.coughed.connect(_on_coughed)
	_dress()


func _dress() -> void:
	CharacterLook.apply($Model, [scene_file_path], Color(0.8, 0.62, 0.48), shirt_color, Color(0.2, 0.22, 0.27))


## Người chưa tuyển vẫn đứng chỗ cũ; đã theo mình thì SaveGame lưu riêng nên ô gốc không còn họ nữa.
func save_state() -> Variant:
	return SaveGame.GONE if is_member() or is_dead else null


func load_state(_state: Variant) -> void:
	pass


func pack() -> Dictionary:
	return {"name": display_name, "skill": skill, "personality": personality, "shirt": shirt_color, "job": job,
			"hunger": hunger, "morale": morale, "health": health, "work": _work_left,
			"illness": illness.state, "warmth": temperature.warmth, "transform": global_transform}


## Đặt các thuộc tính cần có trước khi vào cây cảnh.
func prepare(state: Dictionary) -> void:
	display_name = state["name"]
	skill = state["skill"]
	personality = state["personality"]
	shirt_color = state["shirt"]
	transform = state["transform"]


func unpack(state: Dictionary) -> void:
	add_to_group(Community.MEMBERS)
	hunger = state["hunger"]
	morale = state["morale"]
	health = state["health"]
	illness.state = state.get("illness", [])
	temperature.warmth = state.get("warmth", BodyHeat.MAX_VALUE)
	set_job(state["job"])
	_work_left = state["work"]
	bed = Community.free_bed(get_tree())


func is_member() -> bool:
	return is_in_group(Community.MEMBERS)


## 0.5 khi chán nản, tới 1.25 khi tinh thần cao.
func productivity() -> float:
	return remap(morale, 0.0, 100.0, 0.5, 1.25) * illness.stamina_multiplier()


func set_job(new_job: Job) -> void:
	job = new_job
	_work_left = work_seconds
	$Model/ArmRight/Gun.visible = job == Job.GUARD


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if is_member():
		_live(delta)
		if is_dead:
			return
		_think_left -= delta
		if _think_left <= 0.0:
			_think_left = THINK_INTERVAL
			_think()
	_walk(delta)


# --- Tuyển mộ ---

func _on_interacted(by: Node3D) -> void:
	var player := by as Player
	if player == null:
		return
	if is_member():
		player.open_community()
	else:
		player.notified.emit(try_recruit(player))


## Trả về câu trả lời. Tuyển được thì người này tự đi bộ về giường của mình.
func try_recruit(player: Player) -> String:
	var free := Community.free_bed(get_tree())
	if free == null:
		return "%s: \"Có chỗ ngủ thì tôi theo.\" (cần xây giường trống)" % display_name
	if personality == Personality.HUNGRY and Community.food_count(player.inventory) < HUNGRY_FOOD_COST:
		return "%s: \"Tôi đói lả rồi...\" (cần %d món ăn trong túi)" % [display_name, HUNGRY_FOOD_COST]
	if personality == Personality.WARY and Community.fence_count(get_tree()) < WARY_FENCES:
		return "%s: \"Chỗ đó có an toàn không?\" (cần %d đoạn hàng rào)" % [display_name, WARY_FENCES]
	if personality == Personality.HUNGRY:
		for i in HUNGRY_FOOD_COST:
			Community.take_food(player.inventory)
		hunger = 100.0
	bed = free
	add_to_group(Community.MEMBERS)
	_go_home()
	return "%s đã gia nhập! Nhấn N để giao việc." % display_name


# --- Nhu cầu và công việc ---

func _live(delta: float) -> void:
	hunger = maxf(hunger - hunger_per_second * delta, 0.0)
	_flee_left -= delta
	_alert_left -= delta
	_advance_illness(delta)
	if is_dead:
		return
	if hunger > 0.0 and not is_fleeing() and not illness.blocks_healing():
		health = minf(health + heal_per_second * delta, max_health)
	if not is_instance_valid(bed) or bed.is_queued_for_deletion():
		bed = Community.free_bed(get_tree())
	var change := 0.05
	if hunger <= 0.0:
		change = -0.5
	elif bed == null:
		change = -0.2
	elif job == Job.REST:
		change = 0.15
	change += _average_bond() / 100.0 * 0.05
	morale = clampf(morale + change * delta, 0.0, 100.0)
	if job in [Job.WOOD, Job.SCRAP, Job.FOOD] and _is_home() and not is_fleeing() and not is_bedridden():
		_work_left -= delta * productivity()


## Người chơi ngủ qua chừng này giây: vẫn đói, vẫn làm việc, vẫn tự lấy đồ ăn trong kho.
func pass_time(seconds: float) -> void:
	if is_member() and not is_dead:
		_feel_weather()
		_live(seconds)
		if not is_dead:
			_think()


func _think() -> void:
	_update_bonds()
	_feel_weather()
	_react_to_threat()
	var anchor: Node3D = bed if is_instance_valid(bed) else self
	if hunger < 50.0:
		var meal := Community.take_food(Community.nearest_storage(anchor))
		if meal:
			hunger = minf(hunger + meal.hunger_restore, 100.0)
			_take_in(meal)
	if morale <= 0.0:
		_leave()
	elif is_bedridden():
		pass
	elif job == Job.GUARD:
		_guard()
	elif _work_left <= 0.0:
		_work_left = work_seconds
		_deliver(Community.nearest_storage(anchor))


func _deliver(storage: Inventory) -> void:
	if storage == null:
		_notify("%s cần một rương kho gần giường để cất đồ" % display_name)
		return
	var amount := 2 if job == skill else 1
	match job:
		Job.WOOD:
			storage.add(load("res://resources/items/wood.tres"), amount * 3)
		Job.SCRAP:
			storage.add(load("res://resources/items/scrap.tres"), amount * 2)
		Job.FOOD:
			storage.add(load("res://resources/items/canned_food.tres"), amount)
			storage.add(load("res://resources/items/water_bottle.tres"), amount)


func _guard() -> void:
	for zombie: Zombie in get_tree().get_nodes_in_group(Zombie.GROUP):
		if zombie.global_position.distance_to(global_position) > guard_range:
			continue
		var from := global_position + Vector3.UP * 1.5
		var to := zombie.global_position + Vector3.UP * 0.4
		if get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, WORLD_MASK)):
			continue
		var away := zombie.global_position - global_position
		rotation.y = atan2(-away.x, -away.z)
		var damage := guard_damage * productivity() * (2.0 if skill == Job.GUARD else 1.0)
		(zombie.get_node("Damageable") as Damageable).apply_damage(damage, self)
		if zombie.state == Zombie.State.DEAD:
			for other in Community.members(get_tree()):
				if other != self and other._last_threat == zombie:
					other.change_bond(self, RESCUE_BOND)
		return


func _leave() -> void:
	_notify("%s đã bỏ đi vì quá chán nản" % display_name)
	_part_from_others(3.0, 0.2)
	queue_free()


## Rời cộng đồng. Ai cũng buồn `base` điểm, càng thân càng buồn thêm.
func _part_from_others(base: float, bond_weight: float) -> void:
	remove_from_group(Community.MEMBERS)
	bed = null
	for other in Community.members(get_tree()):
		other.morale = maxf(other.morale - base - maxf(other.bond_with(self), 0.0) * bond_weight, 0.0)


func _notify(text: String) -> void:
	var player: Player = get_tree().get_first_node_in_group("player")
	if player:
		player.notified.emit(text)


# --- Ốm đau ---

## Ốm nặng thì nằm nghỉ, không làm việc được.
func is_bedridden() -> bool:
	return illness.is_severe()


func symptoms_text() -> String:
	return ", ".join(illness.symptoms().map(Diagnosis.symptom_name)).to_lower()


func is_shivering() -> bool:
	return temperature.warmth < SHIVERING


## Người chơi cho dùng thuốc. Trả về false nếu lúc này không có tác dụng gì (để không phí).
func take_medicine(item: ItemData) -> bool:
	var helps_health := item.health_restore > 0.0 and health < max_health - 1.0
	if is_dead or not (helps_health or illness.can_treat(item, false)):
		return false
	illness.treat(item, false)
	health = minf(health + item.health_restore, max_health)
	_take_in(item)
	return true


func _take_in(item: ItemData) -> void:
	var state := item.state_text()
	illness.note("Đã dùng %s%s" % [item.display_name.to_lower(), " (%s)" % state.to_lower() if state else ""])
	illness.swallow(item.microbe_dose())


func _feel_weather() -> void:
	var clock: WorldClock = get_tree().get_first_node_in_group(WorldClock.GROUP)
	_chill = clock.chill(WorldClock.has_roof(self)) if clock else 0.0
	_is_near_fire = Campfire.is_warm_at(self)


func _advance_illness(delta: float) -> void:
	temperature.advance(delta, _chill, 0.0, CLOTHES, _is_near_fire, false)
	if is_shivering() and not _was_shivering:
		_notify("%s đang run vì lạnh. Giường cần mái che hoặc đống lửa" % display_name)
	_was_shivering = is_shivering()
	var is_resting := job == Job.REST or is_bedridden()
	illness.advance(delta, is_shivering(), 1.4 if hunger < 20.0 else 1.0, Illness.care_level(hunger > 50.0, not is_shivering(), is_resting))
	var harm := illness.damage_per_second() * delta
	if harm > 0.0:
		health = maxf(health - harm, 0.0)
		if health <= 0.0:
			_die("%s đã chết vì bệnh")


func _on_coughed() -> void:
	if not is_member():
		return
	Sfx.play_at(self, "cough", global_position, -6.0)
	Contagion.spread(self, illness, display_name)


# --- Bị tấn công ---

func is_fleeing() -> bool:
	return _flee_left > 0.0


func take_damage(amount: float) -> void:
	if is_dead:
		return
	illness.on_scratched(SCRATCH_RISK)
	health = maxf(health - amount, 0.0)
	if health <= 0.0:
		_die()
		return
	if _alert_left <= 0.0:
		_alert_left = ALERT_COOLDOWN
		_notify("%s đang bị zombie tấn công!" % display_name)
	_react_to_threat()


func _die(message := "%s đã chết") -> void:
	is_dead = true
	_notify(message % display_name)
	_part_from_others(10.0, 0.4)
	remove_from_group(GROUP)
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	var tween := create_tween()
	tween.tween_property($Model, "rotation:x", PI / 2.0, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property($Model, "position:y", 0.15, 0.45)
	tween.tween_interval(20.0)
	tween.tween_callback(queue_free)


## Bị zombie đuổi thì chạy, ưu tiên về phía người canh gác. Người canh gác đứng lại bắn.
func _react_to_threat() -> void:
	if job == Job.GUARD:
		return
	var threat: Zombie = null
	for zombie: Zombie in get_tree().get_nodes_in_group(Zombie.GROUP):
		if zombie.prey() == self and (threat == null or global_position.distance_squared_to(zombie.global_position)
				< global_position.distance_squared_to(threat.global_position)):
			threat = zombie
	if threat == null:
		return
	_flee_left = FLEE_SECONDS
	_last_threat = threat
	var away := global_position - threat.global_position
	away.y = 0.0
	away = away.normalized() if not away.is_zero_approx() else global_basis.z
	var goal := global_position + away * FLEE_DISTANCE
	var best := GUARD_HELP_RANGE
	for other in Community.members(get_tree()):
		var to_guard := other.global_position - global_position
		# Không chạy ngược qua mặt zombie để tới chỗ người canh gác.
		if (other != self and other.job == Job.GUARD and to_guard.length() < best and to_guard.length() > 3.0
				and to_guard.normalized().dot(away) > -0.3):
			best = to_guard.length()
			goal = other.global_position
	_agent.target_position = NavigationServer3D.map_get_closest_point(_agent.get_navigation_map(), goal)


# --- Quan hệ ---

func bond_with(other: Survivor) -> float:
	return _bonds.get(other.get_instance_id(), 0.0)


func change_bond(other: Survivor, amount: float) -> void:
	_bonds[other.get_instance_id()] = clampf(bond_with(other) + amount, -100.0, 100.0)


# Chạy mỗi THINK_INTERVAL: làm chung việc thì thân dần, đói thì cáu, còn lại tùy tính cách hai người.
func _update_bonds() -> void:
	for other in Community.members(get_tree()):
		if other == self:
			continue
		var change := 0.03 * (_sociability() + other._sociability())
		if job != Job.REST and job == other.job:
			change += 0.1
		if hunger < 20.0:
			change -= 0.2
		change_bond(other, change * THINK_INTERVAL)


func _sociability() -> int:
	match personality:
		Personality.FRIENDLY:
			return 1
		Personality.WARY:
			return -1
	return 0


func _average_bond() -> float:
	var total := 0.0
	var count := 0
	for other in Community.members(get_tree()):
		if other != self:
			total += bond_with(other)
			count += 1
	return total / count if count > 0 else 0.0


# --- Đi lại ---

func _is_home() -> bool:
	return is_instance_valid(bed) and global_position.distance_to(bed.global_position) < 8.0


func _go_home() -> void:
	_agent.target_position = bed.global_position + Vector3(randf_range(-1.0, 1.0), 0, randf_range(-1.0, 1.0)).normalized() * 1.6


func _walk(delta: float) -> void:
	var direction := Vector3.ZERO
	if NavigationServer3D.map_get_iteration_id(_agent.get_navigation_map()) > 0:
		if not _agent.is_navigation_finished():
			direction = _agent.get_next_path_position() - global_position
			direction.y = 0.0
			direction = direction.normalized()
		elif is_member() and is_instance_valid(bed):
			_wait_left -= delta
			if _wait_left <= 0.0:
				_wait_left = randf_range(4.0, 12.0)
				_go_home()
	var speed := run_speed if is_fleeing() else walk_speed
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	velocity.y = 0.0 if is_on_floor() else velocity.y - _gravity * delta
	if direction != Vector3.ZERO:
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 1.0 - exp(-7.0 * delta))
	if direction != Vector3.ZERO or not is_on_floor():
		var before := global_position
		move_and_slide()
		Interactable.open_door_in_way(self)
		var is_stuck := direction != Vector3.ZERO and before.distance_to(global_position) < speed * delta * 0.2
		_stuck_time = _stuck_time + delta if is_stuck else 0.0
		if _stuck_time > STUCK_SECONDS:
			_stuck_time = 0.0
			global_position = global_position.move_toward(_agent.get_next_path_position(), 2.5) + Vector3.UP * 0.05
	_walk_phase += velocity.length() * delta * 3.0
	var swing := sin(_walk_phase) * (0.85 if is_fleeing() else 0.5) if direction != Vector3.ZERO else 0.0
	# Nhún theo bước, chúi người tới trước khi bỏ chạy.
	var is_moving := direction != Vector3.ZERO
	var settle := 1.0 - exp(-10.0 * delta)
	$Model.position.y = -absf(sin(_walk_phase)) * 0.035 if is_moving else 0.0
	$Model.rotation.x = lerpf($Model.rotation.x, -0.22 if is_moving and is_fleeing() else 0.0, settle)
	$Model/LegLeft.rotation.x = swing
	$Model/LegRight.rotation.x = -swing
	$Model/ArmLeft.rotation.x = -swing
	$Model/ArmRight.rotation.x = PI / 2.0 if job == Job.GUARD else swing
