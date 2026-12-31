extends "res://scripts/menu_base.gd"

# Seven-pixel letterforms keep the two rows of the logo on the same grid.
const LETTERS := {
	"S": [62, 127, 96, 124, 62, 7, 3, 127, 62],
	"E": [127, 127, 96, 96, 126, 96, 96, 127, 127],
	"M": [99, 119, 127, 127, 107, 99, 99, 99, 99],
	"T": [127, 127, 28, 28, 28, 28, 28, 28, 28],
	"R": [126, 127, 99, 99, 127, 124, 110, 103, 99],
	"Z": [127, 127, 7, 14, 28, 56, 112, 127, 127],
	"O": [62, 127, 99, 99, 99, 99, 99, 127, 62],
}
var menu := Control.new()
var controls: Panel
var learn: Button
var pointer := 0.0
var navigation: Label
var bindings: Array[Label] = []
const ACTIONS := ["move", "jump", "dash", "attack", "interact", "notebook", "cancel"]

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	add_child(menu)
	_hero(self, Vector2(748, 613), 4)
	_text(menu, "MATH RUNNER", Rect2(90, 307, 504, 54), 48, WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	var start := _button(menu, "NEW GAME", Rect2(164, 389, 356, 55), _start)
	learn = _button(menu, "HOW TO PLAY", Rect2(164, 455, 356, 55), _show_controls)
	var leave := _button(menu, "EXIT", Rect2(164, 521, 356, 55), get_tree().quit)
	for button in [start, learn, leave]:
		button.focus_entered.connect(func(): pointer = button.position.y + 27)
	_cycle([start, learn, leave])
	_text(self, "MATH 1100    /    DEMO", Rect2(36, 650, 400, 40), 26, LILAC)
	navigation = _text(self, "", Rect2(580, 650, 660, 40), 26, WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	Controls.device_changed.connect(_refresh_prompts)
	_refresh_prompts()

func _refresh_prompts() -> void:
	var move := "STICK / D-PAD" if Controls.using_pad else "ARROW KEYS"
	navigation.text = "%s    Select         %s    Confirm" % [move, Controls.label("accept").to_upper()]
	for i in bindings.size():
		bindings[i].text = Controls.label(ACTIONS[i])

func _start() -> void:
	GameManager.transition_to_scene("res://scenes/Opening.tscn")

func _show_controls() -> void:
	menu.hide()
	if not controls:
		controls = _panel(self, Rect2(66, 58, 630, 535), BLUE)
		_text(controls, "HOW TO PLAY", Rect2(36, 12, 558, 64), 54, BLUE)
		var actions := ["Move left or right", "Jump twice", "Dash through danger", "Slash or reflect a shot", "Use an equation door", "Open your notebook", "Close your notebook"]
		for i in ACTIONS.size():
			bindings.append(_text(controls, "", Rect2(36, 85 + 40 * i, 220, 36), 31, MINT))
			_text(controls, actions[i], Rect2(270, 85 + 40 * i, 335, 36), 31)
		_refresh_prompts()
		_text(controls, "Expose enemy shields, then solve for x.", Rect2(36, 384, 570, 38), 31, LILAC)
		_button(controls, "BACK", Rect2(36, 450, 558, 54), _back)
	controls.show()
	controls.get_child(-1).grab_focus()

func _back() -> void:
	controls.hide()
	menu.show()
	learn.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and is_instance_valid(controls) and controls.visible:
		_back()

func _draw() -> void:
	super()
	draw_rect(Rect2(0, 630, 1280, 90), Color("06051b94"))
	if not menu.visible:
		return
	_word("SEMESTER", Vector2(90, 64), Vector2(8, 8), Color("ffffff"), Color("b1ceff"))
	_word("ZERO", Vector2(94, 160), Vector2(16, 15), Color("aaffff"), Color("2596f6"))
	for side: int in [-1, 1]:
		var x := 342 + side * 183
		draw_rect(Rect2(x - 43, 334, 86, 4), BLUE)
		draw_rect(Rect2(x + side * 54 - 4, 332, 8, 8), BLUE)
		var cursor_x := 342 + side * (202 + roundi(3 * sin(clock * 5)))
		for y in range(-3, 4):
			draw_rect(Rect2(cursor_x + side * abs(y) * 4, pointer + y * 4, 8, 4), MINT)

func _word(word: String, origin: Vector2, block: Vector2, top: Color, bottom: Color) -> void:
	for layer in 3:
		for i in word.length():
			var glyph: Array = LETTERS[word[i]]
			for row in glyph.size():
				for column in 7:
					var mask := 1 << (6 - column)
					if not (glyph[row] & mask):
						continue
					var rect := Rect2(origin + Vector2(i * 8 + column, row) * block, block)
					match layer:
						0:
							draw_rect(rect.grow(6).expand(rect.end + Vector2(6, 15)), Color("040322"))
						1:
							draw_rect(Rect2(rect.position + Vector2(0, 8), block), Color("234888"))
						2:
							draw_rect(rect, top.lerp(bottom, row / 8.0))
							if row == 0 or not (glyph[row - 1] & mask):
								draw_rect(Rect2(rect.position, Vector2(block.x, 3)), Color("ffffffbb"))
