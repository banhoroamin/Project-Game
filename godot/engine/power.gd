## Perdre le pouvoir, et refuser de l'admettre. Après une défaite, une censure ou une révolte,
## le dirigeant part (la partie s'arrête) ou s'accroche (elle continue, et le pays paie).
class_name Power
extends RefCounted

static func fall(s: Dictionary, cause: String) -> void:
	s.fall = cause

## S'accrocher cette fois-ci met-il fin à la démocratie ?
static func ends_democracy(s: Dictionary) -> bool:
	return State.is_democracy(s) and (s.fall == "defaite" or s.clings >= 1)

## Appelées par Turn.act sur une copie de l'état. Renvoient une erreur, ou "".
static func cling(s: Dictionary) -> String:
	if s.fall == null:
		return "Personne ne vous demande de partir"
	if ends_democracy(s):
		s.country.institutions.regime = "autoritaire"
		s.country.institutions.angerHidden = true
		s.nextElection = null
		if s.goal != null and s.goal.id == "tranquille":
			s.goal = null   # son avancement révélerait la colère, désormais masquée
		if s.offer != null and s.offer.id == "tranquille":
			s.offer = null
	elif s.nextElection != null and s.nextElection <= s.year:
		s.nextElection = s.year + 1   # le vote prévu cette année n'a pas eu lieu
	State.apply(s, GameData.rules().power.cling)
	s.clings += 1
	s.fall = null
	return ""

static func leave(s: Dictionary) -> String:
	s.over = s.fall if s.fall != null else "depart"
	s.fall = null
	return ""
