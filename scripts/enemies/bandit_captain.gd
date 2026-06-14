extends CharacterBody2D
class_name BanditCaptain

signal defeated(enemy: Node)
signal boss_defeated
signal posture_broken(enemy: Node)

enum AttackState { IDLE, TELEGRAPH, ACTIVE, RECOVERY }

@export var chase_range := 340.0
@export var chase_vertical_tolerance := 56.0
@export var chase_deadzone := 42.0
@export var speed := 75.0
@export var phase_two_speed := 105.0
@export var contact_damage := 1
@export var boss_display_name := "Bandit Captain"
@export var telegraph_time := 0.34
@export var active_time := 0.22
@export var recovery_time := 0.48
const COMBAT_FX_SCENE := preload("res://scenes/vfx/combat_fx.tscn")

@onready var boss_sprite: Sprite2D = $BossSprite
@onready var telegraph: Polygon2D = $Telegraph
@onready var health = $Health
@onready var posture = $Posture
@onready var attack_area: Area2D = $AttackArea

var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
var direction := -1
var attack_cooldown := 0.0
var dead := false
var broken := false
var fight_started := false
var phase := 1
var attack_state := AttackState.IDLE


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("bosses")
	health.health_changed.connect(_on_health_changed)
	health.died.connect(_on_died)
	posture.posture_broken.connect(_on_posture_broken)
	attack_area.body_entered.connect(_on_attack_body_entered)
	_set_attack_active(false)
	telegraph.visible = false


func _physics_process(delta: float) -> void:
	if dead:
		return

	if not fight_started:
		_find_player_and_start()
		return

	if attack_cooldown > 0.0:
		attack_cooldown -= delta
	if not is_on_floor():
		velocity.y += gravity * delta

	if broken:
		velocity.x = move_toward(velocity.x, 0.0, speed * delta)
		move_and_slide()
		return

	posture.recover(delta)
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		velocity.x = move_toward(velocity.x, 0.0, speed * delta)
		move_and_slide()
		return

	var x_to_player := player.global_position.x - global_position.x
	var y_gap := absf(player.global_position.y - global_position.y)
	var can_chase := y_gap <= chase_vertical_tolerance and absf(x_to_player) <= chase_range
	if attack_state != AttackState.IDLE:
		velocity.x = move_toward(velocity.x, 0.0, speed * delta)
	elif can_chase:
		direction = int(sign(x_to_player)) if absf(x_to_player) > 1.0 else direction
		if absf(x_to_player) <= chase_deadzone:
			velocity.x = move_toward(velocity.x, 0.0, speed * delta)
			if attack_cooldown <= 0.0:
				begin_attack()
		else:
			var run_speed := phase_two_speed if phase == 2 else speed
			velocity.x = direction * run_speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed * delta)

	boss_sprite.flip_h = direction < 0
	move_and_slide()


func start_boss_fight() -> void:
	fight_started = true
	boss_sprite.modulate = Color(1.0, 0.82, 0.55, 1.0)


func begin_attack() -> void:
	if dead or broken or attack_state != AttackState.IDLE:
		return

	attack_state = AttackState.TELEGRAPH
	telegraph.visible = true
	boss_sprite.modulate = Color(1.0, 0.72, 0.42, 1.0)
	await get_tree().create_timer(telegraph_time).timeout
	if dead or broken or attack_state != AttackState.TELEGRAPH:
		return

	attack_state = AttackState.ACTIVE
	telegraph.visible = false
	_set_attack_active(true)
	boss_sprite.modulate = Color(1.0, 0.42, 0.28, 1.0)
	await get_tree().create_timer(active_time).timeout
	if attack_state != AttackState.ACTIVE:
		return

	_set_attack_active(false)
	attack_state = AttackState.RECOVERY
	await get_tree().create_timer(recovery_time).timeout
	if attack_state == AttackState.RECOVERY:
		attack_state = AttackState.IDLE
		attack_cooldown = 0.7 if phase == 1 else 0.45
		if not dead and not broken:
			boss_sprite.modulate = Color(0.95, 0.72, 0.48, 1.0)


func take_hit(amount: int, source: Node = null, knockback: Vector2 = Vector2.ZERO) -> void:
	if dead:
		return

	if health.apply_damage(amount, source, knockback):
		posture.apply_posture_damage(float(amount))
		velocity = knockback * 0.55
		_spawn_combat_fx("hit_spark", global_position + Vector2(0.0, -34.0), knockback.x < 0.0, 1.0)
		boss_sprite.modulate = Color(1.0, 0.35, 0.25, 1.0) if not broken else Color(1.0, 0.9, 0.35, 1.0)
		await get_tree().create_timer(0.08).timeout
		if is_instance_valid(boss_sprite) and not dead:
			boss_sprite.modulate = Color(0.95, 0.72, 0.48, 1.0) if not broken else Color(1.0, 0.9, 0.35, 1.0)


func apply_posture_damage(amount: float) -> void:
	if dead:
		return
	posture.apply_posture_damage(amount)


func can_be_executed() -> bool:
	return broken and not dead


func execute(_executor: Node = null) -> void:
	if not can_be_executed():
		return
	health.apply_damage(maxi(health.current_health, 1), _executor, Vector2.ZERO)


func _find_player_and_start() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player != null and global_position.distance_to(player.global_position) <= chase_range:
		start_boss_fight()


func _on_attack_body_entered(body: Node2D) -> void:
	if dead or broken or attack_state != AttackState.ACTIVE or not fight_started:
		return
	if body.has_method("take_hit"):
		var knockback := global_position.direction_to(body.global_position).normalized() * 360.0
		body.take_hit(contact_damage + phase - 1, self, knockback)


func _set_attack_active(active: bool) -> void:
	attack_area.monitoring = active
	attack_area.monitorable = active
	for child: Node in attack_area.get_children():
		if child is CollisionShape2D:
			child.disabled = not active


func _on_health_changed(current: int, maximum: int) -> void:
	if phase == 1 and current <= maximum / 2:
		phase = 2
		boss_sprite.modulate = Color(1.0, 0.45, 0.32, 1.0)


func _on_posture_broken() -> void:
	broken = true
	velocity = Vector2.ZERO
	attack_state = AttackState.IDLE
	_set_attack_active(false)
	telegraph.visible = false
	_spawn_combat_fx("posture_break", global_position + Vector2(0.0, -38.0), false, 1.28)
	boss_sprite.modulate = Color(1.0, 0.9, 0.35, 1.0)
	posture_broken.emit(self)


func _on_died() -> void:
	dead = true
	defeated.emit(self)
	boss_defeated.emit()
	boss_sprite.modulate = Color(0.18, 0.16, 0.16, 0.65)
	await get_tree().create_timer(0.45).timeout
	queue_free()


func _spawn_combat_fx(animation_name: StringName, fx_position: Vector2, flip_x := false, scale_multiplier := 1.0) -> void:
	var fx := COMBAT_FX_SCENE.instantiate()
	var fx_parent := get_tree().current_scene
	if fx_parent == null:
		fx_parent = get_parent()
	if fx_parent == null:
		fx_parent = get_tree().root
	fx_parent.add_child(fx)
	fx.global_position = fx_position
	if fx.has_method("play_fx"):
		fx.play_fx(animation_name, flip_x, scale_multiplier)
