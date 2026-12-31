extends RefCounted

# Each classroom draws from its own deck. A door keeps its card until a new game.
var _intro: Array[Dictionary] = []
var _advanced: Array[Dictionary] = []
var _doors: Dictionary = {}
var _guides: Dictionary = {}

func for_door(door_id: String, advanced: bool) -> Dictionary:
	if not _doors.has(door_id):
		_doors[door_id] = draw(advanced)
	return _doors[door_id]

func draw(advanced: bool) -> Dictionary:
	var deck := _advanced if advanced else _intro
	if deck.is_empty():
		_fill(deck, advanced)
		deck.shuffle()
	var question: Dictionary = deck.pop_back()
	_guides[question.eq] = PackedStringArray(question.steps)
	return question

func steps_for(equation: String) -> PackedStringArray:
	# The notebook appends its own reminders and numbers the steps.
	var steps: PackedStringArray = _guides.get(equation, PackedStringArray())
	return steps.duplicate()

func _fill(deck: Array[Dictionary], advanced: bool) -> void:
	# Twelve sets of small coefficients, three forms each. Build both sides from
	# a known integer so every problem has exactly one numeric solution.
	for i: int in range(12):
		var n := i - 4 if i < 4 else i - 3
		var a := 2 + i % 4
		var b := 3 + (5 * i) % 8
		var d := 2 + i % 3
		if advanced:
			_add_advanced(deck, n, a, b, d)
		else:
			_add_intro(deck, n, a, b, d)

func _add_intro(deck: Array[Dictionary], n: int, a: int, b: int, d: int) -> void:
	deck.append({
		"eq": "%dx - %d = %d" % [a, b, a * n - b],
		"ans": n,
		"steps": [
			"Add %d to both sides to cancel the subtraction." % b,
			"Divide both sides by %d, the coefficient of x." % a,
		],
	})
	deck.append({
		"eq": "%d(x + %d) = %d" % [a, b, a * (n + b)],
		"ans": n,
		"steps": [
			"Treat the parentheses as one quantity. Divide both sides by %d." % a,
			"Subtract %d from both sides to isolate x." % b,
		],
	})
	deck.append({
		"eq": "(x - %d) / %d = %d" % [b, d, n],
		"ans": d * n + b,
		"steps": [
			"Multiply both sides by %d to clear the denominator. Keep the numerator together." % d,
			"Add %d to both sides to undo the subtraction." % b,
		],
	})

func _add_advanced(deck: Array[Dictionary], n: int, a: int, b: int, d: int) -> void:
	var constant := a * n - b
	var offset := " + %d" % constant if constant >= 0 else " - %d" % abs(constant)
	deck.append({
		"eq": "%dx - %d = %dx%s" % [a + d, b, d, offset],
		"ans": n,
		"steps": [
			"Subtract %dx from both sides. Combine the x terms on the left." % d,
			"Add %d to both sides, then divide by the remaining coefficient of x." % b,
		],
	})
	deck.append({
		"eq": "%d(x - %d) + %d = %d" % [a, b, d, a * (n - b) + d],
		"ans": n,
		"steps": [
			"Subtract %d from both sides to remove the term outside the product." % d,
			"Divide both sides by %d, then add %d to isolate x." % [a, b],
		],
	})
	deck.append({
		"eq": "(%dx + %d) / %d = %d" % [a, d * b, d, a * n + b],
		"ans": d * n,
		"steps": [
			"Multiply both sides by %d. The entire numerator stays on the left." % d,
			"Subtract %d from both sides, then divide both sides by %d." % [d * b, a],
		],
	})
