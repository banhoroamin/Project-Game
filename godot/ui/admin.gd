## Mode admin : ressources illimitées, valeurs et événements à la demande. Marque la partie « test ».
class_name AdminPanel
extends PanelContainer

signal changed(state: Dictionary)

var _state: Dictionary
var _unlimited: CheckBox
var _var: OptionButton
var _value: SpinBox
var _event: OptionButton
var _error: Label

func _init() -> void:
	theme = Style.theme()
	set_anchors_preset(Control.PRESET_CENTER_LEFT)
	position = Vector2(16, -160)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)
	box.add_child(Style.label("Mode admin", 22, Style.FORCE, false))
	var note := Style.label(GameData.game_texts().adminOn, 14, Style.SOFT)
	note.custom_minimum_size = Vector2(300, 0)
	box.add_child(note)
	_unlimited = CheckBox.new()
	_unlimited.text = "Ressources illimitées"
	_unlimited.add_theme_color_override("font_color", Style.INK)
	_unlimited.toggled.connect(func(on): _emit(Admin.set_unlimited(_state, on)))
	box.add_child(_unlimited)
	var row := HBoxContainer.new()
	box.add_child(row)
	_var = OptionButton.new()
	for name in State.VARS:
		_var.add_item(name)
	_var.item_selected.connect(func(_i): _value.value = _state.vars.get(_var.get_item_text(_var.selected), 0.0))
	row.add_child(_var)
	_value = SpinBox.new()
	_value.min_value = -1e12
	_value.max_value = 1e12
	_value.step = 0.1
	row.add_child(_value)
	var apply := Style.button("Changer")
	apply.pressed.connect(func(): _emit(Admin.set_var(_state, _var.get_item_text(_var.selected), _value.value)))
	box.add_child(apply)
	_event = OptionButton.new()
	for e in GameData.rules().events:
		_event.add_item(e.id)
	_event.add_item("scandale")
	box.add_child(_event)
	var fire := Style.button("Déclencher l’événement")
	fire.pressed.connect(func(): _emit(Admin.trigger_event(_state, _event.get_item_text(_event.selected))))
	box.add_child(fire)
	_error = Style.label("", 14, Style.BAD)
	box.add_child(_error)

func show_state(s: Dictionary) -> void:
	_state = s
	_unlimited.set_pressed_no_signal(s.get("unlimited", false))
	_value.value = s.vars.get(_var.get_item_text(_var.selected), 0.0)

func _emit(result: Dictionary) -> void:
	if result.has("error"):
		_error.text = result.error
		return
	_error.text = ""
	_state = result
	changed.emit(result)
