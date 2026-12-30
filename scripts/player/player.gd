class_name Player
extends CharacterBody3D
## Điều khiển góc nhìn thứ nhất: di chuyển, nhìn, tương tác, túi đồ và dùng súng.

## Phát khi lời nhắc tương tác thay đổi; chuỗi rỗng = không nhìn vào vật nào.
signal prompt_changed(text: String)
## Thông báo ngắn cho người chơi.
signal notified(text: String)

const DROP_DISTANCE := 0.9
## Theo thứ tự ô vũ khí trong Equipment.Slot.
const WEAPON_ACTIONS: Array[StringName] = [&"weapon_1", &"weapon_2", &"weapon_3", &"weapon_4"]

## Zombie nghe thấy tiếng chạy trong bán kính này.
const SPRINT_NOISE_RADIUS := 7.0
const SPRINT_NOISE_INTERVAL := 0.5
## Đi được chừng này mét thì nghe một bước chân.
const STEP_LENGTH := 1.7
const LANDING_SPEED := 4.0
## Tiếp đất nhanh hơn mức này (rơi khoảng 5,5 m) thì đau.
const SAFE_FALL_SPEED := 10.5
const FALL_DAMAGE_PER_SPEED := 9.0
## Phải lao nhanh chừng này mới tính là tông cửa.
const RAM_MIN_SPEED := 2.6
const RAM_KNOCKBACK := 3.5
const RAM_STAGGER_SECONDS := 0.35
const KICK_WINDUP := 0.3
const KICK_RECOVERY := 0.35
## Đứng cách cửa chừng này thì bàn chân vừa chạm khi duỗi thẳng.
const KICK_DISTANCE := 0.98
const KICK_STEP_SPEED := 4.0
const THROW_COOLDOWN := 0.7
const THERMOMETER := &"thermometer"
const EMPTY_BOTTLE := &"empty_bottle"
const FLY_SPEED := 12.0
const RISKY_MSEC := 6000
const OVERDOSE_WARNING := "Trong người còn nhiều %s, dùng thêm là quá liều. Nhấn lần nữa nếu vẫn muốn"

@export var walk_speed := 3.5
@export var sprint_speed := 5.5
@export var acceleration := 30.0
@export var air_acceleration := 8.0
@export var jump_velocity := 4.2
## Radian trên mỗi pixel chuột.
@export var mouse_sensitivity := 0.0025
## Trang bị có sẵn khi bắt đầu chơi.
@export var starting_gear: Array[ItemData] = []

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _focused: Interactable
var _focused_piece: BuildingPiece
## Món đồ đang nhìn có thể dời bằng phím C.
var _focused_movable: Node3D
var _last_looked: Node
var _prompt := ""
var _base_fov := 0.0
var _pocket_slots := 0
var _step_noise_left := 0.0
var _step_distance := 0.0
var _stagger_left := 0.0
## Cánh cửa đang đạp dở; null nếu không đạp.
var _kick_door: Node3D
var _kick_left := 0.0
var _on_menu_closed := Callable()
## Chiếc xe đang lái; null nếu đi bộ.
var vehicle: Jeep
## Loại lựu đạn sẽ ném khi nhấn G.
var throwable: ThrowableData
var _throw_left := 0.0
## Món thuốc vừa bị cảnh báo quá liều.
var _risky_item: ItemData
var _risky_until := 0
## Dấu tự đặt trên bản đồ, xem MapMarks.
var marks: Array[Dictionary] = []
var notebook := LabNotebook.new()
## Mã gian lận, xem Cheats.
var is_flying := false
var speed_cheat := 1.0

