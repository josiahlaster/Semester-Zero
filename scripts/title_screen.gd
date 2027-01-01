extends "res://scripts/menu_base.gd"

const QUAD := preload("res://assets/BackGrounds/campus_quad.png")
const TitleDuel := preload("res://scripts/title_duel.gd")
const Credits := preload("res://scripts/credits.gd")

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
var credits_button: Button
var pointer := 0.0
var bindings: Array[Label] = []
const ACTIONS := ["move", "jump", "dash", "attack", "interact", "notebook", "cancel"]

func _ready() -> void:
	GameplayMusic.start_menu()
	tree_exiting.connect(GameplayMusic.fade_out)
	backdrop = QUAD
	texture_filter = TEXTURE_FILTER_NEAREST
	add_child(menu)
	menu.add_child(TitleDuel.new())
	var start := _button(menu, "NEW GAME", Rect2(164, 373, 356, 55), _start)
	learn = _button(menu, "HOW TO PLAY", Rect2(164, 439, 356, 55), _show_controls)
	credits_button = _button(menu, "CREDITS", Rect2(164, 505, 356, 55), _show_credits)
	var leave := _button(menu, "EXIT", Rect2(164, 571, 356, 55), _quit)
	var buttons: Array[Button] = [start, learn, credits_button, leave]
	for button in buttons:
		button.focus_entered.connect(func(): pointer = button.position.y + 27)
	_cycle(buttons)
	_text(self, "DEMO", Rect2(36, 650, 400, 40), 26, LILAC)

func _refresh_prompts() -> void:
	for i in bindings.size():
		bindings[i].text = Controls.label(ACTIONS[i])

func _start() -> void:
	GameManager.transition_to_scene("res://scenes/Opening.tscn")

func _quit() -> void:
	GameManager.is_transitioning = true
	GameplayMusic.fade_out(0.25)
	await get_tree().create_timer(0.35).timeout
	get_tree().quit()

func _show_credits() -> void:
	menu.hide()
	var credits := Credits.new()
	credits.closed.connect(func():
		menu.show()
		credits_button.grab_focus()
	)
	add_child(credits)

func _show_controls() -> void:
	menu.hide()
	if not controls:
		controls = _panel(self, Rect2(66, 58, 630, 578), BLUE)
		_text(controls, "HOW TO PLAY", Rect2(36, 12, 558, 64), 54, BLUE)
		var actions := ["Move left or right", "Jump twice", "Dash through danger", "Slash or reflect a shot", "Use an equation door", "Open your notebook", "Close your notebook"]
		for i in ACTIONS.size():
			bindings.append(_text(controls, "", Rect2(36, 85 + 40 * i, 220, 36), 31, MINT))
			_text(controls, actions[i], Rect2(270, 85 + 40 * i, 335, 36), 31)
		Controls.device_changed.connect(_refresh_prompts)
		_refresh_prompts()
		_text(controls, "Solve both shield equations, then slash the drone twice.", Rect2(36, 369, 558, 38), 27, LILAC)
		_text(controls, "You have 30s per enemy problem. A timeout counts as a miss.", Rect2(36, 409, 558, 30), 24)
		_text(controls, "Two misses on the same enemy or door problem cost one heart.", Rect2(36, 438, 558, 30), 24)
		_button(controls, "BACK", Rect2(36, 494, 558, 54), _back)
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
	# Fade the bright classroom windows behind the menu, keeping the monument lit.
	var shade := Color("060522a8")
	var clear := Color(shade, 0)
	draw_rect(Rect2(0, 0, 480, 720), shade)
	draw_polygon(PackedVector2Array([Vector2(480, 0), Vector2(740, 0), Vector2(740, 720), Vector2(480, 720)]),
		PackedColorArray([shade, clear, clear, shade]))
	if not menu.visible:
		return
	_word("SEMESTER", Vector2(90, 88), Vector2(8, 8), Color("ffffff"), Color("b1ceff"))
	_word("ZERO", Vector2(94, 184), Vector2(16, 15), Color("aaffff"), Color("2596f6"))
	for side: int in [-1, 1]:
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
