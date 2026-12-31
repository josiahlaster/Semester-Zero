extends Node2D

# A self-contained title vignette. No combat bodies, input, or game state.
const Drone := preload("res://scripts/tutor_drone.gd")
const FRAMES := preload("res://assets/PlrSet/player_actions.tres")
const FEET := Vector2(1120, 625)
const CYCLE := 2.8
const FIRE := 0.62
const PARRY := 1.34
const RETURN := PARRY + 0.09
const HIT := 1.93
const JUMP_HEIGHT := 118.0
const CYAN := Drone.CYAN
const RED := Drone.CORAL
const VIOLET := Color("c28aff")
const INK := Color("0a0a24")

# Start with a bolt on its way across the courtyard.
var elapsed := 0.88

func _process(delta: float) -> void:
	if is_visible_in_tree():
		elapsed = fmod(elapsed + delta, CYCLE * 2.0)
		queue_redraw()

func _hover(time: float) -> Vector2:
	var phase := TAU * (time - FIRE) / (CYCLE * 2.0)
	return Vector2(710 + 23 * sin(phase * 2), 363 + 46 * cos(phase) + 7 * sin(phase * 4))

func _draw() -> void:
	var t := fmod(elapsed, CYCLE)
	var start := elapsed - t
	var high := elapsed >= CYCLE
	var contact := FEET + Vector2(-166, -107 - (JUMP_HEIGHT if high else 0.0))
	var muzzle := _hover(start + FIRE).move_toward(contact, 51)
	var target := _hover(start + HIT)
	var drone := _hover(elapsed)
	# The cannon kicks back on launch. A reflected pulse knocks the drone farther.
	drone += Vector2(-14, -5) * _kick(t - FIRE, 0.29)
	drone += Vector2(-41, -20) * _kick(t - HIT, 0.64)
	_draw_drone(drone.round(), t)
	_draw_runner(t - PARRY, high)
	if t >= FIRE and t < PARRY:
		_bolt(muzzle, contact, inverse_lerp(FIRE, PARRY, t), RED)
	elif t >= RETURN and t < HIT:
		_bolt(contact, target, inverse_lerp(RETURN, HIT, t), CYAN)
	_sparks(muzzle, t - FIRE, RED, 0.55)
	_sparks(contact, t - PARRY, CYAN, 1.16)
	_sparks(target, t - HIT, CYAN, 1.28)

func _kick(age: float, duration: float) -> float:
	var u := clampf(age / duration, 0, 1)
	return 8.0 * u * pow(1.0 - u, 3)

func _draw_drone(center: Vector2, t: float) -> void:
	var charging := smoothstep(0.04, FIRE, t) if t < FIRE else 0.0
	var stunned := t >= HIT and t < HIT + 0.43
	var glow := CYAN if stunned else VIOLET.lerp(RED, charging)
	var eye := CYAN if stunned else RED
	draw_set_transform(center)
	draw_circle(Vector2.ZERO, 65, Color(glow, 0.12))
	draw_circle(Vector2.ZERO, 55, Color(INK, 0.79))
	var jet := 10 + 3 * (int(elapsed * 18) % 3)
	draw_rect(Rect2(-9, 35, 18, jet + 5), Color(glow, 0.6))
	draw_rect(Rect2(-4, 36, 8, jet), Color.WHITE)
	for y in Drone.PIXELS.size():
		var row: String = Drone.PIXELS[y]
		for x in row.length():
			if row[x] == " ":
				continue
			var color: Color = eye if row[x] == "g" else Drone.COLORS[row[x]]
			if t >= HIT and t < HIT + 0.07:
				color = color.lerp(Color.WHITE, 0.72)
			draw_rect(Rect2(x * 6 - 51, y * 6 - 42, 6, 6), color)
	for i in 2:
		var angle := elapsed * TAU / CYCLE + PI * i
		draw_arc(Vector2.ZERO, 57, angle, angle + 2.68, 32, Color(glow, 0.25), 10)
		draw_arc(Vector2.ZERO, 57, angle, angle + 2.68, 32, glow, 3)
	if charging > 0:
		for i in 8:
			var point := Vector2.from_angle(i * TAU / 8 + charging) * (74 - charging * 62)
			draw_rect(Rect2(point.round(), Vector2(5, 5)), Color(RED, charging))
		draw_circle(Vector2.ZERO, 27 * charging, Color(RED, 0.54))
		draw_circle(Vector2.ZERO, 13 * charging, Color.WHITE)
	draw_set_transform(Vector2.ZERO)