@onready var stats: SurvivalStats = $Stats
@onready var inventory: Inventory = $Inventory
@onready var equipment: Equipment = $Equipment
@onready var weapon: WeaponHolder = $Camera/Weapon
@onready var builder: Builder = $Builder
@onready var _camera: Camera3D = $Camera
@onready var climber: Climber = $Climber
@onready var flashlight: Flashlight = $Camera/Flashlight
@onready var grapple: Grapple = $Grapple
@onready var _view: ViewMotion = $ViewMotion
@onready var _ray: RayCast3D = $Camera/InteractionRay
@onready var _hud: HUD = $HUD


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_base_fov = _camera.fov
	# Biến chung của mọi zombie, tải lại game thì phải tự tắt.
	Zombie.is_frozen = false
	_pocket_slots = inventory.capacity
	weapon.bind(self, inventory, equipment)
	weapon.fired.connect(_on_weapon_fired)
	weapon.swung.connect(_view.play_strike)
	weapon.discarded.connect(_on_weapon_discarded)
	_hud.bind(self)
	_hud.build_menu.chosen.connect(_on_building_chosen)
	_hud.inventory_panel.use_requested.connect(use_slot)
	_hud.inventory_panel.drop_requested.connect(drop_slot)
	_hud.inventory_panel.unequip_requested.connect(unequip)
	_hud.inventory_panel.drop_equipped_requested.connect(drop_equipped)
	_hud.inventory_panel.detach_requested.connect(detach)
	_hud.keypad.solved.connect(_close_menus)
	_hud.body_panel.exam_requested.connect(open_exam)
	_hud.community_panel.exam_requested.connect(open_exam)
	stats.died.connect(_on_died)
	stats.hurt.connect(Sfx.play.bind(self, "hurt", 0.0, 0.08))
	stats.illness.worsened.connect(func(message: String) -> void: notified.emit(message + " (J: khám)"))
	stats.illness.recovered.connect(notified.emit)
	stats.illness.worsened.connect(_log_illness)
	stats.illness.recovered.connect(func(message: String) -> void: notebook.add_event(message, time_text()))
	stats.noticed.connect(notified.emit)
	stats.illness.coughed.connect(_on_coughed)
	grapple.changed.connect(_on_grapple_changed)
	for item in starting_gear:
		pick_up(item.make_instance(), 1)


# Xử lý ở _input vì giao diện sẽ nuốt phím Tab trước khi tới _unhandled_input.
func _input(event: InputEvent) -> void:
	if stats.is_dead:
		return
	if grapple.is_active():
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F:
			grapple.push()
			_view.play_push()
		# Đang giằng co thì chưa làm được việc khác.
		if event is InputEventKey and event.physical_keycode != KEY_ESCAPE:
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F1:
		if _hud.cheat_panel.visible:
			_close_menus()
		else:
			open_cheats()
		get_viewport().set_input_as_handled()
		return
	# Đang gõ chữ trong sổ hay bảng gian lận thì phím nào cũng là chữ, trừ Esc.
	if (_hud.notebook_panel.is_typing() or _hud.cheat_panel.is_typing()) and not (event is InputEventKey and event.physical_keycode == KEY_ESCAPE):
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_L:
		if _hud.notebook_panel.visible:
			_close_menus()
		else:
			open_notebook()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("build") and vehicle == null:
		_toggle_build_menu()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("community"):
		if _hud.community_panel.visible:
			_close_menus()
		else:
			open_community()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_M:
		if _hud.map_panel.visible:
			_close_menus()
		else:
			open_map()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_J:
		if _hud.body_panel.visible:
			_close_menus()
		else:
			open_body()
		get_viewport().set_input_as_handled()
		return
	if ((_hud.is_menu_open() or builder.current) and event is InputEventKey
			and event.pressed and event.physical_keycode == KEY_ESCAPE):
		_close_menus()
		get_viewport().set_input_as_handled()
		return
	if _hud.crafting_panel.visible and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E:
		_close_menus()
		get_viewport().set_input_as_handled()
		return
	var is_open := _hud.inventory_panel.visible
	if event is InputEventKey and event.pressed:
		if event.physical_keycode == KEY_TAB:
			_set_inventory_open(not is_open)
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not _has_control():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_K:
		AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
		notified.emit("Đã tắt tiếng" if AudioServer.is_bus_mute(0) else "Đã bật tiếng")
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# Phóng to bao nhiêu thì chuột chậm lại bấy nhiêu.
		var sensitivity := mouse_sensitivity * _camera.fov / _base_fov
		rotate_y(-event.screen_relative.x * sensitivity)
		var pitch: float = _camera.rotation.x - event.screen_relative.y * sensitivity
		_camera.rotation.x = clampf(pitch, deg_to_rad(-89.0), deg_to_rad(89.0))
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		_close_menus()
		_hud.game_menu.open()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F5:
		SaveGame.save_from(self)
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F9:
		SaveGame.load_latest(self)
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_G:
		throw_grenade()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_H:
		cycle_throwable()
	elif vehicle and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E:
		vehicle.leave()
	elif vehicle and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_V:
		vehicle.toggle_camera()
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_E and is_instance_valid(_focused):
		_focused.interact(self)
	elif event.is_action_pressed("flashlight"):
		flashlight.toggle()
	elif builder.current:
		_handle_build_input(event)
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_C and is_instance_valid(_focused_movable):
		if builder.lift(_focused_movable):
			weapon.holster()
	elif event.is_action_pressed("demolish") and is_instance_valid(_focused_piece):
		builder.demolish(_focused_piece)
	elif event.is_action_pressed("fire"):
		weapon.try_fire()
	elif event.is_action_pressed("reload"):
		weapon.start_reload()
	else:
		for i in WEAPON_ACTIONS.size():
			if event.is_action_pressed(WEAPON_ACTIONS[i]):
				_draw_weapon(i)


