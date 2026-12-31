extends Node2D

# One pixel on this grid is two world units. Feet rest on y = 0.
const SHELL := [
	"     #######      ",
	"   ##hhhhbbb##    ",
	"  #hbbbbbbbddd##  ",
	" #bbdddppddbbbh## ",
	"##bd#dd##dd#####b#",
	"#pd#l#dbbd#lllll##",
	"#bd#l#dbbd#llwwl##",
	" #dd#ddddd##lll#b#",
	"  ##ddbbddbb###d# ",
	"    #ddddddd# #p# ",
	"     #######   #  ",
]
const INK := Color("080d20")
const STEEL := Color("546696")
const VIOLET := Color("b284ff")
const PALETTE := {
	"#": INK, "d": Color("242d50"), "b": STEEL, "h": Color("98b4dc"),
	"p": VIOLET, "w": Color("f0fff9")
}
const MINT := Color("83ff86")
const ALERT := Color("ff365b")

var _state := &"idle"
var _clock := 0.0

func pose(state: StringName, facing: float, clock: float) -> void:
	_state = state
	_clock = clock
	scale = Vector2(-2 if facing < 0 else 2, 2)
	queue_redraw()

func _draw() -> void:
	var charging := _state == &"windup"
	var stunned := _state == &"stunned"
	var light := ALERT if charging else MINT
	var drop := roundf(sin(_clock * 4) * 0.6)
	if charging or stunned:
		drop = 4
	elif _state == &"recover":
		drop = 3
	elif _state == &"jump":
		drop = 0
	elif _state == &"crawl":
		drop = roundf(absf(sin(_clock * 15)))

	# Offset the two tripods by half a stride.
	_legs(drop, true)
	var origin := Vector2(-9, -16 + drop)
	for y in SHELL.size():
		for x in SHELL[y].length():
			var key: String = SHELL[y][x]
			if key == " ":
				continue
			var tint: Color = light if key == "l" else PALETTE[key]
			if stunned and key in ["l", "w"]:
				tint = VIOLET if (x + y) % 3 == 0 else INK
			draw_rect(Rect2(origin + Vector2(x, y), Vector2.ONE), tint)
	_legs(drop, false)

	if stunned:
		for i in 3:
			var phase := fmod(_clock * 3 + i / 3.0, 1.0)
			var spark := Vector2(i * 6 - 6, -13 - floorf(phase * 6))
			var color := Color(VIOLET, 1.0 - phase)
			draw_rect(Rect2(spark - Vector2.RIGHT, Vector2(3, 1)), color)
			draw_rect(Rect2(spark - Vector2.DOWN, Vector2(1, 3)), color)
	else:
		var glow := 0.28 + 0.15 * sin(_clock * 34) if charging else 0.12
		draw_circle(origin + Vector2(14, 6), 5, Color(light, glow))
	if charging:
		draw_rect(Rect2(-2, -21, 5, 9), INK)
		draw_rect(Rect2(-1, -20, 3, 4), ALERT)
		draw_rect(Rect2(-1, -15, 3, 2), ALERT)

func _legs(drop: float, far_side: bool) -> void:
	var shade := Color("303659") if far_side else STEEL
	var phase := _clock * 15 + (PI if far_side else 0.0)
	for i in 3:
		var side := i - 1
		var cycle := phase + (PI if side == 0 else 0.0)
		var hip := Vector2(side * 6 - 1, -8 + drop)
		var knee := Vector2(side * 10 - 1, -9 + drop)
		var foot := Vector2(side * 11 + (1 if far_side else -2), -1)
		if _state == &"jump":
			knee = Vector2(side * 9 + 1, -6)
			foot = Vector2(side * 6 - 3, -3)
		elif _state == &"crawl":
			foot.x += roundf(1.5 * cos(cycle))
			foot.y -= roundf(maxf(0, sin(cycle)) * 3)
			knee.y += roundf((foot.y + 1) * 0.5)
		_segment(hip, knee, shade)
		_segment(knee, foot, shade)
		draw_rect(Rect2(knee, Vector2.ONE), shade if far_side else VIOLET)
		draw_rect(Rect2(foot, Vector2(2, 1)), INK)

func _segment(a: Vector2, b: Vector2, tint: Color) -> void:
	var span := (b - a).abs()
	var steps := maxi(1, int(maxf(span.x, span.y)))
	for i in range(steps + 1):
		var p := a.lerp(b, float(i) / steps).round()
		draw_rect(Rect2(p - Vector2.ONE, Vector2(2, 2)), INK)
		draw_rect(Rect2(p, Vector2.ONE), tint)
