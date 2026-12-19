## Bilan de l'année : ce qui a changé, et pourquoi.
class_name YearReport
extends Card

signal close

func _init(s: Dictionary, report: Dictionary) -> void:
	super(700)
	var hidden: bool = s.country.institutions.angerHidden
	line("Ce qui a changé en %d" % int(report.year), 28)
	for x in report.signals:
		line(Labels.signal_text(x, s), 18, Style.GOOD if x in ["elections.win", "decade", "quest.done", "tier.up", "title.first"] else (Style.INK if x.begins_with("advisor") else Style.BAD))
	if "decade" in report.signals:
		for k in ["prosperity", "autonomy", "stability", "anger"]:
			if k != "anger" or not hidden:
				line(Labels.since_start(s, k), 17)
	var causes := Causes.main(report, hidden)
	for e in causes.main:
		line(Labels.source_label(e.source), 20)
		body.add_child(Style.parts(Labels.impact_parts(e), ""))
		var tale := Labels.story(e.source, s)
		if tale != "":
			line(tale, 16, Style.SOFT)
	if not causes.others.is_empty():
		line("Et %d autre%s cause%s, plus discrète%s." % [causes.others.size(), "s" if causes.others.size() > 1 else "", "s" if causes.others.size() > 1 else "", "s" if causes.others.size() > 1 else ""], 16, Style.SOFT)
	line("Sur le réseau de l’île", 18)
	for message in Field.feed(s, report):
		line(message, 15, Style.SOFT)
	var b := action("Et maintenant ?" if s.fall != null else "Commencer %d" % int(s.year), "", Style.FORCE, true)
	b.pressed.connect(func(): close.emit())
	b.grab_focus.call_deferred()
