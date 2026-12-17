## Le temps passé sur le terrain. Le conseiller rappelle le Conseil une fois, à 300 s ;
## la saison ne termine jamais l'année d'elle-même : c'est le joueur qui rentre au palais.
class_name Season
extends RefCounted

signal reminder

var session: Dictionary

func _init(s: Dictionary) -> void:
	session = s

func time() -> float:
	return session.season_time

func advance(delta: float) -> void:
	var before: float = session.season_time
	session.season_time = before + delta
	var at: float = GameData.field().reminderSeconds
	if before < at and session.season_time >= at:
		reminder.emit()
