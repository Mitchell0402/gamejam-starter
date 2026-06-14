extends CharacterBody2D
class_name PlayerController

signal health_changed(current: int, maximum: int)
signal defeated

const SPEED := 240.0
const ACCELERATION := 1900.0
const AIR_ACCELERATION := 1150.0
const FRICTION := 2100.0
const JUMP_VELOCITY := -430.0
const DASH_SPEED := 560.0
const DASH_TIME := 0.15
const DASH_COOLDOWN := 0.45
const ATTACK_ACTIVE_TIME := 0.22
const ATTACK_RECOVERY_TIME := 0.18
const PARRY_WINDOW := 0.18
const PARRY_POSTURE_DAMAGE := 2.0
const EXECUTE_RANGE := 54.0
const COMBAT_FX_SCENE := preload("res://scenes/vfx/combat_fx.tscn")

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hitbox = $hitbox
@onready var attack_shape: CollisionShape2D = $hitbox/CollisionShape2D
@onready var health = $Health
@onready var posture = $Posture
@onready var camera: Camera2D = $Camera2D

var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
var facing_dir: int = 1
var is_attacking := false
var is_dashing := false
var is_defeated := false
var dash_timer := 0.0
var dash_cooldown_timer := 0.0
var invulnerable_timer := 0.0
var attack_index := 0
var checkpoint_position := Vector2.ZERO
var has_checkpoint := false
var is_guarding := false
var parry_window_timer := 0.0


func _ready() -> void:
	add_to_group("player")
	hitbox.set_active(false)
	health.health_changed.connect(_on_health_changed)
	health.died.connect(_on_died)
	set_checkpoint(global_position)
	health_changed.emit(health.current_health, health.max_health)


func _physics_process(delta: float) -> void:
	if is_defeated:
		return

	_update_timers(delta)
	if Input.is_action_just_pressed("guard"):
		start_guard()
	if Input.is_action_just_released("guard"):
		stop_guard()
	if Input.is_action_just_pressed("attack"):
		attack()
	if Input.is_action_just_pressed("interact"):
		execute()
	if Input.is_action_just_pressed("dash") and dash_cooldown_timer <= 0.0:
		_start_dash()

	if is_dashing:
		velocity.x = DASH_SPEED * facing_dir
		velocity.y = 0.0
	else:
		_apply_movement(delta)

	move_and_slide()
	_update_animation()


func attack() -> void:
	if is_attacking or is_defeated:
		return

	is_attacking = true
	attack_index = (attack_index % 3) + 1
	var attack_animation := "attack%d" % attack_index
	sprite.speed_scale = 2.6
	sprite.play(attack_animation)
	attack_shape.position.x = 28.0 * facing_dir
	_spawn_combat_fx("slash", global_position + Vector2(34.0 * facing_dir, -25.0), facing_dir < 0, 1.12)
	hitbox.set_active(true)
	await get_tree().create_timer(ATTACK_ACTIVE_TIME).timeout
	hitbox.set_active(false)
	await get_tree().create_timer(ATTACK_RECOVERY_TIME).timeout
	sprite.speed_scale = 1.0
	is_attacking = false


func take_hit(amount: int, source: Node = null, knockback: Vector2 = Vector2.ZERO) -> void:
	if invulnerable_timer > 0.0 or is_defeated:
		return

	if is_guarding:
		if parry_window_timer > 0.0:
			parry(source)
			return
		amount = max(amount - 1, 0)
		if amount <= 0:
			_spawn_combat_fx("parry_spark", global_position + Vector2(22.0 * facing_dir, -24.0), facing_dir < 0, 0.86)
			sprite.modulate = Color(0.55, 0.75, 1.0, 1.0)
			await get_tree().create_timer(0.08).timeout
			if is_instance_valid(sprite):
				sprite.modulate = Color.WHITE
			return

	if health.apply_damage(amount, source, knockback):
		invulnerable_timer = 0.75
		velocity = knockback
		sprite.modulate = Color(1.0, 0.35, 0.35, 1.0)
		_shake_camera(4.0, 0.08)


func start_guard() -> void:
	if is_defeated:
		return
	is_guarding = true
	parry_window_timer = PARRY_WINDOW
	sprite.modulate = Color(0.72, 0.82, 1.0, 1.0)


func stop_guard() -> void:
	is_guarding = false
	if invulnerable_timer <= 0.0:
		sprite.modulate = Color.WHITE


