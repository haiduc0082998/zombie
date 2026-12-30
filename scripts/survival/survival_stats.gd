class_name SurvivalStats
extends Node
## Sức khỏe, đói, khát, thể lực của người chơi. Mọi chỉ số chạy từ 0 đến 100, 100 là tốt nhất
## (hunger = 100 nghĩa là no, thirst = 100 nghĩa là đủ nước).
## Mỗi mảng của cơ thể là một module riêng (Hydration, BodyHeat, Nutrition, Rest, Immunity, Illness);
## lớp này cho chúng chạy, nối chúng với nhau và giữ tên cũ (`thirst`, `warmth`...) cho phần còn lại của game.

signal changed
signal died
## Mất máu vì sát thương (khác với mất máu do đói khát).
signal hurt
## Sát thương do va đập: đòn đánh, đạn, nổ, té ngã. Khói độc và lửa không tính.
signal struck
## Vừa mắc một tình trạng mới; kèm lý do và cách xử lý, xem BodyReport.
signal noticed(message: String)

const MAX_VALUE := 100.0
## Khi đang tăng lực: mức tốn sức lúc chạy và tốc độ hồi thể lực được nhân với hai số này.
const ENERGY_DRAIN := 0.45
const ENERGY_REGEN := 1.6
## Trúng độc nhiều lần thì cộng dồn tới chừng này giây.
const MAX_POISON_SECONDS := 20.0
## Khi ngủ: ăn uống tiêu chậm lại, vết thương lành nhanh hơn.
const ASLEEP_EFFORT := 0.6
const ASLEEP_HEALING := 2.0
const REPORT_INTERVAL := 0.5
## Uống nước đầy hóa chất thì trúng độc chừng này giây.
const CHEMICAL_POISON_SECONDS := 25.0
const CHEMICAL_UPSET := 80.0
const OVERDOSE_POISON_SECONDS := 10.0
## Còn dưới mức này thì cơ thể mới nhận thêm muối, đạm, vitamin khi đã no.
const NUTRIENT_WANTED := 60.0
## Hai câu báo cách nhau ít nhất chừng này giây; khỏi rồi mắc lại quá nhanh thì không báo lại.
const NOTICE_GAP := 4.0
const NOTICE_REPEAT := 90.0

@export var health := 100.0
## Dùng để chạy và tông cửa, tự hồi khi nghỉ.
@export var stamina := 100.0

@export_group("Tốc độ mỗi giây")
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
@export var freezing_damage := 1.0

@export_group("Ngưỡng")
## Máu chỉ hồi khi cả đói và khát trên mức này.
@export var regen_threshold := 50.0
## Khát dưới mức này thì đi chậm dần.
@export var slow_threshold := 25.0
## Lạnh dưới mức này thì run: thể lực hồi chậm, máu không tự hồi.
@export var shiver_threshold := 35.0
@export var min_speed_multiplier := 0.6
## Nghỉ chừng này giây sau khi gắng sức thì thể lực mới bắt đầu hồi.
@export var stamina_regen_delay := 0.8
## Vết cắn tự khô sau chừng này giây nếu không băng.
@export var bleed_seconds := 30.0
## Đã kiệt sức thì phải hồi tới mức này mới chạy lại được.
@export var recovered_stamina := 20.0

## Nước và muối khoáng, thân nhiệt, dinh dưỡng, giấc ngủ, đề kháng.
var hydration := Hydration.new()
var temperature := BodyHeat.new()
var nutrition := Nutrition.new()
var rest := Rest.new()
var immunity := Immunity.new()

var hunger: float:
	get:
		return nutrition.energy
	set(value):
		nutrition.energy = value
var hunger_drain: float:
	get:
		return nutrition.energy_drain
	set(value):
		nutrition.energy_drain = value
var thirst: float:
	get:
		return hydration.water
	set(value):
		hydration.water = value
var thirst_drain: float:
	get:
		return hydration.water_drain
	set(value):
		hydration.water_drain = value
## 100 là ấm.
var warmth: float:
	get:
		return temperature.warmth
	set(value):
		temperature.warmth = value
## Các chỉ số thêm ở giai đoạn 7, để lưu và tải; bản lưu cũ không có mục này thì giữ mức ban đầu.
var body_state: Array:
	get:
		return [hydration.salt, temperature.heat, nutrition.protein, nutrition.vitamins, rest.value, immunity.level]
	set(value):
		# Bản lưu cũ có thể thiếu vài số ở cuối.
		value = value + body_state.slice(value.size())
		hydration.salt = value[0]
		temperature.heat = value[1]
		nutrition.protein = value[2]
		nutrition.vitamins = value[3]
		rest.value = value[4]
		immunity.level = value[5]
		_refresh_report()

