## Les dossiers de l'année, posés sur le bureau. Une chemise fermée montre le nom et le prix ;
## on l'ouvre pour lire la suite et décider. Une seule est ouverte à la fois.
class_name DeskView
extends VBoxContainer

signal decided(id: String, mode: String)
signal kept(id: String)
signal leave

const NAME_SIZE := 21
const MANILA := Color("f0dfb4")
const TABS := {"politique": Color("34506b"), "economique": Color("2f7253"), "geopolitique": Color("8c4a2f")}

## Le bouton de chaque chemise, par mesure.
var folders := {}
## Le dossier ouvert, ou null.
var opened: Control = null
var _s: Dictionary
var _row: Control

func _init(s: Dictionary) -> void:
	_s = s
	add_theme_constant_override("separation", 12)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 24)
	add_child(head)
	var title := Style.label("Dossiers %d" % int(s.year), 28, Style.INK, false)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(Style.label("Capital %s sur %d" % [Labels.number(s.vars.capital), int(GameData.rules().maxCapital)], 20, Style.INK, false))
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 14)
	add_child(_row)
	for id in _ids():
		_row.add_child(_folder(id))

## Sans tirage (partie de test), toutes les mesures possibles.
func _ids() -> Array:
	if _s.desk != null:
		return _s.desk.ids
	return GameData.rules().decisions.filter(func(d): return Turn.available(_s, d)).map(func(d): return d.id)

## Ce qu'on dit d'une mesure qu'on ne peut pas prendre maintenant.
static func status(s: Dictionary, d: Dictionary, o: Dictionary) -> String:
	if o.reason == "regime": return "Impossible sous ce régime."
	if o.reason == "budget": return "Vos prêteurs refusent."
	if s.taken.any(func(t): return t.id == d.id and t.year == s.year):
		if d.get("election", false): return "Signé. Vote à la fin de %d." % int(s.year)
		for p in s.pending:
			if p.source == d.id: return "Signé. Effet fin %d." % (int(p.year) - 1)
		return "Signé."
	if o.reason == "pause": return "De nouveau possible en %d." % int(o.until) if o.until != null else "Déjà fait."
	if o.reason == "tier": return "Ce n’est plus d’actualité."
	return ""

static func price(s: Dictionary, d: Dictionary) -> String:
	var capital := Turn.capital_cost(s, d)
	return "Capital %s" % Labels.signed(capital) if capital != 0 else "Sans débat"

static func _years(n: int) -> String:
	return "%d an%s" % [n, "s" if n > 1 else ""]

static func _paper(color := MANILA) -> StyleBoxFlat:
	var box := Style.box(color, Color("b39a5e"), 2, 14)
	box.corner_radius_top_right = 10
	return box

func _folder(id: String) -> Control:
	var d: Dictionary = Turn.find_decision(id)
	var o := Turn.options(_s, id)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _paper())
	panel.custom_minimum_size = Vector2(0, 168)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	box.add_child(top)
	top.add_child(Mark.new(d.domain))
	top.add_child(Style.label(GameData.game_texts().domains[d.domain], 15, TABS[d.domain], false))
	var name_label := Style.label(Labels.words(id).name, NAME_SIZE)
	name_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(name_label)
	var why := status(_s, d, o)
	var keep: bool = _s.desk != null and _s.desk.kept == id
	if why != "":
		box.add_child(Style.label(why, 16, Style.BAD if o.reason == "budget" else Style.SOFT))
		panel.modulate = Color(1, 1, 1, 0.75)
	else:
		box.add_child(Style.label(price(_s, d), 18, Style.GOOD if o.negotiate else Style.BAD))
	if keep:
		box.add_child(Style.label("Gardé pour l’an prochain", 15, Style.SOFT))
	var b := Button.new()
	var clear := StyleBoxEmpty.new()
	for state in ["normal", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, clear)
	b.add_theme_stylebox_override("hover", Style.box(Color(1, 1, 1, 0.3), Style.INK, 2, 0))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(func(): show_folder(id))
	panel.add_child(b)
	folders[id] = b
	return panel