func _process(delta: float) -> void:
	weapon.is_aiming = (weapon.equipped != null and not weapon.is_reloading and _has_control()
			and Input.is_action_pressed("aim"))
	var fov := weapon.equipped.zoom_fov() if weapon.is_aiming else _base_fov
	_camera.fov = lerpf(_camera.fov, fov, 1.0 - exp(-14.0 * delta))


func _physics_process(delta: float) -> void:
	_fire_automatic()
	_throw_left -= delta
	if vehicle:
		# Xe tự đặt người lái vào ghế, xem Jeep.
		stats.is_sprinting = false
		stats.is_near_fire = false
		_update_focus()
		return
	_move(delta)
	_make_step_noise(delta)
	if grapple.is_active():
		_face_attacker(delta)
	climber.update_hint(delta)
	stats.is_near_fire = Campfire.is_warm_at(self)
	_update_focus()


func use_slot(slot: int) -> void:
	var item := inventory.item_at(slot)
	if item == null:
		return
	if item.kind != ItemData.Kind.NORMAL:
		_equip_from_bag(slot)
	elif item is AttachmentData:
		_attach_from_bag(slot)
	elif item is WaterData:
		open_water(slot)
	elif item.id == EMPTY_BOTTLE:
		take_soil(slot)
	elif item is SoilData or item.id == LabTools.STRIPS:
		notified.emit("Mang tới bàn thí nghiệm để dùng")
	elif item.id == THERMOMETER:
		open_exam()
	elif item.rust_removal > 0.0 or item.oil_hours > 0.0:
		_maintain_weapon(slot)
	elif not stats.is_consumable(item):
		notified.emit("Thứ này không dùng trực tiếp được")
	elif is_dose_accepted(item, stats.illness) and not eat_from(slot):
		notified.emit("Bạn chưa cần dùng thứ này")


## Dùng chai rỗng xúc một ít đất dưới chân.
func take_soil(slot: int) -> bool:
	var city: City = get_tree().get_first_node_in_group(City.GROUP)
	if vehicle or not is_on_floor() or absf(global_position.y) > 0.6 or WorldClock.has_roof(self):
		notified.emit("Muốn lấy đất thì ra ngoài trời, đứng trên mặt đất. Muốn lấy nước thì nhìn vào mặt nước và nhấn E")
		return false
	inventory.remove_at(slot)
	var cell := WorldLayout.cell_of(global_position)
	var area := WorldLayout.area_of(city.layout.source_of(cell)) if city else Vector2i.ZERO
	var clock: WorldClock = get_tree().get_first_node_in_group(WorldClock.GROUP)
	var soil := (load("res://resources/items/soil_sample.tres") as SoilData).from_area(area, clock != null and clock.is_raining())
	give(soil, 1)
	Sfx.play(self, "pickup")
	notified.emit("Lấy được một lọ đất. %s. Mang tới bàn thí nghiệm để đo" % soil.state_text())
	return true


## Để ghi sổ, ví dụ "Ngày 2, 14 giờ".
func time_text() -> String:
	var clock: WorldClock = get_tree().get_first_node_in_group(WorldClock.GROUP)
	return "Ngày %d, %d giờ:" % [clock.day, int(clock.hour)] if clock else "Hôm nay:"


# Chép kèm chuyện vừa xảy ra để sau này tự nối nguyên nhân với hậu quả.
func _log_illness(message: String) -> void:
	var before := stats.illness.notes()
	notebook.add_event(message + (". Trước đó: " + "; ".join(before.slice(0, 2)).to_lower() if before else ""), time_text())


## Điểm này đang nằm trong tầm mắt, không bị che.
func can_see(point: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	return (camera != null and camera.is_position_in_frustum(point) and get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(camera.global_position, point, 1)).is_empty())


## Sắp quá liều thì cảnh báo và trả về false; nhấn lần nữa trong ít giây là tự chịu.
func is_dose_accepted(item: ItemData, illness: Illness) -> bool:
	if not illness.is_over_limit(item) or (_risky_item == item and Time.get_ticks_msec() < _risky_until):
		_risky_item = null
		return true
	_risky_item = item
	_risky_until = Time.get_ticks_msec() + RISKY_MSEC
	notified.emit(OVERDOSE_WARNING % item.display_name.to_lower())
	return false


