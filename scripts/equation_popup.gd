extends CanvasLayer

@onready var panel: Panel = $Panel
@onready var equation_label: RichTextLabel = $Panel/VBox/EquationLabel
@onready var feedback_label: Label = $Panel/VBox/FeedbackLabel
@onready var answer_input: LineEdit = $Panel/VBox/HBox/AnswerInput
@onready var submit_btn: Button = $Panel/VBox/HBox/SubmitButton
@onready var close_btn: Button = $Panel/VBox/CloseButton

var correct_answer: float = 0.0
var current_source = null  # null means timed challenge (no door)

func _ready() -> void:
	GameManager.register_popup(self)
	hide()
	submit_btn.pressed.connect(_on_submit)
	close_btn.pressed.connect(func(): hide())
	answer_input.text_submitted.connect(func(_t): _on_submit())

func show_puzzle(equation: String, answer: float, source) -> void:
	correct_answer = answer
	current_source = source

	var is_timed := (source == null)
	var title := "[color=yellow]⏰ MATH CHALLENGE![/color]" if is_timed else "[color=cyan]EQUATION DOOR[/color]"
	equation_label.text = "[center]%s\n\n[b]%s[/b][/center]" % [title, equation]

	feedback_label.text = ""
	answer_input.text = ""
	close_btn.visible = is_timed  # timed challenges can be skipped; doors cannot
	show()
	answer_input.grab_focus()

func _on_submit() -> void:
	var raw := answer_input.text.strip_edges()
	if raw == "":
		_feedback("Enter a number!", Color.ORANGE)
		return

	var answer := raw.to_float()

	if abs(answer - correct_answer) < 0.01:
		_feedback("✓ Correct! +1 Point", Color.GREEN)
		GameManager.add_score(1)
		if current_source and current_source.has_method("submit_answer"):
			current_source.submit_answer(answer)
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
	if event.is_action_pressed("ui_cancel") and visible and close_btn.visible:
		hide()
