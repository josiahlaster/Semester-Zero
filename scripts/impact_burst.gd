class_name PixelImpactBurst
extends Node2D

const LIFETIME := 0.3

var elapsed := 0.0
var tint: Color
var phase := randf_range(0.0, TAU)

static func spawn(parent: Node, world_position: Vector2, color: Color, strength: float = 1.0) -> void:
	var burst := PixelImpactBurst.new()
	burst.tint = color
	burst.z_index = 8
	burst.scale = Vector2.ONE * strength
	parent.add_child(burst)
	burst.global_position = world_position

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= LIFETIME:
		queue_free()
	else:
		queue_redraw()

func _draw() -> void:
	var t := elapsed / LIFETIME
	var reach := 1.0 - (1.0 - t) * (1.0 - t)
	if t < 0.45:
		var arm := ceilf(16.0 * (1.0 - t / 0.45))
		draw_rect(Rect2(-arm, -2, arm * 2, 4), tint)
		draw_rect(Rect2(-2, -arm, 4, arm * 2), tint)
		draw_rect(Rect2(-arm, -1, arm * 2, 2), Color.WHITE)
		draw_rect(Rect2(-1, -arm, 2, arm * 2), Color.WHITE)
	for i in 12:
		var direction := Vector2.from_angle(phase + TAU * i / 12.0)
		var tip := direction * (4.0 + reach * (26.0 - 5.0 * (i % 3)))
		var width := ceilf(3.0 * (1.0 - t))
		draw_rect(Rect2((tip - direction * 4.0).round(), Vector2.ONE * width), tint)
		draw_rect(Rect2(tip.round(), Vector2.ONE * width), Color.WHITE if t < 0.35 else tint)
