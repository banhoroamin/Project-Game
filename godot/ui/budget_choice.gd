## Le budget en trois choix : reconduire, se serrer la ceinture, dépenser plus. Le détail reste à un clic.
class_name BudgetChoice
extends VBoxContainer

signal voted(budget: Dictionary, mode: String)

var renew: Button
var tighten: Button
var spend: Button
var details: Button
## Réglage ligne par ligne, seulement quand on l'a demandé.
var detail: BudgetView = null
var _s: Dictionary

func _init(s: Dictionary) -> void:
	_s = s
	add_theme_constant_override("separation", 12)
	_simple()

func _clear() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	detail = null
	renew = null

static func _balance(s: Dictionary, budget: Dictionary) -> String:
	var after := s.duplicate()
	after.budget = budget
	var deficit := Budget.deficit(after)
	return "%s prévu : %s %% de la richesse" % ["Déficit" if deficit >= 0 else "Excédent", Labels.number(absf(deficit))]

func _simple() -> void:
	_clear()
	add_child(Style.label("Budget %d" % int(_s.year), 28))
	add_child(Style.label("Ces trois choix passent sans débat.", 17, Style.SOFT))
	renew = _choice("Reconduire", _s.budget, "Rien ne change.")
	tighten = _choice("Se serrer la ceinture", Budget.preset(_s, -1), "Services en baisse." if _s.country.institutions.angerHidden else "Services en baisse. Colère en hausse.")
	spend = _choice("Dépenser plus", Budget.preset(_s, 1), "Services en hausse.")
	var t: Dictionary = GameData.game_texts().budget
	var forecast := Advisors.forecast(_s, _s.budget)
	for who in ["offre", "demande"]:
		add_child(Style.label("%s : %s" % [t.advisors[who].name, t.advisors[who].same], 16, Style.SOFT))
	if maxf(forecast.offre.debt, forecast.demande.debt) > Budget.debt_ceiling(_s):
		add_child(Style.label(t.lenders, 16, Style.BAD))
	details = Style.button("Détailler les impôts et les dépenses", "", Style.SOFT)
	details.pressed.connect(_detail)
	add_child(details)

func _choice(title: String, budget: Dictionary, what: String) -> Button:
	var b := Style.button(title, "%s %s." % [what, _balance(_s, budget)])
	b.pressed.connect(func(): voted.emit(budget, "free"))
	add_child(b)
	return b

func _detail() -> void:
	_clear()
	detail = BudgetView.new(_s)
	detail.voted.connect(func(b, mode): voted.emit(b, mode))
	add_child(detail)
	var back := Style.button("Retour aux trois choix", "", Style.SOFT)
	back.pressed.connect(_simple)
	add_child(back)
