extends Node

const AlgebraBank = preload("res://scripts/algebra_bank.gd")
var questions := AlgebraBank.new()

# — State —
var equation_popup: Node = null
var doors_opened: Array = []
var score: int = 0
var attempts := 0
var correct := 0
var enemies_defeated := 0
var elapsed_seconds := 0.0
var run_active := false
var challenge_interval: float = 60.0  # seconds between timed challenges
var time_until_next: float = 60.0
var timer_active: bool = false
var is_transitioning: bool = false

# — Transition overlay —
var _transition_layer: CanvasLayer
var _transition_rect: ColorRect

# Emitted so HUD can update
signal score_changed(new_score)
signal timer_tick(seconds_left)

func _ready() -> void:
	set_process(true)
	_create_transition_overlay()

func _create_transition_overlay() -> void:
	_transition_layer = CanvasLayer.new()
	_transition_layer.layer = 100  # above everything
	add_child(_transition_layer)
	_transition_rect = ColorRect.new()
	_transition_rect.color = Color.BLACK
	_transition_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_transition_rect.anchors_preset = Control.PRESET_FULL_RECT
	_transition_rect.modulate.a = 0.0
	_transition_layer.add_child(_transition_rect)

func _process(delta: float) -> void:
	# Solving counts as play time. The notebook pauses the tree and scene fades
	# are excluded so slow loads don't affect the result.
	if run_active and not is_transitioning:
		elapsed_seconds += delta
	if is_transitioning or not timer_active or not is_instance_valid(equation_popup) or equation_popup.visible:
		return
	if equation_popup.player.health <= 0:
		return
	time_until_next -= delta
	emit_signal("timer_tick", int(ceil(time_until_next)))
	if time_until_next <= 0.0:
		time_until_next = challenge_interval
		_fire_timed_challenge()

func start_timer() -> void:
	time_until_next = challenge_interval
	timer_active = true

func register_popup(popup: Node, interval_seconds: int) -> void:
	equation_popup = popup
	run_active = true
	challenge_interval = interval_seconds
	start_timer()

func show_equation_popup(equation: String, answer: float, source) -> void:
	if equation_popup:
		equation_popup.show_puzzle(equation, answer, source)

func question_for_door(door_id: String) -> Dictionary:
	return questions.for_door(door_id, get_tree().has_group("advanced_algebra"))

func _fire_timed_challenge() -> void:
	var q := questions.draw(get_tree().has_group("advanced_algebra"))
	show_equation_popup(q["eq"], q["ans"], null)  # null source = timed challenge

func add_score(points: int) -> void:
	score += points
	emit_signal("score_changed", score)

func record_answer(solved: bool) -> void:
	attempts += 1
	if solved:
		correct += 1

func record_defeat() -> void:
	enemies_defeated += 1

func finish_run() -> void:
	run_active = false
	timer_active = false

func mark_door_opened(door_id: String) -> void:
	if door_id not in doors_opened:
		doors_opened.append(door_id)

func is_door_open(door_id: String) -> bool:
	return door_id in doors_opened

func reset() -> void:
	finish_run()
	equation_popup = null
	questions = AlgebraBank.new()
	doors_opened.clear()
	score = 0
	attempts = 0
	correct = 0
	enemies_defeated = 0
	elapsed_seconds = 0.0
	challenge_interval = 60.0
	time_until_next = challenge_interval

func start_run() -> void:
	if is_transitioning:
		return
	reset()
	transition_to_scene("res://scenes/Level1.tscn")

func transition_to_scene(scene_path: String) -> void:
	if is_transitioning:
		return
	is_transitioning = true

	# Fade to black
	GameplayMusic.fade_out(0.5)
	var fade_out := create_tween()
	fade_out.tween_property(_transition_rect, "modulate:a", 1.0, 0.5)
	await fade_out.finished

	# Each room sets its camera limits and registers its own popup in _ready().
	var tree := get_tree()
	var error := tree.change_scene_to_file(scene_path)
	if error == OK:
		await tree.scene_changed
	else:
		push_error("Could not load %s (%s)" % [scene_path, error_string(error)])

	# Fade from black
	var fade_in := create_tween()
	fade_in.tween_property(_transition_rect, "modulate:a", 0.0, 0.5)
	await fade_in.finished

	is_transitioning = false
