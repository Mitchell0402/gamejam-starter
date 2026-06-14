extends BanditCaptain
class_name ShrineGuardian


func _ready() -> void:
	boss_display_name = "Shrine Guardian"
	chase_range = 390.0
	chase_vertical_tolerance = 72.0
	chase_deadzone = 58.0
	speed = 48.0
	phase_two_speed = 72.0
	contact_damage = 2
	telegraph_time = 0.52
	active_time = 0.28
	recovery_time = 0.72
	super._ready()
	boss_sprite.modulate = Color(0.72, 0.95, 0.88, 1.0)


func start_boss_fight() -> void:
	super.start_boss_fight()
	boss_sprite.modulate = Color(0.62, 1.0, 0.92, 1.0)
