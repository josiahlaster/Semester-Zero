extends "res://scripts/menu_base.gd"

func _ready() -> void:
	GameManager.finish_run()
	_hero(self, Vector2(804, 613), 3)
	var card := _panel(self, Rect2(72, 48, 626, 621), Color("657cc0"))
	_text(card, "SEMESTER ZERO    /    FINAL RESULTS", Rect2(40, 25, 540, 36), 30, BLUE)
	_text(card, "GRADES RESTORED", Rect2(38, 64, 546, 78), 72, MINT)
	_text(card, "Calculator Virus defeated", Rect2(40, 142, 540, 41), 34, WHITE)

	var accuracy := "—"
	if GameManager.attempts > 0:
		accuracy = "%d / %d    (%d%%)" % [GameManager.correct, GameManager.attempts,
			roundi(100.0 * GameManager.correct / GameManager.attempts)]
	var seconds := floori(GameManager.elapsed_seconds)
	var duration := "%02d:%02d" % [floori(seconds / 60.0), seconds % 60]
	var rows := [
		["Answer accuracy", accuracy],
		["Enemies defeated", str(GameManager.enemies_defeated)],
		["Completion time", duration],
		["Final score", str(GameManager.score)],
	]
	for i in rows.size():
		var row := Rect2(40, 207 + 49 * i, 546, 46)
		_text(card, rows[i][0], row, 34, LILAC)
		_text(card, rows[i][1], row, 36, WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	var preview := _button(card, "WATCH CHAPTER 2 TEASER", Rect2(40, 438, 546, 64), _teaser)
	var replay := _button(card, "PLAY AGAIN", Rect2(40, 516, 265, 60), GameManager.start_run, 32)
	var title := _button(card, "TITLE SCREEN", Rect2(321, 516, 265, 60), _title, 32)
	_cycle([preview, replay, title])
	replay.focus_neighbor_left = replay.get_path_to(title)
	replay.focus_neighbor_right = replay.get_path_to(title)
	title.focus_neighbor_left = title.get_path_to(replay)
	title.focus_neighbor_right = title.get_path_to(replay)

func _teaser() -> void:
	GameManager.transition_to_scene("res://scenes/Teaser.tscn")

func _title() -> void:
	GameManager.transition_to_scene("res://scenes/TitleScreen.tscn")
