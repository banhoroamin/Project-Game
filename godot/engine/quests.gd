## Quêtes facultatives : une à la fois, refusable, jamais décisive pour la partie.
class_name Quests
extends RefCounted

const ALL := ["independant", "fortune", "nettoyage", "amis", "tranquille", "indeboulonnable", "ecole", "dette"]

static func _r() -> Dictionary:
	return GameData.rules().quests

static func _forced(s: Dictionary) -> int:
	return s.taken.filter(func(t): return t.forced).size()

## Valeur suivie par chaque quête. Les compteurs (années calmes, passages en force) sont des totaux.
static func value(s: Dictionary, id: String) -> float:
	match id:
		"independant": return State.gauges(s).autonomy
		"fortune": return s.vars.gdp
		"nettoyage": return s.vars.corruption
		"amis": return State.BLOCS.map(func(b): return s.vars[b]).min()
		"tranquille": return s.calmYears
		"ecole": return s.vars.education
		"dette": return s.vars.debt
		_: return _forced(s)

static func _target(id: String, start: float) -> float:
	var r := _r()
	match id:
		"independant": return start + r.independant.gain
		"fortune": return Calc.js_round((start * r.fortune.factor) / 100) * 100
		"nettoyage": return start - r.nettoyage.drop
		"amis": return r.amis.relation
		"tranquille": return r.tranquille.years
		"ecole": return start + r.ecole.gain
		"dette": return r.dette.target
		_: return r.indeboulonnable.forced

static func _suits(s: Dictionary, id: String) -> bool:
	var r := _r()
	match id:
		"independant": return value(s, id) <= r.independant.max - r.independant.gain
		"nettoyage": return value(s, id) >= r.nettoyage.min + r.nettoyage.drop
		"amis": return value(s, id) < r.amis.relation - 2
		"dette": return value(s, id) >= r.dette.from
		"ecole": return value(s, id) <= r.ecole.max - r.ecole.gain
		"tranquille": return State.is_democracy(s)   # en régime autoritaire, la colère est masquée
		_: return true

static func make(s: Dictionary, id: String) -> Dictionary:
	var now := value(s, id)
	var from := now if id in ["tranquille", "indeboulonnable"] else 0.0   # ces compteurs repartent de zéro
	return {"id": id, "from": from, "start": now - from, "target": _target(id, now - from), "stability": s.vars.stability, "deadline": s.year + _r().years}

## La quête proposée cette année, adaptée au pays et différente de la précédente ; null si rien ne convient.
static func propose(s: Dictionary) -> Variant:
	var last: Variant = s.lastQuest
	var fits := ALL.filter(func(id): return id != last and _suits(s, id))
	return make(s, State.year_rng(s, "quest").pick(fits)) if not fits.is_empty() else null

## Avancement de 0 à 1. `blocked` : l'objectif est atteint, mais une condition manque.
static func progress(s: Dictionary) -> Variant:
	return progress_of(s, s.goal)

static func progress_of(s: Dictionary, q: Variant) -> Variant:
	if q == null:
		return null
	var now: float = value(s, q.id) - q.from
	var ratio := 1.0 if q.target == q.start else Calc.clamp_num((now - q.start) / (q.target - q.start), 0, 1)
	var blocked: bool = q.id == "nettoyage" and s.vars.stability < q.stability - _r().nettoyage.stabilityMargin
	return {"value": now, "ratio": ratio, "blocked": blocked}

static func offer_new(s: Dictionary) -> void:
	s.offer = propose(s) if s.goal == null else null
	if s.offer != null:
		s.lastQuest = s.offer.id

## Réponses du joueur, appelées par Turn.act sur une copie de l'état. Renvoient une erreur, ou "".
static func answer(s: Dictionary, action: String) -> String:
	if action == "abandon":
		if s.goal == null:
			return "Aucune quête en cours"
		s.goal = null
		State.apply(s, _r().failed)
		return ""
	if s.offer == null:
		return "Aucune quête proposée"
	if action == "accept":
		s.goal = s.offer
	s.offer = null
	return ""

## Fin d'année : la quête est-elle réussie, ratée, ou toujours en cours ("") ?
static func year_end(s: Dictionary) -> String:
	var p: Variant = progress(s)
	var result := ""
	if p != null and p.ratio >= 1 and not p.blocked:
		s.questsDone += 1
		result = "quest.done"
	elif p != null and s.year >= s.goal.deadline:
		result = "quest.failed"
	if result != "":
		s.goal = null
	return result
