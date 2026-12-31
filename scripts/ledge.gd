extends CollisionShape2D

const HALO := Color("1460ff")
const EDGE := Color("39baff")
const CORE := Color("c4f5ff")
const GLOW_RADIUS := 14

# Keep the luminous top flush with the surface even on scaled platforms.
func _draw() -> void:
	var rect := shape.get_rect()
	var top := rect.position
	var width := rect.size.x
	# Draw the halo in world units so even the thin bookshelf ledges glow evenly.
	draw_set_transform(top, 0.0, Vector2.ONE / scale)
	var span := width * scale.x
	for radius in range(GLOW_RADIUS, 0, -1):
		var intensity := 1.0 - float(radius - 1) / GLOW_RADIUS
		var tint := Color(HALO.lerp(EDGE, intensity * intensity), 0.21 * intensity * intensity)
		draw_rect(Rect2(0, -radius, span, 2 * radius), tint)
		draw_circle(Vector2.ZERO, radius, tint)
		draw_circle(Vector2(span, 0), radius, tint)

	draw_set_transform(top)
	draw_rect(Rect2(3, 4, width - 6, 7), Color("090f25"))
	draw_rect(Rect2(0, 0, width, 8), Color("151c3b"))
	draw_rect(Rect2(1, 1, width - 2, 4), Color("36426a"))
	draw_rect(Rect2(2, -2, width - 4, 6), Color(EDGE, 0.28))
	draw_rect(Rect2(2, 0, width - 4, 2), EDGE)
	draw_rect(Rect2(2, 0, width - 4, 1), CORE)
	for x in range(23, int(width) - 18, 30):
		draw_rect(Rect2(x, 2, 2, 5), Color("10152e"))
	for x in [3, width - 12]:
		draw_rect(Rect2(x, 4, 9, 2), EDGE)
		draw_rect(Rect2(x, 0, 9, 1), Color.WHITE)