func parry(source: Node = null) -> void:
	parry_window_timer = 0.0
	invulnerable_timer = 0.2
	if source != null and source.has_method("apply_posture_damage"):
		source.apply_posture_damage(PARRY_POSTURE_DAMAGE)
	_spawn_combat_fx("parry_spark", global_position + Vector2(24.0 * facing_dir, -25.0), facing_dir < 0, 1.0)
	sprite.modulate = Color(0.55, 0.95, 1.0, 1.0)
	_shake_camera(5.0, 0.08)


func execute() -> bool:
	var enemies := get_tree().get_nodes_in_group("enemies")
	for enemy: Node in enemies:
		if not enemy.has_method("can_be_executed") or not enemy.has_method("execute"):
			continue
		if not enemy.can_be_executed():
			continue
		if global_position.distance_to(enemy.global_position) > EXECUTE_RANGE:
			continue
		enemy.execute(self)
		_spawn_combat_fx("posture_break", enemy.global_position + Vector2(0.0, -24.0), false, 1.15)
		_shake_camera(7.0, 0.12)
		return true
	return false


func heal(amount: int) -> void:
	if health.heal(amount):
		sprite.modulate = Color(0.55, 1.0, 0.7, 1.0)
		await get_tree().create_timer(0.12).timeout
		if is_instance_valid(sprite) and invulnerable_timer <= 0.0:
			sprite.modulate = Color.WHITE


func set_checkpoint(position: Vector2) -> void:
	checkpoint_position = position
	has_checkpoint = true


func respawn_at_checkpoint() -> void:
	if not has_checkpoint:
		return

	is_defeated = false
	is_attacking = false
	is_dashing = false
	is_guarding = false
	dash_timer = 0.0
	invulnerable_timer = 1.0
	parry_window_timer = 0.0
	hitbox.set_active(false)
	health.reset()
	if posture != null and posture.has_method("reset_break"):
		posture.reset_break()
	global_position = checkpoint_position
	velocity = Vector2.ZERO
	sprite.speed_scale = 1.0
	sprite.modulate = Color(0.8, 0.9, 1.0, 1.0)
	sprite.play("idle")
	set_physics_process(true)


func _apply_movement(delta: float) -> void:
	var input_axis := Input.get_axis("move_left", "move_right")
	if input_axis != 0.0:
		facing_dir = int(sign(input_axis))
		sprite.flip_h = facing_dir < 0
		var accel := ACCELERATION if is_on_floor() else AIR_ACCELERATION
		velocity.x = move_toward(velocity.x, input_axis * SPEED, accel * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)

	if not is_on_floor():
		velocity.y += gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_VELOCITY


func _start_dash() -> void:
	is_dashing = true
	dash_timer = DASH_TIME
	dash_cooldown_timer = DASH_COOLDOWN
	_shake_camera(2.0, 0.06)


func _update_timers(delta: float) -> void:
	if dash_cooldown_timer > 0.0:
		dash_cooldown_timer -= delta
	if invulnerable_timer > 0.0:
		invulnerable_timer -= delta
		if invulnerable_timer <= 0.0:
			if is_guarding:
				sprite.modulate = Color(0.72, 0.82, 1.0, 1.0)
			else:
				sprite.modulate = Color.WHITE
	if parry_window_timer > 0.0:
		parry_window_timer -= delta
	if dash_timer > 0.0:
		dash_timer -= delta
		if dash_timer <= 0.0:
			is_dashing = false


func _update_animation() -> void:
	if is_attacking:
		return
	if not is_on_floor():
		if velocity.y < -60.0:
			sprite.play("jump_start")
		elif velocity.y > 80.0:
			sprite.play("jump_fall")
		else:
			sprite.play("jump_apex")
	elif absf(velocity.x) > 20.0:
		sprite.play("run")
	else:
		sprite.play("idle")


func _shake_camera(strength: float, duration: float) -> void:
	var original_offset := camera.offset
	camera.offset = Vector2(randf_range(-strength, strength), randf_range(-strength, strength))
	await get_tree().create_timer(duration).timeout
	if is_instance_valid(camera):
		camera.offset = original_offset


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


func _on_health_changed(current: int, maximum: int) -> void:
	health_changed.emit(current, maximum)


func _on_died() -> void:
	is_defeated = true
	hitbox.set_active(false)
	sprite.play("death")
	defeated.emit()
