## Écran centré sur fond assombri : fiche, arrivée, bilan, fin.
class_name Card
extends Control

var body: VBoxContainer
## Sous le texte : reste visible quand le texte défile.
var footer: VBoxContainer
var _scroll: ScrollContainer

func _init(width := 640.0, dim := true) -> void:
	theme = Style.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if dim:
		var shade := ColorRect.new()
		shade.color = Color(0.06, 0.1, 0.14, 0.45)
		shade.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, 0)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	_scroll.add_child(body)
	footer = VBoxContainer.new()
	column.add_child(footer)
	body.minimum_size_changed.connect(_fit)
	resized.connect(_fit)

## La carte grandit avec son texte, puis défile quand l'écran est plein.
func _fit() -> void:
	if is_inside_tree():
		var room := size.y - footer.get_combined_minimum_size().y - 80
		_scroll.custom_minimum_size.y = clampf(body.get_combined_minimum_size().y, 0, maxf(120, room))

func line(text: String, size := 18, color := Style.INK) -> Label:
	var l := Style.label(text, size, color)
	body.add_child(l)
	return l

func action(text: String, sub := "", accent := Style.INK, below := false) -> Button:
	var b := Style.button(text, sub, accent)
	(footer if below else body).add_child(b)
	return b
