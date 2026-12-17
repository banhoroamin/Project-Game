## Arrivée au pouvoir : le pays vous accueille, vous choisissez votre promesse.
class_name Arrival
extends Card

signal chosen(id: String)

func _init(country: Dictionary) -> void:
	super(700)
	var s := State.new_game(country)
	line(Labels.arrival_text(s), 19)
	line("Que promettez-vous au pays ?", 26)
	var first := true
	for goal in Ambitions.propose(country):
		var preview := s.duplicate()
		preview.goal = goal
		var w: Dictionary = Labels.goal_text(preview)
		var b := action(w.name, "%s\nAu départ : %s" % [w.target, w.now])
		b.tooltip_text = w.pitch
		b.pressed.connect(func(): chosen.emit(goal.id))
		line(w.pitch, 16, Style.SOFT)
		if first:
			b.grab_focus.call_deferred()
			first = false
