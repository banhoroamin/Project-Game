## Tableau de bord : tout ce que le pays possède, et ce qui a changé depuis l'an dernier.
## Première étape du Conseil, ou en promenade avec la touche Tab.
class_name Dashboard
extends VBoxContainer

signal next
signal quest(action: String)
signal resign

## Une hausse de ces valeurs est une mauvaise nouvelle.
const BAD_UP := ["debt", "deficit", "unemployment", "anger", "corruption", "rank"]
const MOODS := [[25, "glaciale"], [45, "froide"], [60, "correcte"], [80, "cordiale"], [101, "fusionnelle"]]

## Flèche de chaque valeur qui a bougé, par clé.
var marks := {}
var _s: Dictionary
var _change: Dictionary

static func allowed(phase: String, screen_open: bool) -> bool:
	return phase == "season" and not screen_open

func _init(s: Dictionary, in_council: bool) -> void:
	_s = s
	_change = Snapshot.changes(s)
	var v: Dictionary = s.vars
	var now := Snapshot.take(s)
	var hidden: bool = s.country.institutions.angerHidden
	add_theme_constant_override("separation", 10)
	var head := HBoxContainer.new()
	add_child(head)
	var title := Style.label("%s, %d" % [s.country.name, int(s.year)], 28, Style.INK, false)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(Style.label(Labels.tier_name(s), 22, Style.FORCE, false))
	add_child(Style.label(_headline(), 18, Style.SOFT))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	add_child(grid)
	var wealth := _block(grid, "Richesse")
	_row(wealth, "gdp", "Par habitant", "%s $" % Labels.whole(v.gdp))
	_row(wealth, "growth", "Croissance", "%s %%" % (Labels.signed(s.growth) if absf(s.growth) >= 0.05 else "0"))
	_row(wealth, "unemployment", "Chômage", "%s %%" % Labels.number(v.unemployment))
	_row(wealth, "rank", "Rang mondial", Labels.rank_text(int(now.rank)))
	var money := _block(grid, "Argent, en % de la richesse")
	_row(money, "debt", "Dette" if v.debt >= 0 else "Réserves", Labels.number(absf(v.debt)))
	_row(money, "ceiling", "Limite des prêteurs", Labels.whole(now.ceiling))
	_row(money, "receipts", "Recettes", Labels.number(now.receipts))
	_row(money, "spending", "Dépenses", Labels.number(now.spending))
	_row(money, "deficit", "Déficit" if now.deficit >= 0 else "Excédent", Labels.number(absf(now.deficit)))
	var power := _block(grid, "Pouvoir")
	_row(power, "capital", "Capital", "%s sur %d" % [Labels.number(v.capital), int(GameData.rules().maxCapital)])
	_row(power, "stability", "Stabilité", Labels.whole(v.stability))
	_row(power, "anger", "Colère", "Non disponible" if hidden else Labels.whole(v.anger))
	_row(power, "trust", "Confiance", Labels.whole(v.trust))
	_row(power, "corruption", "Corruption", Labels.whole(v.corruption))
	_row(power, "", "Prochaine élection", "aucune" if s.nextElection == null else "fin %d" % (int(s.nextElection) - 1))
	var know := _block(grid, "Savoir et ressources")
	for k in ["education", "works", "energy", "materials", "chips", "software"]:
		_row(know, k, Labels.VAR_LABELS[k], Labels.whole(v[k]))
	var world := _block(grid, "Monde")
	for k in State.BLOCS:
		_row(world, k, Labels.VAR_LABELS[k], "%s, %s" % [_mood(v[k]), Labels.whole(v[k])])
	_current(_block(grid, "En cours"), in_council)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	var go := Style.button(_next_text(in_council), "", Style.FORCE)
	go.pressed.connect(func(): next.emit())
	row.add_child(go)
	if in_council:
		if s.goal != null:
			var drop := Style.button("Abandonner la quête", "", Style.SOFT)
			drop.pressed.connect(func(): quest.emit("abandon"))
			row.add_child(drop)
		row.add_child(_resign_button())

func _next_text(in_council: bool) -> String:
	if not in_council:
		return "Reprendre la promenade"
	return "Ouvrir les dossiers" if _s.budgetYear == _s.year else "Passer au budget"

static func _mood(v: float) -> String:
	for m in MOODS:
		if v < m[0]:
			return m[1]
	return MOODS[-1][1]

