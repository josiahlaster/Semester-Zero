extends Node2D

# The shell, cable links and display share a two-unit pixel grid.
const INK := Color("06091a")
const SHADOW := Color("131934")
const STEEL := Color("313d60")
const RIM := Color("65789b")
const GLINT := Color("bdd5e2")
const LIME := Color("99ff67")
const AMBER := Color("ff763e")
const CYAN := Color("5df4ff")
const KEY_ROWS := ["C/*-", "789+", "456^", "123=", "(0.)"]
const GLYPHS := {
	"C": ["111", "100", "100", "100", "111"],
	"/": ["010", "000", "111", "000", "010"],
	"*": ["000", "101", "010", "101", "000"],
	"-": ["000", "000", "111", "000", "000"],
	"+": ["000", "010", "111", "010", "000"],
	"^": ["010", "101", "000", "000", "000"],
	"=": ["000", "111", "000", "111", "000"],
	"(": ["001", "010", "010", "010", "001"],
	")": ["100", "010", "010", "010", "100"],
	".": ["000", "000", "000", "000", "010"],
	"0": ["111", "101", "101", "101", "111"],
	"1": ["010", "110", "010", "010", "111"],
	"2": ["111", "001", "111", "100", "111"],
	"3": ["111", "001", "111", "001", "111"],
	"4": ["101", "101", "111", "001", "001"],
	"5": ["111", "100", "111", "001", "111"],
	"6": ["111", "100", "111", "101", "111"],
	"7": ["111", "001", "010", "010", "010"],
	"8": ["111", "101", "111", "101", "111"],
	"9": ["111", "101", "111", "001", "111"],
}

var mode := "idle":
	set(value):
		if value != mode:
			mode = value
			queue_redraw()

var _time := 0.0
var _light := LIME

func _process(delta: float) -> void:
	# Hold each pose for several frames like the player's sprite animations.
	var frame := floori(_time * 15.0)
	_time += delta
	if frame != floori(_time * 15.0) and is_visible_in_tree():
		queue_redraw()

func _draw() -> void:
	match mode:
		"charge": _light = AMBER
		"exposed": _light = CYAN
		"dead": _light = RIM
		_: _light = LIME

	for side in [-1, 1]:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(side * 2, 2))
		for i in 3:
			_arm(i, side)
		_thruster()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(2, 2))
	_shell()
	_screen()
	_keypad()

# A chamfered rectangle for hard-edged pixel silhouettes.
func _box(x: int, y: int, w: int, h: int, tint: Color, bevel := 0) -> void:
	draw_rect(Rect2(x, y + bevel, w, h - bevel * 2), tint)
	for i in bevel:
		var strip := Rect2(x + bevel - i, y + i, w - 2 * (bevel - i), 1)
		draw_rect(strip, tint)
		strip.position.y = y + h - 1 - i
		draw_rect(strip, tint)

func _arm(index: int, side: int) -> void:
	var phase := _time * 2.5 + index * 2.2 + side * 0.6
	var joint := Vector2(29, -24 + index * 23)
	var claw := Vector2(55 if index != 1 else 59, -47 + index * 40)
	claw += Vector2(2 * cos(phase), 4 * sin(phase))
	var elbow := joint + Vector2(22, 20 - index * 16)
	var wrist := claw + Vector2(-14, -20 + index * 3)
	var grip := roundi(1 + sin(phase * 1.5))
	match mode:
		"charge":
			claw.y -= 3
			elbow.y -= 6
			grip = 2
		"exposed", "dead":
			claw.x -= 5
			claw.y += 8
			wrist.y += 18
			elbow.y += 7
			grip = 0

	# Sample the spine, then place separate armored links along its bends.
	var links := PackedVector2Array()
	var count := 14 if index == 0 else 9
	for i in count + 1:
		var p := joint.bezier_interpolate(elbow, wrist, claw, float(i) / count).round()
		links.append(p)
		_box(int(p.x) - 5, int(p.y) - 5, 11, 11, INK, 3)
	for i in links.size():
		var x := int(links[i].x)
		var y := int(links[i].y)
		var active := mode != "dead" and (i - floori(_time * 10) + index) % 8 == 0
		_box(x - 4, y - 4, 9, 9, SHADOW, 2)
		_box(x - 4, y - 4, 9, 6, STEEL, 2)
		_box(x - 2, y - 4, 5, 1, _light if active else RIM)
		_box(x + 3, y - 2, 1, 3, _light.darkened(0.12 if active else 0.46))
		_box(x - 4, y - 2, 1, 4, _light if active else INK)
		_box(x - 1, y + 3, 3, 1, _light.darkened(0.5) if active else INK)
	_claw(roundi(claw.x), roundi(claw.y), grip)

func _claw(x: int, y: int, grip: int) -> void:
	for side in [-1, 1]:
		var tip: int = x + side * (6 + grip)
		_box(tip - 3, y - 2, 7, 15, INK, 2)
		_box(tip - side * 2 - 2, y + 9, 5, 6, INK, 1)
		_box(tip - 2, y, 5, 11, STEEL, 1)
		_box(tip + side, y + 1, 1, 8, RIM)
		_box(tip - side * 2, y + 4, 1, 5, INK)
		_box(tip - 1, y + 9, 3, 3, GLINT, 1)
		_box(tip - side * 2 - 1, y + 11, 3, 2, _light)
		_box(tip - side * 3, y + 12, 1, 2, _light)
	_box(x - 7, y - 6, 15, 12, INK, 3)
	_box(x - 6, y - 5, 13, 8, STEEL, 2)
	_box(x - 5, y - 5, 11, 4, RIM, 1)
	_box(x - 3, y - 5, 5, 1, GLINT)
	_box(x - 3, y - 3, 7, 7, INK, 2)
	_box(x - 1, y - 1, 3, 3, _light, 1)
	if mode == "charge":
		draw_circle(Vector2(x, y + 8), 8, Color(AMBER, 0.22))
		_box(x - 2, y + 6, 5, 6, AMBER, 1)
		_box(x - 1, y + 7, 3, 4, Color.WHITE, 1)

