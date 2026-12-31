extends CanvasLayer

@export_range(5, 300, 1) var challenge_interval_seconds := 60

@onready var panel: Panel = $Panel
@onready var equation_label: RichTextLabel = $Panel/VBox/EquationLabel
@onready var feedback_label: Label = $Panel/VBox/FeedbackLabel
@onready var answer_input: LineEdit = $Panel/VBox/HBox/AnswerInput
@onready var submit_btn: Button = $Panel/VBox/HBox/SubmitButton
@onready var close_btn: Button = $Panel/VBox/CloseButton

var correct_answer: float = 0.0
var problem := ""
var current_source = null  # null means timed challenge (no door)
var pad := HBoxContainer.new()
var digits := GridContainer.new()
var pad_help := Label.new()
var selected_digit := 4

func _ready() -> void:
	GameManager.register_popup(self, challenge_interval_seconds)
	hide()
	_build_pad()
	Controls.device_changed.connect(focus_answer)
	submit_btn.pressed.connect(_on_submit)
	close_btn.pressed.connect(func(): hide())
	answer_input.text_submitted.connect(func(_t): _on_submit())

func _exit_tree() -> void:
	if GameManager.equation_popup == self:
		GameManager.equation_popup = null
		GameManager.timer_active = false

func show_puzzle(equation: String, answer: float, source) -> void:
	problem = equation
	correct_answer = answer
	current_source = source

	var is_timed := (source == null)
	var title := "[color=yellow]⏰ MATH CHALLENGE![/color]" if is_timed else "[color=cyan]EQUATION DOOR[/color]"
	if source and source.has_method("puzzle_title"):
		title = source.puzzle_title()
	equation_label.text = "[center]%s\n\n[b]%s[/b][/center]" % [title, equation]

	feedback_label.text = ""
	answer_input.text = ""
	close_btn.visible = is_timed  # timed challenges can be skipped; doors cannot
	selected_digit = 4
	show()
	focus_answer()

func _build_pad() -> void:
	var column := $Panel/VBox
	column.add_child(pad)
	column.move_child(pad, close_btn.get_index())
	pad.alignment = BoxContainer.ALIGNMENT_CENTER
	pad.add_theme_constant_override("separation", 40)
	digits.columns = 3
	pad.add_child(digits)
	var rest := StyleBoxFlat.new()
	rest.bg_color = Color("213657")
	rest.border_color = Color("466190")
	rest.set_border_width_all(1)
	var highlight := StyleBoxFlat.new()
	highlight.bg_color = Color("93ffce")
	highlight.border_color = Color("93ffce")
	highlight.set_border_width_all(3)
	for key in ["7", "8", "9", "4", "5", "6", "1", "2", "3", "±", "0", "."]:
		var button := Button.new()
		digits.add_child(button)
		button.text = key
		button.custom_minimum_size = Vector2(82, 39)
		button.add_theme_font_size_override("font_size", 20)
		button.add_theme_stylebox_override("normal", rest)
		button.add_theme_color_override("font_focus_color", Color("071329"))
		button.add_theme_stylebox_override("focus", highlight)
		button.pressed.connect(_type_digit.bind(key))
		button.focus_entered.connect(func(): selected_digit = button.get_index())
	# Keep focus on the keypad, including when the notebook button appears.
	for i in digits.get_child_count():
		var key := digits.get_child(i) as Button
		var row := i - i % 3
		key.focus_neighbor_left = key.get_path_to(digits.get_child(row + posmod(i - 1, 3)))
		key.focus_neighbor_right = key.get_path_to(digits.get_child(row + (i + 1) % 3))
		key.focus_neighbor_top = key.get_path_to(digits.get_child(posmod(i - 3, 12)))
		key.focus_neighbor_bottom = key.get_path_to(digits.get_child((i + 3) % 12))
	pad.add_child(pad_help)
	pad_help.add_theme_constant_override("line_spacing", 9)
	pad_help.add_theme_color_override("font_color", Color("9fffd6"))

func focus_answer() -> void:
	if not visible or get_tree().paused:
		return
	pad.visible = Controls.using_pad
	close_btn.text = "Close [%s]" % Controls.label("cancel")
	if Controls.using_pad:
		pad_help.text = "D-pad / stick    Choose key\n[%s]    Type\n[%s]    Delete\n[%s]    Submit" % [
			Controls.label("accept"), Controls.label("attack"), Controls.label("interact")]
		digits.get_child(selected_digit).grab_focus()
	else:
		answer_input.grab_focus()
		answer_input.caret_column = answer_input.text.length()

func _type_digit(key: String) -> void:
	if problem.is_empty():
		return
	var value := answer_input.text
	if key == "±":
		value = value.substr(1) if value.begins_with("-") else "-" + value
	elif key == "Del":
		value = value.left(-1)
	elif key != "." or "." not in value:
		value += key
	answer_input.text = value
	answer_input.caret_column = value.length()
	feedback_label.text = ""

func _on_submit() -> void:
	if not visible or problem.is_empty() or GameManager.is_transitioning:
		return
	var raw := answer_input.text.strip_edges()
	if not raw.is_valid_float() or not is_finite(raw.to_float()):
		_feedback("Enter a number!", Color.ORANGE)
		return

	var answer := raw.to_float()

	var solved := absf(answer - correct_answer) < 0.01
	GameManager.record_answer(solved)
	if solved:
		problem = ""
		_feedback("✓ Correct! +1 Point", Color.GREEN)
		GameManager.add_score(1)
		if current_source and current_source.has_method("submit_answer"):
			current_source.submit_answer(answer)
			if current_source.is_in_group("tutor_drone"):
				_feedback("Drone defeated! +1 Point" if current_source.stage == 2 else "Shield broken! +1 Point", Color.GREEN)
		await get_tree().create_timer(0.8).timeout
		hide()
	else:
		_feedback("✗ Wrong! Try again.", Color.RED)
		answer_input.text = ""
		if current_source and current_source.has_method("submit_answer"):
			current_source.submit_answer(answer)

func _feedback(msg: String, color: Color) -> void:
	feedback_label.text = msg
	feedback_label.modulate = color

func _input(event: InputEvent) -> void:
	if not visible or get_tree().paused:
		return
	Controls.track_input(event)
	if event.is_action_pressed("ui_cancel") and close_btn.visible:
		Controls.consume_cancel()
		hide()
	elif event is InputEventJoypadButton and event.is_action_pressed("attack"):
		_type_digit("Del")
	elif event is InputEventJoypadButton and event.is_action_pressed("interact"):
		_on_submit()
	else:
		return
	get_viewport().set_input_as_handled()
