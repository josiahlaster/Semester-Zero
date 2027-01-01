extends Node2D

signal defeated

const Burst = preload("res://scripts/impact_burst.gd")
const WARNING := Color("ff526f")
const MINT := Color("83ff86")
const REACH := 390.0
const DISENGAGE_DISTANCE := REACH + 90.0
const MAX_JUMP := 255.0
const PATROL_RADIUS := 64.0
const PATROL_SPEED := 54.0
const EDGE_MARGIN := 14.0
# 64 units for the widest leg pose plus 136 clear units between enemies.
const SPACING := 200.0

@export var arena_left := 32.0
@export var arena_right := 1200.0
@export_range(1, 6) var max_health := 3
@onready var player = $"../Player"
@onready var patrol_center := position.x
@onready var health := max_health
var surfaces: Array[Rect2]
var enemy_name := "ROOT CRAWLER"
var left_neighbor
var right_neighbor
var flank_x := INF

var state := &"idle"
var elapsed := 0.0
var clock := 0.0
var facing := -1.0
var fall_speed := 0.0
var launch := Vector2.ZERO
var landing := Vector2.ZERO
var jump_height := 0.0
var hit_player := false
var question: Dictionary

func _ready() -> void:
	$Skin.pose(state, facing, clock)

func set_engaged(active: bool) -> void:
	if active:
		add_to_group("active_enemy")
		_enter(&"crawl")
	else:
		remove_from_group("active_enemy")
		patrol_center = position.x
		_enter(&"idle")

func can_switch_attacker() -> bool:
	if state in [&"windup", &"recover"]:
		return player.health <= 0 or absf(player.position.x - position.x) > DISENGAGE_DISTANCE
	return state == &"crawl"

func _safe_x(desired: float) -> float:
	# A marked leap reserves its path until it lands or the player interrupts it.
	var left := arena_left
	var right := arena_right
	if left_neighbor:
		left = left_neighbor.position.x + SPACING
		if left_neighbor.state in [&"windup", &"jump"]:
			left = maxf(left, left_neighbor.landing.x + SPACING)
	if right_neighbor:
		right = right_neighbor.position.x - SPACING
		if right_neighbor.state in [&"windup", &"jump"]:
			right = minf(right, right_neighbor.landing.x - SPACING)
	return clampf(desired, left, right)

func _surface_below(feet: Vector2, half_width := 0.0) -> Rect2:
	var ground := surfaces[0]
	for ledge in surfaces:
		if feet.x + half_width < ledge.position.x or feet.x - half_width > ledge.end.x:
			continue
		if feet.y <= ledge.position.y and ledge.position.y < ground.position.y:
			ground = ledge
	return ground

func landing_target() -> Vector2:
	# A player standing with just one foot on the edge is still on that ledge.
	var feet: Vector2 = player.position + Vector2.DOWN * (player.body_half_size.y - 1.0)
	var surface := _surface_below(feet, player.body_half_size.x)
	var x := _on_surface(feet.x, surface)
	return Vector2(clampf(x, arena_left, arena_right), surface.position.y)

func _on_surface(x: float, surface: Rect2) -> float:
	return clampf(x, surface.position.x + EDGE_MARGIN, surface.end.x - EDGE_MARGIN)

func _settle(delta: float) -> bool:
	# Walking off an edge or getting parried cancels any planned landing.
	var y := _surface_below(position).position.y
	fall_speed += 1800.0 * delta
	position.y = minf(position.y + fall_speed * delta, y)
	if position.y < y:
		return false
	fall_speed = 0.0
	return true

func _patrol(delta: float) -> bool:
	var previous := position.x
	var surface := _surface_below(position)
	var left := patrol_center - PATROL_RADIUS
	var right := patrol_center + PATROL_RADIUS
	if is_finite(flank_x):
		# Clear the marked jump, then pace a shorter route on that flank.
		left = flank_x if flank_x > player.position.x else flank_x - PATROL_RADIUS
		right = left + PATROL_RADIUS
		patrol_center = position.x
	# Only walk off a ledge when the whole route is beyond its edge.
	if left <= surface.end.x and right >= surface.position.x:
		left = _on_surface(left, surface)
		right = _on_surface(right, surface)
	left = _safe_x(left)
	right = _safe_x(right)
	var target := clampf(position.x, left, right)
	var speed := 120.0
	# Hold position instead of rapidly turning around in a narrow gap.
	if target == position.x and right - left >= 18.0:
		target = right if facing > 0 else left
		if is_equal_approx(target, position.x):
			target = left if facing > 0 else right
		speed = PATROL_SPEED
	position.x = move_toward(position.x, target, speed * delta)
	if position.x != previous:
		facing = signf(position.x - previous)
	_settle(delta)
	return previous != position.x

