## Textes affichés au joueur, traduits de src/text/labels.ts (mêmes textes, au caractère près).
class_name Labels
extends RefCounted

const GAUGE_LABELS := {"prosperity": "Prospérité", "autonomy": "Autonomie", "stability": "Stabilité", "anger": "Colère", "debt": "Dette", "trust": "Confiance", "capital": "Capital"}
const VAR_LABELS := {
	"gdp": "Richesse", "corruption": "Corruption", "debt": "Dette", "capital": "Capital", "receipts": "Recettes par an", "trust": "Confiance", "works": "Équipements", "education": "Éducation", "gap": "Activité", "unemployment": "Chômage", "stability": "Stabilité",
	"anger": "Colère", "energy": "Énergie locale", "materials": "Matériaux", "chips": "Puces", "software": "Logiciels",
	"nord": "Bloc Nord", "sud": "Bloc Sud", "est": "Bloc Est", "ouest": "Bloc Ouest",
}
const BAD := ["anger", "corruption", "debt", "unemployment"]
const PERCENT := ["gdp", "debt", "receipts"]
const BLOCS := ["nord", "sud", "est", "ouest"]
const THIN_SPACE := " "

static func _t() -> Dictionary:
	return GameData.game_texts()

## Groupe les milliers à la française : 12 345.
static func _thousands(n: int) -> String:
	var digits := str(n)
	var out := ""
	while digits.length() > 3:
		out = THIN_SPACE + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return digits + out

## Nombre arrondi au dixième, écrit à la française (12 345,6). Comme toLocaleString('fr-FR').
static func number(v: float) -> String:
	var r := Calc.js_round(v * 10) / 10
	var negative := r < 0 or (r == 0 and v < 0 and v >= -0.05)
	var tenths := int(Calc.js_round(absf(r) * 10))
	var text := _thousands(tenths / 10)
	if tenths % 10 != 0:
		text += ",%d" % (tenths % 10)
	return ("-" if negative else "") + text

## Entier écrit à la française, comme Math.round(v).toLocaleString('fr-FR').
static func whole(v: float) -> String:
	var r := Calc.js_round(v)
	return ("-" if r < 0 else "") + _thousands(int(absf(r)))

static func signed(v: float) -> String:
	return ("+" if v > 0 else "−") + number(absf(v))

static func _part(key: String, label: String, v: float, unit := "") -> Dictionary:
	return {"key": key, "text": "%s %s%s" % [label, signed(v), unit], "good": v < 0 if key in BAD else v > 0}

## Effets d'une mesure. En régime autoritaire, l'effet sur la colère n'est jamais montré.
static func effect_parts(effects: Dictionary, hide_anger: bool) -> Array:
	var list := []
	for k in effects:
		if not (hide_anger and k == "anger"):
			list.append([String(k), effects[k]])
	var blocs := list.filter(func(e): return e[0] in BLOCS)
	var all_same := blocs.size() == 4 and blocs.all(func(e): return e[1] == blocs[0][1])
	var parts := []
	for e in list:
		if all_same and e[0] in BLOCS:
			continue
		if e[0] in ["debtFactor", "spendingFactor"]:
			var percent: float = (e[1] - 1) * 100
			parts.append({"key": e[0], "text": "%s %s %%" % ["Dette" if e[0] == "debtFactor" else "Dépenses", signed(percent)], "good": e[0] == "debtFactor"})
			continue
		if e[0] == "spending":
			for post in e[1]:
				parts.append({"key": "spending", "text": "%s %s %%" % [_t().budget.posts[post], signed(e[1][post])], "good": e[1][post] < 0})
			continue
		if not VAR_LABELS.has(e[0]):
			continue   # mécanisme interne, sans nom pour le joueur
		parts.append(_part(e[0], VAR_LABELS[e[0]], e[1], " %" if e[0] in PERCENT else ""))
	if all_same:
		parts.append(_part("blocs", "Les 4 blocs", blocs[0][1]))
	return parts

static func impact_parts(entry: Dictionary) -> Array:
	var parts := []
	for k in entry.impact:
		if absf(entry.impact[k]) >= 0.05:
			parts.append(_part(k, GAUGE_LABELS[k], entry.impact[k], " %" if k in PERCENT else ""))
	return parts

static func words(id: String) -> Variant:
	return _t().decisions.get(id)

## Textes d'un événement ; la faillite change de ton à chaque récidive.
static func event_words(id: String, s := {}) -> Dictionary:
	var w: Dictionary = _t().events[id].duplicate()
	if w.text is Array:
		w.text = w.text[mini(int(s.get("defaults", 0)), w.text.size() - 1)]
	return w

