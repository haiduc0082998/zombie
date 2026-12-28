class_name SurvivalStats
extends Node
## Sức khỏe, đói, khát, thể lực của người chơi. Mọi chỉ số chạy từ 0 đến 100, 100 là tốt nhất
## (hunger = 100 nghĩa là no, thirst = 100 nghĩa là đủ nước).

signal changed
signal died
## Mất máu vì sát thương (khác với mất máu do đói khát).
signal hurt
## Sát thương do va đập: đòn đánh, đạn, nổ, té ngã. Khói độc và lửa không tính.
signal struck

const MAX_VALUE := 100.0
## Khi đang tăng lực: mức tốn sức lúc chạy và tốc độ hồi thể lực được nhân với hai số này.
const ENERGY_DRAIN := 0.45
const ENERGY_REGEN := 1.6
## Trúng độc nhiều lần thì cộng dồn tới chừng này giây.
const MAX_POISON_SECONDS := 20.0

@export var health := 100.0
@export var hunger := 70.0
@export var thirst := 60.0
## Dùng để chạy và tông cửa, tự hồi khi nghỉ.
@export var stamina := 100.0
## Thân nhiệt: 100 là ấm.
@export var warmth := 100.0

@export_group("Tốc độ mỗi giây")
@export var hunger_drain := 0.17
@export var thirst_drain := 0.25
## Hệ số nhân mức tiêu hao khi chạy.
@export var sprint_drain_multiplier := 2.0
## Máu mất mỗi giây cho từng chỉ số đã cạn.
@export var starving_damage := 1.0
@export var health_regen := 0.5
@export var bleed_damage := 1.0
## Máu mất mỗi giây khi trúng độc.
@export var poison_damage := 1.5
@export var stamina_drain := 12.0
@export var stamina_regen := 14.0
## Thân nhiệt mất mỗi giây khi `chill` = 1 và không mặc gì ấm.
@export var warmth_drain := 0.55
@export var warmth_regen := 1.2
@export var fire_warmth_regen := 8.0
@export var freezing_damage := 1.0

@export_group("Ngưỡng")
## Máu chỉ hồi khi cả đói và khát trên mức này.
@export var regen_threshold := 50.0
## Khát dưới mức này thì đi chậm dần.
@export var slow_threshold := 25.0
## Lạnh dưới mức này thì run: thể lực hồi chậm, máu không tự hồi.
@export var shiver_threshold := 35.0
## Hơi lạnh còn lại dưới mức này thì cơ thể tự ấm lên được.
@export var comfortable_chill := 0.25
@export var min_speed_multiplier := 0.6
## Nghỉ chừng này giây sau khi gắng sức thì thể lực mới bắt đầu hồi.
@export var stamina_regen_delay := 0.8
## Vết cắn tự khô sau chừng này giây nếu không băng.
@export var bleed_seconds := 30.0
## Đã kiệt sức thì phải hồi tới mức này mới chạy lại được.
@export var recovered_stamina := 20.0

var is_sprinting := false
var is_dead := false
var is_exhausted := false
var bleed_left := 0.0
var poison_left := 0.0
## Tỉ lệ sát thương đòn đánh được giáp chặn.
var protection := 0.0
## Trời lạnh cỡ nào ở chỗ đang đứng, do WorldClock đặt. 0 = không lạnh, 1 = đêm ngoài trời.
var chill := 0.0
## Tỉ lệ hơi lạnh được quần áo cản.
var insulation := 0.0
var is_near_fire := false
## Còn tăng lực trong chừng này giây (nước tăng lực, nước có ga).
var energy_left := 0.0

## Viêm, nhiễm trùng, cảm lạnh, viêm phổi.
var illness := Illness.new()
var illness_state: Array:
	get:
		return illness.state
	set(value):
		illness.state = value

var _rest_time := 0.0


func _physics_process(delta: float) -> void:
	advance(delta)


## Cho chỉ số trôi qua `delta` giây.
func advance(delta: float) -> void:
	if is_dead:
		return
	var drain := delta * (sprint_drain_multiplier if is_sprinting else 1.0)
	hunger = maxf(hunger - hunger_drain * drain, 0.0)
	thirst = maxf(thirst - thirst_drain * drain, 0.0)

	_advance_stamina(delta)
	_advance_warmth(delta)
	illness.advance(delta, is_shivering())

	var health_rate := 0.0
	if hunger <= 0.0:
		health_rate -= starving_damage
	if thirst <= 0.0:
		health_rate -= starving_damage
	if warmth <= 0.0:
		health_rate -= freezing_damage
	if hunger > regen_threshold and thirst > regen_threshold and not is_shivering() and not illness.blocks_healing():
		health_rate = health_regen
	health_rate -= illness.damage_per_second()
	# Đang chảy máu thì không hồi được.
	if is_bleeding():
		bleed_left -= delta
		if bleed_left <= 0.0:
			illness.on_wound_dried()
		health_rate = minf(health_rate, 0.0) - bleed_damage
	if is_poisoned():
		poison_left = maxf(poison_left - delta, 0.0)
		health_rate = minf(health_rate, 0.0) - poison_damage
	_set_health(health + health_rate * delta)
	changed.emit()


