extends Node2D

signal defeated

const Burst = preload("res://scripts/impact_burst.gd")
const WARNING := Color("ff526f")
const MINT := Color("83ff86")
const REACH := 390.0
const MAX_JUMP := 255.0

@export var arena_left := 32.0
@export var arena_right := 1200.0
@export_range(1, 6) var max_health := 3
@onready var player = $"../Player"
@onready var floor_y := position.y
@onready var health := max_health
var enemy_name := "ROOT CRAWLER"

var state := &"idle"
var elapsed := 0.0
var clock := 0.0
var facing := -1.0
var launch_x := 0.0
var land_x := 0.0
var jump_height := 0.0
var hit_player := false
var question: Dictionary

func _ready() -> void:
	$Skin.pose(state, facing, clock)

func _physics_process(delta: float) -> void:
	if state == &"dead" or GameManager.is_transitioning or GameManager.equation_popup.visible:
		return
	clock += delta
	elapsed += delta
	var gap: float = player.position.x - position.x
	if state == &"idle":
		if player.health > 0 and absf(gap) <= REACH:
			add_to_group("active_enemy")
			_enter(&"crawl")
	elif state == &"question":
		# The popup has closed after a correct answer.
		if health <= 0:
			_defeat()
			return
		_enter(&"crawl")
	elif state == &"stunned":
		position.y = move_toward(position.y, floor_y, 900 * delta)
		if elapsed >= 0.32:
			question = GameManager.questions.draw(true)
			_enter(&"question")
			GameManager.show_equation_popup(question.eq, question.ans, self)
	elif state == &"jump":
		_pounce()
	elif player.health == 0 or absf(gap) > REACH + 90:
		remove_from_group("active_enemy")
		_enter(&"idle")
	elif state == &"crawl":
		if absf(gap) > 1:
			facing = signf(gap)
		var speed := 120.0 + 25.0 * (max_health - health)
		var destination := clampf(player.position.x - facing * 76, arena_left, arena_right)
		position.x = move_toward(position.x, destination, speed * delta)
		if elapsed >= 0.5 and absf(gap) <= MAX_JUMP:
			launch_x = position.x
			land_x = clampf(player.position.x, arena_left, arena_right)
			# Reach the graph display as well as the two lower benches.
			jump_height = clampf(floor_y - player.position.y + 46.0, 90, 260)
			_enter(&"windup")
			$Warning.play()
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

	$Skin.pose(&"stunned" if state == &"question" else state, facing, clock)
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
	position.x = lerpf(launch_x, land_x, t)
	position.y = floor_y - 4.0 * jump_height * t * (1.0 - t)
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
	return "[color=#98ffad]ROOT CRAWLER[/color]\nSolve for x to damage the core."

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
	# World-space landing marker stays on the floor throughout the leap.
	var ground := floor_y - position.y
	draw_rect(Rect2(-20, ground - 2, 40, 4), Color("090b2288"))
	if state not in [&"windup", &"jump"]:
		return
	var x := land_x - position.x
	var center := Vector2(x, ground - 3)
	draw_rect(Rect2(center - Vector2(33, 2), Vector2(66, 5)), WARNING)
	for side in [-1, 1]:
		var edge := center + Vector2(side * 33, 0)
		draw_line(edge, edge + Vector2(0, -10), WARNING, 3)
		var arrow := center + Vector2(side * (12 + 4 * sin(clock * 17)), -10)
		draw_line(arrow, arrow + Vector2(side * 6, -5), Color.WHITE, 2)
		draw_line(arrow, arrow + Vector2(side * 6, 5), Color.WHITE, 2)
