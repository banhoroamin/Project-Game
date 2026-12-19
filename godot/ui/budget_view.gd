## Budget de l'année : impôts, dépenses, et ce que les deux conseillers en pensent.
## N'agit jamais sur la partie : il émet le budget choisi et la façon de le faire passer.
class_name BudgetView
extends VBoxContainer

signal voted(budget: Dictionary, mode: String)

const STEP := 0.5

var draft: Dictionary
var plus := {}
var minus := {}
var renew: Button
var adopt: Button
var force: Button
var _s: Dictionary
var _amounts := {}
var _total: Label
var _forecasts := {}
var _warning: Label

func _init(s: Dictionary) -> void:
	_s = s
	draft = s.budget.duplicate(true)
	add_theme_constant_override("separation", 3)
	var t: Dictionary = GameData.game_texts().budget
	var open: bool = s.budgetYear != s.year
	if not open:
		add_child(Style.label("Budget %d voté. Rendez-vous l’an prochain." % int(s.year), 16, Style.SOFT))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	actions.visible = open
	add_child(actions)
	add_child(Style.label("Impôts, en % de la richesse du pays", 18))
	for k in Budget.TAXES:
		_row("taxes", k, t.taxes[k], "", open)
	add_child(Style.label("Dépenses", 18))
	var needs := Budget.needs(s)
	for k in Budget.POSTS:
		_row("spending", k, t.posts[k], "attendu %s" % _tenth(needs[k]), open)
	_total = Style.label("", 16)
	add_child(_total)
	for who in ["offre", "demande"]:
		_forecasts[who] = Style.label("", 15)
		add_child(_forecasts[who])
	_warning = Style.label("", 16, Style.BAD)
	add_child(_warning)
	renew = Style.button("Reconduire le budget", "Sans débat")
	adopt = Style.button("")
	force = Style.button(Labels.force_name(s), Labels.force_cost(s), Style.FORCE)
	renew.pressed.connect(func(): voted.emit(_s.budget, "free"))
	adopt.pressed.connect(func(): voted.emit(draft, "free" if Budget.vote_cost(_s, draft).free else "negotiate"))
	force.pressed.connect(func(): voted.emit(draft, "force"))
	for b in [renew, adopt, force]:
		actions.add_child(b)
	_refresh()

static func _tenth(v: float) -> String:
	return ("%.1f" % v).replace(".", ",")

func _row(part: String, key: String, name_text: String, note: String, open: bool) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	var label := Style.label(name_text, 17, Style.INK, false)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	if note != "":
		row.add_child(Style.label(note, 14, Style.SOFT, false))
	var amount := Style.label("", 18, Style.INK, false)
	amount.custom_minimum_size = Vector2(52, 0)
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(amount)
	_amounts[key] = [part, amount]
	if not open:
		return
	minus[key] = _step_button("−", part, key, -STEP)
	plus[key] = _step_button("+", part, key, STEP)
	row.add_child(minus[key])
	row.add_child(plus[key])

func _step_button(sign_text: String, part: String, key: String, step: float) -> Button:
	var b := Style.button(sign_text)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.custom_minimum_size = Vector2(34, 0)
	b.add_theme_font_size_override("font_size", 16)
	for state in ["normal", "hover", "pressed", "focus"]:
		var box: StyleBoxFlat = Style.theme().get_stylebox(state, "Button").duplicate()
		box.set_content_margin_all(1)
		b.add_theme_stylebox_override(state, box)
	b.pressed.connect(func():
		var next := draft.duplicate(true)
		next[part][key] = maxf(0, next[part][key] + step)
		if Budget.valid(next):
			draft = next
			_refresh())
	return b

func _refresh() -> void:
	var t: Dictionary = GameData.game_texts().budget
	var needs := Budget.needs(_s)
	for key in _amounts:
		var v: float = draft[_amounts[key][0]][key]
		_amounts[key][1].text = _tenth(v)
		_amounts[key][1].add_theme_color_override("font_color", Style.BAD if needs.has(key) and v < needs[key] - 0.25 else Style.INK)
	var preview := _s.duplicate()
	preview.budget = draft
	var deficit := Budget.deficit(preview)
	_total.text = "Recettes %s. Dépenses %s, dont %s d’intérêts.\n%s %s. %s" % [
		_tenth(Budget.receipts(preview)), _tenth(Budget.spending_total(preview) + Budget.interest(preview)), _tenth(Budget.interest(preview)),
		"Déficit" if deficit >= 0 else "Excédent", _tenth(absf(deficit)), t.deficit if deficit > 4 else (t.surplus if deficit < -1 else "")]
	var forecast := Advisors.forecast(_s, draft)
	var taxes := Budget.taxes_total(preview) - Budget.taxes_total(_s)
	var spending := Budget.spending_total(preview) - Budget.spending_total(_s)
	var moods := {"offre": "up" if taxes > 0.1 else ("down" if taxes < -0.1 else "same"), "demande": "up" if spending > 0.1 else ("down" if spending < -0.1 else "same")}
	for who in _forecasts:
		_forecasts[who].text = "%s : croissance %s %%, dette %s %%. %s" % [t.advisors[who].name, Labels.signed(forecast[who].growth), Labels.whole(forecast[who].debt), t.advisors[who][moods[who]]]
	var ceiling := Budget.debt_ceiling(_s)
	_warning.text = t.lenders if maxf(forecast.offre.debt, forecast.demande.debt) > ceiling else ""
	_warning.visible = _warning.text != ""
	var cost := Budget.vote_cost(_s, draft)
	var changed := Budget.change_size(_s.budget, draft) > 0.01
	renew.visible = not changed
	adopt.visible = changed
	adopt.text = "Adopter\nSans débat" if cost.free else "Négocier\nCapital −%d" % int(cost.capital)
	adopt.disabled = not cost.free and not _s.unlimited and _s.vars.capital < cost.capital
	force.visible = changed and not cost.free
