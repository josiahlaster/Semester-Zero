extends CharacterBody2D

signal died
signal respawned

const Burst = preload("res://scripts/impact_burst.gd")
const SPEED := 265.0
const JUMP_VELOCITY := -480.0
const GRAVITY := 980.0
const DASH_SPEED := 715.0
const DASH_DURATION := 0.14
const DASH_COOLDOWN := 0.75
const SLASH_DURATION := 6.0 / 22.0
const MAX_HEALTH := 3
const CYAN := Color("5ef3ff")

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var camera: Camera2D = $Camera2D
@onready var body_half_size: Vector2 = $CollisionShape2D.shape.get_rect().size * 0.5

var interact_target: Node = null
var last_checkpoint_pos := Vector2.ZERO
var health := MAX_HEALTH
var combat_hint := ""
var dash_cooldown := 0.0
var slash_id := 0

var _facing := 1.0
var _dash_left := 0.0
var _trail_left := 0.0
var _slash_left := 0.0
var _stagger_left := 0.0
var _invulnerable := 0.0
var _jump_buffer := 0.0
var _floor_grace := 0.0
var _air_jump := true
var _air_dash := true

func _ready() -> void:
	add_to_group("player")
	GameplayMusic.start_level(self)
	last_checkpoint_pos = global_position
	_fit_camera_to_room()
	anim.play("idle")

func _fit_camera_to_room() -> void:
	# Only the active classroom defines travel and camera limits.
	var art := get_tree().get_first_node_in_group("room_art") as Sprite2D
	if not art:
		return
	var bounds := art.global_transform * art.get_rect()
	# Round inward to keep filtered edge pixels out of the viewport.
	camera.limit_left = ceili(bounds.position.x) + 1
	camera.limit_top = ceili(bounds.position.y) + 1
	camera.limit_right = floori(bounds.end.x) - 1
	camera.limit_bottom = floori(bounds.end.y) - 1
	if "limit_enabled" in camera:
		camera.set("limit_enabled", true)
	camera.limit_smoothed = false
	camera.reset_smoothing()
	camera.force_update_scroll()

func _keep_in_room() -> void:
	var min_x := camera.limit_left + body_half_size.x
	var max_x := camera.limit_right - body_half_size.x
	if global_position.x < min_x or global_position.x > max_x:
		global_position.x = clampf(global_position.x, min_x, max_x)
		velocity.x = 0
		_dash_left = 0
	if global_position.y < camera.limit_top + body_half_size.y:
		global_position.y = camera.limit_top + body_half_size.y
		velocity.y = maxf(velocity.y, 0.0)

func _physics_process(delta: float) -> void:
	if GameManager.is_transitioning or (is_instance_valid(GameManager.equation_popup) and GameManager.equation_popup.visible):
		anim.speed_scale = 0.0
		return
	anim.speed_scale = 1.0
	_stagger_left = maxf(0, _stagger_left - delta)
	_invulnerable = maxf(0, _invulnerable - delta)
	dash_cooldown = maxf(0, dash_cooldown - delta)
	_dash_left = maxf(0, _dash_left - delta)
	if _slash_left > 0:
		_slash_left = maxf(0, _slash_left - delta)
		queue_redraw()

	if (health == 0 and _stagger_left == 0) or global_position.y > camera.limit_bottom - body_half_size.y:
		respawn()
		return

	if not is_on_floor():
		velocity.y += GRAVITY * delta
	if _stagger_left > 0:
		velocity.x = move_toward(velocity.x, 0, 850 * delta)
	else:
		_move_and_attack(delta)
		if Input.is_action_just_pressed("interact") and is_instance_valid(interact_target):
			interact_target.interact(self)

	move_and_slide()
	_keep_in_room()
	_animate()

func _move_and_attack(delta: float) -> void:
	if is_on_floor():
		_air_jump = true
		_air_dash = true
		_floor_grace = 0.09
	else:
		_floor_grace = maxf(0, _floor_grace - delta)
	_jump_buffer = maxf(0, _jump_buffer - delta)
	if Input.is_action_just_pressed("jump"):
		_jump_buffer = 0.12

	var dir := Input.get_axis("move_left", "move_right")
	if dir != 0 and _dash_left == 0 and _slash_left == 0:
		_facing = signf(dir)
	if Controls.dash_pressed() and dash_cooldown == 0 and _air_dash:
		_air_dash = is_on_floor()
		_dash_left = DASH_DURATION
		dash_cooldown = DASH_COOLDOWN
		_trail_left = 0
		Burst.spawn(get_parent(), global_position, CYAN, 0.55)
	if Input.is_action_just_pressed("attack") and _slash_left == 0:
		slash_id += 1
		_slash_left = SLASH_DURATION
		$Swing.play()
		anim.stop()
		anim.play("slash")

	if _dash_left > 0:
		velocity = Vector2(_facing * DASH_SPEED, 0)
		_trail_left -= delta
		if _trail_left <= 0:
			_afterimage()
			_trail_left = 0.03
		return

	velocity.x = dir * SPEED
	if _jump_buffer > 0 and (_floor_grace > 0 or _air_jump):
		if _floor_grace == 0:
			_air_jump = false
			Burst.spawn(get_parent(), global_position + Vector2(0, 22), CYAN, 0.8)
		_jump_buffer = 0
		_floor_grace = 0
		velocity.y = JUMP_VELOCITY

