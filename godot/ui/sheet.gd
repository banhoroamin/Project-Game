## Fiche du pays tiré au sort, avec sa graine, avant de prendre le pouvoir.
class_name Sheet
extends Card

signal take_power
signal other_country
signal open_seed(seed_value: int)
signal resume

static func people(v: float) -> String:
	if v < 1e6:
		return "%s habitants" % Labels.whole(v)
	var millions := Calc.js_round(v / 1e5) / 10
	return "%s million%s d’habitants" % [Labels.number(millions), "s" if millions >= 2 else ""]

func _init(c: Dictionary, saved: Dictionary, outdated := false) -> void:
	super(700)
	var g := GameData.generator()
	var temper: Dictionary = GameData.texts().tempers[c.population.temper]
	line(c.name, 34)
	line("« %s »" % c.motto, 18, Style.SOFT)
	line("Difficulté %d sur 100 : %s" % [int(c.difficulty.score), c.difficulty.label], 18, Style.FORCE)
	line("%s, %s. Capitale : %s. Climat : %s." % [g.regimes[c.institutions.regime].label, people(c.population.total), c.capital, g.climates[c.climate].label.to_lower()])
	line("Population %s. %s" % [temper.label.to_lower(), temper.text], 17, Style.SOFT)
	if c.institutions.angerHidden:
		line(GameData.texts().hiddenAnger, 17, Style.SOFT)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	body.add_child(row)
	row.add_child(Style.label("Graine", 17, Style.SOFT, false))
	var field := LineEdit.new()
	field.text = str(int(c.seed))
	field.custom_minimum_size = Vector2(160, 0)
	row.add_child(field)
	var go := Style.button("Ouvrir")
	go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	go.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(go)
	var submit := func(_t := ""):
		var n := Generator.parse_seed(field.text)
		if n >= 0:
			open_seed.emit(n)
	go.pressed.connect(submit)
	field.text_submitted.connect(submit)
	if outdated:
		line(GameData.game_texts().outdated, 17, Style.BAD)
	if not saved.is_empty():
		action("Reprendre %s, %d" % [saved.state.country.name, int(saved.state.year)]).pressed.connect(func(): resume.emit())
	action("Nouveau pays").pressed.connect(func(): other_country.emit())
	var main := action("Prendre le pouvoir", "", Style.FORCE)
	main.pressed.connect(func(): take_power.emit())
	main.grab_focus.call_deferred()
