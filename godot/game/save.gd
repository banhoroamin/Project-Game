## Partie en cours, gardée dans un fichier. Mêmes vérifications que src/ui/save.ts :
## une sauvegarde abîmée, d'une autre version ou faite avec d'autres règles est ignorée.
## session = {state, report, phase: "council"|"season"|"report", season_time}
class_name Save
extends RefCounted

const PATH := "user://partie.json"
const VERSION := 3
const FALLS := [null, "censure", "revolte", "defaite", "scandale"]
const PHASES := ["council", "season", "report"]

## Empreinte des règles : une partie commencée avec d'autres chiffres n'est pas reprise.
static func rules_print() -> String:
	return JSON.stringify([GameData.rules(), GameData.purse(), GameData.tiers(), GameData.field()], "", true, true).md5_text()

static func _json(value: Variant) -> String:
	return JSON.stringify(value, "", true, true)

static func write(session: Dictionary, path := PATH) -> void:
	var data := session.duplicate()
	data.version = VERSION
	data.rules = rules_print()
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data, "", false, true))
	f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), ProjectSettings.globalize_path(path))

static func clear(path := PATH) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

static func _number(v: Variant) -> bool:
	return (v is float or v is int) and is_finite(float(v))

## Une partie d'une ancienne version du jeu attend-elle dans le fichier ?
static func outdated(path := PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return false
	return _number(json.data.get("version")) and json.data.version < VERSION

## Le pays est-il bien celui de sa graine ? Seul le régime peut avoir changé, vers la dictature.
static func _same_country(c: Dictionary) -> bool:
	if not c.get("seed") is float or not c.get("institutions") is Dictionary:
		return false
	var original: Dictionary = JSON.parse_string(_json(Generator.generate(int(c.seed))))
	if c.institutions.get("regime") == "autoritaire":
		original.institutions.regime = "autoritaire"
		original.institutions.angerHidden = true
	return _json(c) == _json(original)

static func _budget(b: Variant) -> bool:
	return b is Dictionary and b.get("taxes") is Dictionary and b.get("spending") is Dictionary \
		and Budget.TAXES.all(func(k): return _number(b.taxes.get(k))) and Budget.POSTS.all(func(k): return _number(b.spending.get(k)))

static func _desk(d: Variant) -> bool:
	return d == null or (d is Dictionary and d.get("ids") is Array and d.ids.all(func(id): return id is String and Turn.find_decision(id) != null) and (d.get("kept") == null or d.kept in d.ids))

static func _snapshot(p: Variant) -> bool:
	return p is Dictionary and State.VARS.all(func(k): return p.has(k)) and p.values().all(_number)

static func _purse(p: Variant) -> bool:
	return p is Dictionary and ["cases", "suspicion", "dinner", "scandals", "warned"].all(func(k): return _number(p.get(k)) and p[k] >= 0) \
		and p.get("nephew") is bool \
		and p.get("offers") is Array and p.offers.all(func(id): return Purse.find_scheme(id) != null) \
		and p.get("bought") is Array and p.bought.all(func(id): return Purse.find_good(id) != null) \
		and p.get("schemes") is Array and p.schemes.all(func(x): return x is Dictionary and _number(x.get("year")) and Purse.find_scheme(x.get("id")) != null)

## Session relue, ou {} si elle est absente ou douteuse.
static func read(path := PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	var data: Variant = json.data
	if not data is Dictionary or data.get("version") != float(VERSION) or data.get("rules") != rules_print():
		return {}
	if not data.get("state") is Dictionary or not data.get("phase") in PHASES or not _number(data.get("season_time")):
		return {}
	var s: Dictionary = data.state
	for key in ["country", "vars", "startGauges"]:
		if not s.get(key) is Dictionary:
			return {}
	for key in ["taken", "pending", "inaugurated"]:
		if not s.get(key) is Array:
			return {}
	if not _number(s.get("year")) or not s.vars.values().all(_number):
		return {}
	if not _same_country(s.country) or not _number(s.get("clings")) or s.get("over") != null or not s.get("fall") in FALLS:
		return {}
	for q in [s.get("goal"), s.get("offer")]:
		if q != null and not (q is Dictionary and q.get("id") in Quests.ALL and ["from", "start", "target", "stability", "deadline"].all(func(k): return _number(q.get(k)))):
			return {}
	if not State.VARS.all(func(k): return s.vars.has(k)) or not ["idle", "budgetYear", "defaults", "tier", "bestRank", "worstRank", "fit", "taxMultiplier", "growth"].all(func(k): return _number(s.get(k))):
		return {}
	if s.tier < 0 or s.tier >= GameData.tiers().ids.size() or not s.get("titles") is Array:
		return {}
	if not _budget(s.get("budget")) or not _budget(s.get("lastBudget")):
		return {}
	if s.event != null and s.event != "scandale" and not GameData.rules().events.any(func(e): return e.id == s.event):
		return {}
	if not _desk(s.get("desk")) or not s.get("deskSeen") is Dictionary:
		return {}
	if not _snapshot(s.get("opening")) or not (s.get("last") == null or _snapshot(s.last)):
		return {}
	if not _purse(s.get("purse")):
		return {}
	if not State.gauges(s).values().all(_number):
		return {}
	var report: Variant = data.get("report")
	if report != null and not (report is Dictionary and report.get("entries") is Array and report.get("signals") is Array):
		return {}
	return {"state": s, "report": report, "phase": data.phase, "season_time": float(data.season_time)}
