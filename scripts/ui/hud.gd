class_name HUD
extends CanvasLayer
## Tâm ngắm, lời nhắc, thanh chỉ số, số đạn, thông báo, túi đồ và màn hình chết.

const NOTICE_SECONDS := 2.0
## Câu dài thì để lâu hơn cho kịp đọc.
const NOTICE_SECONDS_PER_LETTER := 0.055
const HIT_MARK_SECONDS := 0.12

var _stats: SurvivalStats
var _weapon: WeaponHolder
var _grapple: Grapple
var _hit_tween: Tween
var _notice_tween: Tween

@onready var inventory_panel: InventoryPanel = $InventoryPanel
@onready var build_menu: BuildMenu = $BuildMenu
@onready var community_panel: CommunityPanel = $CommunityPanel
@onready var keypad: KeypadPanel = $KeypadPanel
@onready var trade_panel: TradePanel = $TradePanel
@onready var map_panel: MapPanel = $MapPanel
@onready var crafting_panel: CraftingPanel = $CraftingPanel
@onready var water_panel: WaterPanel = $WaterPanel
@onready var body_panel: BodyPanel = $BodyPanel
@onready var exam_panel: ExamPanel = $ExamPanel
@onready var lab_panel: LabPanel = $LabPanel
@onready var notebook_panel: NotebookPanel = $NotebookPanel
@onready var talk_panel: TalkPanel = $TalkPanel
@onready var cheat_panel: CheatPanel = $CheatPanel
@onready var war_view: WarView = $WarView
@onready var hazard_view: HazardView = $HazardView
@onready var game_menu: GameMenu = $GameMenu
@onready var _build_hint: Label = $BuildHint
@onready var _prompt: Label = $Prompt
@onready var _crosshair: ColorRect = $Crosshair
@onready var _ammo: Label = $Ammo
@onready var _notice: Label = $Notice
@onready var _death_screen: Control = $DeathScreen
@onready var _health_bar: ProgressBar = $Stats/HealthBar
@onready var _hunger_bar: ProgressBar = $Stats/HungerBar
@onready var _thirst_bar: ProgressBar = $Stats/ThirstBar
@onready var _stamina_bar: ProgressBar = $Stats/StaminaBar
@onready var _warmth_bar: ProgressBar = $Stats/WarmthBar
@onready var _rest_bar: ProgressBar = $Stats/RestBar


func bind(player: Player) -> void:
	var stats := player.stats
	var weapon := player.weapon
	_stats = stats
	stats.changed.connect(_refresh_stats)
	stats.died.connect(_show_death_screen)
	($LowHealth as LowHealthView).bind(stats)
	war_view.player = player
	game_menu.player = player
	stats.struck.connect(($HurtFlash as HurtFlashView).play)
	inventory_panel.bind(player.inventory, player.equipment)
	crafting_panel.bind(player, inventory_panel.icons())
	($Scope as ScopeView).bind(weapon, _crosshair)
	build_menu.bind(player)
	($Compass as Compass).player = player
	($Minimap as Minimap).player = player
	($WorldStatus as WorldStatus).player = player
	player.builder.mode_changed.connect(_on_build_mode_changed)
	player.builder.notified.connect(_on_player_notified)
	inventory_panel.notified.connect(_on_player_notified)
	_grapple = player.grapple
	_grapple.changed.connect(_refresh_grapple)
	_weapon = weapon
	weapon.changed.connect(_refresh_weapon)
	weapon.hit_target.connect(_flash_crosshair)
	weapon.notified.connect(_on_player_notified)
	# Lời thoại nằm chỗ các thanh chỉ số.
	talk_panel.visibility_changed.connect(func() -> void:
		($Stats as Control).visible = not talk_panel.visible
		($HealthValue as Control).visible = not talk_panel.visible)
	_refresh_stats()
	_refresh_weapon()


func is_menu_open() -> bool:
	return inventory_panel.visible or build_menu.visible or community_panel.visible or keypad.visible \
			or trade_panel.visible or map_panel.visible or crafting_panel.visible or game_menu.visible \
			or body_panel.visible or water_panel.visible or exam_panel.visible \
			or lab_panel.visible or notebook_panel.visible or talk_panel.visible \
			or cheat_panel.visible


func close_menus() -> void:
	inventory_panel.hide()
	build_menu.hide()
	community_panel.hide()
	keypad.hide()
	trade_panel.hide()
	map_panel.hide()
	body_panel.hide()
	water_panel.hide()
	exam_panel.hide()
	lab_panel.hide()
	notebook_panel.hide()
	talk_panel.hide()
	cheat_panel.hide()
	if crafting_panel.visible:
		crafting_panel.close()
	if game_menu.visible:
		game_menu.close()


