extends CanvasLayer

const Graph = preload("res://scripts/notebook_graph.gd")
const SAVE_PATH := "user://math_notes.txt"
const INK := Color("202137")
const PAPER := Color("f1e3ce")
const MINT := Color("92ffc0")
const CALC_HINT := "Use = to calculate or graph a function of x. Ans reuses your last result."
const GRAPH_HINT := "Use ^ for powers   •   log (base 10), ln, exp, sin and cos (radians)   •   Drag to pan or scroll to zoom"

var launcher: Button
var close_button: Button
var book_title: Label
var shade: ColorRect
var heading: Label
var pages: TabContainer
var guide: Label
var notes: TextEdit
var note_keys: GridContainer
var status: Label
var save_delay: Timer
var formula: LineEdit
var graph: Graph
var message: Label
var graph_title: Label
var graph_hint: Label
var pan_stick := Vector2.ZERO
var keypad: GridContainer
var calculate: Button
var plot: Button
var ans_key: Button
var showing_result := false
var submitted_text := ""
var prior_focus: Control
var dirty := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 30
	launcher = _button(self, "  [Tab]  Notebook  ", _open)
	launcher.focus_mode = Control.FOCUS_NONE
	launcher.hide()
	launcher.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	launcher.position -= Vector2(28, 28)

	shade = ColorRect.new()
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color("060921ce")
	shade.hide()
	var book := PanelContainer.new()
	shade.add_child(book)
	book.anchor_left = 0.10
	book.anchor_right = 0.90
	book.anchor_top = 0.07
	book.anchor_bottom = 0.93
	book.add_theme_stylebox_override("panel", _box(Color("18203c"), Color("7985bd"), 18))
	var stack := VBoxContainer.new()
	book.add_child(stack)
	stack.add_theme_constant_override("separation", 12)
	var header := HBoxContainer.new()
	stack.add_child(header)
	book_title = _label(header, "MATH 1100   /   NOTEBOOK", MINT, 19)
	close_button = _button(header, "Close   [Esc]", _close)
	heading = _label(stack, "", Color.WHITE, 24)
	pages = TabContainer.new()
	stack.add_child(pages)
	pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pages.add_theme_stylebox_override("panel", _box(PAPER, Color("baab9f"), 18))
	var tabs := pages.get_tab_bar()
	tabs.add_theme_stylebox_override("tab_selected", _box(PAPER, PAPER, 10))
	tabs.add_theme_color_override("font_selected_color", INK)
	tabs.add_theme_font_size_override("font_size", 18)

	var help := _page("How to solve")
	_label(help, "Isolate the variable", INK, 25)
	guide = _label(help, "", INK, 20)
	guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide.add_theme_constant_override("line_spacing", 6)

	var writing := _page("My notes")
	notes = TextEdit.new()
	writing.add_child(notes)
	notes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	notes.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	notes.placeholder_text = "Write your steps, questions or reminders here…"
	notes.add_theme_font_size_override("font_size", 19)
	notes.add_theme_stylebox_override("normal", _box(Color("fff6df"), Color("aa9887"), 12))
	notes.add_theme_color_override("font_color", INK)
	notes.add_theme_color_override("caret_color", INK)
	notes.add_theme_color_override("font_placeholder_color", Color("686378"))
	_build_note_keys(writing)
	status = _label(writing, "Your notes are shared across levels and saved on this device.", INK, 15)
	if FileAccess.file_exists(SAVE_PATH):
		notes.text = FileAccess.get_file_as_string(SAVE_PATH)
	save_delay = Timer.new()
	add_child(save_delay)
	save_delay.one_shot = true
	save_delay.timeout.connect(_save)
	notes.text_changed.connect(func():
		dirty = true
		status.text = "Saving…"
		save_delay.start(0.5)
	)
	_build_graph()
	pages.tab_changed.connect(_focus_page)
	Controls.device_changed.connect(_device_changed)
	_device_changed()

func _build_note_keys(page: Control) -> void:
	note_keys = GridContainer.new()
	note_keys.columns = 12
	page.add_child(note_keys)
	for key in [
		"1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "+", "-",
		"q", "w", "e", "r", "t", "y", "u", "i", "o", "p", "×", "÷",
		"a", "s", "d", "f", "g", "h", "j", "k", "l", "(", ")", "^",
		"z", "x", "c", "v", "b", "n", "m", ".", "=", "Space", "Enter", "Del",
	]:
		var button := _button(note_keys, key, _note_key.bind(key))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _note_key(key: String) -> void:
	match key:
		"Del": notes.backspace()
		"Enter": notes.insert_text_at_caret("\n")
		"Space": notes.insert_text_at_caret(" ")
		_: notes.insert_text_at_caret(key)

