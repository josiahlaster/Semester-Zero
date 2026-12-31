extends Control

# Parse only numeric expressions. Each node is a function of x.
var source := ""
var cursor := 0
var invalid := false
var uses_x := false
var last_answer := NAN
var curve: Callable
var scale_px := 24.0
var offset_px := Vector2.ZERO

func parse_expression(raw: String) -> Callable:
	source = raw.to_lower().replace("²", "^2").replace("−", "-").replace("×", "*").replace("÷", "/")
	cursor = 0
	invalid = false
	uses_x = false
	if raw.is_empty() or raw.length() > 80:
		return Callable()
	var result := _parse(0)
	if invalid or cursor != source.length():
		return Callable()
	return result

func plot(expression: Callable) -> void:
	curve = expression
	queue_redraw()

func _skip_spaces() -> void:
	while _peek() == " ":
		cursor += 1

func _peek() -> String:
	return source.substr(cursor, 1) if cursor < source.length() else ""

func _parse(min_rank: int) -> Callable:
	var left := _atom()
	while not invalid:
		_skip_spaces()
		var op := _peek()
		var implicit := op in ["x", "("] or op in ["s", "c", "a", "l", "e"]
		if implicit:
			op = "*"
		var rank := int({"+":1, "-":1, "*":2, "/":2, "^":4}.get(op, -1))
		if rank < min_rank:
			break
		if not implicit:
			cursor += 1
		var right := _parse(rank if op == "^" else rank + 1)
		left = _combine(left, op, right)
	return left

func _atom() -> Callable:
	_skip_spaces()
	var token := _peek()
	if token == "x":
		uses_x = true
		cursor += 1
		return func(x): return x
	if token == "a" and source.substr(cursor, 3) == "ans":
		# Keep the value used for this plot even after further calculations.
		cursor += 3
		var answer := last_answer
		return func(_x): return answer
	if token in ["-", "+"]:
		cursor += 1
		var arg := _parse(3)
		return func(x): return -arg.call(x) if token == "-" else arg.call(x)
	var start := cursor
	while cursor < source.length() and _peek() in "0123456789.":
		cursor += 1
	if cursor > start:
		var number := source.substr(start, cursor - start)
		invalid = not number.is_valid_float()
		var value := number.to_float()
		return func(_x): return value
	while cursor < source.length() and _peek() in "abcdefghijklmnopqrstuvwxyz":
		cursor += 1
	var fn := source.substr(start, cursor - start)
	_skip_spaces()
	if _peek() != "(" or fn not in ["", "sqrt", "abs", "sin", "cos", "ln", "log", "exp"]:
		invalid = true
		return Callable()
	cursor += 1
	var inner := _parse(0)
	if _peek() != ")":
		invalid = true
		return Callable()
	cursor += 1
	return func(x):
		var v: float = inner.call(x)
		if not is_finite(v):
			return NAN
		match fn:
			"sqrt": return sqrt(v) if v >= 0 else NAN
			"abs": return absf(v)
			"sin": return sin(v)
			"cos": return cos(v)
			"exp": return exp(v)
			"ln": return log(v) if v > 0 else NAN
			"log": return log(v) / log(10.0) if v > 0 else NAN
		return v

func _combine(left: Callable, op: String, right: Callable) -> Callable:
	return func(x):
		var a: float = left.call(x)
		var b: float = right.call(x)
		if not is_finite(a) or not is_finite(b):
			return NAN
		match op:
			"+": return a + b
			"-": return a - b
			"*": return a * b
			"/": return a / b if b != 0 else NAN
		return pow(a, b)

func zoom(factor: float) -> void:
	var next := clampf(scale_px * factor, 3, 180)
	offset_px *= next / scale_px
	scale_px = next
	queue_redraw()

func reset_view() -> void:
	scale_px = 24
	offset_px = Vector2.ZERO
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		offset_px += event.relative
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom(1.25)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom(0.8)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("101931"))
	var origin := size / 2 + offset_px
	var step := 1.0
	while step * scale_px < 42:
		step *= 2
	while step * scale_px > 100:
		step /= 2
	for axis in 2:
		var unit := Vector2.RIGHT if axis == 0 else Vector2.DOWN
		var span := Vector2.DOWN * size.y if axis == 0 else Vector2.RIGHT * size.x
		var gap := scale_px * step
		for i in range(ceili(-origin[axis] / gap), floori((size[axis] - origin[axis]) / gap) + 1):
			var p := unit * (origin[axis] + i * gap)
			draw_line(p, p + span, Color("76baff") if i == 0 else Color("263960"))
			var label_pos := Vector2(p.x + 3, size.y - 7) if axis == 0 else Vector2(6, p.y - 3)
			draw_string(ThemeDB.fallback_font, label_pos, str(i * step * (1 if axis == 0 else -1)), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("acd9ff"))
	if not curve.is_valid():
		return
	var previous := Vector2.ZERO
	var connected := false
	for px in range(int(size.x) + 1):
		var y: float = curve.call((px - origin.x) / scale_px)
		var point := Vector2(px, origin.y - y * scale_px)
		if not point.is_finite() or point.y < -size.y or point.y > 2 * size.y:
			connected = false
			continue
		if connected and absf(point.y - previous.y) < size.y:
			draw_line(previous, point, Color("ff80dd"), 2.5, true)
		previous = point
		connected = true
