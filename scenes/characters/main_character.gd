extends CharacterBody2D

# ── 移动与跳跃参数 (保持之前的优秀手感) ──
@export var max_speed: float = 250.0
@export var stop_threshold: float = 5.0
@export var start_responsiveness: float = 0.25
@export var accel_smoothness: float = 0.15
@export var brake_responsiveness: float = 0.3
@export var jump_velocity: float = -420.0
@export var gravity: float = 1200.0
@export var coyote_time: float = 0.1
@export var jump_buffer_time: float = 0.1

# ── 攻击参数 ──
@export var combo_window_duration: float = 0.3 # 允许衔接下一段攻击的窗口时间(秒)

# ── 内部状态 ──
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0

# 连招系统核心变量
var current_combo_step: int = 0       # 0=未攻击, 1/2/3=对应攻击段数
var is_attacking: bool = false        # 是否正在播放攻击动画
var next_attack_queued: bool = false  # 缓存的攻击输入
var in_combo_window: bool = false     # ⭐ 当前是否处于"可衔接下一段"的窗口期
var combo_window_timer: float = 0.0   # 窗口期倒计时

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready():
	# 纯代码绑定动画结束信号
	sprite.animation_finished.connect(_on_animation_finished)

func _physics_process(delta):
	# ── 计时器更新 ──
	coyote_timer -= delta if coyote_timer > 0 else 0.0
	jump_buffer_timer -= delta if jump_buffer_timer > 0 else 0.0
	
	# ⭐ 连招窗口期倒计时处理
	if in_combo_window:
		combo_window_timer -= delta
		if combo_window_timer <= 0:
			in_combo_window = false
			# 窗口期结束且没有缓存输入，重置连招段数
			if not next_attack_queued:
				current_combo_step = 0
	
	# ── 重力应用 ──
	if not is_on_floor():
		velocity.y += gravity * delta
	
	# ── 输入获取 ──
	var input_dir = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	
	# ── 水平移动（攻击时降低移速）──
	var move_multiplier = 0.3 if is_attacking else 1.0
	if input_dir != 0:
		var current_lerp_weight = start_responsiveness if abs(velocity.x) < max_speed * 0.5 else accel_smoothness
		velocity.x = lerp(velocity.x, input_dir * max_speed * move_multiplier, current_lerp_weight)
	else:
		velocity.x = lerp(velocity.x, 0.0, brake_responsiveness)
		if abs(velocity.x) < stop_threshold:
			velocity.x = 0.0
	
	# ── 跳跃逻辑 ──
	var can_jump = is_on_floor() or coyote_timer > 0
	if Input.is_action_just_pressed("jump"):
		if can_jump:
			_do_jump()
		else:
			jump_buffer_timer = jump_buffer_time
	if can_jump and jump_buffer_timer > 0:
		_do_jump()
	if is_on_floor():
		coyote_timer = coyote_time
	
	# ── ⭐ 攻击输入检测（纯代码缓存逻辑）──
	if Input.is_action_just_pressed("attack"):
		if not is_attacking:
			# 空闲状态：直接开始第一段
			_start_attack(1)
		elif in_combo_window:
			# ⭐ 在窗口期内按下：立即无缝衔接下一段！
			_advance_combo()
		else:
			# 不在窗口期（如攻击刚起手）：仅缓存输入，等进入窗口期再触发
			next_attack_queued = true
	
	move_and_slide()
	
	# ── 动画与翻转 ──
	if not is_attacking:
		_update_animation()
	_update_flip()


# ══════════════════════════════════════
#           纯代码连招核心逻辑
# ══════════════════════════════════════

func _start_attack(step: int):
	current_combo_step = step
	is_attacking = true
	next_attack_queued = false
	in_combo_window = false
	combo_window_timer = 0.0
	
	match step:
		1: sprite.play("attack1")
		2: sprite.play("attack2")
		3: sprite.play("attack3")

## ⭐ 推进到下一段连招
func _advance_combo():
	var next_step = current_combo_step + 1
	if next_step > 3:
		next_step = 1 # 循环回第一段
	_start_attack(next_step)

## ⭐ 动画播放完毕时的回调 (替代轨道关键帧)
func _on_animation_finished():
	var anim_name = sprite.animation
	
	# 只有攻击动画结束时才处理连招逻辑
	if anim_name.begins_with("attack"):
		is_attacking = false
		
		# 如果动画播完时有缓存输入，立刻衔接
		if next_attack_queued:
			_advance_combo()
		else:
			# 没有缓存输入，开启一个短暂的"补救窗口"
			# 防止玩家刚好按晚了一两帧导致连招断裂
			in_combo_window = true
			combo_window_timer = combo_window_duration


# ══════════════════════════════════════
#           辅助函数
# ══════════════════════════════════════
func _do_jump():
	velocity.y = jump_velocity
	coyote_timer = 0.0
	jump_buffer_timer = 0.0

func _update_animation():
	if is_on_floor():
		sprite.play("run" if abs(velocity.x) > stop_threshold else "idle")
	else:
		if velocity.y < -10:
			sprite.play("jump_start")
		elif velocity.y > 10:
			sprite.play("jump_fall")
		else:
			sprite.play("jump_apex")

func _update_flip():
	if velocity.x > stop_threshold:
		sprite.flip_h = false
	elif velocity.x < -stop_threshold:
		sprite.flip_h = true
