extends "res://scripts/menu_base.gd"

const ORIGIN := Vector2(900, 524)
const GRID := 88
var hero: AnimatedSprite2D

func _ready() -> void:
	_text(self, "NEXT CHAPTER    /    02", Rect2(76, 105, 515, 46), 36, BLUE)
	_text(self, "GRAPH ZONE", Rect2(72, 149, 538, 117), 108, PINK)
	_text(self, "My grades came back. So did a class\nI never signed up for.", Rect2(76, 285, 540, 94), 36)
	_text(self, "The room number? A pair of coordinates.", Rect2(76, 393, 550, 49), 32, LILAC)
	var back := _button(self, "BACK TO RESULTS", Rect2(76, 515, 328, 61), _back, 34)
	back.grab_focus()
	hero = _hero(self, ORIGIN, 2)
	_text(self, "y = x² / 2", Rect2(665, 53, 208, 47), 37, PINK)
	_text(self, "( 2, 2 )", Rect2(1095, 347, 126, 44), 32, MINT)

func _back() -> void:
	GameManager.transition_to_scene("res://scenes/Results.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_back()

func _process(delta: float) -> void:
	super(delta)
	# Leap from the vertex to the point (2, 2) with a constant downward acceleration.
	var t := clampf((clock - 2.2) / 1.15, 0, 1)
	hero.position = ORIGIN + Vector2(2 * GRID * t, -2 * GRID * t - 640 * t * (1 - t)) - Vector2(0, 65)
	if t == 0 or t == 1:
		hero.play("idle")
	else:
		hero.play("rise" if t < 0.64 else "fall")

func _point(x: float) -> Vector2:
	return ORIGIN + Vector2(x, -x * x * 0.5) * GRID

func _draw() -> void:
	super()
	draw_rect(Rect2(0, 0, 1280, 720), Color("060722de"))
	for i in range(-7, 9):
		var x := ORIGIN.x + i * GRID * 0.5
		draw_line(Vector2(x, 0), Vector2(x, 720), Color("212b54"), 1)
	for i in range(-11, 5):
		var y := ORIGIN.y + i * GRID * 0.5
		draw_line(Vector2(593, y), Vector2(1280, y), Color("212b54"), 1)
	draw_line(Vector2(600, ORIGIN.y), Vector2(1280, ORIGIN.y), BLUE, 2)
	draw_line(Vector2(ORIGIN.x, 0), Vector2(ORIGIN.x, 720), BLUE, 2)
	for i in range(-3, 4):
		var p := ORIGIN + Vector2.RIGHT * i * GRID
		draw_line(p + Vector2.UP * 6, p + Vector2.DOWN * 6, BLUE, 2)
		draw_string(PIXEL, p + Vector2(-18, 33), str(i), HORIZONTAL_ALIGNMENT_CENTER, 36, 27, BLUE)
	var progress := clampf((clock - 0.4) / 1.55, 0, 1)
	var curve := PackedVector2Array()
	for i in range(1 + floori(progress * 120)):
		curve.append(_point(i / 20.0 - 3))
	if curve.size() > 1:
		draw_polyline(curve, Color(PINK, 0.19), 13)
		draw_polyline(curve, PINK, 4, true)
		draw_circle(curve[-1], 7, WHITE)
	for i in range(-3, 4):
		if i <= progress * 6 - 3:
			draw_circle(_point(i), 7, PINK)
			draw_circle(_point(i), 4, WHITE)
	for i in [0, 2]:
		draw_rect(Rect2(_point(i) - Vector2(46, 5), Vector2(92, 12)), NAVY)
		draw_rect(Rect2(_point(i) - Vector2(46, 5), Vector2(92, 4)), MINT)
	draw_arc(_point(2), 16 + 7 * sin(4 * clock), 0, TAU, 32, MINT, 2)
