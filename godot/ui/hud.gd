## Bandeau du haut (jauges, budget, quête), message du moment et touche à presser.
class_name Hud
extends Control

var _where: Label
var _gauges := {}
var _tier: Label
var _money: Label
var _goal: Label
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
	row.add_theme_constant_override("separation", 20)
	bar.add_child(row)
	_where = Style.label("", 20, Style.INK, false)
	row.add_child(_where)
	_tier = Style.label("", 15, Style.FORCE, false)
	row.add_child(_tier)
	for k in ["prosperity", "autonomy", "stability", "anger"]:
		var box := VBoxContainer.new()
		box.custom_minimum_size = Vector2(106, 0)
		var l := Style.label("", 15, Style.INK, false)
		var p := ProgressBar.new()
		p.show_percentage = false
		p.custom_minimum_size = Vector2(106, 8)
		var fill := StyleBoxFlat.new()
		fill.bg_color = Style.BAD if k == "anger" else Style.INK
		p.add_theme_stylebox_override("fill", fill)
		box.add_child(l)
		box.add_child(p)
		row.add_child(box)
		_gauges[k] = [l, p]
	_money = Style.label("", 15, Style.SOFT, false)
	row.add_child(_money)
	_goal = Style.label("", 15, Style.INK, false)
	_goal.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_goal.clip_text = true
	row.add_child(_goal)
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
	var g := State.gauges(s)
	var hidden: bool = s.country.institutions.angerHidden
	_where.text = "%s\n%s" % [s.country.name, ("Fin %d" % (int(s.year) - 1)) if s.over != null or s.fall != null else str(int(s.year))]
	_tier.text = "%s\n%s" % [Labels.tier_name(s), Labels.rank_text(Tiers.rank(s))]
	for k in _gauges:
		var masked: bool = k == "anger" and hidden
		_gauges[k][0].text = "%s  %s" % [Labels.GAUGE_LABELS[k], "Non disponible" if masked else str(roundi(g[k]))]
		_gauges[k][1].value = 0.0 if masked else g[k]
	var debt: float = s.vars.debt
	_money.text = "%s %s %%\nCapital %s" % ["Dette" if debt >= 0 else "Réserves", Labels.whole(absf(debt)), Labels.number(s.vars.capital)]
	var goal: Variant = Labels.goal_text(s)
	_goal.text = "" if goal == null else "%s (%s)\n%s" % [goal.name, goal.now, goal.target]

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
