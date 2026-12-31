extends Control

# Menu scenes use the game's fixed 1280 x 720 canvas.
const CAMPUS := preload("res://assets/BackGrounds/campus_night.png")
const PIXEL := preload("res://assets/Fonts/Jersey10-Regular.ttf")
const HERO := preload("res://assets/PlrSet/player_actions.tres")
const WHITE := Color("f6f6ff")
const BLUE := Color("6ae6ff")
const MINT := Color("91ffb5")
const LILAC := Color("c5bdfa")
const NAVY := Color("070922")
const PINK := Color("ff83c6")
var clock := 0.0
var backdrop := CAMPUS
var stars := true

func _process(delta: float) -> void:
	clock += delta
	queue_redraw()

func _draw() -> void:
	draw_texture_rect(backdrop, Rect2(0, 0, 1280, 720), false)
	if not stars:
		return
	for i in 48:
		var p := Vector2((i * 199 + 53) % 1240, (i * i * 11 + 37) % 223)
		var light := pow(maxf(0.0, sin(i * 14.2 + clock * (1 + i % 4 * 0.16))), 6)
		if light < 0.02:
			continue
		var arm := roundf(2 + light * 3)
		draw_rect(Rect2(p - Vector2(arm, 0), Vector2(arm * 2 + 1, 1)), Color(BLUE, light))
		draw_rect(Rect2(p - Vector2(0, arm), Vector2(1, arm * 2 + 1)), Color(WHITE, light))
	for i in 28:
		var p := Vector2(i * 47 + 19 + sin(i + clock * 0.6) * 22, 604 - fmod(i * 133 + clock * 17, 232)).round()
		var light := maxf(0.0, sin(clock * 1.8 + i * 3.7))
		draw_rect(Rect2(p - Vector2.ONE * 3, Vector2.ONE * 9), Color(BLUE, light * 0.15))
		draw_rect(Rect2(p, Vector2.ONE * 3), Color(BLUE, light * 0.95))

func _hero(parent: Node, feet: Vector2, magnification: float) -> AnimatedSprite2D:
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = HERO
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = feet - Vector2(0, 30 * magnification)
	sprite.scale = Vector2.ONE * magnification
	parent.add_child(sprite)
	sprite.play("idle")
	return sprite

func _text(parent: Node, value: String, rect: Rect2, pixels: int, color := WHITE, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.position = rect.position
	label.size = rect.size
	label.text = value
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", PIXEL)
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_shadow_color", NAVY)
	label.add_theme_constant_override("shadow_offset_y", 3)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _panel(parent: Node, rect: Rect2, border: Color) -> Panel:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	var style := StyleBoxFlat.new()
	style.bg_color = Color("080d26f7")
	style.border_color = border
	style.set_border_width_all(3)
	style.shadow_size = 7
	style.shadow_offset = Vector2(0, 6)
	style.shadow_color = Color("02041799")
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	return panel

func _button(parent: Node, title: String, rect: Rect2, action: Callable, pixels := 38) -> Button:
	var button := Button.new()
	button.text = title
	button.position = rect.position
	button.size = rect.size
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", PIXEL)
	button.add_theme_font_size_override("font_size", pixels)
	button.add_theme_color_override("font_color", WHITE)
	for state in ["focus", "hover", "pressed"]:
		button.add_theme_color_override("font_" + state + "_color", MINT)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("080c25c0")
	normal.border_color = Color("58598888")
	normal.set_border_width_all(2)
	var selected := StyleBoxFlat.new()
	selected.bg_color = Color("102644f5")
	selected.set_border_width_all(2)
	selected.border_color = Color("5edbb7")
	selected.border_width_left = 6
	selected.border_width_right = 6
	button.add_theme_stylebox_override("normal", normal)
	for state in ["hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, selected)
	button.mouse_entered.connect(button.grab_focus)
	button.pressed.connect(func():
		if not GameManager.is_transitioning:
			action.call()
	)
	parent.add_child(button)
	return button

func _cycle(items: Array[Button]) -> void:
	for i in items.size():
		items[i].focus_neighbor_top = items[i].get_path_to(items[i - 1])
		items[i].focus_neighbor_bottom = items[i].get_path_to(items[(i + 1) % items.size()])
	items[0].grab_focus()