static func source_label(source: String) -> String:
	if _t().sources.has(source):
		return _t().sources[source]
	var w: Variant = words(source)
	return w.name if w != null else source

## Varie les textes sans toucher au hasard du moteur.
static func pick(list: Array, s: Dictionary) -> String:
	return list[(int(s.year) + int(s.country.seed)) % list.size()]

static func story(source: String, s: Dictionary) -> String:
	var w: Variant = words(source)
	if w != null and w.done != "":
		return w.done
	if source.begins_with("rupture"): return pick(_t().rupture, s)
	if source == "strike": return pick(_t().strike, s)
	if source == "deficit" and s.vars.debt > Budget.debt_ceiling(s) - 20: return pick(_t().debt, s)
	return ""

static func force_name(s: Dictionary) -> String:
	return "49.3" if State.is_democracy(s) else "Décret"

## Ce que coûte le passage en force, tel qu'on l'annonce au joueur.
static func force_cost(s: Dictionary) -> String:
	if s.country.institutions.angerHidden:
		return pick(_t().forceHidden, s)
	return "Colère +%d" % int(Turn.force_anger(s))

static func force_text(s: Dictionary, uses: int) -> String:
	var lists: Array = _t().force
	return pick(lists[mini(uses, lists.size() - 1)] if State.is_democracy(s) else _t().decree, s)

static func signal_text(kind: String, s: Dictionary) -> String:
	if kind.begins_with("tier."):
		return pick(_t().tiers[Tiers.id_of(Tiers.index(s))][kind.trim_prefix("tier.")], s)
	if _t()[kind] is Array:
		return pick(_t()[kind], s)
	return pick(_t()[kind][s.country.population.temper] if State.is_democracy(s) else _t().hidden, s)

static func arrival_text(s: Dictionary) -> String:
	var list: Array = _t().arrival[s.country.institutions.regime]
	return list[int(s.country.seed) % list.size()]

static func grudge_text(s: Dictionary) -> String:
	var g: float = s.vars.grudge
	return _t().grudge[0 if g <= 0 else (1 if g < 10 else (2 if g < 25 else 3))]

static func tier_name(s: Dictionary) -> String:
	return _t().tiers[Tiers.id_of(Tiers.index(s))].name

static func rank_text(rank: int) -> String:
	return "%s sur %d" % ["1er" if rank == 1 else "%de" % rank, int(GameData.tiers().world.countries)]

## « Prospérité : 41 en 2027, 52 fin 2036 »
static func since_start(s: Dictionary, gauge: String) -> String:
	return "%s : %d en %d, %d fin %d" % [GAUGE_LABELS[gauge], roundi(s.startGauges[gauge]), int(GameData.rules().startYear), roundi(State.gauges(s)[gauge]), int(s.year) - 1]

## Quête et avancement, en clair ; null sans quête.
static func goal_text(s: Dictionary) -> Variant:
	return quest_text(s, s.goal) if s.goal != null else null

static func quest_text(s: Dictionary, g: Dictionary) -> Dictionary:
	var p: Dictionary = Quests.progress_of(s, g)
	var w: Dictionary = _t().quests[g.id]
	var a: Dictionary = GameData.rules().quests
	var target := ""
	var now := ""
	match g.id:
		"independant":
			target = "Autonomie à %s" % whole(g.target)
			now = whole(p.value)
		"fortune":
			target = "Richesse par habitant à %s $" % whole(g.target)
			now = "%s $" % whole(p.value)
		"nettoyage":
			target = "Corruption à %s, sans perdre plus de %d de stabilité" % [whole(g.target), int(a.nettoyage.stabilityMargin)]
			now = whole(p.value) + (", mais stabilité trop basse" if p.blocked else "")
		"amis":
			target = "Les 4 blocs à %s en même temps" % whole(g.target)
			now = "le plus froid est à %s" % whole(p.value)
		"tranquille":
			target = "%d années avec une colère de %d au plus" % [int(g.target), int(a.tranquille.anger)]
			now = "%d année%s" % [int(p.value), "s" if p.value > 1 else ""]
		"dette":
			target = "Dette à %s %% de la richesse" % whole(g.target)
			now = "%s %%" % whole(p.value)
		"ecole":
			target = "Éducation à %s" % whole(g.target)
			now = whole(p.value)
		_:
			target = "%d passages en force" % int(g.target)
			now = whole(p.value)
	return {"name": w.name, "pitch": w.pitch, "target": "%s avant %d" % [target, int(g.deadline)], "now": now}

## Prix d'une mesure, emprunté ou encaissé tout de suite.
static func cost_text(cost: float) -> String:
	if cost == 0:
		return "Gratuit"
	return "%s %s %% de la richesse du pays" % ["Coûte" if cost > 0 else "Rapporte", number(absf(cost))]