## Ăn, uống hoặc dùng thuốc một món trong ô. Trả về false nếu lúc này không cần.
func eat_from(slot: int) -> bool:
	var item := inventory.item_at(slot)
	if item == null or not stats.consume(item):
		return false
	Sfx.play(self, "eat")
	if not item.is_infinite:
		inventory.remove_at(slot)
	if item.leftover:
		give(item.leftover, 1)
	if item.energy_seconds > 0.0:
		notified.emit("Tăng lực trong %d giây" % roundi(item.energy_seconds))
	return true


# Lau khẩu đang cầm; không cầm gì thì lau món gỉ nhất trên người.
func _maintain_weapon(slot: int) -> void:
	var item := inventory.item_at(slot)
	var target := weapon.equipped if weapon.equipped and weapon.equipped.can_rust else null
	if target == null:
		for gear_slot: Equipment.Slot in Equipment.SLOT_KINDS:
			var other := equipment.item_in(gear_slot) as WeaponData
			if other and other.can_rust and (target == null or other.rust > target.rust):
				target = other
	if target == null:
		notified.emit("Không có vũ khí kim loại nào trên người")
		return
	if (item.oil_hours <= 0.0 and target.rust < 1.0) or (item.oil_hours > 0.0 and target.rust < 1.0 and target.oil_left > item.oil_hours * 0.5):
		notified.emit("%s chưa cần lau" % target.display_name)
		return
	target.maintain(item)
	inventory.remove_at(slot)
	Sfx.play(self, "equip")
	weapon.changed.emit()
	equipment.changed.emit()
	notified.emit("%s: %s" % [target.display_name, target.state_text().to_lower()])


# --- Ném, trúng đòn, dịch chuyển ---

## Các loại lựu đạn đang có trong túi.
func throwables() -> Array[ThrowableData]:
	var result: Array[ThrowableData] = []
	for slot in inventory.capacity:
		var item := inventory.item_at(slot) as ThrowableData
		if item and not result.has(item):
			result.append(item)
	return result


func cycle_throwable() -> void:
	var owned := throwables()
	if owned.is_empty():
		notified.emit("Không có lựu đạn nào")
		return
	throwable = owned[(owned.find(throwable) + 1) % owned.size()]
	notified.emit("Sẽ ném: %s" % throwable.display_name)


func throw_grenade() -> void:
	var owned := throwables()
	if owned.is_empty():
		notified.emit("Không có lựu đạn nào")
		return
	if _throw_left > 0.0 or climber.is_active() or vehicle:
		return
	if not owned.has(throwable):
		throwable = owned[0]
	_throw_left = THROW_COOLDOWN
	inventory.take(throwable, 1)
	_view.play_push()
	Sfx.play(self, "swing")
	ThrownGrenade.throw_from(self, _camera.global_transform, throwable, get_parent())


## Trúng đạn hoặc mảnh nổ. Ngồi trong xe thì xe đỡ thay.
func receive_hit(amount: float) -> void:
	if vehicle:
		vehicle.take_hit(amount * 2.0)
	else:
		stats.take_damage(amount)


func eye_position() -> Vector3:
	return _camera.global_position


func has_gas_mask() -> bool:
	var mask := equipment.item_in(Equipment.Slot.MASK)
	return mask != null and mask.id == &"mask"


func choke() -> void:
	_hud.hazard_view.choke()


func scorch() -> void:
	_hud.hazard_view.scorch()


## Lóa mắt vì lựu đạn choáng; quay lưng lại thì đỡ hơn nhiều.
func dazzle(at: Vector3) -> void:
	var facing := (-_camera.global_basis.z).dot((at - _camera.global_position).normalized())
	_hud.war_view.dazzle(1.0 if facing > 0.2 else 0.3)


## Đưa người chơi tới chỗ khác sau một nhịp tối màn hình, ví dụ khi đi thang máy.
func travel(prepare: Callable, to: Callable) -> void:
	if _hud.war_view.is_fading():
		return
	_hud.war_view.fade(func() -> void:
		prepare.call()
		global_transform = to.call()
		velocity = Vector3.ZERO)


## Tối màn hình rồi gọi `sleep`, xem Sleep.
func sleep_behind_fade(sleep: Callable) -> void:
	if _hud.war_view.is_fading():
		return
	velocity = Vector3.ZERO
	weapon.holster()
	_hud.war_view.fade(sleep)


func set_seated(jeep: Jeep) -> void:
	vehicle = jeep
	is_flying = false
	velocity = Vector3.ZERO
	# Ngồi trong xe vẫn bắn súng được, còn dao rìu thì cất đi.
	if jeep and weapon.equipped and weapon.equipped.is_melee:
		weapon.holster()
	($Collision as CollisionShape3D).set_deferred("disabled", jeep != null)
	if jeep == null:
		_camera.make_current()


