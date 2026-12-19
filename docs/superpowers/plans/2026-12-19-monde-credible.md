# Version 0.5, un monde crédible : plan de construction

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Une partie sans limite de durée, avec un budget annuel fondé sur de vrais mécanismes économiques, où le pays peut aller de la ruine à la superpuissance.

**Architecture:** Godot devient la seule version. Le moteur reste en GDScript pur (dictionnaires, aucun nœud). Deux nouveaux modules, `Budget` (calculs sans effet) et `Economy` (évolution d'une année), remplacent l'ancien budget en points. Les paliers, les quêtes et la chute du pouvoir sont des modules séparés, lus par l'interface.

**Tech Stack:** Godot 4.8, GDScript, JSON, lanceur de tests maison (`godot/tests/run.gd`).

**Spec:** `docs/superpowers/specs/2026-12-19-monde-credible-design.md`. Formules et valeurs de référence : `docs/superpowers/specs/essais/modele-economie.py` (appelé « l'essai » plus bas).

## Global Constraints

- Répondre en français. Code et noms de variables en anglais, textes du jeu en français.
- `godot/engine/` : aucun nœud, aucune scène, aucun hasard hors de la graine (`Rng`), aucune date. Même graine et mêmes décisions : même résultat.
- Les chiffres vivent dans `godot/data/`. Un chiffre inventé est marqué `"source": "invented"` ; un chiffre issu d'une étude cite une entrée de `sources.json` et reste dans sa fourchette.
- L'humour vise le pouvoir et la bureaucratie, jamais les victimes. Un effet chiffré est toujours écrit à part de la blague.
- La foule ne ralentit jamais le joueur.
- Pas de fiche, pas de cours, pas de « saviez-vous ». Les sources sont invisibles dans le jeu.
- Aucun nouveau modèle 3D à télécharger. Aucune violence montrée.
- Les rôles du capital politique et du 49.3 ne changent pas : on étend seulement leur usage au budget.
- Fichiers publiés entièrement anonymes. Pas d'envoi sur GitHub sans demande de l'auteur.
- `src/` est gelé : ne plus le modifier.
- Après toute nouvelle `class_name` : `godot --headless --path godot --import`.

Dans ce plan, `T <filtre>` veut dire :
`/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot -s res://tests/run.gd -- <filtre>`
et « suite complète » : `npm run -s godot:test`.

## Review Focus

1. **Faillite, chute et élection la même année** : le jeu doit montrer une seule décision à la fois et ne jamais bloquer la partie (tâches 3 et 7).
2. **Pays sans argent et au dernier palier** : il reste toujours au moins une action possible au Conseil (tâches 6, 11 et 12).
3. **Valeurs extrêmes après 100 ans** : aucun `NAN` ni `INF`, impôts et dépenses bornés, dette lisible à l'écran (tâches 5, 6 et 12).
4. **Reprise d'une sauvegarde pendant une chute, une faillite ou une offre de quête, et après un changement de régime** (tâches 3, 4 et 7).
5. **Dictature** : la colère reste masquée dans les nouveaux textes, le budget, les messages des habitants et les prévisions (tâches 6, 9 et 11).

---

### Task 1: Godot devient la seule version

**Files:**
- Delete: `scripts/sync-godot.ts`, `scripts/godot-fixtures.ts`, `godot/tests/test_data.gd`, `godot/tests/fixtures/{data-hashes,games,ambitions,labels}.json`
- Modify: `package.json`, `CLAUDE.md`, `README.md`, `godot/tests/test_engine.gd`, `godot/tests/test_labels.gd`

**Interfaces:**
- Produces: `npm run godot:test` (import puis lanceur, rien d'autre). Les références `countries.json`, `islands.json` et `rng.json` restent, figées : elles protègent le générateur.

- [ ] **Step 1:** Dans `package.json` : `"version": "0.5.0"`, retirer `godot:sync` et `godot:fixtures`, et leurs appels dans `godot:test` et `godot:export`.
- [ ] **Step 2:** Supprimer les fichiers listés, `test_reference_games` et `test_ambitions_proposed` (`test_engine.gd`), `test_numbers_match` et `test_effect_parts_match` (`test_labels.gd`). Garder `test_act_does_not_modify_input`, `test_impossible_action_is_refused` et les tests sur la dictature, en remplaçant toute lecture d'une référence supprimée par `Generator.generate(graine)`.
- [ ] **Step 3:** Écrire dans `test_labels.gd` ce que la référence couvrait :

```gdscript
func test_numbers_are_french() -> void:
	same(Labels.number(12345.67), "12 345,7", "milliers et dixièmes")
	same(Labels.signed(-1.25), "−1,3", "signe moins")
	same(Labels.whole(1999.6), "2 000", "entier")
```

- [ ] **Step 4:** `CLAUDE.md` : `src/` est gelé (0.3, jouable dans le navigateur) ; `godot/data/` est la seule source des données ; les contrôles sont `npm run godot:test` ; retirer les lignes sur la copie et l'égalité des deux moteurs. `README.md` : même changement, et version 0.5.
- [ ] **Step 5:** Suite complète, puis `npm test` et `npm run build`. Expected : 0 échec, 57 tests navigateur, build sans erreur.
- [ ] **Step 6:** Commit : `Fait de Godot la seule version du jeu`.

### Task 2: Catalogue de sources

**Files:**
- Create: `godot/data/sources.json`, `godot/tests/test_sources.gd`
- Modify: `godot/data/rules.json`, `godot/engine/data.gd`

**Interfaces:**
- Produces: `GameData.sources() -> Dictionary` (id → entrée) ; `GameData.study(key: String) -> float` ; `GameData.play(key: String) -> float`.
- `rules.json` reçoit `"study": {clé: {"value", "source"}}` et `"play": {"source": "invented", clé: nombre}`.
- Entrée de `sources.json` : `{"reference", "url", "claim", "low", "high", "limits", "trust": "solide"|"débattu"|"fragile", "checked": "article"|"résumé"}`.

Valeurs de `study` (celles de `STUDY` dans l'essai) :

| Clé | Valeur | Source | low–high |
|---|---|---|---|
| `convergence` | 0.02 | barro2015 | 0.017–0.024 |
| `school` | 0.09 | psacharopoulos2018 | 0.08–0.10 |
| `works` | 0.106 | bom2014 | 0.083–0.122 |
| `taxElasticity` | 0.25 | saez2012 | 0.12–0.40 |
| `spendingMultiplier` | 0.8 | ramey2019 | 0.6–1.0 |
| `okun` | 0.4 | ball2017 | 0.15–0.85 |
| `debtRate` | 0.00035 | laubach2009 | 0.0003–0.0004 |

Valeurs de `play` : celles de `GAME` et de `WEAR` dans l'essai, avec les mêmes noms (`wearEducation`, `wearCorruption`, `wearTrust` pour les trois usures), plus `taxMultiplierLow` 0.5 et `taxMultiplierHigh` 3.

- [ ] **Step 1: Write the failing test**

```gdscript
func test_every_study_value_is_sourced_and_in_range() -> void:
	for key in GameData.rules().study:
		var e: Dictionary = GameData.rules().study[key]
		check(GameData.sources().has(e.source), "%s : source inconnue" % key)
		var source: Dictionary = GameData.sources().get(e.source, {})
		check(e.value >= source.get("low", INF) and e.value <= source.get("high", -INF), "%s : hors de la fourchette" % key)

func test_every_source_is_complete() -> void:
	for id in GameData.sources():
		for field in ["reference", "url", "claim", "limits", "trust", "checked"]:
			check(String(GameData.sources()[id].get(field, "")) != "", "%s : %s manque" % [id, field])
```

- [ ] **Step 2:** `T sources`. Expected : FAIL (`sources` absent).
- [ ] **Step 3:** Écrire le catalogue avec les 14 sources de la spec. Pour chacune, tenter de lire l'article ; mettre `"checked": "article"` seulement si le chiffre y a été lu, sinon `"résumé"`. Si l'article contredit la valeur, corriger la valeur et le noter dans le journal du chantier.
- [ ] **Step 4:** `T sources`. Expected : PASS. Commit : `Ajoute le catalogue de sources et ses contrôles`.

### Task 3: Partie libre, départ et « s'accrocher »

**Files:**
- Create: `godot/engine/power.gd`, `godot/tests/test_power.gd`
- Modify: `godot/engine/turn.gd`, `godot/engine/state.gd`, `godot/game/save.gd`, `godot/ui/ending.gd`, `godot/ui/report.gd`, `godot/main.gd`, `godot/data/rules.json`, `godot/data/game-texts.json`
- Test: `godot/tests/test_power.gd`, `godot/tests/test_save.gd`, `godot/tests/test_screens.gd`

**Interfaces:**
- Produces: `class_name Power` avec `static func fall(s: Dictionary, cause: String) -> void` (pose `s.fall`), `static func cling(s: Dictionary) -> String`, `static func leave(s: Dictionary) -> String` (renvoient une erreur ou `""`).
- État : `s.fall: null | "censure" | "revolte" | "defaite"`, `s.clings: int`. `s.over` ne prend plus que ces trois causes ou `"depart"`. `"mandat"` et `"effondrement"` disparaissent, comme `rules.turns`.
- Actions de `Turn.act` : `{"type": "cling"}`, `{"type": "leave"}`. Tant que `s.fall != null`, toute autre action renvoie `{"error": "Il faut d'abord choisir : partir ou s'accrocher"}`.
- `report.signals` contient `"decade"` quand `(s.year - startYear) % 10 == 0`.
- `Save.VERSION = 2`. Une sauvegarde de version 1 rend `{}`, et `Save.outdated(path) -> bool` vaut `true` : la fiche du pays affiche « Votre ancienne partie utilisait l'ancienne Constitution. Elle a été archivée, donc perdue. »

Effets de « s'accrocher », dans `rules.json` sous `power.cling`, inventés : `stability` −12, `anger` −25, les quatre blocs −8 chacun, `gdp` −4 % (la confiance, −12, s'ajoute à la tâche 5). Si la cause est `"defaite"`, ou si `s.clings >= 1` avant l'action : `regime = "autoritaire"`, `angerHidden = true`, `nextElection = null`. Le blocage porte sur les choix, jamais sur la fin de partie : `leave` reste toujours possible, y compris sans chute (cause `"depart"`).

- [ ] **Step 1: Write the failing tests**

```gdscript
func _fallen(cause: String) -> Dictionary:
	var s := State.new_game(Generator.generate(4))
	Power.fall(s, cause)
	return s

func test_fall_blocks_everything_but_the_choice() -> void:
	check(Turn.act(_fallen("revolte"), {"type": "end"}).has("error"), "l'année passe malgré la chute")
	same(Turn.act(_fallen("revolte"), {"type": "leave"}).state.over, "revolte", "partir termine la partie")

func test_clinging_always_works_and_always_hurts() -> void:
	var before := _fallen("revolte")
	var after: Dictionary = Turn.act(before, {"type": "cling"}).state
	same(after.over, null, "la partie continue")
	same(after.fall, null, "la chute est passée")
	check(after.vars.gdp < before.vars.gdp and after.vars.stability < before.vars.stability, "le pays n'a rien payé")

func test_cancelled_election_ends_democracy() -> void:
	var after: Dictionary = Turn.act(_fallen("defaite"), {"type": "cling"}).state
	same(after.country.institutions.regime, "autoritaire", "régime")
	same(after.nextElection, null, "plus d'élections")

func test_second_cling_ends_democracy() -> void:
	var s: Dictionary = Turn.act(_fallen("censure"), {"type": "cling"}).state
	same(State.is_democracy(s), State.is_democracy(_fallen("censure")), "pas dès la première fois")
	Power.fall(s, "revolte")
	check(not State.is_democracy(Turn.act(s, {"type": "cling"}).state), "régime autoritaire à la deuxième")

func test_game_goes_past_twenty_years() -> void:
	var s := State.new_game(Generator.generate(4))
	s.year = 2060
	s.vars.stability = 1.0
	s.nextElection = null
	s.vars.anger = 0.0
	same(Turn.act(s, {"type": "end"}).state.over, null, "ni mandat ni effondrement")
```

  Dans `test_save.gd` : `test_old_save_is_reported_as_outdated` (version 1 → `read` rend `{}`, `outdated` rend `true`) et `test_save_survives_regime_change` (après un `cling` sur `"defaite"`, `read` rend la même session ; et pendant une chute, `s.fall` est conservé).

- [ ] **Step 2:** `T power`, `T save`. Expected : FAIL.
- [ ] **Step 3:** Implémenter `Power` et brancher `_end_year` : `Power.fall(s, cause)` remplace les affectations à `s.over`. Une seule cause par an, dans l'ordre révolte ou censure, puis élection. `_draw_event` n'est pas appelé l'année d'une chute. Dans `Save.read`, comparer le pays au pays généré sans `institutions.regime` ni `institutions.angerHidden`.
- [ ] **Step 4:** Interface. `Ending` s'ouvre si `s.fall != null` (titre, texte de la cause, boutons « Partir » et « S'accrocher au fauteuil », avec le coût écrit à part) ou si `s.over != null` (bilan de fin actuel ; en-tête « Vos N années au pouvoir »). `YearReport` affiche le signal `decade`. Le Conseil a un bouton « Quitter le pouvoir », confirmé par un deuxième clic. Écrire `game-texts.json` : `cling` (3 textes par cause), `decade` (3 textes), `endings.depart`.
- [ ] **Step 5:** Suite complète. Expected : 0 échec. Commit : `Supprime la limite de 20 ans et permet de s'accrocher au pouvoir`.

### Task 4: Les promesses deviennent des quêtes

**Files:**
- Create: `godot/engine/quests.gd`, `godot/tests/test_quests.gd`
- Delete: `godot/engine/ambitions.gd`
- Modify: `godot/engine/{state,turn}.gd`, `godot/ui/{arrival,council,hud,report,ending,labels}.gd`, `godot/main.gd`, `godot/game/save.gd`, `godot/data/{rules,game-texts}.json`, `godot/tests/{test_save,test_screens,test_engine}.gd`

**Interfaces:**
- Consumes: `Turn.act`, `report.signals`.
- Produces: `class_name Quests` : `propose(s) -> Dictionary` ({id, start, target, deadline}), `value(s, id) -> float`, `progress(s) -> Variant` ({value, ratio, blocked}, comme avant), `year_end(s) -> String` (`""`, `"quest.done"` ou `"quest.failed"`).
- `State.start_game(country) -> Dictionary` remplace `Ambitions.start_game` : `s.goal = null` et `s.offer = Quests.propose(s)`.
- Actions : `{"type": "accept"}`, `{"type": "refuse"}`, `{"type": "abandon"}`. Aucune ne bloque le Conseil : une offre ignorée disparaît à la fin de l'année, et une nouvelle arrive l'année suivante.
- Signaux du bilan : `"quest.done"`, `"quest.failed"`.

Durée : 10 ans. Réussite : capital +3, colère −6. Échec ou abandon : colère +4. Refus : rien. Quêtes : les six promesses actuelles, plus `ecole` (éducation +12). La quête `dette` (passer sous 60) s'ajoute à la tâche 5. Deux cibles changent pour tenir en 10 ans : `tranquille` 5 années calmes **depuis l'acceptation**, `indeboulonnable` 4 passages en force depuis l'acceptation. Une même quête n'est pas proposée deux fois de suite, ni si elle est déjà atteinte. Tirage : `State.year_rng(s, "quest")`.

- [ ] **Step 1: Write the failing tests**

```gdscript
func test_refusing_costs_nothing_and_offers_again() -> void:
	var s := State.start_game(Generator.generate(4))
	var refused: Dictionary = Turn.act(s, {"type": "refuse"}).state
	same(refused.vars, s.vars, "refuser est gratuit")
	same(refused.offer, null, "offre retirée")
	check(Turn.act(refused, {"type": "end"}).state.offer != null, "pas de nouvelle offre l'année suivante")

func test_failed_quest_never_ends_the_game() -> void:
	var s: Dictionary = Turn.act(State.start_game(Generator.generate(4)), {"type": "accept"}).state
	s.goal.target = 1e12
	s.goal.deadline = s.year + 1
	var r := Turn.act(s, {"type": "end"})
	check("quest.failed" in r.report.signals, "échec non signalé")
	same(r.state.over, null, "la partie continue")
	same(r.state.goal, null, "quête retirée")

func test_reached_quest_pays() -> void:
	var s: Dictionary = Turn.act(State.start_game(Generator.generate(4)), {"type": "accept"}).state
	s.goal.target = s.goal.start
	check("quest.done" in Turn.act(s, {"type": "end"}).report.signals, "réussite non signalée")

func test_offers_fit_the_country() -> void:
	for i in 100:
		var s := State.start_game(Generator.generate(i))
		check(s.offer != null and Quests.progress({"goal": s.offer}.merged(s)).ratio < 1.0, "graine %d : quête déjà atteinte" % i)
```

  Dans `test_save.gd` : `test_save_keeps_offer_and_refusal` (offre en attente, puis offre refusée : `read` rend la même session).

- [ ] **Step 2:** `T quests`, `T save`. Expected : FAIL.
- [ ] **Step 3:** Implémenter. `Arrival` devient le récit d'arrivée avec la quête proposée, « Accepter » et « Refuser poliment ». Au Conseil, l'offre est une carte au-dessus des onglets. Le bandeau affiche la quête et l'année limite, ou rien. `Ending` n'affiche plus de promesse tenue, mais le nombre de quêtes réussies (`s.questsDone`). `Save` accepte `goal == null`.
- [ ] **Step 4:** Suite complète. Expected : 0 échec. Commit : `Transforme les promesses en quêtes facultatives`.

### Task 5: Budget et modèle économique

**Files:**
- Create: `godot/engine/budget.gd`, `godot/engine/economy.gd`, `godot/tests/test_budget.gd`, `godot/tests/test_economy.gd`
- Modify: `godot/engine/{state,systems,turn,admin,causes,quests,power,field}.gd`, `godot/data/{rules,game-texts}.json`, `godot/ui/{hud,labels,council,admin}.gd`, tests existants qui lisent `vars.budget`

**Interfaces:**
- Consumes: `GameData.study`, `GameData.play`.
- Produces, `class_name Budget` (fonctions pures, montants en % du PIB) :
  - `const POSTS := ["school", "health", "social", "works", "security", "admin"]`, `const TAXES := ["income", "sales", "business"]`
  - `needs(gdp: float) -> Dictionary`, `over(s, post: String) -> float`
  - `collected(s) -> float`, `receipts(s) -> float`, `interest_rate(s) -> float`, `debt_ceiling(s) -> float`
  - `spending_total(s) -> float`, `taxes_total(s) -> float`, `deficit(s) -> float` (intérêts compris, positif = déficit)
- Produces, `class_name Economy` :
  - `setup(s: Dictionary) -> void`, appelée par `State.new_game`
  - `base_level(s) -> float`
  - `growth(s, noise := true) -> float` : croissance de l'année en %, tendance plus variation de `gap`. `_end_year` la range dans `s.growth` avant d'appliquer les changements.
  - `year(s: Dictionary, noise := true) -> Array` de changements `{source, effects}`, sans modifier `s`
- État : `s.budget = {"taxes": {income, sales, business}, "spending": {six postes}}`, `s.lastBudget` (même forme), `s.idle: int`, `s.fit: float`, `s.taxMultiplier: float` (tirée par `Rng.create(seed, "economy:truth")` entre les deux bornes).
- `vars` : `budget` et `revenue` disparaissent ; arrivent `debt`, `receipts` (libres), `works`, `trust`, `snowball`, `gap`, `unemployment`. `Admin.set_var` accepte `debt` de −500 à 1000, `snowball` de −2.2 à 2.2 et `gap` de −12 à 12.

**Formules :** celles de l'essai, fonctions `needs`, `collected`, `base_level`, `debt_ceiling`, `interest_rate`, `new_country` et `year`, avec ces correspondances :

| Essai | Jeu |
|---|---|
| `c["taxes"]` | `Budget.taxes_total(s)`, partagé au départ en 45 % revenu, 40 % achats, 15 % sociétés |
| `unemployment` local | `vars.unemployment` |
| Départ : `new_country` | `Economy.setup` : `w = prospérité / 100`, `trust` 50, `works` 25 + 45w, `debt` 30 + 30w, dépenses = `needs`, impôts tels que le déficit soit de 1 |
| Technologie, relations, autonomie | **Non reprises** : les systèmes existants restent. S'y ajoutent : relations +0,04 × (confiance − 50) par an sur chaque bloc ; matériaux, puces et logiciels +0,5 × `over(school)` |
| Colère −3 par an, récession, corruption | Déjà dans `Systems.politics` : ne pas les compter deux fois. `Economy` ajoute le chômage, les coupes, les hausses d'impôts, les manques et le trésor inutile |
| Cible de stabilité | Celle de `Systems.politics`, plus 0,12 × (confiance − 50) + 2 × `over(security)` |
| Bruit `gauss(0, .8)` | `State.year_rng(s, "economy").bell() * (0.8 + modifier noise × 0.4)` |

**Ce que les anciens systèmes deviennent :** `Systems.economy` est supprimé. L'effet `education` de `demography` aussi (il vient de l'école). `pensions` devient un besoin : `needs.social` + 0,15 × max(0, âge médian − 40), donc `needs` prend l'état et non le PIB : signature finale `needs(s) -> Dictionary`. La facture d'énergie, et les anciens traits `revenue`, valent 0,5 % du PIB par point. Le pétrole entre dans `receipts`, × 0,5. La grève fait `gap` −0,8. La source `debt` de `politics` disparaît. Le trait `growth` s'ajoute à la croissance de l'année.

**Conversion des données :** pour les 12 mesures et les 15 événements, `budget: b` devient `debt: -b * 0.5` dans les effets des événements, et `cost: -b * 0.5` pour les mesures (payé à la décision, ajouté à la dette). `revenue: r` devient `receipts: r * 0.5`. `_can_pay` : un coût est possible si `debt + cost <= debt_ceiling(s)`. Une mesure qui rapporte (coût négatif) est toujours payable.

- [ ] **Step 1: Write the failing tests** (valeurs calculées à la main)

```gdscript
## Un pays neutre : 15 000 $ par habitant, postes au niveau attendu.
func _plain() -> Dictionary:
	var s := State.new_game(Generator.generate(4))
	s.country.traits = []
	s.vars.merge({"gdp": 15000.0, "corruption": 40.0, "trust": 50.0, "debt": 60.0, "medianAge": 30.0, "gap": 0.0, "receipts": 0.0}, true)
	s.budget.spending = Budget.needs(s)
	s.lastBudget = s.budget.duplicate(true)
	s.fit = log(15000.0) + 0.2 - Economy.base_level(s)   # 20 % de marge de croissance
	return s

func test_collected_share() -> void:
	same(Budget.collected(_plain()), 0.7263102, "0,55 + 0,12 × ln(10) − 0,0025 × 40")

func test_interest_rises_with_debt() -> void:
	var s := _plain()
	same(Budget.interest_rate(s), 0.02, "dette à 60")
	s.vars.debt = 100.0
	same(Budget.interest_rate(s), 0.034, "dette à 100")

func test_more_spending_lifts_activity_for_a_while() -> void:
	var s := _plain()
	s.budget.spending.admin += 2.0
	_year(s)
	same(s.vars.gap, 0.96, "0,6 × 0,8 × 2")
	same(s.vars.unemployment, 6.616, "7 − 0,4 × 0,96")

func test_debt_identity() -> void:
	var s := _plain()
	var expected: float = s.vars.debt
	var primary := Budget.spending_total(s) - Budget.receipts(s)
	var rate := Budget.interest_rate(s)
	_year(s)
	expected = expected * (1 + rate) / (1 + s.growth / 100 + 0.01) + primary
	same(s.vars.debt, expected, "égalité comptable", 1e-3)

func test_school_pays_late() -> void:
	var a := _plain()
	var b := _plain()
	b.budget.spending.school += 2.0
	for y in 20:
		if y == 2:
			check(absf(b.vars.gdp / a.vars.gdp - 1) < 0.02, "effet déjà visible à 2 ans")
		_year(a)
		_year(b)
	check(b.vars.gdp > a.vars.gdp * 1.05, "aucun effet à 20 ans")

func test_neglect_wears_the_country() -> void:
	var s := _plain()
	s.idle = 5
	var before: float = s.vars.trust
	_year(s)
	check(s.vars.trust < before, "la confiance ne baisse pas")
```

  `_year(s)` est une aide du test : elle calcule `Economy.year(s, false)` et `Economy.growth(s, false)` sur le même état, applique les changements par `State.apply`, range la croissance dans `s.growth`, copie `budget` dans `lastBudget` et avance `s.year` de 1. Ajouter `test_hundred_years_stay_finite` : 50 graines, 100 ans, budgets extrêmes (tout à 0, tout au maximum) ; toutes les `vars` finies, `gdp >= 500`.
  Dans `test_budget.gd` : `test_start_budget_is_balanced` (200 graines : déficit entre −3 et 4, impôts votés entre 10 et 60).

- [ ] **Step 2:** `T budget`, `T economy`. Expected : FAIL.
- [ ] **Step 3:** Implémenter `Budget`, puis `Economy`, puis la conversion. Les effets sur `debt` d'une année sont calculés une fois, dans `Economy.year`, à partir de l'état de début d'année. Ajouter la quête `dette` à `Quests`, et la confiance −12 à `power.cling`.
- [ ] **Step 4:** Interface minimale, pour que le jeu reste jouable : bandeau « Dette 60 %  Capital 3 » ; `VAR_LABELS` : `debt` « Dette », `receipts` « Recettes par an », `trust` « Confiance », `works` « Équipements » ; `debt` rejoint `Labels.BAD` ; textes des nouvelles causes du bilan (`sources`) : `unemployment`, `cuts`, `taxes`, `needs`, `hoard`, `wear`, `deficit`, `trust`.
- [ ] **Step 5:** Suite complète, puis partie automatique : `Godot --path godot -- --seed=2034 --auto=<dossier>`. Expected : 0 échec, 0 ligne `ERROR`. Commit : `Remplace le budget en points par un modèle économique sourcé`.

### Task 6: Voter le budget

**Files:**
- Create: `godot/ui/budget_view.gd`, `godot/engine/advisors.gd`, `godot/tests/test_budget_vote.gd`
- Modify: `godot/engine/{budget,turn}.gd`, `godot/ui/{council,labels,report}.gd`, `godot/main.gd`, `godot/data/{rules,game-texts}.json`

**Interfaces:**
- Consumes: `Budget`, `Economy.year(s, false)`, `Turn.force_anger`.
- Produces:
  - `Budget.change_size(from: Dictionary, to: Dictionary) -> float` : somme des écarts absolus, impôts et dépenses.
  - `Budget.vote_cost(s, to) -> Dictionary` `{"capital": float, "free": bool}`
  - Action `{"type": "budget", "budget": {...}, "mode": "free"|"negotiate"|"force"}`, une seule fois par an (`s.budgetYear == s.year`).
  - `Advisors.forecast(s, budget) -> Dictionary` `{"offre": {"growth", "debt"}, "demande": {...}}` ; `Advisors.closest(s) -> String`.
  - `class_name BudgetView`, signal `voted(budget: Dictionary, mode: String)`.

Règles, dans `rules.json` sous `budgetVote`, inventées : jusqu'à 2 points d'écart, gratuit ; au-delà, capital −1 par tranche de 2 points entamée, 5 au plus. Pas de changement : on ne vote pas, `s.idle` augmente. Un écart supérieur à 2 compte comme réforme (`s.idle = 0`), comme toute mesure prise. Bornes : chaque poste de 0 à 30, chaque impôt de 0 à 40, total des impôts de 5 à 70. Pas de réglage : 0,5. Si le déficit prévu fait passer la dette au-dessus du plafond, le vote reste possible, avec l'avertissement « Vos prêteurs rient nerveusement. »

Conseillers : « Offre » prévoit avec `taxMultiplier` = 3, « Demande » avec 0,5, sans hasard. Au bilan, si l'impôt a changé d'au moins 1 point, une phrase dit qui était le plus proche de `s.taxMultiplier`.

- [ ] **Step 1: Write the failing tests**

```gdscript
func test_small_change_is_free_and_big_change_costs() -> void:
	var s := State.start_game(Generator.generate(4))
	var small: Dictionary = s.budget.duplicate(true)
	small.spending.school += 2.0
	check(Budget.vote_cost(s, small).free, "2 points devraient être gratuits")
	var big: Dictionary = s.budget.duplicate(true)
	big.spending.school += 5.0
	same(Budget.vote_cost(s, big).capital, 3.0, "5 points : 3 tranches entamées")

func test_vote_once_a_year() -> void:
	var s := State.start_game(Generator.generate(4))
	var b: Dictionary = s.budget.duplicate(true)
	b.spending.works += 1.0
	var voted: Dictionary = Turn.act(s, {"type": "budget", "budget": b, "mode": "free"}).state
	check(Turn.act(voted, {"type": "budget", "budget": b, "mode": "free"}).has("error"), "deuxième vote accepté")

func test_impossible_budgets_are_refused() -> void:
	var s := State.start_game(Generator.generate(4))
	for wrong in [-1.0, 31.0, NAN, INF]:
		var b: Dictionary = s.budget.duplicate(true)
		b.spending.school = wrong
		check(Turn.act(s, {"type": "budget", "budget": b, "mode": "force"}).has("error"), "accepté : %s" % wrong)

func test_advisors_disagree_on_taxes_only() -> void:
	var s := State.start_game(Generator.generate(4))
	var b: Dictionary = s.budget.duplicate(true)
	b.taxes.income += 4.0
	var f := Advisors.forecast(s, b)
	check(f.offre.growth < f.demande.growth, "l'Offre devrait craindre la hausse d'impôts")
	same(Advisors.forecast(s, s.budget).offre, Advisors.forecast(s, s.budget).demande, "même avis sans changement")
```

  Plus, dans `test_council.gd` : `test_council_opens_on_budget_with_one_click_renewal` (l'onglet Budget existe, le bouton « Reconduire » est actif), et `test_council_always_offers_something` : dette au plafond et capital à 0, il reste au moins un bouton actif en plus de « Sortir sur le terrain ».

  Dans `test_screens.gd` : `test_budget_view_hides_anger_in_dictatorship` (aucun texte de l'écran ne contient « Colère ») et `test_huge_debt_stays_readable` (dette à 987 : le bandeau affiche « Dette 987 % »).

- [ ] **Step 2:** `T budget_vote`, `T council`, `T screens`. Expected : FAIL.
- [ ] **Step 3:** Implémenter le moteur, puis l'écran selon le croquis de la spec : premier onglet du Conseil ; chaque ligne montre la valeur, `[-]`, `[+]` et une flèche si le poste est sous ce qu'attendent les habitants ; total, déficit, dette et prévisions se mettent à jour à chaque clic. Boutons « Reconduire », « Négocier » ou « Adopter », et 49.3 ou Décret. Le vote passe par `parliament.play`, comme une mesure.
- [ ] **Step 4:** Captures du Conseil avec `preview_rooms.tscn`, en démocratie et en dictature ; vérifier que rien ne déborde à 1280 × 720. Suite complète. Expected : 0 échec. Commit : `Ajoute le budget annuel, son vote et les deux conseillers`.

### Task 7: Faillite

**Files:**
- Modify: `godot/engine/{economy,turn,power}.gd`, `godot/ui/council.gd`, `godot/data/{rules,game-texts}.json`
- Test: `godot/tests/test_bankruptcy.gd`

**Interfaces:**
- Produces: événement spécial `faillite`, prioritaire sur tout autre tirage ; `s.defaults: int`.

À la fin de l'année, si `vars.debt > Budget.debt_ceiling(s)`, l'événement de l'année suivante est `faillite`. Si une chute arrive la même année, la chute passe d'abord et la faillite attend dans `s.event`. Choix :
- **a, ne pas rembourser** : effets de l'essai (dette × 0,45, confiance −30, boule de neige −0,3, richesse −6 %, colère +8, dépenses × 0,85) ;
- **b, plan d'aide et ses 412 conditions** : dette × 0,8, confiance −8, colère +10, dépenses × 0,8.

Les deux sont toujours possibles, sans coût à payer. `lastBudget` suit la coupe, pour ne pas la compter deux fois.

- [ ] **Step 1: Write the failing tests:** `test_debt_over_ceiling_triggers_bankruptcy` (dette mise au plafond + 20 → `s.event == "faillite"` après `end`) ; `test_default_cuts_debt_and_trust` (dette 200 → 90, confiance 50 → 20, `defaults == 1`) ; `test_both_answers_always_possible` (capital 0, dette 500) ; `test_fall_comes_before_bankruptcy` (les deux la même année : `s.fall` d'abord, puis `s.event` intact après `cling`) ; `test_save_during_bankruptcy` (`read` rend la même session).
- [ ] **Step 2:** `T bankruptcy`. Expected : FAIL.
- [ ] **Step 3:** Implémenter. Textes : 3 variantes selon `s.defaults`. La troisième : « Vos prêteurs ont installé une cloche. Elle sonne souvent. »
- [ ] **Step 4:** Suite complète. Expected : 0 échec. Commit : `Ajoute la faillite et le plan d'aide`.

### Task 8: Paliers et classement mondial

**Files:**
- Create: `godot/engine/tiers.gd`, `godot/data/tiers.json`, `godot/tests/test_tiers.gd`
- Modify: `godot/engine/{state,turn,data}.gd`, `godot/ui/{hud,report}.gd`, `godot/data/game-texts.json`

**Interfaces:**
- Produces, `class_name Tiers` : `score(s) -> float`, `index(s) -> int` (0 = ruine … 6 = superpuissance), `id_of(i: int) -> String`, `rank(s) -> int` (1 à 195).
- État : `s.tier: int`, `s.bestRank`, `s.worstRank`, `s.titles: Array`. Signaux : `"tier.up"`, `"tier.down"`, `"title.first"`, `"title.last"`.

`score` = 0,40 × prospérité + 0,25 × stabilité + 0,15 × autonomie + 0,20 × influence ; influence = moyenne de la moyenne des quatre blocs et de la moyenne des trois couches technologiques.
Seuils bas : `ruine` 0, `crise` 18, `degrade` 30, `moyen` 42, `bien` 54, `montante` 66, `superpuissance` 80. Pour éviter le clignotement, on ne redescend d'un palier que 2 points sous son seuil.
Classement : 194 scores fixes, `6 + 84 × (i / 193)^0.9` pour i de 0 à 193 ; rang = 1 + nombre de scores supérieurs. Titres, une seule fois par partie : rang 1, rang 195.

- [ ] **Step 1: Write the failing tests:** `test_tier_thresholds` (scores 17.9, 18, 80 → 0, 1, 6) ; `test_tier_does_not_flicker` (palier 3, score 41 → reste 3 ; score 39.9 → 2) ; `test_rank_bounds` (score 95 → 1 ; score 2 → 195) ; `test_title_given_once` ; `test_starting_countries_spread` (200 graines : au moins 4 paliers différents, aucun départ au palier 0 ou 6).
- [ ] **Step 2:** `T tiers`. Expected : FAIL.
- [ ] **Step 3:** Implémenter. Bandeau : nom du palier et « 87e sur 195 ». Le bilan annonce un changement de palier avant les causes. Textes : 2 par changement et par palier, et une cérémonie pour chaque titre (195e : « La remise du prix a lieu dans le noir, par conviction et par nécessité. »). Si un départ tombe hors des bornes du dernier test, ajuster les poids dans `tiers.json`, pas le test.
- [ ] **Step 4:** Suite complète. Expected : 0 échec. Commit : `Ajoute les paliers et le classement mondial`.

### Task 9: L'île montre l'état du pays

**Files:**
- Create: `godot/world/decor.gd`, `godot/tests/test_decor.gd`
- Modify: `godot/world/{island,crowd,models,preview}.gd`, `godot/main.gd`, `godot/assets/CREDITS.md`, `godot/data/game-texts.json`
- Add: `godot/assets/city/` (5 immeubles et leur texture), depuis le paquet Kenney City Kit (Commercial) déjà présent dans `~/Downloads/kenney-0.4`. S'il n'y est plus, faire des tours en formes simples.

**Interfaces:**
- Consumes: `Tiers.index(s)`.
- Produces: `class_name Decor extends Node3D`, `show_tier(i: int) -> void` ; `Island.show_tier(i: int) -> void` ; `Field.complaint(s) -> String` ; option `--tier=0..6` de `preview.tscn`.

| Palier | Décor |
|---|---|
| 6 | 5 tours, drapeaux sur le palais et le port, 4 bateaux de plus, file de 5 dirigeants étrangers devant le palais |
| 5 | 3 tours, dont une en chantier ; 2 bateaux de plus |
| 4 | Lampadaires allumés, jardinières |
| 3 | L'île actuelle |
| 2 | Façades ternies (couleur × 0,8), nids-de-poule, un lampadaire sur deux éteint |
| 1 | Façades × 0,65, magasins fermés par des planches, poubelles pleines, graffitis |
| 0 | Façades × 0,5, fissures sur le palais, dôme penché de 12°, statue tombée, chèvre devant la porte (formes simples) |

Les objets ajoutés n'ont pas de collision, sauf les tours. Aucun ne se trouve à moins de 4 m de la porte, sur un chantier ou sur le point de départ de la saison.

- [ ] **Step 1: Write the failing tests:** `test_each_tier_has_its_own_decor` (les listes d'objets visibles des 7 paliers sont différentes) ; `test_decor_never_blocks_door_or_sites` (20 graines × 7 paliers, distances ci-dessus) ; `test_tiers_can_change_both_ways` (0 → 6 → 0 redonne le même décor) ; `test_complaints_change_with_tier` (3 phrases au moins par palier ; en dictature, une phrase prudente).
- [ ] **Step 2:** `T decor`. Expected : FAIL.
- [ ] **Step 3:** Implémenter. Les habitants disent une plainte de leur palier ; l'indice de l'année reste donné une fois sur deux. Les 21 phrases gardent celles de la spec et visent l'État, jamais les pauvres.
- [ ] **Step 4:** Sept captures `preview.tscn -- --seed=2034 --tier=N`, et deux vues de près (paliers 0 et 6). Les regarder une par une. Suite complète. Expected : 0 échec, au moins 50 images par seconde aux paliers 0 et 6 sur le Mac de développement. Commit : `Fait changer l'île avec le palier du pays`.

### Task 10: Nouvelles mesures et nouveaux événements

**Avant de commencer :** demander à l'auteur son tri de l'annexe de la spec s'il ne l'a pas donné. Sans réponse, faire les autres tâches d'abord.

**Files:**
- Modify: `godot/data/{rules,game-texts}.json`, `godot/engine/{turn,field}.gd`, `godot/ui/council.gd`, `godot/world/island.gd`
- Test: `godot/tests/test_content.gd`

**Interfaces:**
- Produces: effets nouveaux pour les mesures et événements : `trust`, `gap`, `works`, `education`, `debt`, `receipts` ; `"spending": {"social": -1.5}` change durablement un poste ; conditions `"tierMin"`, `"tierMax"` et `"debtAbove"`.

Chaque mesure garde la forme actuelle (`id`, `domain`, `cost`, `capital`, `delay`, `pause`, `effects`) et trois textes (`name`, `pitch`, `done`). Chaque événement a deux réponses, toutes deux défendables. Le coût et l'effet principal de chaque mesure suivent l'annexe, avec un gain et un piège. Seules les mesures de chantier ont un bâtiment sur l'île.

- [ ] **Step 1: Write the failing tests:** `test_content_is_complete` (24 mesures, 30 événements communs ; textes non vides ; effets connus) ; `test_every_measure_has_a_catch` (au moins un coût, un effet négatif ou un capital négatif) ; `test_no_event_repeats_too_soon` (sur 40 ans et 20 graines, jamais deux fois le même événement en moins de `eventPause` ans) ; `test_events_are_varied` (au moins 12 événements différents en 40 ans, en médiane).
- [ ] **Step 2:** `T content`. Expected : FAIL.
- [ ] **Step 3:** Écrire les données et les textes retenus. Relire chaque texte : drôle, sans cible fragile, sans chiffre dans la blague.
- [ ] **Step 4:** Suite complète et captures des trois onglets du Conseil. Expected : 0 échec, liste défilante sans débordement. Commit : `Double les mesures et les événements`.

### Task 11: Contenu des extrêmes et messages des habitants

**Files:**
- Modify: `godot/data/{rules,game-texts}.json`, `godot/ui/report.gd`, `godot/engine/field.gd`
- Test: `godot/tests/test_content.gd`, `godot/tests/test_screens.gd`

**Interfaces:**
- Consumes: `tierMin`, `tierMax`, `Tiers.index`.
- Produces: `Field.feed(s, report) -> Array[String]` : 3 messages d'habitants, tirés de la graine.

| Palier 6 (`tierMin: 6`) | Palier 0 (`tierMax: 0`) |
|---|---|
| Mesures : accueillir un sommet mondial ; racheter la dette des autres ; programme spatial | Mesures : payer les fonctionnaires en noix de coco ; imprimer des billets plus longs ; louer le drapeau à une marque de soda |
| Événements : un empire demande à être votre colonie ; votre heure devient l'heure officielle mondiale ; pénurie de tapis rouge | Événements : la chèvre ministre fait une déclaration ; un touriste prend le palais pour une ruine antique et achète un billet ; la coupure de courant fête ses cent jours |

Les trois mesures de ruine coûtent 0 en argent et en capital : il reste donc toujours quelque chose à faire.

- [ ] **Step 1: Write the failing tests:** `test_extreme_content_only_at_extremes` ; `test_ruined_country_always_has_a_free_measure` (palier 0, dette 500, capital 0 : au moins une mesure possible) ; `test_feed_hides_anger_in_dictatorship` (aucun des mots « colère », « révolte », « manifestation ») ; `test_feed_is_deterministic`.
- [ ] **Step 2:** `T content`, `T screens`. Expected : FAIL.
- [ ] **Step 3:** Implémenter. Le bilan montre le fil sous les causes : un nom d'utilisateur inventé et une phrase, sans chiffre. 4 messages par palier et 2 par grande cause (chômage, impôts, coupes, faillite, quête).
- [ ] **Step 4:** Suite complète. Expected : 0 échec. Commit : `Ajoute le contenu des extrêmes et les messages des habitants`.

### Task 12: Joueurs automatiques et équilibrage

**Files:**
- Create: `godot/tools/bots.gd`, `godot/tests/test_balance.gd`
- Modify: `package.json` (`godot:bots`), `godot/data/rules.json`, `godot/engine/` si un défaut apparaît

**Interfaces:**
- Produces: `Bots.play(seed: int, policy: String, years: int) -> Dictionary` (état final et années des paliers) ; politiques `parfaite`, `correcte`, `reconduire`, `couper`, `depenser`, `pire`, jouées seulement par `Turn.act`, donc avec les vraies règles. Aucun robot ne choisit « Partir ».

Cibles sur 1 000 pays et 40 ans : `parfaite` atteint le palier 6 dans au moins 60 % des pays ; `pire` atteint le palier 0 dans au moins 90 % ; aucune des quatre autres n'atteint le palier 6 dans plus de 10 % ; `correcte` finit au-dessus de `reconduire` dans au moins 80 % ; aucun nombre infini ; aucune partie bloquée.

- [ ] **Step 1: Write the failing test** `test_strategies_reach_expected_tiers`, avec ces cibles sur 60 pays pour rester rapide, et `test_no_dead_end` : chaque année de chaque partie, au moins une action réussit.
- [ ] **Step 2:** `T balance`. Expected : FAIL (`Bots` absent).
- [ ] **Step 3:** Écrire les robots, en reprenant les politiques de l'essai ; `parfaite` prend aussi la mesure possible au meilleur effet sur le score. Régler seulement les chiffres `play`, `tiers.json` et les mesures, jamais ceux de `study`. Noter chaque réglage dans le journal.
- [ ] **Step 4:** `npm run godot:bots` sur 1 000 pays. Expected : toutes les cibles tenues. Copier le tableau dans le journal.
- [ ] **Step 5:** Comparaison réelle. Avec `pace` à 1, usure et boule de neige à 0, simuler quelques pays de 1990 à 2019. **Demander d'abord à l'auteur l'accord pour télécharger les séries (nom, source, taille).** Sans accord, noter l'étape comme non faite.
- [ ] **Step 6:** Suite complète. Expected : 0 échec. Commit : `Équilibre le jeu avec des joueurs automatiques`.

### Task 13: Vérification d'ensemble et documents

**Files:**
- Modify: `README.md`, `godot/main.gd` (`--auto`), `docs/superpowers/specs/2026-12-19-monde-credible-design.md` (seulement si une règle a changé)

- [ ] **Step 1:** Étendre `--auto` : refuser une quête, accepter la suivante, voter un budget, s'accrocher une fois. Ajouter `--worst`, qui joue 30 ans avec la pire politique et capture chaque nouveau palier.
- [ ] **Step 2:** Lancer `--auto` et `--worst`, regarder toutes les captures. Expected : 0 ligne `ERROR`, textes lisibles, ruine atteinte.
- [ ] **Step 3:** Mettre à jour le README : partie libre, quêtes, budget, paliers, « s'accrocher ».
- [ ] **Step 4:** `npm run godot:export`, puis jouer une année dans le navigateur. Expected : aucune erreur dans la console.
- [ ] **Step 5:** Suite complète, `npm test`, `npm run build`. Expected : 0 échec. Commit : `Termine la version 0.5`.
