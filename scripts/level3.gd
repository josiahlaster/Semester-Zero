extends "res://scripts/level2.gd"

@onready var gate: StaticBody2D = $Gate

func _ready() -> void:
	super()
	_on_timer_tick(ceili(GameManager.time_until_next))
	# Frame the floor and the crawler's jump together.
	var camera: Camera2D = $Player/Camera2D
	camera.zoom = Vector2(1.4, 1.4)
	camera.position.y = -105
	camera.reset_smoothing()
	camera.force_update_scroll()
	$RootCrawler.defeated.connect(_unlock_exit)

func _unlock_exit() -> void:
	$Gate/CollisionShape2D.set_deferred("disabled", true)
	var fade := gate.create_tween()
	fade.tween_property(gate, "modulate:a", 0.0, 0.35)
	$HUD/Objective.text = "Crawler defeated   /   Enter the server room"
