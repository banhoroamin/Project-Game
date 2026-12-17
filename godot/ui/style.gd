## Apparence de l'interface : papier clair, encre bleu nuit, comme la version navigateur.
class_name Style
extends RefCounted

const PAPER := Color("edf3f1")
const INK := Color("1b2c3d")
const SOFT := Color("4d5f6e")
const GOOD := Color("23664a")
const BAD := Color("a8321c")
const FORCE := Color("ab1560")
const GOLD := Color("d9a441")

static var _theme: Theme

static func box(bg: Color, border := INK, width := 2, margin := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_content_margin_all(margin)
	return s

static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font_size = 18
	t.set_color("font_color", "Label", INK)
	t.set_stylebox("panel", "PanelContainer", box(PAPER, INK, 3, 18))
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var bg := Color.WHITE if state != "hover" else Color("dbe7e6")
		if state == "pressed":
			bg = Color("c9dad8")
		var b := box(bg, INK if state != "disabled" else Color("9aa6ae"), 2, 8)
		if state == "focus":
			b.bg_color = Color(0, 0, 0, 0)
			b.border_color = GOLD
			b.set_border_width_all(3)
		t.set_stylebox(state, "Button", b)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(c, "Button", INK)
	t.set_color("font_disabled_color", "Button", Color("8b979f"))
	t.set_stylebox("normal", "LineEdit", box(Color.WHITE, INK, 2, 8))
	t.set_stylebox("focus", "LineEdit", box(Color(0, 0, 0, 0), GOLD, 3, 8))
	t.set_color("font_color", "LineEdit", INK)
	t.set_stylebox("panel", "TabContainer", box(PAPER, INK, 0, 6))
	t.set_color("font_selected_color", "TabContainer", Color.WHITE)
	t.set_color("font_unselected_color", "TabContainer", INK)
	t.set_color("font_hovered_color", "TabContainer", INK)
	t.set_stylebox("tab_selected", "TabContainer", box(INK, INK, 0, 8))
	t.set_stylebox("tab_unselected", "TabContainer", box(PAPER, INK, 0, 8))
	t.set_stylebox("tab_hovered", "TabContainer", box(Color("dbe7e6"), INK, 0, 8))
	_theme = t
	return t

static func label(text: String, size := 18, color := INK, wrap := true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

## Effets en couleur : vert s'ils aident, rouge s'ils nuisent.
static func parts(list: Array, none: String) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.add_theme_color_override("default_color", SOFT)
	if list.is_empty():
		r.text = none
	else:
		r.text = ",  ".join(list.map(func(p): return "[color=#%s]%s[/color]" % [(GOOD if p.good else BAD).to_html(false), p.text]))
	return r

static func button(text: String, sub := "", accent := INK) -> Button:
	var b := Button.new()
	b.text = text if sub == "" else "%s\n%s" % [text, sub]
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_color_override("font_color", accent)
	b.add_theme_color_override("font_hover_color", accent)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b