func camera_pitch() -> float:
	return _camera.rotation.x


## Ho thì zombie gần đó nghe thấy.
func _on_coughed() -> void:
	Sfx.play(self, "cough", -4.0, 0.08)
	get_tree().call_group("zombies", "hear_noise", global_position, COUGH_NOISE)
	Contagion.spread(self, stats.illness, "bạn")


func _on_weapon_discarded(gun: WeaponData) -> void:
	for slot: Equipment.Slot in Equipment.SLOT_KINDS:
		if equipment.item_in(slot) == gun:
			_set_equipped(slot, null)
	notified.emit("Đã bỏ ống phóng rỗng")


# --- Lưu và tải ---

const COUGH_NOISE := 9.0
const SAVED_STATS: Array[StringName] = [&"health", &"hunger", &"thirst", &"stamina", &"warmth", &"bleed_left", &"poison_left", &"energy_left", &"is_exhausted", &"illness_state", &"body_state"]


func pack() -> Dictionary:
	# Tự lưu lúc đang chế tạo thì đồ trên lưới cũng phải nằm trong bản lưu.
	_hud.crafting_panel.stow()
	var values := {}
	for property in SAVED_STATS:
		values[property] = stats.get(property)
	var worn := {}
	var held := -1
	for slot: Equipment.Slot in Equipment.SLOT_KINDS:
		var item := equipment.item_in(slot)
		if item:
			worn[int(slot)] = SaveGame.pack_item(item)
			if item == weapon.equipped:
				held = slot
	var place := global_transform
	if vehicle:
		# Tải lại thì đứng cạnh xe.
		var spot := vehicle.exit_point()
		place.origin = spot if spot.is_finite() else vehicle.global_position + Vector3.UP * 1.6
	return {"transform": place, "pitch": _camera.rotation.x, "stats": values, "worn": worn, "held": held,
			"bag": inventory.pack(), "throwable": SaveGame.pack_item(throwable), "light": flashlight.visible, "marks": marks.duplicate(true),
			"notebook": notebook.pack()}


func unpack(state: Dictionary) -> void:
	global_transform = state["transform"]
	_camera.rotation.x = state["pitch"]
	flashlight.visible = state["light"]
	marks.assign(state.get("marks", []))
	notebook.unpack(state.get("notebook", []))
	throwable = SaveGame.unpack_item(state["throwable"]) as ThrowableData
	weapon.holster()
	inventory.unpack([])
	for slot: Equipment.Slot in Equipment.SLOT_KINDS:
		_set_equipped(slot, SaveGame.unpack_item(state["worn"].get(int(slot))))
	inventory.unpack(state["bag"])
	for property: StringName in state["stats"]:
		stats.set(property, state["stats"][property])
	stats.changed.emit()
	if state["held"] >= 0:
		var gun := equipment.item_in(state["held"]) as WeaponData
		if gun:
			weapon.toggle(gun)


## `on_close` được gọi một lần khi người chơi đóng bảng đồ.
func open_storage(storage: Inventory, storage_name := "Kho", on_close := Callable()) -> void:
	ItemAging.catch_up(storage)
	_set_inventory_open(true, storage, storage_name)
	_on_menu_closed = on_close


## Mở bàn phím số. `check` nhận mã vừa nhập, trả về true nếu đúng.
func open_keypad(title: String, check: Callable) -> void:
	_close_menus()
	_hud.keypad.open(title, check)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Đặt một món trong ô xuống sàn trước mặt.
func drop_slot(slot: int) -> void:
	var item := inventory.item_at(slot)
	if item == null:
		return
	inventory.remove_at(slot)
	_drop(item, 1)


func _drop(item: ItemData, amount: int) -> void:
	Pickup.spawn(get_parent(), item, amount, _find_drop_point())


## Nhặt đồ: trang bị luôn nếu ô còn trống, không thì cất vào túi. Trả về số lượng còn dư.
func pick_up(item: ItemData, amount: int) -> int:
	var slot := equipment.slot_for(item)
	if slot < 0 or equipment.item_in(slot):
		return inventory.add(item, amount)
	_set_equipped(slot, item)
	Sfx.play(self, "equip")
	if item is WeaponData and (weapon.equipped == null or weapon.equipped.is_melee):
		weapon.toggle(item)
	return 0


