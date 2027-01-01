extends Node2D

signal boss_defeated
signal shutdown_complete

const Burst = preload("res://scripts/impact_burst.gd")
const ARENA := Rect2(0, 0, 1280, 610)
const BEAM_Y := 577.0
const BEAM_WARNING := 0.92
const CHARGE_TIME := 0.85
const AMBER := Color("ffac48")
const RED := Color("ff446a")
const CYAN := Color("61efff")
const LIME := Color("a2ff80")

enum Phase { RISE, LASER, AIM, VOLLEY, RETURN, DIVE, EXPOSED, STUN, QUESTION, DEAD }

@onready var player = $"../Player"
@onready var skin = $Skin
@onready var status: Label = $Display/Status

# The combat HUD reads health as the number of intact shields.
var enemy_name := "CALCULATOR VIRUS"
var max_health := 3
var health := max_health
var shield: int:
	get: return max_health - health + 1
var hits := 0
var question: Dictionary
var phase := Phase.RISE
var elapsed := 0.0
var clock := 0.0
var start := Vector2.ZERO
var end := Vector2.ZERO
var target := Vector2.ZERO
var pulses: Array[Vector2] = []
var reflected := Vector2.ZERO

func _ready() -> void:
	_rise()

func _physics_process(delta: float) -> void:
	if phase == Phase.DEAD or GameManager.is_transitioning or GameManager.equation_popup.visible:
		return
	if player.health <= 0:
		# Cancel every attack during respawn but keep earned hits and shields.
		if phase != Phase.RISE or elapsed > 0:
			_rise()
			queue_redraw()
		return
	clock += delta
	elapsed += delta
	queue_redraw()
	match phase:
		Phase.RISE:
			_move(1.25)
			if elapsed >= 1.25:
				if shield > 1:
					_enter(Phase.LASER, "charge", "Floor laser! Jump as the red lines meet.")
					_pulse_sound(0.68)
				else:
					_aim()
		Phase.LASER:
			if elapsed >= BEAM_WARNING and elapsed - delta < BEAM_WARNING:
				_pulse_sound(1.4)
				if absf(player.position.y - BEAM_Y) <= 31.0:
					player.take_hit(skin.position)
			if elapsed >= BEAM_WARNING + 0.52:
				_aim()
		Phase.AIM:
			if elapsed >= CHARGE_TIME:
				_enter(Phase.VOLLEY, "charge", "Face the pulse and press {attack} to send it back.")
				_pulse_sound(0.86)
				Burst.spawn(self, _muzzle(), AMBER, 1.2)
		Phase.VOLLEY:
			_advance_volley()
		Phase.RETURN:
			reflected = reflected.move_toward(skin.position, 980 * delta)
			if reflected.distance_to(skin.position) < 70:
				_strike()
		Phase.DIVE:
			_move(0.64)
			if elapsed >= 0.64:
				_enter(Phase.EXPOSED, "exposed", "Core exposed! Move close and slash with {attack}.")
		Phase.EXPOSED:
			# Aim at the bottom of the keypad so even a grounded slash connects.
			if player.blade_reaches(skin.position + Vector2.DOWN * 54, 58):
				_strike()
			elif elapsed >= 1.95:
				_rise()
		Phase.STUN:
			if elapsed >= 0.42:
				if hits == shield:
					_enter(Phase.QUESTION, "exposed", "")
					question = GameManager.questions.draw(true)
					GameManager.show_equation_popup(question.eq, question.ans, self)
				else:
					_rise()
		Phase.QUESTION:
			if health == 0:
				_shutdown()
			else:
				_rise()

func _enter(next: Phase, pose: String, hint: String) -> void:
	phase = next
	elapsed = 0.0
	skin.mode = pose
	player.combat_hint = hint

func _rise() -> void:
	# After a lethal quiz miss, let the next hit expose this same shield again.
	if phase == Phase.QUESTION and not question.is_empty():
		hits = shield - 1
		question = {}
	_enter(Phase.RISE, "idle", "Reflect a pulse or dodge and slash when the virus dives.")
	start = skin.position
	end = Vector2(950 if player.position.x < 640 else 330, 302)
	pulses.clear()
	_update_status()

func _move(duration: float) -> void:
	var t := smoothstep(0.0, duration, elapsed)
	skin.position = start.lerp(end, t).round()

func _aim() -> void:
	_enter(Phase.AIM, "charge", "Target locked! Dodge or reflect with {attack}.")
	# Lock all paths during the warning. Even the central shot can be dodged.
	target = player.position
	_pulse_sound(0.72)
	for i in range(1 - shield, shield):
		pulses.append(_muzzle().direction_to(target).rotated(i * 0.20))

func _muzzle() -> Vector2:
	return skin.position + Vector2.DOWN * 42

func _advance_volley() -> void:
	for i in range(pulses.size() - 1, -1, -1):
		var point := _bolt_position(pulses[i])
		if player.blade_reaches(point, 14):
			reflected = point
			pulses.clear()
			_enter(Phase.RETURN, "exposed", "Pulse reflected!")
			_pulse_sound(1.6)
			Burst.spawn(self, point, CYAN)
			return
		var distance: Vector2 = (point - player.position).abs()
		if distance.x < 25 and distance.y < 34:
			player.take_hit(point)
			pulses.remove_at(i)
		elif not ARENA.has_point(point):
			pulses.remove_at(i)
	if pulses.is_empty() or elapsed >= 2.9:
		pulses.clear()
		start = skin.position
		var side := 1 if player.position.x < 640 else -1
		end = Vector2(player.position.x + side * 100, 484)
		end.x = clampf(end.x, 148, 1132)
		_enter(Phase.DIVE, "exposed", "The virus is diving. Slash its keypad when it turns blue.")
		$Swoop.play()

