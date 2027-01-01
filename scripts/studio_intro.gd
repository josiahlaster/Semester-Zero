extends Control

const PIXEL := preload("res://assets/Fonts/Jersey10-Regular.ttf")
const TITLE := "res://scenes/TitleScreen.tscn"
const CENTER := Vector2(640, 270)
const IMPACT := 0.62
const CYAN := Color("49dfff")
const MINT := Color("72ffbd")
const GOLD := Color("ffc438")

@onready var badge: Sprite2D = $Badge
var elapsed := 0.0

func _ready() -> void:
	badge.modulate.a = 0
	$Swing.play()

func _input(event: InputEvent) -> void:
	if GameManager.is_transitioning:
		return
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	var start: bool = event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START
	if click or start or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		GameManager.transition_to_scene(TITLE)

func _process(delta: float) -> void:
	if GameManager.is_transitioning:
		return
	var before := elapsed
	elapsed += delta
	if before < IMPACT and elapsed >= IMPACT:
		$Strike.play()
	var enter := smoothstep(0.0, IMPACT, elapsed)
	var t := maxf(0.0, elapsed - IMPACT)
	var recoil := sin(t * 19.0) * exp(-t * 9.0)
	badge.modulate.a = smoothstep(0.04, 0.34, elapsed)
	badge.position = CENTER + Vector2(0, -104 * (1.0 - enter) + 12 * recoil)
	badge.rotation = -0.85 * (1.0 - enter) + 0.14 * recoil
	badge.scale = Vector2.ONE * (0.32 - 0.10 * (1.0 - enter) + 0.018 * recoil)
	badge.material.set_shader_parameter("sweep", lerpf(-1.6, 1.6, smoothstep(0.48, 1.25, t)))
	queue_redraw()
	if elapsed >= 2.65:
		GameManager.transition_to_scene(TITLE)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("03050c"))
	var t := elapsed - IMPACT
	var light := smoothstep(0.0, IMPACT, elapsed)
	for i in 55:
		draw_circle(CENTER, 490 - i * 6, Color(0.06, 0.51, 0.82, 0.006 * light))
	if t < 0:
		return
	if t < 0.95:
		_sparks(t / 0.95)
	var reveal := smoothstep(0.0, 0.32, t)
	var studios := smoothstep(0.19, 0.51, t)
	var baseline := 540.0 + roundf(26 * (1.0 - reveal))
	draw_string(PIXEL, Vector2(0, baseline + 4), "PLAY SMITH", HORIZONTAL_ALIGNMENT_CENTER, 1280, 106, Color("09405b", reveal))
	draw_string(PIXEL, Vector2(0, baseline), "PLAY SMITH", HORIZONTAL_ALIGNMENT_CENTER, 1280, 106, Color("f0fbff", reveal))
	draw_string(PIXEL, Vector2(0, 590), "S T U D I O S", HORIZONTAL_ALIGNMENT_CENTER, 1280, 44, Color(MINT, studios))
	for side in [-1, 1]:
		var start := Vector2(640 + side * 130, 578)
		var end := start + Vector2(side * 86 * studios, 0)
		draw_line(start, end, Color(CYAN, studios), 2)
		draw_rect(Rect2(end - Vector2(3, 3), Vector2(6, 6)), Color(MINT, studios))

func _sparks(t: float) -> void:
	draw_arc(CENTER, 164 + 126 * t, 0, TAU, 128, Color(CYAN, 0.6 * pow(1 - t, 4)), 2, true)
	for i in 36:
		var dir := Vector2.from_angle(i * 2.4)
		var speed := 94 + (i * 73) % 210
		var point := CENTER + dir * (153 + speed * t) + Vector2.DOWN * 98 * t * t
		var tint: Color = [GOLD, CYAN, MINT][i % 3]
		draw_line(point.round(), (point - dir * (3 + 16 * (1 - t))).round(), Color(tint, (1 - t) * (1 - t)), 2 + i % 3)
