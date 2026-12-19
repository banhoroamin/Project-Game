## Arrivée au pouvoir : le pays vous accueille et vous propose une première quête, facultative.
class_name Arrival
extends Card

signal chosen(accept: bool)

func _init(country: Dictionary) -> void:
	super(700)
	var s := State.start_game(country)
	line(Labels.arrival_text(s), 19)
	if s.offer == null:
		var go := action("Au travail", "", Style.FORCE)
		go.pressed.connect(func(): chosen.emit(false))
		return
	var w := Labels.quest_text(s, s.offer)
	line("On vous propose une quête : %s" % w.name, 26)
	line("%s\nAujourd’hui : %s" % [w.target, w.now])
	line(w.pitch, 16, Style.SOFT)
	var yes := action("Accepter", "", Style.FORCE)
	yes.pressed.connect(func(): chosen.emit(true))
	yes.grab_focus.call_deferred()
	action("Refuser poliment", "Le pays s’en remettra.").pressed.connect(func(): chosen.emit(false))
