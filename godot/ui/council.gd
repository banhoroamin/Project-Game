## Le Conseil des ministres : d'abord l'affaire urgente de l'année, puis les mesures par domaine.
## N'agit jamais sur la partie : il émet les choix du joueur.
class_name Council
extends PanelContainer

signal decided(id: String, mode: String)
signal answered(choice: String)
signal leave
signal resign
signal quest(action: String)
signal voted(budget: Dictionary, mode: String)

## Carte de chaque mesure affichée, par identifiant.
var cards := {}
var event_panel: Control = null
var budget_view: BudgetView = null
var tabs: TabContainer = null
var _year := -1
var _body: VBoxContainer

func _init() -> void:
	theme = Style.theme()
	custom_minimum_size = Vector2(560, 0)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 12)
	scroll.add_child(_body)

func open(s: Dictionary) -> void:
	cards.clear()
	# Après une décision, on reste sur le même onglet. Le budget voté laisse la place aux mesures.
	var tab: int = tabs.current_tab if tabs != null and _year == int(s.year) else 0
	if tab == 0 and s.budgetYear == s.year:
		tab = 1
	_year = int(s.year)
	event_panel = null
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	_body.add_child(Style.label("Conseil des ministres, %d" % int(s.year), 30))
	if s.event != null:
		event_panel = _event(s)
		_body.add_child(event_panel)
		return
	if s.offer != null:
		_body.add_child(_offer(s))
	tabs = TabContainer.new()
	tabs.custom_minimum_size = Vector2(0, 460)
	_body.add_child(tabs)
	budget_view = BudgetView.new(s)
	budget_view.name = "Budget"
	budget_view.voted.connect(func(b, mode): voted.emit(b, mode))
	tabs.add_child(budget_view)
	for domain in GameData.game_texts().domains:
		var list := VBoxContainer.new()
		list.name = GameData.game_texts().domains[domain]
		list.add_theme_constant_override("separation", 10)
		tabs.add_child(list)
		for d in GameData.rules().decisions:
			if d.domain == domain and Turn.available(s, d) and Turn.options(s, d.id).reason != "desk":
				var card := _card(s, d)
				cards[d.id] = card
				list.add_child(card)
				if d.has("tierMin") or d.has("tierMax"):
					list.move_child(card, 0)   # les mesures rares d'abord
	tabs.current_tab = tab
	var out := Style.button("Sortir sur le terrain", "La saison commence : le pays vous attend.")
	out.pressed.connect(func(): leave.emit())
	_body.add_child(out)
	if s.goal != null:
		var drop := Style.button("Abandonner la quête « %s »" % Labels.goal_text(s).name, "", Style.SOFT)
		drop.pressed.connect(func(): quest.emit("abandon"))
		_body.add_child(drop)
		_body.add_child(Style.parts(Labels.effect_parts(GameData.rules().quests.failed, s.country.institutions.angerHidden), ""))
	_body.add_child(_resign_button())

