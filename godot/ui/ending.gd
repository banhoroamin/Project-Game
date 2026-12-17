## Fin de partie : pourquoi le pouvoir s'arrête, et la promesse tenue ou non.
class_name Ending
extends Card

signal new_country
signal replay

func _init(s: Dictionary) -> void:
	super(700)
	var t := GameData.game_texts()
	var rules := GameData.rules()
	line("%d ans plus tard" % int(rules.turns) if s.over == "mandat" else "Votre pouvoir s’arrête en %d" % (int(s.year) - 1), 30)
	line(t.endings[s.over], 19)
	var result: Variant = Ambitions.result(s)
	var goal: Variant = Labels.goal_text(s)
	if result != null and goal != null:
		var r := Labels.result_text(result)
		line(r.title, 24, Style.GOOD if result == "tenue" else Style.FORCE)
		line(r.text, 16, Style.SOFT)
		line("%s\nRésultat : %s" % [goal.target, goal.now])
	if s.over == "mandat":
		line("Votre surnom : %s" % t.profiles[Turn.profile(s)])
	var g := State.gauges(s)
	for k in ["prosperity", "autonomy", "stability", "anger"]:
		line("%s : %d en %d, %d fin %d" % [Labels.GAUGE_LABELS[k], roundi(s.startGauges[k]), int(rules.startYear), roundi(g[k]), int(s.year) - 1], 17)
	if not State.is_democracy(s):
		line("La colère a été retrouvée dans un tiroir du ministère.", 16, Style.SOFT)
	var forced: int = s.taken.filter(func(x): return x.forced).size()
	line("%d mesure%s, dont %d en force." % [s.taken.size(), "s" if s.taken.size() > 1 else "", forced])
	if s.get("test", false):
		line("Partie test : elle ne compte pas.", 17, Style.BAD)
	var b := action("Nouveau pays", "", Style.FORCE)
	b.pressed.connect(func(): new_country.emit())
	b.grab_focus.call_deferred()
	action("Rejouer %s" % s.country.name).pressed.connect(func(): replay.emit())
