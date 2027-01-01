extends "res://scripts/level2.gd"

const Crawler := preload("res://scripts/root_crawler.gd")

@onready var gate: StaticBody2D = $Gate
@onready var camera: Camera2D = $Player/Camera2D
@onready var floor_bounds := _bounds($Ground/CollisionShape2D)
@onready var crawlers: Array[Crawler] = [$RootCrawler, $RootCrawler2, $RootCrawler3]
@onready var total := crawlers.size()
var attacker: Crawler

func _ready() -> void:
	super()
	_on_timer_tick(ceili(GameManager.time_until_next))
	# Frame the floor and the crawler's jump together.
	camera.zoom = Vector2(1.4, 1.4)
	camera.position.y = -105
	camera.reset_smoothing()
	camera.force_update_scroll()
	# The floor is the fallback. Read the same one-way surfaces the player uses.
	var surfaces: Array[Rect2] = [floor_bounds]
	for ledge in $Ledges.get_children():
		if ledge is CollisionShape2D and not ledge.disabled:
			surfaces.append(_bounds(ledge))
	for i in crawlers.size():
		var crawler := crawlers[i]
		crawler.surfaces = surfaces
		crawler.facing = -1.0 if i % 2 == 0 else 1.0
		crawler.enemy_name = "ROOT CRAWLER %d" % (i + 1)
		crawler.defeated.connect(_on_defeated.bind(crawler))
	_update_lineup()

func _bounds(collider: CollisionShape2D) -> Rect2:
	return (global_transform.affine_inverse() * collider.global_transform) * collider.shape.get_rect()

func _update_lineup() -> void:
	for i in crawlers.size():
		crawlers[i].left_neighbor = crawlers[i - 1] if i > 0 else null
		crawlers[i].right_neighbor = crawlers[i + 1] if i + 1 < crawlers.size() else null
	$HUD/Objective.text = "ROOM 03   /   Root Crawlers defeated   %d / %d" % [total - crawlers.size(), total]

func _physics_process(_delta: float) -> void:
	# Keep the floor above the controls from every ledge, following higher double jumps.
	camera.position.y = clampf(floor_bounds.position.y - 155.0 - $Player.position.y, -105.0, 90.0)
	if crawlers.is_empty() or GameManager.is_transitioning or $EquationPopup.visible:
		return
	# Keep one attacker through windup, jump, recovery and its math prompt.
	# A runner who crosses the pack can then engage the crawler on the other side.
	if not attacker or attacker.can_switch_attacker():
		var next := _nearest_attacker()
		if next != attacker:
			if attacker:
				attacker.set_engaged(false)
			attacker = next
			if attacker:
				attacker.set_engaged(true)
	var lead := crawlers.find(attacker)
	var target := attacker.landing_target().x if attacker else 0.0
	for i in crawlers.size():
		var crawler := crawlers[i]
		crawler.flank_x = INF
		if not attacker or i == lead:
			continue
		var offset := (i - lead) * (Crawler.SPACING + 16.0)
		# Even the farthest crawler must be able to step back to make room.
		if absf(crawler.position.x - target) <= maxf(Crawler.REACH, absf(offset)):
			crawler.flank_x = target + offset

func _nearest_attacker() -> Crawler:
	if $Player.health <= 0:
		return null
	var nearest: Crawler
	var best := INF
	for i in crawlers.size():
		var crawler := crawlers[i]
		var distance := absf(crawler.position.x - $Player.position.x)
		var reach := Crawler.DISENGAGE_DISTANCE if crawler == attacker else Crawler.REACH
		if distance >= best or distance > reach:
			continue
		# Don't ask a middle crawler to land against a wall with no room for its neighbors.
		var target := clampf($Player.position.x, crawler.arena_left, crawler.arena_right)
		if target < crawler.arena_left + i * Crawler.SPACING:
			continue
		if target > crawler.arena_right - (crawlers.size() - 1 - i) * Crawler.SPACING:
			continue
		nearest = crawler
		best = distance
	return nearest

func _on_defeated(crawler: Crawler) -> void:
	crawlers.erase(crawler)
	attacker = null
	_update_lineup()
	if crawlers.is_empty():
		_unlock_exit()

func _unlock_exit() -> void:
	$Gate/CollisionShape2D.set_deferred("disabled", true)
	var fade := gate.create_tween()
	fade.tween_property(gate, "modulate:a", 0.0, 0.35)
	$HUD/Objective.text = "All crawlers defeated   /   Enter the server room"