func _draw_runner(age: float, high: bool) -> void:
	# The jump peaks as the tip of slash frame 5 intersects the bolt.
	var lift := maxf(0, 1 - pow(age / 0.44, 2)) if high else 0.0
	var stride := smoothstep(-0.24, 0.0, age) - smoothstep(0.08, 0.38, age)
	var foot := FEET + Vector2(-18 * stride + 7 * _kick(age, 0.27), -JUMP_HEIGHT * lift)
	var shadow := Vector2(48 - 15 * lift, 5)
	draw_rect(Rect2(Vector2(foot.x, FEET.y) - shadow, shadow * 2), Color(INK, 0.62 - 0.34 * lift))
	if high and age >= 0.44 and age < 0.72:
		var dust := (age - 0.44) / 0.28
		for side: int in [-1, 1]:
			for i in 4:
				var x := side * (18 + dust * (25 + i * 10))
				var y := -4 - (9 + 3 * i) * sin(PI * dust)
				draw_rect(Rect2(FEET + Vector2(x, y).round(), Vector2(8, 4)), Color("f1bea5", 0.65 * (1 - dust)))
	var pose := &"idle"
	var frame := 0
	if age >= -0.22 and age < 0.30:
		pose = &"slash"
		frame = 4 if age >= 0.23 else clampi(1 + floori((age + 0.22) / 0.052), 1, 5)
	elif lift > 0:
		pose = &"rise" if age < 0 else &"fall"
		frame = 1 if absf(age) < 0.32 else 0
	var origin := (foot + Vector2.UP * 90).round()
	draw_set_transform(origin, 0, Vector2(-3, 3))
	draw_texture(FRAMES.get_frame_texture(pose, frame), Vector2(-64, -64))
	draw_set_transform(Vector2.ZERO)
	if age < -0.11 or age > 0.21:
		return
	var sweep := smoothstep(-0.11, 0.12, age)
	var tip := lerpf(2.33, 4.25, sweep)
	var pivot := origin + Vector2(-36, -3)
	for i in 12:
		var opacity := (1.0 - i / 12.0) * (1.0 - smoothstep(0.04, 0.21, age))
		var angle := tip - i * 0.108
		if angle < 2.32:
			break
		draw_arc(pivot, 115, angle - 0.11, angle, 4, Color(CYAN, opacity * 0.35), 29 * opacity + 1)
		draw_arc(pivot, 118, angle - 0.11, angle, 4, Color(CYAN, opacity), 12 * opacity + 1)
		draw_arc(pivot, 122, angle - 0.11, angle, 4, Color(Color.WHITE, opacity), 3)

func _bolt(from: Vector2, to: Vector2, progress: float, tint: Color) -> void:
	var head := from.lerp(to, progress)
	var direction := from.direction_to(to)
	for i in range(10, 0, -1):
		var p := head - direction * minf(8 * i, from.distance_to(head))
		var half := 12 - i
		draw_rect(Rect2(p.round() - Vector2.ONE * half, Vector2.ONE * half * 2), Color(tint, half * 0.047))
	draw_circle(head, 25, Color(tint, 0.23))
	draw_circle(head, 16, INK)
	draw_arc(head, 14, 0, TAU, 24, tint, 4)
	draw_rect(Rect2(head - Vector2(9, 2), Vector2(18, 4)), Color.WHITE)
	draw_rect(Rect2(head - Vector2(2, 9), Vector2(4, 18)), Color.WHITE)

func _sparks(point: Vector2, age: float, tint: Color, strength: float) -> void:
	if age < 0 or age >= 0.34:
		return
	var fade := 1.0 - age / 0.34
	var radius := (1.0 - fade * fade) * 74 * strength
	draw_circle(point, 42 * strength * fade, Color(tint, 0.36 * fade))
	draw_arc(point, radius + 3, 0, TAU, 32, Color(tint, fade), 4 * fade)
	for i in 14:
		var ray := Vector2.from_angle(i * TAU / 14 + 0.32)
		var end := point + ray * radius * (0.65 + 0.18 * (i % 4)) + Vector2.DOWN * 210 * age * age
		draw_line(end - ray * 17 * fade, end, Color(tint, fade), 4 * fade)
		draw_rect(Rect2(end.round(), Vector2(4, 4)), Color(Color.WHITE, fade))
	if age < 0.14:
		var arm := (1.0 - age / 0.14) * 49 * strength
		for direction in [Vector2.RIGHT, Vector2.DOWN]:
			draw_line(point - direction * arm, point + direction * arm, tint, 11)
			draw_line(point - direction * arm * 0.8, point + direction * arm * 0.8, Color.WHITE, 5)