# The swing sweeps up from below the hand. Use the same reach for strikes and parries.
func blade_reaches(point: Vector2, radius: float) -> bool:
	if _slash_left <= 0 or SLASH_DURATION - _slash_left < 0.055:
		return false
	var relative := point - global_position
	return relative.x * _facing >= -radius and relative.length() <= 58 + radius

func take_hit(from: Vector2) -> void:
	if _invulnerable > 0 or _dash_left > 0 or health == 0:
		return
	lose_heart()
	velocity = Vector2(-210 if from.x >= global_position.x else 210, -125)

# Puzzle penalties share the hit and death effects without combat immunity or knockback.
func lose_heart() -> void:
	if health == 0:
		return
	health -= 1
	if health == 0:
		died.emit()
	$Hit.play()
	_invulnerable = 1.1
	_stagger_left = 0.17 if health > 0 else 0.78
	_jump_buffer = 0
	_dash_left = 0
	_slash_left = 0
	queue_redraw()
	Burst.spawn(get_parent(), global_position, Color("ff517f"), 1.1)

func _animate() -> void:
	anim.flip_h = _facing < 0
	anim.rotation = 0
	anim.modulate = Color.WHITE
	if _stagger_left > 0:
		anim.play("hurt" if health > 0 else "down")
		anim.modulate = Color("ff99ac")
	elif _slash_left > 0:
		anim.play("slash")
	elif _dash_left > 0:
		anim.play("dash")
		anim.rotation = 0.27 * _facing
		anim.modulate = CYAN
	elif not is_on_floor():
		anim.play("rise" if velocity.y < 0 else "fall")
	elif absf(velocity.x) > 1:
		anim.play("run")
	else:
		anim.play("idle")
	if _invulnerable > 0 and health > 0 and int(_invulnerable * 14) % 2 == 1:
		anim.modulate.a = 0.48

func _afterimage() -> void:
	var ghost := Sprite2D.new()
	ghost.texture = anim.sprite_frames.get_frame_texture(anim.animation, anim.frame)
	ghost.texture_filter = TEXTURE_FILTER_NEAREST
	ghost.flip_h = anim.flip_h
	ghost.modulate = Color("58deff9c")
	get_parent().add_child(ghost)
	ghost.global_transform = anim.global_transform
	var fade := ghost.create_tween()
	fade.tween_property(ghost, "modulate:a", 0.0, 0.16)
	fade.tween_callback(ghost.queue_free)

func _draw() -> void:
	if _slash_left <= 0:
		return
	var progress := clampf((SLASH_DURATION - _slash_left - 0.04) / 0.22, 0, 1)
	var tip := lerpf(1.7, -1.15, progress)
	draw_set_transform(Vector2(0, 1), 0, Vector2(_facing, 1))
	for i in 9:
		var start := tip + i * 0.18
		if start > 1.65:
			break
		var fade := (1.0 - i / 9.0) * (1.0 - pow(progress, 5))
		draw_arc(Vector2.ZERO, 56, start, start + 0.18, 4, Color(CYAN, fade), 7 * fade + 0.5)
		draw_arc(Vector2.ZERO, 59, start, start + 0.18, 4, Color(Color.WHITE, fade), 1.5)

func set_interact_target(target: Node) -> void:
	interact_target = target

func save_checkpoint(pos: Vector2) -> void:
	last_checkpoint_pos = pos

func respawn() -> void:
	global_position = last_checkpoint_pos
	velocity = Vector2.ZERO
	health = MAX_HEALTH
	_stagger_left = 0
	_invulnerable = 1.3
	_dash_left = 0
	_slash_left = 0
	dash_cooldown = 0
	_facing = 1
	_air_jump = true
	_air_dash = true
	_jump_buffer = 0
	_floor_grace = 0
	_keep_in_room()
	camera.reset_smoothing()
	camera.force_update_scroll()
	_animate()
	queue_redraw()
	respawned.emit()
