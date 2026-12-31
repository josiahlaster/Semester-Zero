extends StaticBody2D

const ROUNDS := [["3x - 7 = 14", 7.0], ["x / 4 + 3 = 8", 20.0]]
const ADVANCED_ROUNDS := [["4x + 9 = 33", 6.0], ["x / 3 - 5 = 2", 21.0]]
const ARC_ROUNDS := [["5x - 8 = 27", 7.0], ["x / 6 + 4 = 2", -12.0]]
const PIXELS := [
	"      ppppp      ",
	"    ppbbbbbpp    ",
	"   pbhhhhhhhbp   ",
	"  pbhbbbbbbbbbp  ",
	"  bbdodddddodbb  ",
	" hbdkkkkkkkkkdbh ",
	"pbddkkgggggkkddbp",
	"pbddkgggwgggkddbp",
	" dbdkkgggggkkdbd ",
	" pdbdkkkkkkkdbdp ",
	" p dbbbbbbbbbd p ",
	"    dddhhhddd    ",
	"      pgggp      ",
	"       ppp       "
]
const COLORS := {"p": Color("bb72ff"), "b": Color("475886"), "h": Color("9ccff8"),
	"d": Color("242943"), "k": Color("080d20"), "o": Color("81b4de"),
	"g": Color("72ffab"), "w": Color.WHITE}

const Burst = preload("res://scripts/impact_burst.gd")
const CYAN := Color("64f6ff")
const CORAL := Color("ff526f")
const AMBER := Color("ffbe55")
const WARNING := 0.55
const ARC_SHOT_GAP := 0.25
const ARC_INTERVAL := 1.2
const ARC_FAST_INTERVAL := 1.0
const WAKE_DISTANCE := 270.0
const CORE_RADIUS := 27.0
const BOLT_RADIUS := 9.0

enum Mode { PATROL, HOLD, HUNT, STUN, QUESTION, OFFLINE }
enum Model { TUTOR, ADVANCED, ARC }

class Pulse:
	var position: Vector2
	var velocity: Vector2
	var gravity: Vector2
	var delay: float
	var reflected := false

	func _init(origin: Vector2, speed: Vector2, acceleration: Vector2 = Vector2.ZERO, wait: float = 0.0) -> void:
		position = origin
		velocity = speed
		gravity = acceleration
		delay = wait

@export var model := Model.TUTOR
var stage := 0
var max_health: int:
	get:
		return rounds().size()
var health: int:
	get:
		return max_health - stage
var clock := 0.0
var mode := Mode.PATROL
var core := Vector2(-17, 218)
var fire_left := 1.0
var aim := Vector2.ZERO
var stun_left := 0.0
var pulses: Array[Pulse] = []
@onready var player = $"../Player"
@onready var tag: Label = $Tag
@onready var enemy_name := "ARC DRONE" if model == Model.ARC else "TUTOR DRONE"

func _ready() -> void:
	tag.text = enemy_name
	if model == Model.ARC:
		tag.modulate = AMBER

func _physics_process(delta: float) -> void:
	if mode == Mode.OFFLINE or GameManager.equation_popup.visible:
		return
	clock += delta
	queue_redraw()
	var target := to_local(player.global_position)
	match mode:
		Mode.QUESTION:
			# Resume the fight only once the answer feedback is off screen.
			if stage == rounds().size():
				_defeat()
				return
			mode = Mode.HUNT
			core.y -= 75
			fire_left = 0.9 if model == Model.ARC else 1.1
			Burst.spawn(get_parent(), to_global(core), CYAN, 1.5)
		Mode.STUN:
			stun_left -= delta
			if stun_left <= 0:
				mode = Mode.QUESTION
				var round_data: Array = rounds()[stage]
				GameManager.show_equation_popup(round_data[0], round_data[1], self)
			return
		Mode.PATROL, Mode.HOLD:
			if mode == Mode.PATROL:
				core.y = 218 + roundf(9 * sin(clock * 3))
			if target.x >= -WAKE_DISTANCE and player.health > 0:
				mode = Mode.HUNT
				add_to_group("active_enemy")
				fire_left = 1.0 if model == Model.ARC else 1.25
				if model == Model.ARC:
					player.combat_hint = "Two shots per arc. Reflect either pulse or slash the drone."
				else:
					player.combat_hint = "Slash the drone or send its pulse back to expose a shield."
		Mode.HUNT:
			if player.health == 0 or target.x < -WAKE_DISTANCE - 45:
				mode = Mode.PATROL if player.health == 0 else Mode.HOLD
				remove_from_group("active_enemy")
				player.combat_hint = ""
				pulses.clear()
			else:
				_fight(delta, target)
	tag.position = core + Vector2(-110, -73)