func _bolt_position(direction: Vector2) -> Vector2:
	return _muzzle() + direction * (72.0 + elapsed * (315.0 + 65.0 * shield))

func _strike() -> void:
	hits += 1
	_enter(Phase.STUN, "exposed", "Shield exposed!" if hits == shield else "Hit! Keep going.")
	Burst.spawn(self, skin.position, CYAN, 2.6)
	$Impact.play()
	_update_status()

func _update_status() -> void:
	status.modulate = CYAN if hits == shield else Color.WHITE
	status.text = "SERVER CORE   /   SHIELD %d OF %d\n" % [shield, max_health]
	status.text += "Solve for x" if hits == shield else "Hits   %d / %d" % [hits, shield]

func puzzle_title() -> String:
	return "[color=#99ff92]CALCULATOR VIRUS   /   SHIELD %d OF %d[/color]\nSolve for x to break the shield." % [shield, max_health]

func submit_answer(answer: float) -> void:
	if phase != Phase.QUESTION or question.is_empty() or absf(answer - question.ans) >= 0.01:
		return
	question = {}
	health -= 1
	hits = 0
	status.text = "SHIELD BROKEN" if health > 0 else "ALL SHIELDS DOWN"
	if health == 0:
		boss_defeated.emit()

func _shutdown() -> void:
	_enter(Phase.DEAD, "dead", "")
	remove_from_group("active_enemy")
	status.text = "VIRUS DEFEATED\n+5 POINTS"
	status.modulate = LIME
	queue_redraw()
	for offset in [Vector2(-84, -48), Vector2(76, 44), Vector2(10, -22), Vector2.ZERO]:
		Burst.spawn(self, skin.position + offset, LIME, 2.8)
		$Impact.pitch_scale -= 0.12
		$Impact.play()
		await get_tree().create_timer(0.18).timeout
	Burst.spawn(self, skin.position, CYAN, 4.2)
	var fade := create_tween()
	fade.tween_property(skin, "modulate:a", 0.0, 0.42)
	fade.tween_interval(0.5)
	await fade.finished
	shutdown_complete.emit()

func _pulse_sound(pitch: float) -> void:
	$Pulse.pitch_scale = pitch
	$Pulse.play()

func _draw() -> void:
	if health == 0 or phase == Phase.DEAD:
		return
	var center: Vector2 = skin.position
	var tint := CYAN if phase in [Phase.DIVE, Phase.EXPOSED, Phase.STUN, Phase.QUESTION, Phase.RETURN] else LIME
	for i in range(hits, shield):
		var angle := clock * 0.85 + i * TAU / shield
		draw_arc(center, 124, angle, angle + TAU / shield - 0.16, 56, Color(tint, 0.18), 9)
		draw_arc(center, 124, angle, angle + TAU / shield - 0.16, 56, tint, 2)
	match phase:
		Phase.LASER:
			_draw_laser()
		Phase.AIM:
			for direction in pulses:
				draw_dashed_line(_muzzle(), _muzzle() + direction * 1400, Color(AMBER, 0.7), 2.0, 8.0)
			draw_arc(target, 12 + (CHARGE_TIME - elapsed) * 32, 0, TAU, 18, AMBER, 3)
			_draw_bolt(_muzzle(), Vector2.ZERO, AMBER)
		Phase.VOLLEY:
			for direction in pulses:
				_draw_bolt(_bolt_position(direction), direction, AMBER)
		Phase.RETURN:
			_draw_bolt(reflected, reflected.direction_to(center), CYAN)
		Phase.EXPOSED:
			draw_arc(center + Vector2.DOWN * 54, 51 + sin(clock * 14) * 5, 0, TAU, 20, CYAN, 3)

func _draw_laser() -> void:
	if elapsed < BEAM_WARNING:
		var gap := 46.0 * (1.0 - elapsed / BEAM_WARNING)
		for side in [-1, 1]:
			var y: float = BEAM_Y + side * gap
			draw_dashed_line(Vector2(0, y), Vector2(1280, y), RED, 3.0, 14.0)
		draw_rect(Rect2(0, BEAM_Y - 6, 1280, 12), Color(RED, 0.42))
	elif elapsed < BEAM_WARNING + 0.17:
		draw_rect(Rect2(0, BEAM_Y - 23, 1280, 46), Color(RED, 0.38))
		draw_rect(Rect2(0, BEAM_Y - 9, 1280, 18), RED)
		draw_rect(Rect2(0, BEAM_Y - 3, 1280, 6), Color.WHITE)

func _draw_bolt(point: Vector2, direction: Vector2, tint: Color) -> void:
	for i in range(1, 5):
		draw_circle(point - direction * 8 * i, 12 - i * 2, Color(tint, 0.55 - i * 0.1))
	draw_circle(point, 21, Color(tint, 0.28))
	draw_circle(point, 14, Color("210d32"))
	draw_arc(point, 13, 0, TAU, 12, tint, 3.0)
	draw_rect(Rect2(point - Vector2(7, 2), Vector2(14, 4)), Color.WHITE)
	draw_rect(Rect2(point - Vector2(2, 7), Vector2(4, 14)), Color.WHITE)
