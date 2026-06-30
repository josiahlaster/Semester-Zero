extends Node2D

@onready var score_label: Label = $HUD/ScoreLabel
@onready var timer_label: Label = $HUD/TimerLabel

func _ready() -> void:
	GameManager.score_changed.connect(_on_score_changed)
	GameManager.timer_tick.connect(_on_timer_tick)

	for door in get_tree().get_nodes_in_group("equation_door"):
		door.wrong_answer_given.connect(_on_wrong_answer)

	var boss := get_node_or_null("CalculatorVirus")
	if boss:
		boss.boss_defeated.connect(_on_boss_defeated)

func _on_score_changed(new_score: int) -> void:
	score_label.text = "Score: %d" % new_score

func _on_timer_tick(seconds_left: int) -> void:
	timer_label.text = "Next challenge: %ds" % seconds_left
	if seconds_left <= 10:
		timer_label.modulate = Color.RED
	else:
		timer_label.modulate = Color.WHITE

func _on_wrong_answer(door_id: String) -> void:
	print("Wrong answer at door: ", door_id)
	var overlay := get_node_or_null("UILayer/WrongFlash")
	if overlay:
		overlay.visible = true
		overlay.modulate.a = 0.5
		var tween := create_tween()
		tween.tween_property(overlay, "modulate:a", 0.0, 0.8)
		tween.tween_callback(func(): overlay.visible = false)

func _on_boss_defeated() -> void:
	GameManager.add_score(5)
	print("Boss defeated! +5 bonus points!")
	await get_tree().create_timer(2.0).timeout