func _fight(delta: float, target: Vector2) -> void:
	if player.blade_reaches(to_global(core), CORE_RADIUS):
		_expose()
		return

	# Straight shots still finish before the next cooldown. Arc volleys use a fixed cadence.
	var waiting := model != Model.ARC and not pulses.is_empty()
	for i in range(pulses.size() - 1, -1, -1):
		if _advance_pulse(pulses[i], delta, target):
			pulses.remove_at(i)
		if mode != Mode.HUNT:
			return
	if waiting or player.health == 0:
		return

	# Keep the muzzle in place until the trailing shot leaves.
	if not pulses.is_empty() and pulses.back().delay > 0:
		fire_left -= delta
		return
	if fire_left > WARNING:
		var altitude := clampf(target.y - 48 + 12 * sin(clock * 4), -200, 245)
		core.y = move_toward(core.y, altitude, 150 * delta)
		aim = target

	fire_left -= delta
	if fire_left <= 0:
		_fire()

func _fire() -> void:
	if model == Model.ARC:
		# Both shots use the same launch point, velocity and gravity, even if the player moves.
		var flight := 0.9 if stage == 0 else 0.7
		var gravity := Vector2.DOWN * (8.0 * _arc_height() / (flight * flight))
		var velocity := (aim - core) / flight - 0.5 * gravity * flight
		pulses.append(Pulse.new(core, velocity, gravity))
		pulses.append(Pulse.new(core, velocity, gravity, ARC_SHOT_GAP))
		fire_left = ARC_INTERVAL if stage == 0 else ARC_FAST_INTERVAL
		_muzzle_flash(core)
	else:
		var direction := core.direction_to(aim)
		if direction == Vector2.ZERO:
			direction = Vector2.LEFT
		var origin := core + direction * 26
		var speed := 180 + 45 * stage + (35 if model == Model.ADVANCED else 0)
		pulses.append(Pulse.new(origin, direction * speed))
		fire_left = 0.95 if stage == 0 and model == Model.TUTOR else 0.75
		_muzzle_flash(origin)

func _muzzle_flash(origin: Vector2) -> void:
	$Pulse.pitch_scale = 1.0
	$Pulse.play()
	Burst.spawn(get_parent(), to_global(origin), CORAL, 0.6)

# Return true only when this individual pulse should be removed.
func _advance_pulse(pulse: Pulse, delta: float, target: Vector2) -> bool:
	if pulse.delay > 0:
		pulse.delay -= delta
		if pulse.delay > 0:
			return false
		_muzzle_flash(pulse.position)
		delta = -pulse.delay

	if pulse.reflected:
		pulse.position = pulse.position.move_toward(core, 520 * delta)
		if pulse.position.distance_to(core) < CORE_RADIUS:
			_expose(true)
		return false

	pulse.position += pulse.velocity * delta + 0.5 * pulse.gravity * delta * delta
	pulse.velocity += pulse.gravity * delta
	if player.blade_reaches(to_global(pulse.position), BOLT_RADIUS):
		pulse.reflected = true
		$Pulse.pitch_scale = 1.55
		$Pulse.play()
		Burst.spawn(get_parent(), to_global(pulse.position), CYAN)
		player.combat_hint = "Reflected!"
		return false
	if absf(pulse.position.x - target.x) < 21 and absf(pulse.position.y - target.y) < 30:
		player.take_hit(to_global(core))
		return true
	return pulse.position.distance_to(core) > 400 or pulse.position.y > 315

func _arc_height() -> float:
	return clampf(absf(aim.x - core.x) * 0.35, 45.0, 90.0)

func _expose(reflected: bool = false) -> void:
	mode = Mode.STUN
	$Impact.pitch_scale = 1.25
	$Impact.play()
	stun_left = 0.38
	player.combat_hint = "Pulse reflected! Shield exposed." if reflected else "Direct hit! Shield exposed."
	pulses.clear()
	Burst.spawn(get_parent(), to_global(core), CYAN, 1.65)