## Quête proposée : on peut accepter, refuser, ou l'ignorer jusqu'à la fin de l'année.
func _offer(s: Dictionary) -> Control:
	var w := Labels.quest_text(s, s.offer)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Style.box(Color("fff8e6"), Style.GOLD, 2, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	box.add_child(Style.label("Quête proposée : %s" % w.name, 21))
	box.add_child(Style.label("%s. Aujourd’hui : %s." % [w.target, w.now], 16))
	box.add_child(Style.label(w.pitch, 16, Style.SOFT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var yes := Style.button("Accepter")
	yes.pressed.connect(func(): quest.emit("accept"))
	row.add_child(yes)
	var no := Style.button("Refuser poliment")
	no.pressed.connect(func(): quest.emit("refuse"))
	row.add_child(no)
	return panel

## Quitter le pouvoir termine la partie : il faut cliquer deux fois.
func _resign_button() -> Button:
	var b := Style.button("Quitter le pouvoir", "", Style.SOFT)
	var sure := [false]
	b.pressed.connect(func():
		if sure[0]:
			resign.emit()
		sure[0] = true
		b.text = "Quitter le pouvoir pour de bon ? Cliquez encore une fois.")
	return b

func _event(s: Dictionary) -> Control:
	var e: Dictionary = Turn.current_event(s)
	var w := Labels.event_words(e.id, s)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	var good: bool = e.get("good", false)
	box.add_child(Style.label("Une bonne nouvelle" if good else "Une affaire urgente", 24, Style.GOOD if good else Style.FORCE))
	box.add_child(Style.label(w.text, 19))
	for choice in ["a", "b"]:
		var possible := Turn.can_answer(s, choice)
		var b := Style.button(w[choice])
		b.disabled = not possible
		b.pressed.connect(func(): answered.emit(choice))
		box.add_child(b)
		box.add_child(Style.parts(Labels.effect_parts(e[choice], s.country.institutions.angerHidden), "Aucun effet officiel"))
		if not possible:
			box.add_child(Style.label("Vous n’en avez pas les moyens.", 16, Style.SOFT))
	return box

## Ce qu'on dit d'une mesure qu'on ne peut pas prendre maintenant (traduit de panels.tsx).
static func status(s: Dictionary, d: Dictionary, o: Dictionary) -> String:
	var work: Variant = null
	for p in s.pending:
		if p.source == d.id:
			work = p
			break
	var closed: bool = o.reason in ["pause", "regime"]
	if o.reason == "regime": return "Impossible sous ce régime."
	if work != null: return "En cours, effet fin %d." % (int(work.year) - 1)
	if d.get("election", false) and s.nextElection != null and s.nextElection == s.year + 1 and closed: return "Vote à la fin de %d." % int(s.year)
	if o.until != null: return "De nouveau possible en %d." % int(o.until)
	return "Déjà fait." if closed else ""

static func _years(n: int) -> String:
	return "%d an%s" % [n, "s" if n > 1 else ""]

func _card(s: Dictionary, d: Dictionary) -> Control:
	var o := Turn.options(s, d.id)
	var w: Dictionary = Labels.words(d.id)
	var hidden: bool = s.country.institutions.angerHidden
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Style.box(Color.WHITE, Color("bccdd0"), 2, 12))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	box.add_child(Style.label(w.name, 21))
	var why := status(s, d, o)
	if o.reason in ["pause", "regime"]:
		box.add_child(Style.label(why, 16, Style.SOFT))
		panel.modulate = Color(1, 1, 1, 0.7)
		return panel
	box.add_child(Style.label(Labels.cost_text(d.cost), 16, Style.SOFT))
	if d.get("election", false):
		box.add_child(Style.parts([{"good": true, "text": "victoire, capital %s" % Labels.signed(GameData.rules().elections.capital)}, {"good": false, "text": "défaite, départ ou crise"}], ""))
	else:
		var row := HBoxContainer.new()
		row.add_child(Style.label("Dans %s :" % _years(int(Turn.delay_of(s, d))), 16, Style.SOFT, false))
		var effects := Style.parts(Labels.effect_parts(Turn.effects_of(s, d), hidden), "aucun effet officiel")
		effects.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(effects)
		box.add_child(row)
	box.add_child(Style.label(w.pitch, 16, Style.SOFT))
	if o.reason == "budget":
		box.add_child(Style.label("Vos prêteurs refusent.", 16, Style.BAD))
		return panel
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	box.add_child(actions)
	var capital := Turn.capital_cost(s, d)
	var talk := Style.button("Négocier" if capital < 0 else "Décider", "Capital %s" % Labels.signed(capital) if capital != 0 else "Sans débat")
	talk.disabled = not o.negotiate
	talk.pressed.connect(func(): decided.emit(d.id, "negotiate"))
	actions.add_child(talk)
	if o.force:
		var force := Style.button(Labels.force_name(s), Labels.force_cost(s), Style.FORCE)
		force.pressed.connect(func(): decided.emit(d.id, "force"))
		actions.add_child(force)
	return panel