func _headline() -> String:
	var t: Dictionary = GameData.game_texts().dashboard
	if _s.last == null:
		return t.first
	var h := Snapshot.headline(_s)
	var parts := []
	for side in ["best", "worst"]:
		if h[side] != null:
			parts.append("%s : %s" % [t[side], "%s %s" % [t.names[h[side]], Labels.signed(_change[h[side]])]])
	return t.calm if parts.is_empty() else ". ".join(parts) + "."

func _block(parent: Control, title: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Style.box(Color.WHITE, Color("bccdd0"), 2, 12))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(340, 0)
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	panel.add_child(box)
	box.add_child(Style.label(title, 19, Style.INK, false))
	return box

func _row(parent: Control, key: String, name_text: String, value: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var l := Style.label(name_text, 16, Style.SOFT, false)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	row.add_child(Style.label(value, 18, Style.INK, false))
	var mark := _mark(key)
	mark.custom_minimum_size = Vector2(66, 0)
	row.add_child(mark)

## Flèche et écart sur un an, ou une place vide pour garder les chiffres alignés.
func _mark(key: String) -> Control:
	var change: float = _change.get(key, 0.0)
	var text := Labels.number(absf(change))
	if key == "gdp" and not _change.is_empty():
		change = (_s.vars.gdp / _s.last.gdp - 1) * 100
		text = "%s %%" % Labels.number(absf(change))
	if absf(change) < 0.05 or (key == "anger" and _s.country.institutions.angerHidden):
		return Control.new()
	# Un meilleur rang est un nombre plus petit : la flèche monte quand on gagne des places.
	var up := change < 0 if key == "rank" else change > 0
	var good := change < 0 if key in BAD_UP else change > 0
	if key == "spending":
		good = true   # dépenser plus n'est ni bien ni mal : le déficit le dira
	var color := Style.SOFT if key == "spending" else (Style.GOOD if good else Style.BAD)
	marks[key] = {"up": up, "good": good}
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.add_child(Arrow.new(up, color))
	row.add_child(Style.label(text, 15, color, false))
	return row

## Les mesures qui arrivent, la quête et le dossier gardé.
func _current(box: VBoxContainer, in_council: bool) -> void:
	if _s.offer != null and in_council:
		var w := Labels.quest_text(_s, _s.offer)
		box.add_child(Style.label("Quête proposée : %s" % w.name, 16, Style.FORCE))
		box.add_child(Style.label("%s (%s)." % [w.target, w.now], 14))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		box.add_child(row)
		for choice in [["Accepter", "accept"], ["Refuser", "refuse"]]:
			var b := Style.button(choice[0])
			b.add_theme_font_size_override("font_size", 15)
			b.pressed.connect(func(): quest.emit(choice[1]))
			row.add_child(b)
	elif _s.goal != null:
		var w: Dictionary = Labels.goal_text(_s)
		box.add_child(Style.label("Quête : %s" % w.name, 16, Style.FORCE))
		box.add_child(Style.label("%s (%s)." % [w.target, w.now], 14))
	var coming: Array = _s.pending.duplicate()
	coming.sort_custom(func(a, b): return a.year < b.year)
	var room := 2 if _s.offer != null and in_council else 3
	for p in coming.slice(0, room):
		box.add_child(Style.label("%s : fin %d" % [Labels.source_label(p.source), int(p.year) - 1], 15, Style.SOFT))
	if coming.size() > room:
		box.add_child(Style.label("et %d de plus" % (coming.size() - room), 15, Style.SOFT))
	if _s.desk != null and _s.desk.kept != null:
		box.add_child(Style.label("Dossier gardé : %s" % Labels.words(_s.desk.kept).name, 15, Style.SOFT))
	if box.get_child_count() == 1:
		box.add_child(Style.label(GameData.game_texts().dashboard.idle, 15, Style.SOFT))

## Quitter le pouvoir termine la partie : il faut cliquer deux fois.
func _resign_button() -> Button:
	var b := Style.button("Quitter le pouvoir", "", Style.SOFT)
	var sure := [false]
	b.pressed.connect(func():
		if sure[0]:
			resign.emit()
		sure[0] = true
		b.text = "Quitter le pouvoir pour de bon ? Cliquez encore.")
	return b

## Petit triangle dessiné : les flèches n'existent pas dans toutes les polices.
class Arrow extends Control:
	var _up: bool
	var _color: Color

	func _init(up: bool, color: Color) -> void:
		_up = up
		_color = color
		custom_minimum_size = Vector2(11, 11)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(0, 10), Vector2(5.5, 1), Vector2(11, 10)] if _up else [Vector2(0, 1), Vector2(11, 1), Vector2(5.5, 10)]), _color)
