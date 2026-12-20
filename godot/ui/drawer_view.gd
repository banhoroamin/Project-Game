## Le tiroir du bas : remplir la caisse noire d'un côté, la dépenser de l'autre.
## N'agit jamais sur la partie : il émet l'action du joueur.
class_name DrawerView
extends VBoxContainer

signal acted(action: Dictionary)
signal turned(page: String)
signal close

var schemes := {}
var goods := {}
var dinner: Button
var _s: Dictionary

## `page` : "fill" (magouilles) ou "spend" (achats).
func _init(s: Dictionary, page := "fill") -> void:
	_s = s
	add_theme_constant_override("separation", 7)
	var p: Dictionary = s.purse
	var head := HBoxContainer.new()
	add_child(head)
	var title := Style.label("Le tiroir du bas", 26, Style.INK, false)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var chance := Purse.chance(s)
	head.add_child(Style.label("Caisse noire : %s" % cases(p.cases), 20, Style.INK, false))
	add_child(Style.label("Soupçons : %s sur 100. Risque de scandale : %s." % [Labels.whole(p.suspicion), "aucun" if chance <= 0 else "%s %% par an" % Labels.number(chance)], 17, Style.BAD if chance > 0 else Style.SOFT))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	add_child(tabs)
	for t in [["fill", "Remplir"], ["spend", "Dépenser"]]:
		var b := Style.button(t[1], "", Style.INK if t[0] == page else Style.SOFT)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.disabled = t[0] == page
		b.pressed.connect(func(): turned.emit(t[0]))
		tabs.add_child(b)
	if page == "fill":
		_fill()
	else:
		_spend()
	var back := Style.button("Refermer le tiroir", "", Style.FORCE)
	back.pressed.connect(func(): close.emit())
	add_child(back)

static func cases(n: float) -> String:
	return "%d valise%s" % [int(n), "s" if n > 1 else ""]

func _fill() -> void:
	if Purse.schemed(_s):
		add_child(Style.label("Une magouille par an suffit. On n’est pas des sauvages.", 16, Style.SOFT))
	for id in _s.purse.offers:
		var x: Dictionary = Purse.find_scheme(id)
		var w: Dictionary = GameData.game_texts().purse.schemes[id]
		var b := Style.button(w.name, "Caisse +%s, soupçons +%d" % [cases(x.cases), int(x.suspicion)])
		b.disabled = not Purse.can_scheme(_s, id)
		b.pressed.connect(func(): acted.emit({"type": "scheme", "id": id}))
		schemes[id] = b
		add_child(b)
		if not Purse.schemed(_s):   # la place sert au message, une fois la magouille faite
			add_child(Style.label(w.pitch, 15, Style.SOFT))
		add_child(Style.parts(Labels.effect_parts(x.effects, _s.country.institutions.angerHidden), ""))

func _spend() -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	add_child(grid)
	for g in GameData.purse().goods:
		var w: Dictionary = GameData.game_texts().purse.goods[g.id]
		var b := _good(w.name, _why(g))
		b.tooltip_text = w.pitch
		b.disabled = not Purse.can_buy(_s, g.id)
		b.pressed.connect(func(): acted.emit({"type": "buy", "id": g.id}))
		goods[g.id] = b
		grid.add_child(b)
	var d: Dictionary = GameData.purse().dinner
	var note := "%s, soupçons −%d" % [cases(d.cases), int(absf(d.suspicion))]
	if _s.purse.dinner == _s.year:
		note = "Elle digère encore."
	elif _s.purse.cases < d.cases:
		note = "Il manque %s" % cases(d.cases - _s.purse.cases)
	dinner = _good("Dîner avec la presse", note)
	dinner.disabled = not Purse.can_dine(_s)
	dinner.pressed.connect(func(): acted.emit({"type": "dinner"}))
	grid.add_child(dinner)

static func _good(title: String, note: String) -> Button:
	var b := Style.button(title, note)
	b.add_theme_font_size_override("font_size", 16)
	b.custom_minimum_size = Vector2(270, 0)
	return b

## Le prix d'un objet, ou pourquoi on ne peut pas l'acheter.
func _why(g: Dictionary) -> String:
	if g.id in _s.purse.bought:
		return "À vous"
	if g.has("needs") and g.needs not in _s.purse.bought:
		return "Il faut d’abord : %s" % GameData.game_texts().purse.goods[g.needs].name
	if _s.purse.cases < g.cases:
		return "Il manque %s" % cases(g.cases - _s.purse.cases)
	return cases(g.cases) + (", Colère %s" % Labels.signed(g.anger) if g.has("anger") and State.is_democracy(_s) else "")
