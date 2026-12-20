## L'affaire de l'année : un texte, deux réponses et leurs effets. Passe avant tout le reste du Conseil.
class_name EventView
extends VBoxContainer

signal answered(choice: String)

func _init(s: Dictionary) -> void:
	add_theme_constant_override("separation", 12)
	if s.event == "scandale":
		_scandal(s)
		return
	var e: Dictionary = Turn.current_event(s)
	var w := Labels.event_words(e.id, s)
	var good: bool = e.get("good", false)
	add_child(Style.label("Une bonne nouvelle" if good else "Une affaire urgente", 28, Style.GOOD if good else Style.FORCE))
	add_child(Style.label(w.text, 20))
	for choice in ["a", "b"]:
		var possible := Turn.can_answer(s, choice)
		var b := Style.button(w[choice])
		b.disabled = not possible
		b.pressed.connect(func(): answered.emit(choice))
		add_child(b)
		add_child(Style.parts(Labels.effect_parts(e[choice], s.country.institutions.angerHidden), "Aucun effet officiel"))
		if not possible:
			add_child(Style.label("Vous n’en avez pas les moyens.", 16, Style.SOFT))

## Le scandale a ses propres réponses. Les chances et les effets sont écrits avant le clic.
func _scandal(s: Dictionary) -> void:
	var t: Dictionary = GameData.game_texts().purse.scandal
	var hidden: bool = s.country.institutions.angerHidden
	var democracy := State.is_democracy(s)
	var last: String = s.purse.schemes[-1].id if not s.purse.schemes.is_empty() else ""
	add_child(Style.label(t.titles.get(last, t.title), 28, Style.FORCE))
	add_child(Style.label(t.text if democracy else t.prizeText, 20))
	for c in Purse.choices(s):
		var b := Style.button(t[c.id])
		b.disabled = not c.possible
		b.pressed.connect(func(): answered.emit(c.id))
		add_child(b)
		if c.fail != null:
			add_child(Style.label("%d %% de chances que tout s’arrête là. Sinon :" % int(c.chance), 16, Style.SOFT))
			add_child(Style.parts(Labels.effect_parts(c.fail, hidden), ""))
			if c.falls:
				add_child(Style.label("La colère est trop forte : si cela échoue, vous perdez le pouvoir.", 16, Style.BAD))
		else:
			add_child(Style.parts(Labels.effect_parts(c.effects, hidden), "Aucun effet officiel"))
		if not c.possible:
			add_child(Style.label("Vous n’avez pas de neveu ministre. Quel dommage.", 16, Style.SOFT))
