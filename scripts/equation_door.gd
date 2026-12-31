extends Node2D

var equation_text: String
var correct_answer: float
@export var door_id: String = "door_1"
@export_file("*.tscn") var target_scene: String = ""  # If set, entering this door transitions to another room
@export var destination_name := "the next room"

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
	Controls.device_changed.connect(_refresh_hint)
	_refresh_hint()
	if not target_scene.is_empty():
		hint_label.position = Vector2(-120, -46)
		hint_label.size = Vector2(240, 24)
		hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint_label.add_theme_font_size_override("font_size", 13)
		hint_label.add_theme_constant_override("outline_size", 5)
		hint_label.modulate = Color("a5ffbf")
	hint_label.visible = false

	trigger_area.body_entered.connect(_on_body_entered)
	trigger_area.body_exited.connect(_on_body_exited)

	# Restore state if already opened
	if GameManager.is_door_open(door_id):
		is_open = true
		_force_open()
	else:
		# Pick before the notebook can preview the door. Retries reuse the same card.
		var question := GameManager.question_for_door(door_id)
		equation_text = question.eq
		correct_answer = question.ans

func _refresh_hint() -> void:
	hint_label.text = "[%s] Solve" % Controls.label("interact")
	if not target_scene.is_empty():
		hint_label.text += " to enter " + destination_name

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and not is_open:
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
	hint_label.hide()
	equation_label.hide()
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
