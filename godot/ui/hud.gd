## Bandeau du haut (l'essentiel seulement, le reste est au tableau de bord), message du moment et touche à presser.
class_name Hud
extends Control

var _where: Label
var _tier: Label
var _values := {}
var _key: Label
var _message: Label
var _prompt: Label
var _message_left := 0.0

func _init() -> void:
	theme = Style.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar := PanelContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.add_theme_stylebox_override("panel", Style.box(Style.PAPER, Style.INK, 0, 10))
	add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 34)
	bar.add_child(row)
	_where = Style.label("", 22, Style.INK, false)
	row.add_child(_where)
	_tier = Style.label("", 20, Style.FORCE, false)
	row.add_child(_tier)
	for k in ["capital", "debt", "stability", "anger"]:
		_values[k] = Style.label("", 20, Style.INK, false)
		row.add_child(_values[k])
	_key = Style.label("Tab : tableau de bord", 16, Style.SOFT, false)
	_key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_key.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(_key)
	_message = Style.label("", 20, Style.INK)
	_message.add_theme_stylebox_override("normal", Style.box(Color(Style.PAPER, 0.95), Style.INK, 2, 12))
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_message.custom_minimum_size = Vector2(720, 0)
	_message.position = Vector2(-360, 84)
	_message.visible = false
	add_child(_message)
	_prompt = Style.label("", 20, Color.WHITE, false)
	_prompt.add_theme_stylebox_override("normal", Style.box(Color(Style.INK, 0.85), Style.INK, 0, 10))
	_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_prompt.position.y = -40
	_prompt.visible = false
	add_child(_prompt)

func show_state(s: Dictionary) -> void:
	_where.text = "%s, %s" % [s.country.name, ("fin %d" % (int(s.year) - 1)) if s.over != null or s.fall != null else str(int(s.year))]
	_tier.text = Labels.tier_name(s)
	var debt: float = s.vars.debt
	_values.capital.text = "Capital %s" % Labels.number(s.vars.capital)
	_values.debt.text = "%s %s %%" % ["Dette" if debt >= 0 else "Réserves", Labels.whole(absf(debt))]
	_values.stability.text = "Stabilité %s" % Labels.whole(s.vars.stability)
	_values.anger.text = "Colère  Non disponible" if s.country.institutions.angerHidden else "Colère %s" % Labels.whole(s.vars.anger)

## Le rappel de la touche n'a de sens qu'en promenade.
func walking(on: bool) -> void:
	_key.visible = on

func say(text: String, seconds := 6.0) -> void:
	_message.text = text
	_message.visible = true
	_message_left = seconds

## Pendant le Conseil, le message se range à gauche du panneau au lieu de passer derrière.
func beside_council(on: bool) -> void:
	_message.custom_minimum_size.x = 560 if on else 720
	_message.size.x = _message.custom_minimum_size.x
	_message.set_anchors_preset(Control.PRESET_TOP_LEFT if on else Control.PRESET_CENTER_TOP)
	_message.offset_left = 24.0 if on else -360.0
	_message.offset_top = 84

func quiet() -> void:
	_message_left = 0.0
	_message.visible = false

func prompt(text: String) -> void:
	_prompt.text = text
	_prompt.visible = text != ""

func _process(delta: float) -> void:
	if _message_left > 0:
		_message_left -= delta
		if _message_left <= 0:
			_message.visible = false
