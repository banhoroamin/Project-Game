## Partie en cours, gardée dans un fichier. Mêmes vérifications que src/ui/save.ts :
## une sauvegarde abîmée, d'une autre version ou faite avec d'autres règles est ignorée.
## session = {state, report, phase: "council"|"season"|"report", season_time}
class_name Save
extends RefCounted

const PATH := "user://partie.json"
const VERSION := 1
const PHASES := ["council", "season", "report"]

## Empreinte des règles : une partie commencée avec d'autres chiffres n'est pas reprise.
static func rules_print() -> String:
	return JSON.stringify(GameData.rules(), "", true, true).md5_text()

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
	if not _number(s.get("year")) or s.get("goal") == null or not s.vars.values().all(_number):
		return {}
	if not s.country.get("seed") is float or _json(s.country) != _json(JSON.parse_string(_json(Generator.generate(int(s.country.seed))))):
		return {}
	if s.event != null and not GameData.rules().events.any(func(e): return e.id == s.event):
		return {}
	if not State.gauges(s).values().all(_number):
		return {}
	var report: Variant = data.get("report")
	if report != null and not (report is Dictionary and report.get("entries") is Array and report.get("signals") is Array):
		return {}
	return {"state": s, "report": report, "phase": data.phase, "season_time": float(data.season_time)}