func _build_graph() -> void:
	var plotting := _page("Calculator & graph")
	var row := HBoxContainer.new()
	plotting.add_child(row)
	formula = LineEdit.new()
	row.add_child(formula)
	formula.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	formula.placeholder_text = "Try (12 + 6) / 3 or x^2 - 4"
	formula.add_theme_font_size_override("font_size", 20)
	formula.max_length = 80
	formula.keep_editing_on_text_submit = true
	formula.text_submitted.connect(func(_text): _submit())
	formula.text_changed.connect(func(text):
		# LineEdit can deliver a change after Enter in the same frame.
		if text != submitted_text:
			_calc_message(CALC_HINT)
	)
	formula.gui_input.connect(func(event: InputEvent):
		if event is InputEventKey and event.pressed and event.unicode > 0:
			_continue_result(String.chr(event.unicode))
	)
	calculate = _button(row, "Calculate", _submit)
	plot = _button(row, "Plot", _submit.bind(true))
	message = _label(plotting, CALC_HINT, INK, 19)
	message.clip_text = true

	var body := HBoxContainer.new()
	plotting.add_child(body)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	keypad = GridContainer.new()
	body.add_child(keypad)
	keypad.columns = 5
	keypad.custom_minimum_size.x = 320
	for key in [
		"(", ")", "^", "Del", "C",
		"7", "8", "9", "÷", "sqrt",
		"4", "5", "6", "×", "abs",
		"1", "2", "3", "−", "x",
		"0", ".", "Ans", "+", "=",
	]:
		var button := _button(keypad, key, _keypad_press.bind(key))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		if key == "Ans":
			ans_key = button
			ans_key.disabled = true
		elif key == "=":
			button.add_theme_stylebox_override("normal", _box(Color("146854"), Color("289577"), 9))
			button.add_theme_color_override("font_color", Color.WHITE)

	var chart := VBoxContainer.new()
	body.add_child(chart)
	chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var controls := HBoxContainer.new()
	chart.add_child(controls)
	graph_title = _label(controls, "Graph", INK, 17)
	graph_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	graph = Graph.new()
	var zoom_out := _button(controls, "−", func(): graph.zoom(0.8))
	_button(controls, "+", func(): graph.zoom(1.25))
	_button(controls, "Reset view", graph.reset_view)
	# Across the wide chart area, automatic nearest-neighbor navigation
	# otherwise skips the keypad and lands on the page tabs.
	var clear_key := keypad.get_child(keypad.columns - 1) as Button
	for i in keypad.columns:
		var top_key := keypad.get_child(i) as Button
		top_key.focus_neighbor_top = top_key.get_path_to(calculate)
	zoom_out.focus_neighbor_left = zoom_out.get_path_to(clear_key)
	clear_key.focus_neighbor_right = clear_key.get_path_to(zoom_out)
	calculate.focus_neighbor_left = calculate.get_path_to(clear_key)
	for button in controls.get_children():
		if button is Button:
			button.focus_neighbor_bottom = button.get_path_to(clear_key)
	chart.add_child(graph)
	graph.clip_contents = true
	graph.size_flags_vertical = Control.SIZE_EXPAND_FILL
	graph_hint = _label(plotting, GRAPH_HINT, INK, 15)

func _continue_result(key: String) -> void:
	# An operator after = continues the calculation. A digit starts a new one.
	if showing_result and key in ["+", "-", "−", "*", "×", "/", "÷", "^"] and formula.get_selected_text() == formula.text:
		formula.deselect()
		formula.text = "Ans"
		formula.caret_column = formula.text.length()

func _keypad_press(key: String) -> void:
	if not Controls.using_pad:
		formula.grab_focus()
	if key == "=":
		_submit()
		return
	if key == "C":
		formula.clear()
		_calc_message(CALC_HINT)
		return
	_continue_result(key)
	var caret := formula.caret_column
	if formula.has_selection():
		caret = formula.get_selection_from_column()
		formula.delete_text(caret, formula.get_selection_to_column())
		formula.deselect()
		formula.caret_column = caret
	elif key == "Del" and caret > 0:
		formula.delete_text(caret - 1, caret)
		formula.caret_column = caret - 1
	if key != "Del":
		formula.insert_text_at_caret(key + "(" if key in ["sqrt", "abs"] else key)
	_calc_message(CALC_HINT)

