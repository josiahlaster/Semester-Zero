extends Node2D

@onready var score_label: Label = $HUD/ScoreLabel
@onready var timer_label: Label = $HUD/TimerLabel

func _ready() -> void:
	GameManager.score_changed.connect(_on_score_changed)
	GameManager.timer_tick.connect(_on_timer_tick)

	# Update HUD with current score carried from Level1
	score_label.text = "Score: %d" % GameManager.score

	for door in get_tree().get_nodes_in_group("equation_door"):
		door.wrong_answer_given.connect(_on_wrong_answer)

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
