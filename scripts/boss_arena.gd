extends Node2D

func _enter_tree() -> void:
	# Match the floor in the artwork to y = 610. Keep a one-pixel margin.
	$ServerCore.scale = Vector2(1282, 746) / $ServerCore.texture.get_size()
	$Player/Camera2D.zoom = Vector2.ONE
	$Player/Camera2D.position_smoothing_enabled = false

func _ready() -> void:
	# Crop the underside of the platform to keep the whole arena in view.
	var camera: Camera2D = $Player/Camera2D
	camera.limit_bottom = 720
	camera.force_update_scroll()
	# The boss controls when its equations appear.
	GameManager.timer_active = false
	GameManager.score_changed.connect(_on_score_changed)
	_on_score_changed(GameManager.score)
	$CalculatorVirus.boss_defeated.connect(_on_boss_defeated)

func _on_score_changed(score: int) -> void:
	$HUD/ScoreLabel.text = "Score: %d" % score

func _on_boss_defeated() -> void:
	GameManager.record_defeat()
	GameManager.add_score(5)
	GameManager.finish_run()
	await $CalculatorVirus.shutdown_complete
	GameManager.transition_to_scene("res://scenes/Results.tscn")
