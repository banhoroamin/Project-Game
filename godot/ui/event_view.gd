## L'affaire de l'année : un texte, deux réponses et leurs effets. Passe avant tout le reste du Conseil.
class_name EventView
extends VBoxContainer

signal answered(choice: String)

func _init(s: Dictionary) -> void:
	add_theme_constant_override("separation", 12)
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
