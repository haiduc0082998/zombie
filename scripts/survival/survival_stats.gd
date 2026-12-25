class_name SurvivalStats
extends Node
## Sức khỏe, đói, khát của người chơi. Mọi chỉ số chạy từ 0 đến 100, 100 là tốt nhất
## (hunger = 100 nghĩa là no, thirst = 100 nghĩa là đủ nước).

signal changed
signal died
## Bị đánh trúng (khác với mất máu do đói khát).
signal hurt

const MAX_VALUE := 100.0

@export var health := 100.0
@export var hunger := 70.0
@export var thirst := 60.0

@export_group("Tốc độ mỗi giây")
@export var hunger_drain := 0.17
@export var thirst_drain := 0.25
## Hệ số nhân mức tiêu hao khi chạy.
@export var sprint_drain_multiplier := 2.0
## Máu mất mỗi giây cho từng chỉ số đã cạn.
@export var starving_damage := 1.0
@export var health_regen := 0.5

@export_group("Ngưỡng")
## Máu chỉ hồi khi cả đói và khát trên mức này.
@export var regen_threshold := 50.0
## Khát dưới mức này thì đi chậm dần.
@export var slow_threshold := 25.0
@export var min_speed_multiplier := 0.6

var is_sprinting := false
var is_dead := false
## Tỉ lệ sát thương đòn đánh được giáp chặn.
var protection := 0.0


func _physics_process(delta: float) -> void:
	advance(delta)


## Cho chỉ số trôi qua `delta` giây.
func advance(delta: float) -> void:
	if is_dead:
		return
	var drain := delta * (sprint_drain_multiplier if is_sprinting else 1.0)
	hunger = maxf(hunger - hunger_drain * drain, 0.0)
	thirst = maxf(thirst - thirst_drain * drain, 0.0)

	var health_rate := 0.0
	if hunger <= 0.0:
		health_rate -= starving_damage
	if thirst <= 0.0:
		health_rate -= starving_damage
	if hunger > regen_threshold and thirst > regen_threshold:
		health_rate = health_regen
	_set_health(health + health_rate * delta)
	changed.emit()


func take_damage(amount: float) -> void:
	if is_dead:
		return
	_set_health(health - amount * (1.0 - protection))
	changed.emit()
	hurt.emit()


## Trả về false nếu vật phẩm không có tác dụng lúc này (để không phí đồ).
func consume(item: ItemData) -> bool:
	var helps_hunger := item.hunger_restore > 0.0 and hunger < MAX_VALUE - 1.0
	var helps_thirst := item.thirst_restore > 0.0 and thirst < MAX_VALUE - 1.0
	if is_dead or not (helps_hunger or helps_thirst):
		return false
	hunger = clampf(hunger + item.hunger_restore, 0.0, MAX_VALUE)
	thirst = clampf(thirst + item.thirst_restore, 0.0, MAX_VALUE)
	changed.emit()
	return true


func speed_multiplier() -> float:
	return lerpf(min_speed_multiplier, 1.0, clampf(thirst / slow_threshold, 0.0, 1.0))


func _set_health(value: float) -> void:
	health = clampf(value, 0.0, MAX_VALUE)
	if health <= 0.0 and not is_dead:
		is_dead = true
		died.emit()