func _calc_message(text: String, error := false) -> void:
	showing_result = false
	message.text = text
	message.add_theme_color_override("font_color", Color("962c39") if error else INK)

func _submit(force_plot := false) -> void:
	submitted_text = formula.text
	var input := submitted_text.strip_edges()
	if input.get_slice("=", 0).strip_edges().to_lower() == "y" and "=" in input:
		force_plot = true
		input = input.substr(input.find("=") + 1).strip_edges()
	if input.is_empty():
		_calc_message("Enter a calculation or a function of x.", true)
		return
	if "=" in input:
		_calc_message("Enter one side of the equation at a time.", true)
		return
	var previous := graph.last_answer
	if "ans" in input.to_lower() and is_nan(previous):
		_calc_message("Calculate a number first to use Ans.", true)
		return
	var expression := graph.parse_expression(input)
	if not expression.is_valid():
		_calc_message("Check your numbers, operators and parentheses.", true)
		return
	if graph.uses_x:
		_calc_message("Function plotted.")
	else:
		var value: float = expression.call(0.0)
		if not is_finite(value):
			_calc_message("No finite real result. Check for division by zero, invalid roots or logs.", true)
			return
		graph.last_answer = value
		ans_key.disabled = false
		_calc_message("=  " + _format_number(value))
		showing_result = true
	formula.select_all()
	if force_plot or graph.uses_x:
		graph.plot(expression)
		var caption := input
		if "ans" in input.to_lower():
			caption = input.replacen("ans", "(" + _format_number(previous) + ")")
		graph_title.text = "y = " + caption
		graph_title.tooltip_text = graph_title.text

func _format_number(value: float) -> String:
	if value == 0.0:
		return "0"
	if absf(value) < 0.000001 or absf(value) >= 1e12:
		return String.num_scientific(value)
	return String.num(value, 10).trim_suffix(".0")

func _problem() -> String:
	if GameManager.is_transitioning:
		return ""
	var popup = GameManager.equation_popup
	if is_instance_valid(popup) and popup.visible:
		return popup.problem
	var player = get_tree().get_first_node_in_group("player")
	if is_instance_valid(player):
		var target = player.interact_target
		if is_instance_valid(target) and target.is_in_group("equation_door") and not target.is_open:
			return target.equation_text
	return ""

func _process(delta: float) -> void:
	launcher.visible = not shade.visible and not get_tree().paused and _problem() != ""
	if pan_stick.length() > 0.25:
		graph.offset_px += pan_stick.limit_length() * delta * 280
		graph.queue_redraw()

func _input(event: InputEvent) -> void:
	if not shade.visible and not launcher.visible:
		return
	Controls.track_input(event)
	if not shade.visible:
		if event.is_action_pressed("notebook"):
			get_viewport().set_input_as_handled()
			_open()
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		Controls.consume_cancel()
		_close()
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
			get_viewport().set_input_as_handled()
			var step := 1 if event.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1
			pages.current_tab = posmod(pages.current_tab + step, pages.get_tab_count())
		elif pages.current_tab == 2 and event.is_action_pressed("interact"):
			get_viewport().set_input_as_handled()
			_submit()
	elif event is InputEventJoypadMotion and pages.current_tab == 2 and Controls.using_pad:
		if event.axis == JOY_AXIS_RIGHT_X:
			pan_stick.x = event.axis_value
		elif event.axis == JOY_AXIS_RIGHT_Y:
			pan_stick.y = event.axis_value

func _device_changed() -> void:
	var pad := Controls.using_pad
	launcher.text = "  [%s]  Notebook  " % Controls.label("notebook")
	close_button.text = "Close   [%s]" % Controls.label("cancel")
	book_title.text = "MATH 1100   /   NOTEBOOK"
	graph_hint.text = GRAPH_HINT
	if pad:
		book_title.text += "          [%s / %s] Pages     [%s] Select" % [
			Controls.label("left_bumper"), Controls.label("right_bumper"), Controls.label("accept")]
		graph_hint.text = "[%s] Calculate or graph   •   Right stick pans   •   Select − or + to zoom" % Controls.label("interact")
	note_keys.visible = pad
	# Leave keyboard focus in the editor when using a mouse, and on the keys
	# when using a controller so each press keeps its position in the grid.
	for field in [notes, formula]:
		field.focus_mode = Control.FOCUS_NONE if pad else Control.FOCUS_ALL
	for button in keypad.get_children() + [calculate, plot]:
		button.focus_mode = Control.FOCUS_ALL if pad else Control.FOCUS_NONE
	if shade.visible:
		_focus_page(pages.current_tab)