func rounds() -> Array:
	if model == Model.ARC:
		return ARC_ROUNDS
	return ADVANCED_ROUNDS if model == Model.ADVANCED else ROUNDS

func puzzle_title() -> String:
	return "[color=#ff8ccc]%s   /   SHIELD %d OF %d[/color]\nSolve for x to break the shield." % [enemy_name, stage + 1, max_health]

func submit_answer(answer: float) -> void:
	if mode != Mode.QUESTION or stage >= rounds().size():
		return
	if absf(answer - rounds()[stage][1]) < 0.01:
		stage += 1
		player.combat_hint = "One shield left. Strike again or reflect another pulse."

func _defeat() -> void:
	mode = Mode.OFFLINE
	GameManager.record_defeat()
	remove_from_group("active_enemy")
	$Impact.pitch_scale = 0.85
	$Impact.play()
	player.combat_hint = ""
	$CollisionShape2D.set_deferred("disabled", true)
	tag.text = "DRONE OFFLINE"
	tag.modulate = Color("7cffba")
	Burst.spawn(get_parent(), to_global(core), Color("ce82ff"), 2.4)
	Burst.spawn(get_parent(), to_global(core), CYAN, 1.4)
	var fade := create_tween()
	fade.tween_interval(0.65)
	fade.tween_property(self, "modulate:a", 0.0, 0.4)
	fade.tween_callback(queue_free)

func _draw() -> void:
	if mode == Mode.OFFLINE:
		return
	var glow := AMBER if model == Model.ARC else Color("cf70ff")
	if mode == Mode.STUN:
		glow = CYAN
	draw_line(Vector2(0, -300), Vector2(0, 300), glow, 2)
	for i in 12:
		draw_rect(Rect2(-4, -300 + i * 50, 8, 48), Color(glow, 0.32))
		draw_rect(Rect2(-4, -300 + fmod(clock * 90 + i * 50, 598), 8, 2), glow)
	if mode == Mode.HUNT:
		for pulse in pulses:
			if pulse.delay <= 0:
				_draw_bolt(pulse)
		if fire_left <= WARNING:
			if model == Model.ARC:
				for i in range(1, 20):
					var t := i / 20.0
					var lift := 4.0 * _arc_height() * t * (1.0 - t)
					draw_circle(core.lerp(aim, t) + Vector2.UP * lift, 1.7, AMBER)
			else:
				draw_dashed_line(core, aim, Color(CORAL, 0.85), 1.5, 6)
			draw_arc(aim, 10 + fire_left * 24, 0, TAU, 20, CORAL, 2)
			glow = CORAL

	draw_set_transform(core.round())
	for y in PIXELS.size():
		for x in PIXELS[y].length():
			var key: String = PIXELS[y][x]
			if key != " ":
				var tint: Color = COLORS[key]
				if model == Model.ARC and key in ["p", "h"]:
					tint = AMBER if key == "p" else Color("fff2a6")
				if key == "g" and mode not in [Mode.PATROL, Mode.HOLD]:
					tint = CYAN if mode == Mode.STUN else CORAL
				draw_rect(Rect2(x * 4 - 34, y * 4 - 28, 4, 4), tint)
	for i in range(rounds().size() - stage):
		var angle := clock * 2 + i * PI
		draw_arc(Vector2.ZERO, 41, angle, angle + 2.8, 24, glow, 3)

func _draw_bolt(pulse: Pulse) -> void:
	var bolt := pulse.position
	var tint := CYAN if pulse.reflected else CORAL
	var direction := bolt.direction_to(core) if pulse.reflected else pulse.velocity.normalized()
	for i in range(1, 5):
		draw_circle(bolt - direction * i * 5, 7 - i, Color(tint, 0.55 - i * 0.1))
	draw_circle(bolt, 15, Color(tint, 0.22))
	draw_circle(bolt, BOLT_RADIUS, Color("190e30"))
	draw_arc(bolt, BOLT_RADIUS, 0, TAU, 16, tint, 2)
	draw_set_transform(bolt.round(), PI / 4 if stage > 0 else 0.0)
	draw_rect(Rect2(-5, -1, 10, 2), Color.WHITE)
	draw_rect(Rect2(-1, -5, 2, 10), Color.WHITE)
	draw_set_transform(Vector2.ZERO)