func _equip_from_bag(bag_slot: int) -> void:
	var item := inventory.item_at(bag_slot)
	var slot := equipment.slot_for(item)
	var old := equipment.item_in(slot)
	inventory.remove_at(bag_slot)
	if not _set_equipped(slot, item):
		inventory.add(item)
		notified.emit("Dọn bớt đồ trước khi đổi")
		return
	if old and inventory.add(old) > 0:
		_drop(old, 1)


# Gắn vào khẩu đang cầm nếu được, không thì khẩu đầu tiên hợp với phụ kiện.
func _attach_from_bag(bag_slot: int) -> void:
	var item := inventory.item_at(bag_slot) as AttachmentData
	for gun in equipment.guns(weapon.equipped):
		if not gun.can_attach(item):
			continue
		if gun.attachments.get(item.slot) == item:
			notified.emit("%s đã gắn món này rồi" % gun.display_name)
			return
		inventory.remove_at(bag_slot)
		var old := gun.attach(item)
		if old and inventory.add(old) > 0:
			_drop(old, 1)
		_refresh_gun(gun)
		notified.emit("Đã gắn %s vào %s" % [item.display_name, gun.display_name])
		return
	notified.emit("Không có súng nào gắn được %s" % item.display_name)


## Tháo phụ kiện khỏi súng, cất vào túi.
func detach(gun: WeaponData, slot: AttachmentData.Slot) -> void:
	var item: AttachmentData = gun.attachments.get(slot)
	if item == null:
		return
	if inventory.add(item) > 0:
		notified.emit("Không còn chỗ trống")
		return
	gun.detach(slot)
	_refresh_gun(gun)


func _refresh_gun(gun: WeaponData) -> void:
	var excess := gun.unload_excess()
	if excess > 0:
		var left := inventory.add(gun.ammo, excess)
		if left > 0:
			_drop(gun.ammo, left)
	if gun == weapon.equipped:
		weapon.refresh_model()
	equipment.changed.emit()


## Tháo trang bị, cất vào kho đang mở hoặc vào túi.
func unequip(slot: Equipment.Slot, storage: Inventory = null) -> void:
	var item := equipment.item_in(slot)
	if item == null:
		return
	if not _set_equipped(slot, null):
		notified.emit("Dọn bớt đồ trước khi tháo")
		return
	var target := storage if storage else inventory
	if target.add(item) > 0:
		_set_equipped(slot, item)
		notified.emit("Không còn chỗ trống")


func drop_equipped(slot: Equipment.Slot) -> void:
	var item := equipment.item_in(slot)
	if item == null:
		return
	if _set_equipped(slot, null):
		_drop(item, 1)
	else:
		notified.emit("Dọn bớt đồ trước khi tháo")


## Đổi trang bị rồi cập nhật số ô túi và giáp. Trả về false (và giữ nguyên) nếu đồ trong túi không còn chỗ.
func _set_equipped(slot: Equipment.Slot, item: ItemData) -> bool:
	var old := equipment.put(slot, item)
	var slots := _pocket_slots + equipment.extra_slots()
	var fits := slots == inventory.capacity or inventory.set_capacity(slots)
	if not fits:
		equipment.put(slot, old)
	stats.protection = equipment.protection()
	stats.insulation = equipment.warmth()
	_hud.inventory_panel.refresh_sections()
	return fits


func _find_drop_point() -> Vector3:
	var chest := global_position + Vector3.UP
	var front := chest - global_basis.z * DROP_DISTANCE
	var space := get_world_3d().direct_space_state
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(chest, front, 1))
	if wall:
		front = wall.position + global_basis.z * 0.15
	var ground := space.intersect_ray(
			PhysicsRayQueryParameters3D.create(front, front + Vector3.DOWN * 10.0, 1))
	return ground.position if ground else global_position


func open_trade(post: TradePost) -> void:
	_close_menus()
	_hud.trade_panel.open(post, self)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func open_crafting() -> void:
	_close_menus()
	_hud.crafting_panel.open()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Cất vào túi, phần không vừa thì rơi ra sàn.
func give(item: ItemData, amount: int) -> void:
	var left := inventory.add(item, amount)
	if left > 0:
		_drop(item, left)


## Không bị cắn, chưa chết và chưa mở bảng nào.
func can_open_menu() -> bool:
	return _has_control()


func _has_control() -> bool:
	return not stats.is_dead and not _hud.is_menu_open() and not grapple.is_active()


func _set_inventory_open(open: bool, storage: Inventory = null, storage_name := "Kho") -> void:
	_close_menus()
	if open:
		_hud.inventory_panel.open(storage, storage_name)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func open_map() -> void:
	_close_menus()
	if _hud.map_panel.open(self):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		notified.emit("Chỗ này không có bản đồ")


