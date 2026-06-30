extends Node2D

@export var equation_text: String = "2x + 4 = 10"
@export var correct_answer: float = 3.0
@export var door_id: String = "door_1"
@export_file("*.tscn") var target_scene: String = ""  # If set, entering this door transitions to another room

@onready var equation_label: Label = $EquationLabel
@onready var door_sprite: Sprite2D = $DoorBody/Sprite2D
@onready var door_collision: CollisionShape2D = $DoorBody/CollisionShape2D
@onready var trigger_area: Area2D = $TriggerArea
@onready var hint_label: Label = $HintLabel

signal door_opened
signal wrong_answer_given(door_id)

var is_open := false

func _ready() -> void:
	add_to_group("equation_door")
	equation_label.text = "🔒"  # Hide equation until popup opens
	hint_label.text = "[E] Solve"
	hint_label.visible = false

	trigger_area.body_entered.connect(_on_body_entered)
	trigger_area.body_exited.connect(_on_body_exited)

	# Restore state if already opened
	if GameManager.is_door_open(door_id):
		_force_open()

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.set_interact_target(self)
		hint_label.visible = true

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.set_interact_target(null)
		hint_label.visible = false

func interact(_player: Node) -> void:
	if not is_open:
		GameManager.show_equation_popup(equation_text, correct_answer, self)

func submit_answer(answer: float) -> void:
	if abs(answer - correct_answer) < 0.01:
		open_door()
	else:
		wrong_answer()

func open_door() -> void:
	if is_open:
		return
	is_open = true
	GameManager.mark_door_opened(door_id)
	emit_signal("door_opened")

	if target_scene != "":
		# Door leads to another room — transition!
		_force_open()
		await get_tree().create_timer(0.3).timeout
		GameManager.transition_to_scene(target_scene)
	else:
		_force_open()

func _force_open() -> void:
	door_sprite.modulate = Color(0.2, 1.0, 0.4)
	door_collision.disabled = true
	var tween := create_tween()
	tween.tween_property(door_sprite, "modulate:a", 0.0, 0.5)
	tween.tween_callback(func(): door_sprite.visible = false)

func wrong_answer() -> void:
	emit_signal("wrong_answer_given", door_id)
	equation_label.modulate = Color.RED
	var tween := create_tween()
	tween.tween_property(equation_label, "modulate", Color.WHITE, 1.0)
