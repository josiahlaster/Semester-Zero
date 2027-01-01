extends "res://scripts/menu_base.gd"

signal closed

const MUSIC_PROFILE := "https://pixabay.com/users/vaitsez-54581655/"
const ASSET_CREDITS := "res://assets/PlrSet/credits.txt"
const ARTISTS := [
	"Benjamin K. Smith (BenCreating)", "JaidynReiman",
	"bluecarrot16", "Johannes Sjölund (wulax)",
	"Durrani", "MuffinElZangano",
	"Eliza Wyatt (ElizaWy)", "Stephen Challener (Redshrike)",
	"Evert", "TheraHedwig",
]

var overview: Panel
var details: Panel
var details_button: Button
var sources: RichTextLabel

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hero(self, Vector2(1078, 625), 5).flip_h = true
	overview = _panel(self, Rect2(56, 48, 732, 602), BLUE)
	_text(overview, "CREDITS", Rect2(36, 16, 640, 68), 60, BLUE)
	var music := _panel(overview, Rect2(36, 96, 660, 106), LILAC)
	_text(music, "MUSIC", Rect2(22, 10, 260, 34), 28, LILAC)
	_text(music, "vaitsez", Rect2(22, 36, 270, 58), 52)
	var profile := _button(music, "PIXABAY PROFILE", Rect2(375, 26, 262, 54),
		func(): OS.shell_open(MUSIC_PROFILE), 30)
	_text(overview, "PLAYER ART & ANIMATION", Rect2(36, 225, 660, 44), 36, MINT)
	_text(overview, "Liberated Pixel Cup (LPC)", Rect2(36, 264, 660, 36), 28, LILAC)
	for i in ARTISTS.size():
		var slot := Rect2(36 + (i % 2) * 340, 311 + (i / 2) * 36, 325, 36)
		_text(overview, ARTISTS[i], slot, 26)
	var back := _button(overview, "BACK", Rect2(36, 516, 185, 54), _back, 32)
	details_button = _button(overview, "PLAYER ASSET DETAILS", Rect2(239, 516, 457, 54), _show_details, 32)
	_cycle([back, profile, details_button])
	back.focus_neighbor_right = back.get_path_to(details_button)
	details_button.focus_neighbor_left = details_button.get_path_to(back)

func _show_details() -> void:
	overview.hide()
	if not details:
		details = _panel(self, Rect2(56, 48, 732, 602), BLUE)
		_text(details, "PLAYER ASSETS", Rect2(36, 13, 660, 60), 48, BLUE)
		sources = RichTextLabel.new()
		sources.position = Vector2(36, 83)
		sources.size = Vector2(660, 410)
		sources.selection_enabled = true
		sources.add_theme_font_size_override("normal_font_size", 17)
		sources.meta_clicked.connect(func(url: String): OS.shell_open(url))
		details.add_child(sources)
		_fill_sources()
		_text(details, "Up / Down to scroll", Rect2(259, 516, 432, 54), 28, LILAC, HORIZONTAL_ALIGNMENT_RIGHT)
		_button(details, "BACK", Rect2(36, 516, 185, 54), _back, 32)
	details.show()
	sources.get_v_scroll_bar().value = 0
	details.get_child(-1).grab_focus()

func _fill_sources() -> void:
	# Keep the original notes, names and per-part licenses together.
	for raw in FileAccess.get_file_as_string(ASSET_CREDITS).split("\n"):
		var line := raw.strip_edges().trim_prefix("- ")
		if line.begins_with("https://") or line.begins_with("http://"):
			sources.push_color(BLUE)
			sources.push_meta(line)
			sources.add_text(line)
			sources.pop()
			sources.pop()
		else:
			var tint := WHITE
			if line.ends_with(".png"):
				tint = MINT
			elif line.ends_with(":"):
				tint = LILAC
			sources.push_color(tint)
			sources.add_text(line)
			sources.pop()
		sources.newline()

func _process(delta: float) -> void:
	if details and details.visible:
		var scroll := sources.get_v_scroll_bar()
		scroll.value += Input.get_axis("ui_up", "ui_down") * delta * 330

func _back() -> void:
	if details and details.visible:
		details.hide()
		overview.show()
		details_button.grab_focus()
	else:
		hide()
		closed.emit()
		queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()

func _draw() -> void:
	# The title screen supplies the courtyard behind this overlay.
	draw_rect(Rect2(1014, 620, 128, 8), Color("040322b0"))
	draw_rect(Rect2(1030, 628, 96, 4), Color("04032280"))
