extends Node

# — Question bank —
const QUESTIONS: Array = [
	{"eq": "2x + 4 = 10",   "ans": 3.0},
	{"eq": "x / 3 = 5",     "ans": 15.0},
	{"eq": "3x - 6 = 9",    "ans": 5.0},
	{"eq": "5x = 25",       "ans": 5.0},
	{"eq": "x + 7 = 15",    "ans": 8.0},
	{"eq": "4x - 8 = 0",    "ans": 2.0},
	{"eq": "x / 2 + 3 = 7", "ans": 8.0},
	{"eq": "6x = 42",       "ans": 7.0},
	{"eq": "2x + 1 = 13",   "ans": 6.0},
	{"eq": "x - 9 = 4",     "ans": 13.0},
]

# — State —
var equation_popup: Node = null
var doors_opened: Array = []
var score: int = 0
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
	if not timer_active or equation_popup == null:
		return
	time_until_next -= delta
	emit_signal("timer_tick", int(ceil(time_until_next)))
	if time_until_next <= 0.0:
		time_until_next = challenge_interval
		_fire_timed_challenge()

func start_timer() -> void:
	time_until_next = challenge_interval
	timer_active = true

func register_popup(popup: Node) -> void:
	equation_popup = popup
	start_timer()

func show_equation_popup(equation: String, answer: float, source) -> void:
	if equation_popup:
		equation_popup.show_puzzle(equation, answer, source)

func _fire_timed_challenge() -> void:
	var q: Dictionary = QUESTIONS[randi() % QUESTIONS.size()]
	show_equation_popup(q["eq"], q["ans"], null)  # null source = timed challenge

func add_score(points: int) -> void:
	score += points
	emit_signal("score_changed", score)

func mark_door_opened(door_id: String) -> void:
	if door_id not in doors_opened:
		doors_opened.append(door_id)

func is_door_open(door_id: String) -> bool:
	return door_id in doors_opened

func reset() -> void:
	doors_opened.clear()
	score = 0
	time_until_next = challenge_interval

func transition_to_scene(scene_path: String) -> void:
	if is_transitioning:
		return
	is_transitioning = true

	# Fade to black
	var fade_out := create_tween()
	fade_out.tween_property(_transition_rect, "modulate:a", 1.0, 0.5)
	await fade_out.finished

	# Change scene
	get_tree().change_scene_to_file(scene_path)

	# Wait one frame for the new scene to load
	await get_tree().process_frame

	# Re-register popup if the new scene has one
	var popup = get_tree().get_first_node_in_group("equation_popup")
	if popup:
		register_popup(popup)

	# Fade from black
	var fade_in := create_tween()
	fade_in.tween_property(_transition_rect, "modulate:a", 0.0, 0.5)
	await fade_in.finished

	is_transitioning = false
