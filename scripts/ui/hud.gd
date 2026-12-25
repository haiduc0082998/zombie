class_name HUD
extends CanvasLayer
## Tâm ngắm, lời nhắc, thanh chỉ số, số đạn, thông báo, túi đồ và màn hình chết.

const NOTICE_SECONDS := 2.0
const HIT_MARK_SECONDS := 0.12

var _stats: SurvivalStats
var _weapon: WeaponHolder
var _hit_tween: Tween
var _hurt_tween: Tween
var _notice_tween: Tween

@onready var inventory_panel: InventoryPanel = $InventoryPanel
@onready var _prompt: Label = $Prompt
@onready var _hurt_flash: ColorRect = $HurtFlash
@onready var _crosshair: ColorRect = $Crosshair
@onready var _ammo: Label = $Ammo
@onready var _notice: Label = $Notice
@onready var _death_screen: Control = $DeathScreen
@onready var _health_bar: ProgressBar = $Stats/HealthBar
@onready var _hunger_bar: ProgressBar = $Stats/HungerBar
@onready var _thirst_bar: ProgressBar = $Stats/ThirstBar


func bind(stats: SurvivalStats, inventory: Inventory, weapon: WeaponHolder) -> void:
	_stats = stats
	stats.changed.connect(_refresh_stats)
	stats.died.connect(_death_screen.show)
	stats.hurt.connect(_flash_hurt)
	inventory_panel.bind(inventory)
	inventory_panel.notified.connect(_on_player_notified)
	_weapon = weapon
	weapon.changed.connect(_refresh_weapon)
	weapon.hit_target.connect(_flash_crosshair)
	weapon.notified.connect(_on_player_notified)
	_refresh_stats()
	_refresh_weapon()


func _refresh_stats() -> void:
	_health_bar.value = _stats.health
	_hunger_bar.value = _stats.hunger
	_thirst_bar.value = _stats.thirst


func _refresh_weapon() -> void:
	var gun := _weapon.equipped
	inventory_panel.set_equipped(gun)
	if gun == null:
		_ammo.text = ""
	elif _weapon.is_reloading:
		_ammo.text = "Đang nạp đạn..."
	else:
		_ammo.text = "%d / %d" % [gun.rounds_loaded, _weapon.reserve_rounds()]


func _flash_hurt() -> void:
	if _hurt_tween:
		_hurt_tween.kill()
	_hurt_flash.color.a = 0.4
	_hurt_tween = create_tween()
	_hurt_tween.tween_property(_hurt_flash, "color:a", 0.0, 0.5)


func _flash_crosshair() -> void:
	if _hit_tween:
		_hit_tween.kill()
	_crosshair.modulate = Color.RED
	_hit_tween = create_tween()
	_hit_tween.tween_interval(HIT_MARK_SECONDS)
	_hit_tween.tween_property(_crosshair, "modulate", Color.WHITE, 0.0)


func _on_player_prompt_changed(text: String) -> void:
	_prompt.text = "[E] " + text if text else ""


func _on_player_notified(text: String) -> void:
	_notice.text = text
	if _notice_tween:
		_notice_tween.kill()
	_notice_tween = create_tween()
	_notice_tween.tween_interval(NOTICE_SECONDS)
	_notice_tween.tween_callback(_notice.set_text.bind(""))


func _on_restart_pressed() -> void:
	get_tree().reload_current_scene()