var is_sprinting := false
var is_asleep := false
var is_dead := false
## Mã gian lận, xem Cheats: không mất máu, đói, khát; và zombie, cướp, xe địch không thấy.
var is_invincible := false
var is_unseen := false
var is_exhausted := false
var bleed_left := 0.0
var poison_left := 0.0
## Tỉ lệ sát thương đòn đánh được giáp chặn.
var protection := 0.0
## Trời lạnh cỡ nào ở chỗ đang đứng, do WorldClock đặt. 0 = không lạnh, 1 = đêm ngoài trời.
var chill := 0.0
## Trời nóng cỡ nào ở chỗ đang đứng, do WorldClock đặt. 0 = mát, 1 = giữa trưa sa mạc.
var hotness := 0.0
## Tỉ lệ hơi lạnh được quần áo cản. Trời nóng thì nó giữ nhiệt lại.
var insulation := 0.0
var is_near_fire := false
## Còn tăng lực trong chừng này giây (nước tăng lực, nước có ga).
var energy_left := 0.0

## Bệnh, triệu chứng và thuốc.
var illness := Illness.new()
var illness_state: Array:
	get:
		return illness.state
	set(value):
		illness.state = value

## Các tình trạng đang có, xem BodyReport.
var conditions: Array[StringName] = []

var _rest_time := 0.0
var _time := 0.0
var _report_left := 0.0
var _notice_left := 0.0
var _told: Dictionary[StringName, float] = {}


func _physics_process(delta: float) -> void:
	advance(delta)


## Cho chỉ số trôi qua `delta` giây.
func advance(delta: float) -> void:
	if is_dead:
		return
	if is_invincible:
		restore()
		_advance_report(delta)
		return
	var effort := ASLEEP_EFFORT if is_asleep else sprint_drain_multiplier if is_sprinting else 1.0
	nutrition.advance(delta, effort)
	hydration.advance(delta, effort, is_sprinting, temperature.sweat() + illness.fluid_loss())
	_advance_stamina(delta)
	temperature.advance(delta, chill, hotness, insulation, is_near_fire, is_sprinting)
	if not is_asleep:
		rest.advance(delta)
	immunity.advance(delta, Immunity.target(rest.value, nutrition.protein, nutrition.vitamins, hunger, thirst))
	illness.advance(delta, is_shivering(), immunity.risk(), care())

	var health_rate := 0.0
	if hunger <= 0.0:
		health_rate -= starving_damage
	if thirst <= 0.0:
		health_rate -= starving_damage
	if warmth <= 0.0:
		health_rate -= freezing_damage
	if hunger > regen_threshold and thirst > regen_threshold and not is_shivering() and not illness.blocks_healing():
		health_rate = health_regen * nutrition.healing_multiplier() * (ASLEEP_HEALING if is_asleep else 1.0)
	health_rate -= illness.damage_per_second() + temperature.damage_per_second()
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
	_advance_report(delta)
	changed.emit()


## Ngủ `seconds` giây, bằng `hours` giờ trong game.
func sleep(seconds: float, hours: float) -> void:
	is_asleep = true
	# Đói hay khát thì ngủ chập chờn.
	rest.sleep(hours, 0.7 if hunger < slow_threshold or thirst < slow_threshold else 1.0)
	var left := seconds
	while left > 0.0 and not is_dead:
		advance(minf(left, 1.0))
		left -= 1.0
	is_asleep = false


func _advance_report(delta: float) -> void:
	_time += delta
	_notice_left -= delta
	_report_left -= delta
	if _report_left > 0.0:
		return
	_report_left = REPORT_INTERVAL
	_refresh_report()
	for id: StringName in _told.keys():
		if not conditions.has(id) and _time - _told[id] > NOTICE_REPEAT:
			_told.erase(id)
	# Đang ngủ thì để dành, dậy rồi mới báo.
	if _notice_left > 0.0 or is_asleep:
		return
	for id in conditions:
		if not _told.has(id):
			_told[id] = _time
			_notice_left = NOTICE_GAP
			noticed.emit(BodyReport.advice(id))
			return


func _refresh_report() -> void:
	conditions = BodyReport.active(self)


