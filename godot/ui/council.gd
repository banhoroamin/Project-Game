## Le Conseil des ministres, une étape à la fois : l'affaire de l'année, le tableau de bord,
## le budget, puis les dossiers.
## N'agit jamais sur la partie : il émet les choix du joueur.
class_name Council
extends PanelContainer

signal decided(id: String, mode: String)
signal kept(id: String)
signal answered(choice: String)
signal leave
## L'étape a changé : le décor se tourne pour rester visible.
signal stepped(step: String)
signal resign
signal quest(action: String)
signal acted(action: Dictionary)
signal voted(budget: Dictionary, mode: String)

var step := ""
var event_view: EventView = null
var budget_choice: BudgetChoice = null
var desk_view: DeskView = null
var _body: VBoxContainer
var _s: Dictionary
## Année dont on a déjà vu le tableau de bord, avec la graine du pays.
var _seen := ""
var _page := "fill"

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

## Ouvre l'étape demandée, ou celle qui s'impose : l'événement d'abord, puis le tableau de bord une fois
## par an, et le budget avant les dossiers.
func open(s: Dictionary, wanted := "") -> void:
	_s = s
	var page := "%d:%d" % [int(s.country.seed), int(s.year)]
	if s.event != null:
		step = "event"
	elif wanted == "dashboard" or (wanted == "" and _seen != page):
		step = "dashboard"
		_seen = page
	elif s.budgetYear != s.year:
		step = "budget"
	else:
		step = "desk" if wanted in ["", "event", "budget"] else wanted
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
		"dashboard":
			var board := Dashboard.new(s, true)
			board.next.connect(func(): open(_s, "budget"))
			board.quest.connect(func(action): quest.emit(action))
			board.resign.connect(func(): resign.emit())
			_body.add_child(board)
		"budget":
			budget_choice = BudgetChoice.new(s)
			budget_choice.voted.connect(func(b, mode): voted.emit(b, mode))
			_body.add_child(budget_choice)
			_body.add_child(_board_button())
		"desk":
			desk_view = DeskView.new(s)
			desk_view.decided.connect(func(id, mode): decided.emit(id, mode))
			desk_view.kept.connect(func(id): kept.emit(id))
			_body.add_child(desk_view)
			_body.add_child(_footer())
		"drawer":
			var drawer := DrawerView.new(s, _page)
			drawer.acted.connect(func(action): acted.emit(action))
			drawer.turned.connect(func(page):
				_page = page
				open(_s, "drawer"))
			drawer.close.connect(func(): open(_s, "desk"))
			_body.add_child(drawer)
	_place()
	stepped.emit(step)

## Les dossiers s'étalent en bas, le bureau reste visible au-dessus. Le tableau de bord prend tout l'écran.
func _place() -> void:
	match step:
		"desk":
			set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
			offset_top = -16 - minf(_body.get_combined_minimum_size().y + 42, 610)
		"dashboard":
			set_anchors_preset(Control.PRESET_FULL_RECT)
			offset_top = 80
		_:
			set_anchors_preset(Control.PRESET_RIGHT_WIDE)
			offset_top = 86
	offset_left = 16 if step in ["desk", "dashboard"] else -616
	offset_right = -16
	offset_bottom = -16

func _board_button() -> Button:
	var b := Style.button("Tableau de bord", "", Style.SOFT)
	b.pressed.connect(func(): open(_s, "dashboard"))
	return b

func _footer() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var out := Style.button("Sortir sur le terrain", "", Style.FORCE)
	out.pressed.connect(func(): leave.emit())
	row.add_child(out)
	row.add_child(_board_button())
	var drawer := Style.button("Le tiroir du bas", "", Style.SOFT)
	drawer.pressed.connect(func(): open(_s, "drawer"))
	row.add_child(drawer)
	return row