func open_water(slot: int) -> void:
	_close_menus()
	_hud.water_panel.open(self, slot)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func open_body() -> void:
	_close_menus()
	_hud.body_panel.open(stats)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func open_lab() -> void:
	_close_menus()
	_hud.lab_panel.open(self)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func open_notebook() -> void:
	_close_menus()
	_hud.notebook_panel.open(self)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func open_cheats() -> void:
	_close_menus()
	_hud.cheat_panel.open(self)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func open_talk() -> void:
	var story: MayaStory = get_tree().get_first_node_in_group(MayaStory.GROUP)
	if story == null or not story.is_alive():
		return
	_close_menus()
	_hud.talk_panel.open(self, story)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Bảng khám; không có `patient` thì khám chính mình.
func open_exam(patient: Survivor = null) -> void:
	_close_menus()
	_hud.exam_panel.open(self, patient)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func open_community() -> void:
	_close_menus()
	_hud.community_panel.open()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close_menus() -> void:
	_close_menus()


func _close_menus() -> void:
	builder.cancel()
	_hud.close_menus()
	var on_close := _on_menu_closed
	_on_menu_closed = Callable()
	if on_close.is_valid():
		on_close.call()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _toggle_build_menu() -> void:
	var was_open := _hud.build_menu.visible
	_close_menus()
	if not was_open:
		_hud.build_menu.open()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_building_chosen(data: BuildingData) -> void:
	_close_menus()
	weapon.holster()
	builder.start(data)


func _handle_build_input(event: InputEvent) -> void:
	if event.is_action_pressed("fire"):
		builder.try_place()
	elif event.is_action_pressed("reload"):
		builder.rotate_ghost()
	elif event.is_action_pressed("aim"):
		builder.cancel()


func _draw_weapon(slot: Equipment.Slot) -> void:
	var item := equipment.item_in(slot) as WeaponData
	if item:
		weapon.toggle(item)
	else:
		notified.emit("Ô vũ khí này đang trống")


func _fire_automatic() -> void:
	var gun := weapon.equipped
	if (gun and gun.automatic and (gun.infinite_ammo or gun.rounds_loaded > 0) and _has_control()
			and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_action_pressed("fire")):
		weapon.try_fire()


func _on_weapon_fired(recoil_degrees: float) -> void:
	_make_noise(weapon.equipped.noise())
	_camera.rotation.x = minf(_camera.rotation.x + deg_to_rad(recoil_degrees), deg_to_rad(89.0))
	rotate_y(deg_to_rad(randf_range(-0.3, 0.3) * recoil_degrees))


func _on_died() -> void:
	if vehicle:
		vehicle.leave()
	weapon.holster()
	_set_inventory_open(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func set_flying(value: bool) -> void:
	is_flying = value
	velocity = Vector3.ZERO
	($Collision as CollisionShape3D).set_deferred("disabled", value or vehicle != null)


## Bay theo hướng nhìn, xuyên qua mọi thứ.
func _fly(delta: float) -> void:
	velocity = Vector3.ZERO
	stats.is_sprinting = false
	if not _has_control():
		return
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := _camera.global_basis * Vector3(input.x, 0.0, input.y)
	if Input.is_action_pressed("jump"):
		direction.y += 1.0
	var speed := FLY_SPEED * speed_cheat * (2.5 if Input.is_action_pressed("sprint") else 1.0)
	global_position += direction.limit_length() * speed * delta


func _move(delta: float) -> void:
	if is_flying:
		_fly(delta)
		return
	if climber.is_active():
		stats.is_sprinting = false
		climber.advance(delta)
		return
	var has_control := _has_control() and _stagger_left <= 0.0 and _kick_door == null
	if has_control and Input.is_action_just_pressed("jump") and climber.try_climb():
		return
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif has_control and Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity

	var input := Vector2.ZERO
	_stagger_left -= delta
	if has_control:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	stats.is_sprinting = Input.is_action_pressed("sprint") and not input.is_zero_approx() and stats.can_sprint()
	var speed := (sprint_speed if stats.is_sprinting else walk_speed) * stats.speed_multiplier()
	speed *= (1.0 + equipment.speed_bonus()) * speed_cheat
	var target := global_basis * Vector3(input.x, 0.0, input.y) * speed
	var accel := acceleration if is_on_floor() else air_acceleration
	var horizontal := Vector3(velocity.x, 0.0, velocity.z).move_toward(target, accel * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	if _kick_door:
		_advance_kick(delta)
	var fall_speed := -velocity.y
	move_and_slide()
	if is_on_floor() and fall_speed > LANDING_SPEED:
		Sfx.play(self, "land")
	if is_on_floor() and fall_speed > SAFE_FALL_SPEED:
		stats.take_damage((fall_speed - SAFE_FALL_SPEED) * FALL_DAMAGE_PER_SPEED, true)
	if stats.is_sprinting:
		_ram_blocking_door(horizontal)


# Bị chộp lúc đang mở túi hay đang xây thì bỏ dở để chống đỡ.
func _on_grapple_changed() -> void:
	if grapple.is_active() and (_hud.is_menu_open() or builder.current):
		_close_menus()


func _face_attacker(delta: float) -> void:
	if not is_instance_valid(grapple.attacker):
		return
	var to := grapple.attacker.global_position - global_position
	var weight := 1.0 - exp(-10.0 * delta)
	rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), weight)
	_camera.rotation.x = lerpf(_camera.rotation.x, -0.05, weight)