func show_folder(id: String) -> void:
	close_folder()
	_row.visible = false
	opened = _open(id)
	add_child(opened)
	move_child(opened, _row.get_index() + 1)

func close_folder() -> void:
	if opened:
		remove_child(opened)
		opened.queue_free()
		opened = null
	_row.visible = true

func _open(id: String) -> Control:
	var d: Dictionary = Turn.find_decision(id)
	var w: Dictionary = Labels.words(id)
	var o := Turn.options(_s, id)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _paper(Color("fbf6e9")))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	panel.add_child(row)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 6)
	row.add_child(text)
	text.add_child(Style.label(w.name, 26))
	text.add_child(Style.label(w.pitch, 18, Style.SOFT))
	text.add_child(Style.label(Labels.cost_text(d.cost), 18))
	if d.get("election", false):
		text.add_child(Style.parts([{"good": true, "text": "victoire, capital %s" % Labels.signed(GameData.rules().elections.capital)}, {"good": false, "text": "défaite, départ ou crise"}], ""))
	else:
		text.add_child(Style.label("Dans %s :" % _years(int(Turn.delay_of(_s, d))), 17, Style.SOFT))
		text.add_child(Style.parts(Labels.effect_parts(Turn.effects_of(_s, d), _s.country.institutions.angerHidden), "aucun effet officiel"))
	var why := status(_s, d, o)
	if why != "":
		text.add_child(Style.label(why, 18, Style.BAD))
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(330, 0)
	side.add_theme_constant_override("separation", 8)
	row.add_child(side)
	if why == "":
		var talk := Style.button("Négocier" if Turn.capital_cost(_s, d) < 0 else "Décider", price(_s, d))
		talk.disabled = not o.negotiate
		talk.pressed.connect(func(): decided.emit(id, "negotiate"))
		side.add_child(talk)
		if o.force:
			var force := Style.button(Labels.force_name(_s), Labels.force_cost(_s), Style.FORCE)
			force.pressed.connect(func(): decided.emit(id, "force"))
			side.add_child(force)
	if Turn.closed(_s, d).reason == null and _s.desk != null:
		var hold := Style.button("Ne plus garder" if _s.desk.kept == id else "Garder pour l’an prochain", "", Style.SOFT)
		hold.pressed.connect(func(): kept.emit(id))
		side.add_child(hold)
	var back := Style.button("Retour aux dossiers", "", Style.SOFT)
	back.pressed.connect(close_folder)
	side.add_child(back)
	return panel

## Petit dessin du domaine : un fronton, une pièce ou un globe.
class Mark extends Control:
	var _domain: String

	func _init(domain: String) -> void:
		_domain = domain
		custom_minimum_size = Vector2(22, 22)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c: Color = DeskView.TABS[_domain]
		match _domain:
			"politique":
				draw_colored_polygon(PackedVector2Array([Vector2(1, 8), Vector2(11, 1), Vector2(21, 8)]), c)
				for x in [3, 9.5, 16]:
					draw_rect(Rect2(x, 10, 3, 8), c)
				draw_rect(Rect2(1, 19, 20, 2.5), c)
			"economique":
				draw_circle(Vector2(11, 11), 10, c)
				draw_circle(Vector2(11, 11), 7, DeskView.MANILA)
				draw_rect(Rect2(9.7, 6, 2.6, 10), c)
			_:
				draw_arc(Vector2(11, 11), 9.5, 0, TAU, 32, c, 2, true)
				draw_line(Vector2(2, 11), Vector2(20, 11), c, 2, true)
				draw_line(Vector2(11, 2), Vector2(11, 20), c, 2, true)
				draw_arc(Vector2(11, 11), 5, 0, TAU, 24, c, 1.5, true)