func _show_death_screen() -> void:
	($DeathScreen/Center/Rows/Load as Button).disabled = not SaveGame.has_save()
	_death_screen.show()


func _refresh_stats() -> void:
	_health_bar.value = _stats.health
	($HealthValue as Label).text = "%d / 100" % ceili(_stats.health)
	_hunger_bar.value = _stats.hunger
	_thirst_bar.value = _stats.thirst
	_stamina_bar.value = _stats.stamina
	_warmth_bar.value = _stats.warmth
	_rest_bar.value = _stats.rest.value
	var is_hot := _stats.temperature.is_hot()
	_warmth_bar.modulate = Color(0.55, 0.75, 1.0) if _stats.is_shivering() else Color(1.0, 0.5, 0.3) if is_hot else Color.WHITE
	($Stats/WarmthLabel as Label).text = "Lạnh cóng" if _stats.warmth <= 0.0 else "Quá nóng" if is_hot else "Thân nhiệt"
	var ills: PackedStringArray = []
	for id in _stats.illness.symptoms():
		ills.append(Diagnosis.symptom_name(id))
	if _stats.illness.conclusion:
		ills.append("(bạn đoán: %s)" % Diagnosis.cause_name(_stats.illness.conclusion).to_lower())
	if _stats.is_bleeding():
		ills.append("Đang chảy máu")
	if _stats.is_poisoned():
		ills.append("Trúng độc")
	for id in _stats.conditions:
		ills.append(BodyReport.title(id))
	$Bleeding.visible = not ills.is_empty()
	$Bleeding.text = "  ·  ".join(ills)
	# Nhấp nháy theo nhịp mất máu.
	$Bleeding.modulate.a = 0.65 + 0.35 * sin(maxf(_stats.bleed_left, _stats.poison_left) * 6.0)
	_stamina_bar.modulate = Color(1.0, 0.45, 0.4) if _stats.is_exhausted else Color.WHITE


func _refresh_grapple() -> void:
	$Grapple.visible = _grapple.is_active()
	_prompt.visible = not _grapple.is_active()
	($Grapple/Bar as ProgressBar).value = _grapple.progress * 100.0


func _refresh_weapon() -> void:
	var gun := _weapon.equipped
	inventory_panel.set_held(gun)
	($WeaponIcon as TextureRect).texture = inventory_panel.icon_for(gun) if gun else null
	if gun == null:
		_ammo.text = ""
	elif gun.is_jammed:
		_ammo.text = "KẸT ĐẠN  [R] gỡ"
	elif gun.gas_damage > 0.0:
		_ammo.text = "%s  %s" % [gun.display_name, "[đầy khí]" if _weapon.is_gas_ready() else "[đang nạp]"]
	elif gun.is_melee:
		_ammo.text = gun.display_name
	elif gun.is_disposable:
		_ammo.text = "%s (một phát)" % gun.display_name
	elif gun.infinite_ammo:
		_ammo.text = "∞"
	elif _weapon.is_reloading:
		_ammo.text = "Đang nạp đạn..."
	else:
		_ammo.text = "%d / %d" % [gun.rounds_loaded, _weapon.reserve_rounds()]


func _flash_crosshair() -> void:
	if _hit_tween:
		_hit_tween.kill()
	_crosshair.modulate = Color.RED
	_hit_tween = create_tween()
	_hit_tween.tween_interval(HIT_MARK_SECONDS)
	_hit_tween.tween_property(_crosshair, "modulate", Color.WHITE, 0.0)


func _on_build_mode_changed(data: BuildingData) -> void:
	_build_hint.text = ("Đang đặt: %s   |   Chuột trái: đặt   |   R: xoay   |   Chuột phải: thôi" % data.display_name
			if data else "")


func _on_player_prompt_changed(text: String) -> void:
	_prompt.text = text


func _on_player_notified(text: String) -> void:
	_notice.text = text
	if _notice_tween:
		_notice_tween.kill()
	_notice_tween = create_tween()
	_notice_tween.tween_interval(maxf(NOTICE_SECONDS, text.length() * NOTICE_SECONDS_PER_LETTER))
	_notice_tween.tween_callback(_notice.set_text.bind(""))


func _on_load_pressed() -> void:
	SaveGame.load_latest(war_view.player)


func _on_restart_pressed() -> void:
	get_tree().reload_current_scene()
