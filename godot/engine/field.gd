## Ce que le dirigeant fait sur le terrain pendant la saison : inaugurer, écouter les habitants.
## Nouveau en 0.4 : n'existe pas dans la version TypeScript. Chiffres dans data/field.json.
class_name Field
extends RefCounted

static func _last_taken(s: Dictionary, id: String) -> Variant:
	var last: Variant = null
	for t in s.taken:
		if t.id == id:
			last = t
	return last

## Un chantier s'inaugure une fois, quand il est terminé. On le note « mesure:année ».
static func _site_key(s: Dictionary, id: String) -> String:
	return "%s:%d" % [id, int(_last_taken(s, id).year)]

static func can_inaugurate(s: Dictionary, id: String) -> bool:
	if s.over != null or s.event != null or id not in GameData.field().sites or _last_taken(s, id) == null:
		return false
	if s.pending.any(func(p): return p.source == id):
		return false
	return _site_key(s, id) not in s.inaugurated

## Appelée par Turn.act sur une copie de l'état. Renvoie une erreur, ou "".
static func inaugurate(s: Dictionary, id: String) -> String:
	if not can_inaugurate(s, id):
		return "Rien à inaugurer : " + id
	s.inaugurated.append(_site_key(s, id))
	State.apply(s, {"capital": GameData.field().inauguration.capital})
	return ""

## Ce qu'on entend dans la rue : un indice sur l'année qui vient, jamais un chiffre.
static func hint(s: Dictionary) -> Dictionary:
	var key := "calm"
	var temper: Dictionary = GameData.rules().tempers[s.country.population.temper]
	var shortage := State.LAYERS.any(func(l): return Systems.layer_risk(s, l) * GameData.rules().technology.chance >= GameData.field().shortageChance)
	var announced: bool = s.followUps.any(func(f): return f.year == s.year + 1 and not s.taken.any(func(t): return t.id == f.unless and t.year >= f.since))
	if s.vars.anger + s.vars.grudge >= temper.warnAt:
		key = "crisisHidden" if s.country.institutions.angerHidden else "crisis"
	elif shortage:
		key = "shortage"
	elif announced:
		key = "event"
	return {"key": key, "text": State.year_rng(s, "hint").pick(GameData.game_texts().hints[key])}

## Ce dont les habitants se plaignent, selon le palier. En dictature, on se plaint avec prudence.
static func complaint(s: Dictionary, n := 0) -> String:
	if n % 3 == 0 and s.purse.bought.any(func(id): return String(id).begins_with("statue")):
		var about: Array = GameData.game_texts().purse["trophies" if State.is_democracy(s) else "trophiesHidden"]
		return about[(int(s.year) + int(s.country.seed) + n / 3) % about.size()]
	var t: Dictionary = GameData.game_texts().complaints
	var list: Array = t[Tiers.id_of(Tiers.index(s))]
	if s.country.institutions.angerHidden and Tiers.index(s) <= 2:
		list = t.hidden
	return list[(int(s.year) + int(s.country.seed) + n) % list.size()]

## Trois messages d'habitants pour le bilan : d'abord sur la grande affaire de l'année, puis sur l'état du pays.
static func feed(s: Dictionary, report: Dictionary) -> Array[String]:
	var t: Dictionary = GameData.game_texts().feed
	var rng := State.year_rng(s, "feed")
	var hidden: bool = s.country.institutions.angerHidden
	var lines := []
	# Un « déficit » qui réduit la dette n'a rien d'une plainte.
	var sources: Array = Causes.main(report, hidden).main.filter(func(e): return e.source != "deficit" or e.impact.debt > 0).map(func(e): return e.source)
	if s.event == "faillite":
		sources.push_front("faillite")
	for source in sources:
		if t.causes.has(source):
			lines.append(rng.pick(t.causes[source]))
			break
	var pool: Array = (t.hidden if hidden and Tiers.index(s) <= 2 else t.tiers[Tiers.id_of(Tiers.index(s))]).duplicate()
	var names: Array = t.names.duplicate()
	var out: Array[String] = []
	while out.size() < 3:
		if lines.is_empty():
			lines.append(rng.pick(pool))
			pool.erase(lines[0])
		var who: String = rng.pick(names)
		names.erase(who)
		out.append("%s : %s" % [who, lines.pop_front()])
	return out

## Où en est chaque mesure sur l'île : absente (hidden), en travaux (site) ou terminée (done).
## Traduit de src/ui/island/progress.ts (piecesOf).
static func pieces(s: Dictionary) -> Dictionary:
	var out := {}
	for d in GameData.rules().decisions:
		var last: Variant = _last_taken(s, d.id)
		var work: Variant = null
		for p in s.pending:
			if p.source == d.id:
				work = p
		if last == null:
			out[d.id] = {"stage": "hidden", "progress": 0.0}
		elif d.get("election", false):
			out[d.id] = {"stage": "site" if last.year == s.year else "hidden", "progress": 1.0}
		elif work == null:
			out[d.id] = {"stage": "done", "progress": 1.0}
		else:
			out[d.id] = {"stage": "site", "progress": (s.year - last.year) / maxf(1, work.year - last.year)}
	return out