## Nghỉ, ấm, ăn uống đủ thì bệnh mau khỏi, xem Illness.care_level().
func care() -> float:
	return Illness.care_level(hunger > regen_threshold and thirst > regen_threshold, not is_shivering() and not temperature.is_hot(), is_asleep)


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
				* illness.stamina_multiplier() * hydration.stamina_multiplier() * temperature.stamina_multiplier()
				* rest.stamina_multiplier(is_energized()) * delta, MAX_VALUE)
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
	if is_dead or is_invincible:
		return
	_set_health(health - amount * (1.0 if ignores_armor else 1.0 - protection))
	changed.emit()
	hurt.emit()
	if is_hit:
		struck.emit()


static func is_consumable(item: ItemData) -> bool:
	return (item.hunger_restore > 0.0 or item.thirst_restore > 0.0 or item.health_restore > 0.0
			or item.stamina_restore > 0.0 or item.energy_seconds > 0.0 or item.salt_restore > 0.0 or item.vitamin_restore > 0.0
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
	# No rồi vẫn ăn thêm được nếu đang thiếu chất mà món này có.
	var helps_nutrition := (item.salt_restore > 0.0 and hydration.salt < NUTRIENT_WANTED
			or item.protein_restore > 0.0 and nutrition.protein < NUTRIENT_WANTED
			or item.vitamin_restore > 0.0 and nutrition.vitamins < NUTRIENT_WANTED)
	if is_dead or not (helps_nutrition or helps_hunger or helps_thirst or helps_health or helps_bleeding or helps_poison or helps_illness or helps_stamina):
		return false
	stamina = minf(stamina + item.stamina_restore, MAX_VALUE)
	if stamina >= recovered_stamina:
		is_exhausted = false
	energy_left = maxf(energy_left, item.energy_seconds)
	var share := item.nutrient_factor()
	nutrition.take(item.hunger_restore * share, item.protein_restore * share, item.vitamin_restore * share)
	hydration.take(item.thirst_restore, item.salt_restore)
	temperature.drink(item.thirst_restore)
	# Uống thuốc giảm đau cho lại sức thì cũng tính là một liều.
	if (helps_illness or Illness.is_drug(item)) and illness.treat(item, is_bleeding()):
		add_poison(OVERDOSE_POISON_SECONDS)
	illness.note(_intake_text(item))
	if helps_bleeding:
		bleed_left = 0.0
	if helps_poison:
		poison_left = 0.0
	illness.swallow(item.microbe_dose())
	if item.chemical_dose() > 0.0:
		add_poison(item.chemical_dose() * CHEMICAL_POISON_SECONDS)
		illness.irritate(item.chemical_dose() * CHEMICAL_UPSET)
	_set_health(health + item.health_restore)
	_refresh_report()
	changed.emit()
	return true


# Để lúc khám còn nhớ lại được đã ăn uống gì.
func _intake_text(item: ItemData) -> String:
	var state := item.state_text()
	return "Đã dùng %s%s" % [item.display_name.to_lower(), " (%s)" % state.to_lower() if state else ""]


func speed_multiplier() -> float:
	return lerpf(min_speed_multiplier, 1.0, clampf(thirst / slow_threshold, 0.0, 1.0)) * illness.speed_multiplier() \
			* hydration.speed_multiplier() * temperature.speed_multiplier() * rest.speed_multiplier(is_energized())


## Tay run vì thiếu ngủ, 0 tới 1: súng lắc và đạn tản ra.
func tremor() -> float:
	return rest.tremor(is_energized())


## Đầy mọi chỉ số, hết bệnh, hết chảy máu.
func restore() -> void:
	if is_dead:
		return
	nutrition.energy = MAX_VALUE
	nutrition.protein = MAX_VALUE
	nutrition.vitamins = MAX_VALUE
	hydration.water = MAX_VALUE
	hydration.salt = MAX_VALUE
	temperature.warmth = MAX_VALUE
	temperature.heat = 0.0
	rest.value = MAX_VALUE
	illness.state = []
	bleed_left = 0.0
	poison_left = 0.0
	is_exhausted = false
	stamina = MAX_VALUE
	_set_health(MAX_VALUE)
	changed.emit()


## Kẻ địch có nhắm vào người chơi được không.
func is_target() -> bool:
	return not is_dead and not is_unseen


func _set_health(value: float) -> void:
	health = clampf(value, 0.0, MAX_VALUE)
	if health <= 0.0 and not is_dead:
		is_dead = true
		died.emit()