func _open() -> void:
	var problem := _problem()
	if problem == "" or get_tree().paused:
		return
	prior_focus = get_viewport().gui_get_focus_owner()
	launcher.hide()
	get_tree().paused = true
	heading.text = "Solve for x     •     " + problem
	guide.text = _steps(problem)
	pages.current_tab = 0
	shade.show()
	pages.get_tab_bar().grab_focus()

func _close() -> void:
	_save()
	pan_stick = Vector2.ZERO
	get_viewport().gui_release_focus()
	shade.hide()
	get_tree().paused = false
	var popup = GameManager.equation_popup
	if is_instance_valid(popup) and popup.visible:
		popup.focus_answer()
	elif is_instance_valid(prior_focus) and prior_focus.is_visible_in_tree():
		prior_focus.grab_focus()

func _focus_page(index: int) -> void:
	pan_stick = Vector2.ZERO
	if not shade.visible:
		return
	if index == 1:
		if Controls.using_pad:
			note_keys.get_child(0).grab_focus()
		else:
			notes.grab_focus()
	elif index == 2:
		if Controls.using_pad:
			keypad.get_child(5).grab_focus()
		else:
			formula.grab_focus()
	else:
		pages.get_tab_bar().grab_focus()

func _save() -> void:
	if not dirty:
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file and file.store_string(notes.text):
		dirty = false
		status.text = "Saved on this device"
	else:
		status.text = "Could not save to this device. Copy your notes before quitting."

func _exit_tree() -> void:
	_save()

func _steps(problem: String) -> String:
	var steps := GameManager.questions.steps_for(problem)
	if steps.is_empty():
		steps = _combat_steps(problem)
	steps.append("Do the arithmetic in My notes. Keep both sides of the equation on each line.")
	steps.append("Check your work by replacing x in the original equation with your result. Do both sides match?")
	for i in steps.size():
		steps[i] = "%d.   %s" % [i + 1, steps[i]]
	return "\n\n".join(steps)

func _combat_steps(problem: String) -> PackedStringArray:
	var lhs := problem.get_slice("=", 0).replace(" ", "")
	var steps := PackedStringArray()
	var split_at := maxi(lhs.find("+", 1), lhs.find("-", 1))
	if split_at != -1:
		var number := lhs.substr(split_at + 1)
		if lhs[split_at] == "+":
			steps.append("Subtract %s from both sides. This cancels the added constant on the left." % number)
		else:
			steps.append("Add %s to both sides. This cancels the subtraction on the left." % number)
		lhs = lhs.left(split_at)
	if lhs.begins_with("x/"):
		steps.append("Multiply both sides by %s to undo the division. The denominator cancels on the left." % lhs.get_slice("/", 1))
	elif lhs.ends_with("x") and lhs != "x":
		steps.append("Divide both sides by %s, the number multiplying x. This leaves x alone on the left." % lhs.trim_suffix("x"))
	if steps.is_empty():
		steps.append("Identify the operation applied to x. Use its inverse on both sides to keep the equation balanced.")
	return steps

func _page(title: String) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.name = title
	page.add_theme_constant_override("separation", 10)
	pages.add_child(page)
	return page

func _box(fill: Color, border: Color, padding: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(2)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		box.set_content_margin(side, padding)
	box.set_corner_radius_all(5)
	return box

func _button(parent: Node, title: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.add_theme_stylebox_override("normal", _box(Color("18243b"), Color("50887e"), 9))
	button.add_theme_stylebox_override("hover", _box(Color("264364"), MINT, 9))
	button.add_theme_stylebox_override("focus", _box(MINT, Color("1b685e"), 9))
	button.add_theme_color_override("font_focus_color", INK)
	button.add_theme_color_override("font_color", MINT)
	button.add_theme_font_size_override("font_size", 17)
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _label(parent: Node, title: String, tint: Color, font_size: int) -> Label:
	var label := Label.new()
	label.text = title
	label.add_theme_color_override("font_color", tint)
	label.add_theme_font_size_override("font_size", font_size)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(label)
	return label
