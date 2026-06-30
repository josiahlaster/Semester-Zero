extends AnimatableBody2D

enum GraphType { LINEAR, PARABOLA, SINE }

@export var graph_type: GraphType = GraphType.PARABOLA
@export var amplitude: float = 120.0
@export var speed: float = 1.2
@export var x_range: float = 180.0

var start_pos: Vector2
var time := 0.0

func _ready() -> void:
	start_pos = position

func _physics_process(delta: float) -> void:
	time += delta * speed
	var t := sin(time)

	match graph_type:
		GraphType.LINEAR:
			# y = x — diagonal oscillation
			position.x = start_pos.x + t * x_range
			position.y = start_pos.y - t * (amplitude * 0.5)

		GraphType.PARABOLA:
			# y = x^2 — parabolic arc, platform rises at extremes
			position.x = start_pos.x + t * x_range
			position.y = start_pos.y - (t * t) * amplitude

		GraphType.SINE:
			# y = sin(x) — smooth wave
			position.x = start_pos.x + sin(time * 0.5) * x_range
			position.y = start_pos.y + sin(time) * amplitude