func _physics_process(delta: float) -> void:
	if state == &"dead" or GameManager.is_transitioning or GameManager.equation_popup.visible:
		return
	clock += delta
	elapsed += delta
	var gap: float = player.position.x - position.x
	var moving := false
	if state == &"idle":
		moving = _patrol(delta)
	elif state == &"question":
		# Losing the last heart closes the question without damaging the core.
		if health <= 0:
			_defeat()
			return
		_enter(&"crawl")
	elif state == &"stunned":
		if _settle(delta) and elapsed >= 0.32:
			question = GameManager.questions.draw(true)
			_enter(&"question")
			GameManager.show_equation_popup(question.eq, question.ans, self)
	elif state == &"jump":
		_pounce()
	elif state == &"crawl":
		if absf(gap) > 1:
			facing = signf(gap)
		var speed := 120.0 + 25.0 * (max_health - health)
		var destination: float = player.position.x - facing * 76
		# Jump from the lip instead of walking off it while preparing to strike.
		if absf(gap) <= MAX_JUMP and fall_speed == 0.0:
			destination = _on_surface(destination, _surface_below(position))
		position.x = move_toward(position.x, _safe_x(destination), speed * delta)
		if _settle(delta) and elapsed >= 0.5 and absf(gap) <= MAX_JUMP:
			var target := landing_target()
			if is_equal_approx(_safe_x(target.x), target.x):
				launch = position
				landing = target
				jump_height = 90.0 + absf(launch.y - landing.y) * 0.25
				_enter(&"windup")
	elif state == &"windup":
		if elapsed >= (0.65 if health > 1 else 0.48):
			hit_player = false
			_enter(&"jump")
			$Leap.play()
	elif state == &"recover":
		if _blade_hit():
			_stun()
		elif elapsed >= 1.0:
			_enter(&"crawl")

	var pose := &"crawl" if moving else state
	if fall_speed > 0.0 and state in [&"idle", &"crawl"]:
		pose = &"jump"
	$Skin.pose(&"stunned" if pose == &"question" else pose, facing, clock)
	queue_redraw()

func _enter(next: StringName) -> void:
	state = next
	elapsed = 0.0
	match state:
		&"idle", &"dead":
			player.combat_hint = ""
		&"crawl":
			player.combat_hint = "Slash the crawler in midair or just after it lands."
		&"windup", &"jump":
			player.combat_hint = "Dodge the red marker or slash the crawler as it jumps."
		&"recover":
			player.combat_hint = "Now! Slash the exposed core."
		&"stunned":
			player.combat_hint = "Core exposed! Solve the equation to damage it."

func _pounce() -> void:
	# Lock the landing point at windup so a well-timed dodge always works.
	var t := minf(elapsed / 0.68, 1.0)
	position = launch.lerp(landing, t)
	position.y -= 4.0 * jump_height * t * (1.0 - t)
	if _blade_hit():
		_stun()
		return
	var offset: Vector2 = player.position - (position + Vector2.UP * 16)
	if not hit_player and absf(offset.x) < 33 and absf(offset.y) < 36:
		player.take_hit(global_position)
		hit_player = true
	if t >= 1.0:
		Burst.spawn(get_parent(), global_position, WARNING, 0.68)
		$Impact.play()
		_enter(&"recover")

func _blade_hit() -> bool:
	return player.health > 0 and player.blade_reaches(global_position + Vector2.UP * 16, 22)

func _stun() -> void:
	_enter(&"stunned")
	$Impact.play()
	Burst.spawn(get_parent(), global_position + Vector2.UP * 16, MINT, 1.2)

func puzzle_title() -> String:
	return "[color=#98ffad]%s[/color]\nSolve for x to damage the core." % enemy_name

func submit_answer(answer: float) -> void:
	if state == &"question" and absf(answer - question.ans) < 0.01:
		health -= 1

func _defeat() -> void:
	_enter(&"dead")
	GameManager.record_defeat()
	remove_from_group("active_enemy")
	hide()
	Burst.spawn(get_parent(), global_position + Vector2.UP * 16, MINT, 2.0)
	$Impact.pitch_scale = 0.8
	$Impact.play()
	defeated.emit()
	await $Impact.finished
	queue_free()

func _draw() -> void:
	if surfaces.is_empty():
		return
	var ground := _surface_below(position).position.y - position.y
	draw_rect(Rect2(-20, ground - 2, 40, 4), Color("090b2288"))
	if state not in [&"windup", &"jump"]:
		return
	# The warning stays on the chosen platform even when the player dodges.
	var center := landing - position + Vector2.UP * 3
	draw_rect(Rect2(center - Vector2(33, 2), Vector2(66, 5)), WARNING)
	for side in [-1, 1]:
		var edge := center + Vector2(side * 33, 0)
		draw_line(edge, edge + Vector2(0, -10), WARNING, 3)
		var arrow := center + Vector2(side * (12 + 4 * sin(clock * 17)), -10)
		draw_line(arrow, arrow + Vector2(side * 6, -5), Color.WHITE, 2)
		draw_line(arrow, arrow + Vector2(side * 6, 5), Color.WHITE, 2)
