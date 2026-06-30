extends CharacterBody2D

const SPEED := 220.0
const JUMP_VELOCITY := -480.0
const GRAVITY := 980.0

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

var can_interact := false
var interact_target: Node = null
var last_checkpoint_pos := Vector2.ZERO

func _ready() -> void:
	add_to_group("player")
	last_checkpoint_pos = global_position
	anim.play("idle")

func _physics_process(delta: float) -> void:
	# Gravity
	if not is_on_floor():
		velocity.y += GRAVITY * delta

	# Jump
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Horizontal movement
	var dir := Input.get_axis("move_left", "move_right")
	velocity.x = dir * SPEED if dir != 0 else move_toward(velocity.x, 0, SPEED)

	# Flip sprite to face direction
	if dir < 0:
		anim.flip_h = true
	elif dir > 0:
		anim.flip_h = false

	# Animation state
	if not is_on_floor():
		# In the air — hold last run frame or idle
		if anim.animation != "run":
			anim.play("idle")
	elif dir != 0:
		anim.play("run")
	else:
		anim.play("idle")

	# Interact
	if Input.is_action_just_pressed("interact") and can_interact and interact_target:
		interact_target.interact(self)

	move_and_slide()

func set_interact_target(target: Node) -> void:
	interact_target = target
	can_interact = target != null

func save_checkpoint(pos: Vector2) -> void:
	last_checkpoint_pos = pos

func respawn() -> void:
	global_position = last_checkpoint_pos
	velocity = Vector2.ZERO