func _thruster() -> void:
	_box(11, 42, 13, 9, INK, 2)
	_box(13, 44, 9, 4, STEEL)
	_box(14, 48, 7, 1, RIM)
	if mode != "dead":
		var flame := roundi(3 + 2 * sin(_time * 24))
		_box(14, 50, 7, flame + 2, Color(_light, 0.3), 1)
		_box(16, 50, 3, flame + 1, _light, 1)

func _shell() -> void:
	_box(-34, -46, 68, 92, INK, 6)
	_box(-32, -44, 64, 88, STEEL, 5)
	_box(-31, -44, 62, 85, RIM, 4)
	_box(-30, -43, 60, 84, SHADOW, 4)
	_box(-23, -47, 46, 4, INK, 1)
	_box(-20, -46, 40, 2, _light)
	_box(-16, -46, 23, 1, GLINT)
	_box(-26, -42, 52, 82, STEEL, 3)
	_box(-28, -8, 56, 49, INK, 2)
	for left in [-35, 29]:
		for y in [-28, -5, 18]:
			_box(left, y, 6, 13, INK, 1)
			_box(left + 1, y + 1, 4, 10, STEEL)
			_box(left + 1, y + 1, 4, 2, RIM)
			_box(left + 2, y + 5, 2, 4, _light.darkened(0.25))
	for i in range(-3, 4):
		_box(i * 3 - 1, 42, 2, 2, INK)

func _screen() -> void:
	_box(-29, -42, 58, 33, INK, 3)
	_box(-27, -40, 54, 29, RIM, 2)
	_box(-27, -40, 54, 28, SHADOW, 2)
	_box(-25, -39, 50, 26, INK, 2)
	_box(-24, -38, 48, 24, Color("0a1d29"), 2)
	for y in range(-36, -14, 3):
		_box(-23, y, 46, 1, Color(_light, 0.06))
	for side in [-1, 1]:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(side * 2, 2))
		_eye()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(2, 2))
	_box(-22, -37, 10, 1, Color(GLINT, 0.4))
	_box(-22, -36, 4, 1, Color(GLINT, 0.25))
	if mode == "exposed":
		for p in [Vector2(-6, -39), Vector2(-3, -36), Vector2(-4, -33), Vector2(-2, -30)]:
			_box(int(p.x), int(p.y), 2, 4, CYAN)
		_box(-23, -18, 17, 1, CYAN)
		_box(9, -19, 12, 1, CYAN)

func _eye() -> void:
	if mode == "dead":
		for i in 6:
			_box(5 + i * 2, -32 + i * 2, 3, 3, Color("ff5072"))
			_box(5 + i * 2, -22 - i * 2, 3, 3, Color("ff5072"))
		return
	var pulse := 0.042 + sin(_time * 7) * 0.012
	for i in 8:
		draw_circle(Vector2(11, -25), 13 - i, Color(_light, pulse))
	if mode == "exposed":
		_box(4, -33, 14, 14, CYAN, 3)
		_box(6, -31, 10, 10, INK, 2)
		_box(10, -27, 2, 2, Color.WHITE)
		return
	# Stepped brows converge in the middle of the display.
	for i in 9:
		_box(2 + i * 2, -26 - i, 3, 3, _light)
		_box(2 + i * 2, -26 - i, 2, 1, Color.WHITE)
	if mode == "idle" and fmod(_time, 4.3) > 4.14:
		return
	_box(5, -26, 11, 6, _light, 2)
	_box(8, -28, 8, 5, _light)
	_box(8, -27, 5, 5, INK, 1)
	_box(8, -27, 2, 2, Color.WHITE)
	if mode == "charge":
		_box(2, -26, 20, 1, Color.WHITE)

func _keypad() -> void:
	for row in KEY_ROWS.size():
		for col in 4:
			var x := -25 + col * 13
			var y := -7 + row * 9
			var base := Color("3d4969")
			if row == 0:
				base = [Color("c76452"), Color("c68049"), Color("d19c4c"), Color("568f58")][col]
			elif col == 3:
				base = Color("37615f")
			var glyph := GLINT
			if mode == "dead":
				base = SHADOW
				glyph = STEEL
			elif (floori(_time * 8) + col - row * 4) % 11 == 0:
				base = _light.darkened(0.35)
				glyph = Color.WHITE
			_box(x, y, 11, 8, base.darkened(0.55), 1)
			_box(x, y, 11, 7, base, 1)
			_box(x + 1, y, 9, 1, base.lightened(0.34))
			var symbol: Array = GLYPHS[KEY_ROWS[row][col]]
			for v in 5:
				for u in 3:
					if symbol[v][u] == "1":
						_box(x + 4 + u, y + 1 + v, 1, 1, glyph)
