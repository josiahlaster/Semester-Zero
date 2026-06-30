extends Node2D

@export var attack_equations: Array[String] = ["3x = 9", "x + 5 = 12", "2x - 4 = 0"]
@export var attack_answers: Array[float] = [3.0, 7.0, 2.0]
@export var max_health: int = 3
@export var trigger_radius: float = 200.0

@onready var health_label: Label = $HealthLabel
@onready var equation_label: RichTextLabel = $EquationLabel
@onready var shield_sprite: Sprite2D = $ShieldSprite
@onready var body_sprite: Sprite2D = $BodySprite
@onready var hit_area: Area2D = $HitArea

var health: int
var question_index := 0
var phase := "waiting"  # waiting → attacking → dead

signal boss_defeated

func _ready() -> void:
	health = max_health
	_update_health_ui()
	equation_label.text = "[center][color=red]CALCULATOR VIRUS[/color][/center]"
	# Only start when player gets close
	hit_area.body_entered.connect(_on_player_entered)

func _on_player_entered(body: Node) -> void:
	if body.is_in_group("player") and phase == "waiting":
		phase = "attacking"
		equation_label.text = "[center][color=yellow]FIGHT![/color][/center]"
		await get_tree().create_timer(1.0).timeout
		_show_next_attack()

func _show_next_attack() -> void:
	if phase == "dead":
		return
	var eq := attack_equations[question_index]
	var ans := attack_answers[question_index]
	equation_label.text = "[center][b]" + eq + "[/b][/center]"
	shield_sprite.visible = true
	GameManager.show_equation_popup(eq, ans, self)

func submit_answer(answer: float) -> void:
	var correct := attack_answers[question_index]
	if abs(answer - correct) < 0.01:
		_take_damage()
	else:
		_wrong_answer()

func _take_damage() -> void:
	health -= 1
	shield_sprite.visible = false
	_update_health_ui()
	_flash(body_sprite, Color.RED)
	if health <= 0:
		_defeat()
		return
	question_index = (question_index + 1) % attack_equations.size()
	await get_tree().create_timer(1.8).timeout
	_show_next_attack()

func _wrong_answer() -> void:
	_flash(body_sprite, Color(1.0, 0.5, 0.0))

func _defeat() -> void:
	phase = "dead"
	emit_signal("boss_defeated")
	equation_label.text = "[center][color=green]VIRUS DEFEATED![/color][/center]"
	var tween := create_tween()
	tween.tween_property(body_sprite, "modulate:a", 0.0, 1.5)
	tween.tween_callback(queue_free)

func _flash(sprite: Sprite2D, color: Color) -> void:
	sprite.modulate = color
	var tween := create_tween()
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.4)

func _update_health_ui() -> void:
	health_label.text = "HP: " + "♥ ".repeat(health)

func interact(_player: Node) -> void:
	pass
