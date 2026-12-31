extends "res://scripts/menu_base.gd"

const Virus = preload("res://scripts/virus_sprite.gd")
const SHOTS := [
	{
		"art": CAMPUS, "speaker": "RUNNER",
		"line": "I went back for my MATH 1100 notebook.\nThen the doors locked and every screen lit up.",
	},
	{
		"art": preload("res://assets/BackGrounds/server_core.png"), "speaker": "CALCULATOR VIRUS",
		"line": "Welcome to Semester Zero. I just erased every grade on campus.\nAt midnight, I delete the backup too.",
	},
	{
		"art": preload("res://assets/BackGrounds/bg1.png"), "speaker": "RUNNER",
		"line": "Three classrooms between me and the server room.\nIf I can break those shields, I can get our grades back.",
	},
]
var shot := 0
var elapsed := 0.0
var hero: AnimatedSprite2D
var virus := Virus.new()
var speaker: Label
var dialogue: Label
var next: Button
var skip: Button
var progress: Label
var cue := AudioStreamPlayer.new()

func _ready() -> void:
	hero = _hero(self, Vector2(40, 470), 3)
	add_child(virus)
	virus.scale = Vector2.ONE * 1.6
	add_child(cue)
	cue.stream = preload("res://assets/Combat/pulse.wav")
	cue.volume_db = -12.0
	cue.pitch_scale = 0.68
	var frame := _panel(self, Rect2(48, 493, 1184, 191), Color("626da1"))
	speaker = _text(frame, "", Rect2(35, 12, 880, 43), 37)
	dialogue = _text(frame, "", Rect2(35, 65, 940, 90), 32)
	progress = _text(frame, "", Rect2(960, 21, 188, 42), 28, LILAC, HORIZONTAL_ALIGNMENT_CENTER)
	next = _button(frame, "NEXT", Rect2(960, 86, 188, 60), _advance, 34)
	skip = _button(self, "", Rect2(1032, 24, 200, 47), GameManager.start_run, 28)
	Controls.device_changed.connect(_refresh_skip)
	_refresh_skip()
	_show_shot(0)

func _refresh_skip() -> void:
	skip.text = "SKIP   [%s]" % Controls.label("cancel").to_upper()

func _show_shot(index: int) -> void:
	shot = index
	elapsed = 0.0
	var data: Dictionary = SHOTS[shot]
	backdrop = data.art
	stars = shot == 0
	speaker.text = data.speaker
	speaker.add_theme_color_override("font_color", MINT if shot == 1 else BLUE)
	dialogue.text = data.line
	dialogue.visible_characters = 0
	progress.text = "0%d  /  03" % (shot + 1)
	next.text = "START" if shot == 2 else "NEXT"
	next.grab_focus()
	virus.visible = shot == 1
	hero.visible = shot != 1
	virus.position = Vector2(640, 255)
	if shot == 1:
		cue.play()
	else:
		hero.position = Vector2(45, 380) if shot == 0 else Vector2(220, 380)
		hero.play("run")

func _advance() -> void:
	if shot == SHOTS.size() - 1:
		GameManager.start_run()
	else:
		_show_shot(shot + 1)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not GameManager.is_transitioning:
		Controls.track_input(event)
		get_viewport().set_input_as_handled()
		GameManager.start_run()

func _process(delta: float) -> void:
	super(delta)
	if GameManager.is_transitioning:
		return
	elapsed += delta
	dialogue.visible_characters = mini(dialogue.text.length(), int(elapsed * 55))
	if shot == 1:
		virus.position.y = roundf(255 + 12 * sin(elapsed * 2.6))
		virus.mode = "charge" if elapsed > 3.7 else "idle"
	else:
		var stop := 796.0 if shot == 0 else 544.0
		hero.position.x = move_toward(hero.position.x, stop, 244 * delta)
		if hero.position.x == stop:
			hero.play("idle")
	if elapsed >= 6.0:
		_advance()

func _draw() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), NAVY)
	var top := [-143, -80, -62]
	draw_set_transform(Vector2(0, top[shot]))
	super()
	draw_set_transform(Vector2.ZERO)
	if shot == 1:
		for i in 18:
			var p := Vector2((i * 211 + 42) % 1280, fmod(elapsed * 78 + i * 91, 490))
			draw_string(PIXEL, p, "0", HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color(MINT, 0.34))
		if elapsed < 0.28:
			for i in 11:
				draw_rect(Rect2(0, (i * 133 + int(elapsed * 400)) % 470, 1280, 9), Color(MINT, 0.14))
	draw_rect(Rect2(0, 486, 1280, 234), NAVY)
	draw_rect(Rect2(51, 681, 1178 * minf(elapsed / 6, 1.0), 3), BLUE)
