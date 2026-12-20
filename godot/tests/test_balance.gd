extends "res://tests/case.gd"

## 20 pays au quotidien ; 60 avec FULL=1. `npm run godot:bots` joue sur 1 000 pays.
var _count := 60 if OS.get_environment("FULL") == "1" else 20

func test_strategies_reach_expected_tiers() -> void:
	var r := Bots.table(_count, 40)
	check(r.parfaite.top >= 0.6, "superpuissance trop rare : %s" % r.parfaite.top)
	check(r.pire.bottom >= 0.9, "ruine trop rare : %s" % r.pire.bottom)
	for p in ["correcte", "reconduire", "couper", "depenser"]:
		check(r[p].top <= 0.1, "superpuissance trop facile (%s) : %s" % [p, r[p].top])
	check(r.corrompue.score < r.correcte.score, "la corruption rend service au pays : %s contre %s" % [r.corrompue.score, r.correcte.score])
	check(r.ordinaire.top <= 0.1, "superpuissance trop facile (ordinaire) : %s" % r.ordinaire.top)
	check(r.ordinaire.choice >= 0.8, "joueur ordinaire coincé : deux dossiers à sa portée dans %s des années" % r.ordinaire.choice)
	check(r.correcte.better >= 0.8, "bien gouverner ne paie pas assez : %s" % r.correcte.better)
	for p in r:
		same(r[p].broken, 0, "nombre infini (%s)" % p)
		same(r[p].stuck, 0, "partie bloquée (%s)" % p)

func test_bots_are_deterministic() -> void:
	same(Bots.play(7, "parfaite", 12).state, Bots.play(7, "parfaite", 12).state, "deux parties différentes")
