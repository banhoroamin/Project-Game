## Le Conseil des ministres, une étape à la fois : l'affaire de l'année, le budget, puis les dossiers.
## N'agit jamais sur la partie : il émet les choix du joueur.
class_name Council
extends PanelContainer

signal decided(id: String, mode: String)
signal kept(id: String)
signal answered(choice: String)
signal leave
signal resign
signal quest(action: String)
signal voted(budget: Dictionary, mode: String)

var step := ""
var event_view: EventView = null
var budget_choice: BudgetChoice = null
var desk_view: DeskView = null
var _body: VBoxContainer

func _init() -> void:
	theme = Style.theme()
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 12)
	scroll.add_child(_body)
	# La hauteur dépend du contenu : on replace le panneau dès qu'il change.
	_body.minimum_size_changed.connect(_place)

## Ouvre l'étape demandée, ou celle qui s'impose : l'événement d'abord, le budget avant les dossiers.
func open(s: Dictionary, wanted := "") -> void:
	step = wanted
	if s.event != null:
		step = "event"
	elif s.budgetYear != s.year:
		step = "budget"
	elif step in ["", "event", "budget"]:
		step = "desk"
	event_view = null
	budget_choice = null
	desk_view = null
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	match step:
		"event":
			event_view = EventView.new(s)
			event_view.answered.connect(func(choice): answered.emit(choice))
			_body.add_child(event_view)
		"budget":
			budget_choice = BudgetChoice.new(s)
			budget_choice.voted.connect(func(b, mode): voted.emit(b, mode))
			_body.add_child(budget_choice)
		"desk":
			desk_view = DeskView.new(s)
			desk_view.decided.connect(func(id, mode): decided.emit(id, mode))
			desk_view.kept.connect(func(id): kept.emit(id))
			_body.add_child(desk_view)
			_body.add_child(_footer(s))
	_place()

## Les dossiers s'étalent en bas, le bureau reste visible au-dessus. Le reste se range à droite.
func _place() -> void:
	if step == "desk":
		set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		offset_left = 16
		offset_right = -16
		offset_bottom = -16
		offset_top = -16 - minf(_body.get_combined_minimum_size().y + 42, 610)
	else:
		set_anchors_preset(Control.PRESET_RIGHT_WIDE)
		offset_left = -616
		offset_right = -16
		offset_top = 86
		offset_bottom = -16

func _footer(s: Dictionary) -> Control:
	var box := VBoxContainer.new()
	if s.offer != null:
		box.add_child(_offer(s))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var out := Style.button("Sortir sur le terrain", "", Style.FORCE)
	out.pressed.connect(func(): leave.emit())
	row.add_child(out)
	if s.goal != null:
		var drop := Style.button("Abandonner la quête « %s »" % Labels.goal_text(s).name, "", Style.SOFT)
		drop.pressed.connect(func(): quest.emit("abandon"))
		row.add_child(drop)
	row.add_child(_resign_button())
	return box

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
