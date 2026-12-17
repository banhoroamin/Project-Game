## Écran centré sur fond assombri : fiche, arrivée, bilan, fin.
class_name Card
extends Control

var body: VBoxContainer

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
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	panel.add_child(body)

func line(text: String, size := 18, color := Style.INK) -> Label:
	var l := Style.label(text, size, color)
	body.add_child(l)
	return l

func action(text: String, sub := "", accent := Style.INK) -> Button:
	var b := Style.button(text, sub, accent)
	body.add_child(b)
	return b
