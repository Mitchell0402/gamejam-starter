extends BanditCaptain
class_name CursedWarlord


func _ready() -> void:
	boss_display_name = "Cursed Warlord"
	chase_range = 430.0
	chase_vertical_tolerance = 76.0
	chase_deadzone = 48.0
	speed = 88.0
	phase_two_speed = 132.0
	contact_damage = 2
	telegraph_time = 0.28
	active_time = 0.2
	recovery_time = 0.42
	super._ready()
	boss_sprite.modulate = Color(0.92, 0.68, 1.0, 1.0)


func start_boss_fight() -> void:
	super.start_boss_fight()
	boss_sprite.modulate = Color(1.0, 0.42, 0.92, 1.0)


func _on_health_changed(current: int, maximum: int) -> void:
	super._on_health_changed(current, maximum)
	if phase == 2 and not dead:
		telegraph_time = 0.22
		recovery_time = 0.32
		boss_sprite.modulate = Color(0.55, 0.95, 1.0, 1.0)