func start_bleeding() -> void:
	bleed_left = bleed_seconds
	illness.is_wound_clean = false
	changed.emit()


func is_bleeding() -> bool:
	return bleed_left > 0.0


func add_poison(seconds: float) -> void:
	poison_left = minf(poison_left + seconds, MAX_POISON_SECONDS)
	changed.emit()


func is_poisoned() -> bool:
	return poison_left > 0.0


func is_shivering() -> bool:
	return warmth < shiver_threshold


func _advance_warmth(delta: float) -> void:
	var felt := chill * (1.0 - insulation)
	if is_near_fire:
		warmth += fire_warmth_regen * delta
	elif felt <= comfortable_chill:
		warmth += warmth_regen * delta
	else:
		warmth -= warmth_drain * felt * delta
	warmth = clampf(warmth, 0.0, MAX_VALUE)


func is_energized() -> bool:
	return energy_left > 0.0


func _advance_stamina(delta: float) -> void:
	energy_left = maxf(energy_left - delta, 0.0)
	if is_sprinting:
		_use_stamina(stamina_drain * delta * (ENERGY_DRAIN if is_energized() else 1.0))
		return
	_rest_time += delta
	if _rest_time >= stamina_regen_delay:
		# Đói, khát hoặc lạnh thì hồi chậm một nửa.
		var weak := hunger < slow_threshold or thirst < slow_threshold or is_shivering()
		stamina = minf(stamina + stamina_regen * (0.5 if weak else 1.0) * (ENERGY_REGEN if is_energized() else 1.0)
				* illness.stamina_multiplier() * delta, MAX_VALUE)
	if stamina >= recovered_stamina:
		is_exhausted = false


## Trả về false (và không trừ gì) nếu không đủ sức.
func spend_stamina(amount: float) -> bool:
	if stamina < amount:
		return false
	_use_stamina(amount)
	changed.emit()
	return true


func can_sprint() -> bool:
	return not is_exhausted and stamina > 0.0


func _use_stamina(amount: float) -> void:
	_rest_time = 0.0
	stamina = maxf(stamina - amount, 0.0)
	if stamina <= 0.0:
		is_exhausted = true


## `ignores_armor`: giáp không đỡ được, ví dụ khi ngã. `is_hit`: false với khói độc và lửa.
func take_damage(amount: float, ignores_armor := false, is_hit := true) -> void:
	if is_dead:
		return
	_set_health(health - amount * (1.0 if ignores_armor else 1.0 - protection))
	changed.emit()
	hurt.emit()
	if is_hit:
		struck.emit()


static func is_consumable(item: ItemData) -> bool:
	return (item.hunger_restore > 0.0 or item.thirst_restore > 0.0 or item.health_restore > 0.0
			or item.stamina_restore > 0.0 or item.energy_seconds > 0.0
			or item.is_antiseptic or item.is_antibiotic or item.cures_cold or item.relief_seconds > 0.0)


## Trả về false nếu vật phẩm không có tác dụng lúc này (để không phí đồ).
func consume(item: ItemData) -> bool:
	var helps_hunger := item.hunger_restore > 0.0 and hunger < MAX_VALUE - 1.0
	var helps_thirst := item.thirst_restore > 0.0 and thirst < MAX_VALUE - 1.0
	var helps_health := item.health_restore > 0.0 and health < MAX_VALUE - 1.0
	var helps_bleeding := item.stops_bleeding and is_bleeding()
	var helps_poison := item.cures_poison and is_poisoned()
	var helps_illness := illness.can_treat(item, is_bleeding())
	var helps_stamina := ((item.stamina_restore > 0.0 and stamina < MAX_VALUE - 1.0)
			or (item.energy_seconds > 0.0 and energy_left < item.energy_seconds * 0.5))
	if is_dead or not (helps_hunger or helps_thirst or helps_health or helps_bleeding or helps_poison or helps_illness or helps_stamina):
		return false
	stamina = minf(stamina + item.stamina_restore, MAX_VALUE)
	if stamina >= recovered_stamina:
		is_exhausted = false
	energy_left = maxf(energy_left, item.energy_seconds)
	hunger = clampf(hunger + item.hunger_restore, 0.0, MAX_VALUE)
	thirst = clampf(thirst + item.thirst_restore, 0.0, MAX_VALUE)
	if helps_illness:
		illness.treat(item, is_bleeding())
	if helps_bleeding:
		bleed_left = 0.0
	if helps_poison:
		poison_left = 0.0
	_set_health(health + item.health_restore)
	changed.emit()
	return true


func speed_multiplier() -> float:
	return lerpf(min_speed_multiplier, 1.0, clampf(thirst / slow_threshold, 0.0, 1.0)) * illness.speed_multiplier()


func _set_health(value: float) -> void:
	health = clampf(value, 0.0, MAX_VALUE)
	if health <= 0.0 and not is_dead:
		is_dead = true
		died.emit()