## Đạp một cánh cửa kẹt: co chân, dịch cho vừa tầm, rồi duỗi ra.
func start_kick(door: Node3D) -> void:
	if _kick_door or _stagger_left > 0.0 or not is_on_floor() or climber.is_active():
		return
	_kick_door = door
	_kick_left = KICK_WINDUP
	_view.play_kick(KICK_WINDUP)


func _advance_kick(delta: float) -> void:
	if not is_instance_valid(_kick_door) or stats.is_dead:
		_kick_door = null
		return
	var offset: Vector3 = _kick_door.offset_to_face(global_position)
	offset.y = 0.0
	var step := offset.normalized() * (offset.length() - KICK_DISTANCE) / delta
	step = step.limit_length(KICK_STEP_SPEED)
	velocity.x = step.x
	velocity.z = step.z
	_kick_left -= delta
	if _kick_left <= 0.0:
		_kick_door.kick(self)
		_kick_door = null
		_stagger_left = KICK_RECOVERY


## Đang chạy tới cửa kẹt trước mặt, sắp húc.
func is_charging_door() -> bool:
	if not stats.is_sprinting or not is_instance_valid(_focused):
		return false
	var body := _focused.get_parent()
	return "is_jammed" in body and body.is_jammed


## Đang chạy mà đâm thẳng vào cửa kẹt thì tông nó.
func _ram_blocking_door(run_velocity: Vector3) -> void:
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var body := hit.get_collider() as Node
		if not ("is_jammed" in body and body.is_jammed) or -hit.get_normal().dot(run_velocity) < RAM_MIN_SPEED:
			continue
		_view.play_ram()
		if not body.ram(self):
			velocity = hit.get_normal() * RAM_KNOCKBACK
			_stagger_left = RAM_STAGGER_SECONDS
		return


func _make_step_noise(delta: float) -> void:
	if is_on_floor():
		_step_distance += Vector2(velocity.x, velocity.z).length() * delta
	if _step_distance >= STEP_LENGTH * (1.35 if stats.is_sprinting else 1.0):
		_step_distance = 0.0
		Sfx.play(self, "step_%d" % (randi() % 3), -6.0 if stats.is_sprinting else -13.0, 0.1)
	_step_noise_left -= delta
	if stats.is_sprinting and is_on_floor() and _step_noise_left <= 0.0:
		_step_noise_left = SPRINT_NOISE_INTERVAL
		_make_noise(SPRINT_NOISE_RADIUS)


func _make_noise(radius: float) -> void:
	get_tree().call_group(Zombie.GROUP, "hear_noise", global_position, radius)
	get_tree().call_group(Raider.GROUP, "hear_noise", global_position, radius)


func _update_focus() -> void:
	var body: Node = _ray.get_collider() if _has_control() and vehicle == null else null
	_focused = Interactable.find_on(body)
	_focused_piece = BuildingPiece.find_for(body)
	if body != _last_looked or not is_instance_valid(_focused_movable):
		_last_looked = body
		_focused_movable = Builder.movable_from(body)
	var hints: PackedStringArray = []
	if _focused:
		hints.append("[E] " + _focused.prompt)
	if _focused_piece and _focused_piece.data and builder.current == null:
		hints.append("[X] Tháo dỡ " + _focused_piece.data.display_name)
	if is_instance_valid(_focused_movable) and builder.current == null:
		hints.append("[C] Dời " + Builder.name_of(_focused_movable))
	if hints.is_empty() and climber.can_climb and _has_control():
		hints.append("[Space] Leo")
	if vehicle and _has_control():
		hints.append("[E] Xuống xe   [V] Đổi góc nhìn")
	var text := "   ".join(hints)
	if text != _prompt:
		_prompt = text
		prompt_changed.emit(text)
