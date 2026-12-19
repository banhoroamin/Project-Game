## Perte du pouvoir (partir ou s'accrocher), puis bilan de fin de partie.
class_name Ending
extends Card

signal new_country
signal replay
signal cling
signal depart

func _init(s: Dictionary) -> void:
	super(700)
	if s.fall != null:
		_choice(s)
	else:
		_summary(s)

func _choice(s: Dictionary) -> void:
	var t := GameData.game_texts()
	line("On vous demande de partir", 30)
	line(t.endings[s.fall], 19)
	line(Labels.pick(t.cling[s.fall], s), 19)
	var stay := action("S’accrocher au fauteuil", "", Style.FORCE)
	stay.pressed.connect(func(): cling.emit())
	body.add_child(Style.parts(Labels.effect_parts(GameData.rules().power.cling, s.country.institutions.angerHidden), ""))
	if Power.ends_democracy(s):
		line(t.clingRegime, 17, Style.BAD)
	action("Partir", "La partie s’arrête ici.").pressed.connect(func(): depart.emit())

func _summary(s: Dictionary) -> void:
	var t := GameData.game_texts()
	var years := int(s.year - GameData.rules().startYear)
	line("Votre année au pouvoir" if years < 2 else "Vos %d années au pouvoir" % years, 30)
	line(t.endings[s.over], 19)
	var result: Variant = Ambitions.result(s)
	var goal: Variant = Labels.goal_text(s)
	if result != null and goal != null:
		var r := Labels.result_text(result)
		line(r.title, 24, Style.GOOD if result == "tenue" else Style.FORCE)
		line(r.text, 16, Style.SOFT)
		line("%s\nRésultat : %s" % [goal.target, goal.now])
	line("Votre surnom : %s" % t.profiles[Turn.profile(s)])
	for k in ["prosperity", "autonomy", "stability", "anger"]:
		line(Labels.since_start(s, k), 17)
	if not State.is_democracy(s):
		line("La colère a été retrouvée dans un tiroir du ministère.", 16, Style.SOFT)
	var forced: int = s.taken.filter(func(x): return x.forced).size()
	line("%d mesure%s, dont %d en force." % [s.taken.size(), "s" if s.taken.size() > 1 else "", forced])
	if s.clings > 0:
		line("Fauteuil sauvé %d fois. Le tapissier demande une prime." % s.clings)
	if s.get("test", false):
		line("Partie test : elle ne compte pas.", 17, Style.BAD)
	var b := action("Nouveau pays", "", Style.FORCE)
	b.pressed.connect(func(): new_country.emit())
	b.grab_focus.call_deferred()
	action("Rejouer %s" % s.country.name).pressed.connect(func(): replay.emit())
