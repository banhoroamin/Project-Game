## Causes de l'année montrées au joueur, traduites de src/engine/game/causes.ts.
class_name Causes
extends RefCounted

const WEIGHTS := {"prosperity": 2.5, "autonomy": 1.2, "stability": 1.0, "anger": 1.0, "debt": 1.0, "trust": 0.4, "capital": 1.0}

static func _weight(e: Dictionary) -> float:
	var sum := 0.0
	for k in WEIGHTS:
		sum += absf(e.impact[k]) * WEIGHTS[k]
	return sum

## Les `count` causes les plus importantes de l'année, puis les autres. Ignore les effets imperceptibles.
static func main(report: Dictionary, hide_anger: bool, count := 3) -> Dictionary:
	var visible := []
	for e in report.entries:
		var entry: Dictionary = e.duplicate(true)
		if hide_anger:
			entry.impact.anger = 0.0
		if _weight(entry) >= 0.3:
			visible.append(entry)
	visible = Calc.sort_desc(visible, _weight)
	return {"main": visible.slice(0, count), "others": visible.slice(count)}
