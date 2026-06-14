extends CharacterBody2D
class_name BasicGuard

signal defeated(enemy: Node)
signal posture_broken(enemy: Node)

@export var patrol_distance := 160.0
@export var speed := 95.0
@export var chase_speed := 135.0
@export var chase_range := 260.0
@export var chase_vertical_tolerance := 42.0
@export var chase_deadzone := 18.0
@export var contact_damage := 1
const COMBAT_FX_SCENE := preload("res://scenes/vfx/combat_fx.tscn")

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var health = $Health
@onready var posture = $Posture
@onready var attack_area: Area2D = $AttackArea

var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
var start_x := 0.0
var direction: int = -1
var attack_cooldown := 0.0
var attack_anim_timer := 0.0
var dead := false
var broken := false


func _ready() -> void:
	add_to_group("enemies")
	start_x = global_position.x
	health.died.connect(_on_died)
	posture.posture_broken.connect(_on_posture_broken)
	attack_area.body_entered.connect(_on_attack_body_entered)


func _physics_process(delta: float) -> void:
	if dead:
		return

	if broken:
		velocity.x = move_toward(velocity.x, 0.0, speed * delta)
		_play_animation("hurt")
		move_and_slide()
		return

	if attack_cooldown > 0.0:
		attack_cooldown -= delta
	if attack_anim_timer > 0.0:
		attack_anim_timer -= delta
	posture.recover(delta)
	if not is_on_floor():
		velocity.y += gravity * delta

	var player := get_tree().get_first_node_in_group("player") as Node2D
	var can_chase := false
	var x_to_player := 0.0
	if player != null:
		x_to_player = player.global_position.x - global_position.x
		var y_gap := absf(player.global_position.y - global_position.y)
		can_chase = y_gap <= chase_vertical_tolerance and absf(x_to_player) <= chase_range

	if can_chase:
		if absf(x_to_player) <= chase_deadzone:
			velocity.x = move_toward(velocity.x, 0.0, chase_speed)
		else:
			direction = int(sign(x_to_player))
			velocity.x = direction * chase_speed
	else:
		if absf(global_position.x - start_x) > patrol_distance:
			direction *= -1
		velocity.x = direction * speed

	sprite.flip_h = direction < 0
	_update_attack_facing()
	move_and_slide()
	_update_animation(can_chase)


func take_hit(amount: int, source: Node = null, knockback: Vector2 = Vector2.ZERO) -> void:
	if dead:
		return

	if health.apply_damage(amount, source, knockback):
		posture.apply_posture_damage(float(amount))
		velocity = knockback
		_spawn_combat_fx("hit_spark", global_position + Vector2(0.0, -25.0), knockback.x < 0.0, 0.82)
		_play_animation("hurt")
		sprite.modulate = Color(1.0, 0.25, 0.25, 1.0)
		await get_tree().create_timer(0.08).timeout
		if is_instance_valid(sprite):
			sprite.modulate = Color.WHITE


func _on_attack_body_entered(body: Node2D) -> void:
	if dead or broken or attack_cooldown > 0.0:
		return
	if body.has_method("take_hit"):
		var knockback := global_position.direction_to(body.global_position).normalized() * 310.0
		body.take_hit(contact_damage, self, knockback)
		attack_anim_timer = 0.24
		_play_animation("attack")
		attack_cooldown = 0.9


func _update_animation(can_chase: bool) -> void:
	if attack_anim_timer > 0.0:
		return

	if absf(velocity.x) > 8.0:
		if can_chase:
			_play_animation("run")
		else:
			_play_animation("walk")
	else:
		_play_animation("idle")


func _play_animation(animation_name: StringName) -> void:
	if sprite.sprite_frames == null:
		return
	if not sprite.sprite_frames.has_animation(animation_name):
		return
	if sprite.animation == animation_name and sprite.is_playing():
		return
	sprite.play(animation_name)


func _update_attack_facing() -> void:
	var collision_shape := attack_area.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision_shape == null:
		return
	collision_shape.position.x = absf(collision_shape.position.x) * float(direction)


func apply_posture_damage(amount: float) -> void:
	if dead:
		return
	posture.apply_posture_damage(amount)


func can_be_executed() -> bool:
	return broken and not dead


func execute(_executor: Node = null) -> void:
	if not can_be_executed():
		return
	health.apply_damage(health.current_health, _executor, Vector2.ZERO)


func _on_posture_broken() -> void:
	broken = true
	velocity = Vector2.ZERO
	_spawn_combat_fx("posture_break", global_position + Vector2(0.0, -27.0), false, 1.0)
	sprite.modulate = Color(1.0, 0.9, 0.35, 1.0)
	posture_broken.emit(self)


func _on_died() -> void:
	dead = true
	defeated.emit(self)
	sprite.play("death")
	await get_tree().create_timer(0.35).timeout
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
