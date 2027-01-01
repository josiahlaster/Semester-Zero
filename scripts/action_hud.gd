extends Control

const INK := Color("0a1025f5")
const EDGE := Color("47517a")
const CYAN := Color("61e4ff")
const MINT := Color("9effcc")
const TEXT := Color("eef2ff")
const HEART := [
	" 11   11 ",
	"1211 1111",
	"121111111",
	"111111111",
	" 1111111 ",
	"  11111  ",
	"   111   ",
	"    1    ",
]

@onready var player = get_node("../..")
var intro_left := 6.0
var hearts := -1
var charge := -1
var hint := ""
var puzzle_open := false
var enemy_name := ""
var enemy_health := 0
var enemy_max := 0
var enemy_shielded := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Controls.device_changed.connect(queue_redraw)

func _process(delta: float) -> void:
	visible = not get_tree().paused
	if not visible:
		return
	var popup = GameManager.equation_popup
	var solving: bool = is_instance_valid(popup) and popup.visible
	if puzzle_open != solving:
		puzzle_open = solving
		queue_redraw()
	var enemy = get_tree().get_first_node_in_group("active_enemy")
	if solving and is_instance_valid(popup.current_source) and popup.current_source.is_in_group("active_enemy"):
		enemy = popup.current_source
	_update_enemy(enemy)
	if hearts != player.health:
		hearts = player.health
		queue_redraw()
	if puzzle_open:
		return
	var old_intro := intro_left
	intro_left = maxf(0.0, intro_left - delta)
	var refill := 1.0 - clampf(player.dash_cooldown / player.DASH_COOLDOWN, 0.0, 1.0)
	var pixels := floori(99.0 * refill)
	if charge != pixels or hint != player.combat_hint or (old_intro > 0 and intro_left == 0):
		charge = pixels
		hint = player.combat_hint
		queue_redraw()

func _update_enemy(enemy) -> void:
	if not is_instance_valid(enemy):
		if enemy_max > 0:
			enemy_max = 0
			queue_redraw()
		return
	var shielded: bool = enemy.is_in_group("tutor_drone") and enemy.shielded
	if enemy_name == enemy.enemy_name and enemy_health == enemy.health and enemy_max == enemy.max_health and enemy_shielded == shielded:
		return
	enemy_name = enemy.enemy_name
	enemy_health = enemy.health
	enemy_max = enemy.max_health
	enemy_shielded = shielded
	queue_redraw()

func _draw_enemy() -> void:
	var left := size.x - 320.0
	var tint := Color("ff6789")
	if enemy_shielded:
		tint = Color("ffbe55") if enemy_name == "ARC DRONE" else Color("cb91ff")
	_panel(Rect2(left, 20, 300, 74))
	_text(enemy_name, left + 14, 49, 184, 17, TEXT)
	var stat := "SHIELD" if enemy_shielded else "HP"
	_text("%s  %d/%d" % [stat, enemy_health, enemy_max], left + 196, 49, 90, 15, tint, HORIZONTAL_ALIGNMENT_RIGHT)
	var step := 276.0 / enemy_max
	for i in enemy_max:
		var segment := Rect2(left + 14 + i * step, 63, step - 4, 16)
		draw_rect(segment, Color("293450"))
		if i < enemy_health:
			draw_rect(segment, tint)
			draw_rect(Rect2(segment.position, Vector2(segment.size.x, 4)), tint.lightened(0.42))

func _draw() -> void:
	if enemy_max > 0:
		_draw_enemy()
	_panel(Rect2(20, 60, 176, 46 if puzzle_open else 72))
	_text("HP", 32, 90, 40, 15, TEXT)
	for i in 3:
		_heart(Vector2(84 + i * 36, 72), i < hearts)
	if puzzle_open:
		return
	_text("DASH", 32, 119, 46, 14, CYAN)
	draw_rect(Rect2(84, 108, 99, 10), Color("293450"))
	if charge > 0:
		draw_rect(Rect2(84, 108, charge, 10), CYAN if charge == 99 else Color("4588c9"))
		draw_rect(Rect2(84, 108, charge, 3), Color("bbfaff"))
	for i in range(1, 5):
		draw_rect(Rect2(84 + i * 20 - 1, 108, 2, 10), INK)

	if intro_left <= 0 and hint.is_empty():
		return
	var x := roundf(size.x / 2.0) - 276.0
	var y := roundf(size.y) - 70.0
	if not hint.is_empty():
		_panel(Rect2(x - 28, y - 44, 608, 38))
		_text(hint.replace("{attack}", Controls.label("attack")), x - 19, y - 19, 590, 17, MINT, HORIZONTAL_ALIGNMENT_CENTER)
	_panel(Rect2(x, y, 552, 50))
	_key(Controls.label("attack"), x + 14, y, 68)
	_text("Slash / reflect", x + 92, y + 31, 122, 17, TEXT)
	_key(Controls.label("dash"), x + 220, y, 64)
	_text("Dash", x + 294, y + 31, 50, 17, TEXT)
	_key(Controls.label("jump"), x + 360, y, 66)
	_text("Double jump", x + 436, y + 31, 110, 17, TEXT)

func _heart(origin: Vector2, full: bool) -> void:
	for y in HEART.size():
		var row: String = HEART[y]
		for x in row.length():
			if row[x] == " ":
				continue
			var color := Color("ffacbd") if row[x] == "2" else Color("ff527c")
			if y >= 5:
				color = Color("d93268")
			draw_rect(Rect2(origin + Vector2(x, y) * 3, Vector2(3, 3)), color if full else EDGE)

func _panel(rect: Rect2) -> void:
	draw_rect(rect, INK)
	draw_rect(rect, EDGE, false, 2)
	draw_rect(Rect2(rect.position, Vector2(3, rect.size.y)), Color("ad94ff"))

func _key(title: String, x: float, y: float, width: float) -> void:
	var rect := Rect2(x, y + 10, width, 29)
	draw_rect(rect, Color("233455"))
	draw_rect(rect, Color("599bbb"), false, 1)
	draw_rect(Rect2(x, y + 38, width, 2), CYAN)
	_text(title, x, y + 30, width, 16, CYAN, HORIZONTAL_ALIGNMENT_CENTER)

func _text(value: String, x: float, y: float, width: float, font_size: int, tint: Color, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(x, y), value, alignment, width, font_size, tint)
