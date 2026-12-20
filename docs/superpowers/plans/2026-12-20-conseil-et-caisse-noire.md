# Version 0.6, Conseil léger et caisse noire : plan de construction

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Un Conseil en étapes avec quatre dossiers par an, un tableau de bord complet, de quoi ne plus être coincé, et une caisse noire avec décorations et scandales rares.

**Architecture:** Le moteur gagne trois modules sans nœud : `Desk` (tirage des dossiers), `Snapshot` (valeurs de l'an dernier) et `Purse` (caisse noire, soupçons, scandale). `Turn.act` reste la seule porte d'entrée. L'écran `Council` devient un simple enchaînement d'étapes, chacune dans son fichier. Les décorations vivent dans un nœud à part, que le changement de palier n'efface pas.

**Tech Stack:** Godot 4.8, GDScript, données JSON.

**Spec:** `docs/superpowers/specs/2026-12-20-conseil-et-caisse-noire-design.md`

## Global Constraints

- Réponses et textes du jeu en français ; code en anglais. `src/`, `prototype/`, `maquette/`, `godot-essai/` ne sont ni modifiés ni importés.
- `godot/engine/` : aucun nœud, aucune scène, aucune date, aucun hasard hors de la graine (`State.year_rng`). Même graine et mêmes décisions : même résultat.
- Les chiffres vivent dans `godot/data/`. Ceux de cette version sont inventés : `"source": "invented"`.
- Le rôle du capital et son maximum (**10**) ne changent pas.
- Dictature : la colère n'est jamais montrée, ni son évolution.
- Un effet chiffré est toujours écrit à part de la blague. L'humour vise le dirigeant, sa famille et son administration.
- Rien ne ralentit le déplacement du joueur. Aucun modèle 3D à télécharger.
- Chaque écran tient en 1280 × 720 sans défiler, sauf le détail du budget.
- Aucune donnée personnelle dans un fichier publié. Commits sur `version-0.6` ; pas d'envoi sans demande.
- GDScript : déclarer le type d'une variable lue dans un dictionnaire (`var x: float = …`).
- Tests : `npm run -s godot:test` (tout) ou, depuis la racine, `/Applications/Godot.app/Contents/MacOS/Godot --headless --path godot -s res://tests/run.gd -- <filtre>` (noté `T <filtre>` plus bas). Le filtre porte sur le nom du fichier ou du test.

## Review Focus

1. **La situation change après le tirage** (faillite, réponse coûteuse) : les dossiers garantis peuvent devenir inaccessibles. On doit toujours pouvoir sortir sur le terrain. → tâche 2
2. **Le régime change avec des dossiers déjà tirés** (on s'accroche) : un dossier réservé à la démocratie affiche « Impossible sous ce régime », et aucun écran ne montre la colère. → tâches 2 et 3
3. **Reprendre une partie** en plein Conseil, en saison ou juste après un scandale : mêmes dossiers, mêmes valises, mêmes décorations. → tâches 1, 5 et 8
4. **La touche Tab au mauvais moment** (scène de vote, bilan, fiche, signature) : rien ne se passe, et la promenade reprend exactement où elle était. → tâche 3
5. **Les textes les plus longs** (nom de mesure, dette à trois chiffres, prix en dictature) dans une chemise étroite : rien n'est coupé. → tâche 2

## Structure des fichiers

| Fichier | Rôle |
|---|---|
| `godot/engine/desk.gd` (nouveau) | Tirage des quatre dossiers, dossier gardé |
| `godot/engine/snapshot.gd` (nouveau) | Photo des valeurs d'une année, évolution, phrase de l'année |
| `godot/engine/purse.gd` (nouveau) | Valises, magouilles, achats, soupçons, scandale |
| `godot/data/purse.json` (nouveau) | Chiffres de la caisse noire |
| `godot/engine/turn.gd`, `state.gd`, `budget.gd`, `data.gd` | Nouvelles actions, nouvelles clés, budgets tout prêts |
| `godot/game/save.gd` | Version 3, nouvelles clés vérifiées, empreinte de toutes les données |
| `godot/ui/council.gd` | Enchaîne les étapes, ne dessine plus rien lui-même |
| `godot/ui/event_view.gd`, `budget_choice.gd`, `desk_view.gd`, `dashboard.gd`, `drawer_view.gd` (nouveaux) | Une étape chacun |
| `godot/ui/hud.gd` | Bandeau allégé |
| `godot/world/trophies.gd` (nouveau) | Fontaine et statues sur l'île |
| `godot/world/office.gd` | Décorations du bureau |
| `godot/tools/bots.gd` | Robots « ordinaire » et « corrompue » |

---

### Task 1: Le tirage des dossiers

**Files:**
- Create: `godot/engine/desk.gd`, `godot/tests/test_desk.gd`
- Modify: `godot/engine/turn.gd`, `godot/engine/state.gd`, `godot/data/rules.json`, `godot/data/game-texts.json`, `godot/game/save.gd`, `godot/ui/council.gd`, `godot/tests/test_save.gd`, `godot/tests/test_content.gd`

**Interfaces:**
- Produces:
  - `s.desk` : `null` (aucune limite, cas de `State.new_game`) ou `{"ids": Array, "kept": String|null}` ; `s.deskSeen` : `{id: année}`
  - `Desk.draw(s: Dictionary) -> void` remplit `s.desk` et `s.deskSeen`
  - `Desk.gains(d: Dictionary) -> bool`, `Desk.affordable(s, d) -> bool`
  - `Desk.keep(s: Dictionary, id: String) -> String` (erreur ou "")
  - `Turn.closed(s, d) -> Dictionary` `{reason, until}` : palier, régime ou pause, sans regarder l'événement ni la chute
  - Action `{"type": "keep", "id": id}`

- [ ] **Step 1: Écrire les tests** dans `test_desk.gd`

```gdscript
func _affordable(s) -> int: return s.desk.ids.filter(func(id): return Desk.affordable(s, Turn.find_decision(id))).size()

test_start_game_draws_four:
	same(State.start_game(Generator.generate(4)).desk.ids.size(), 4)
	same(State.new_game(Generator.generate(4)).desk, null)
test_draw_is_always_fair:   # 60 graines × 25 ans ; une mesure prise par an si possible ; s'accrocher après une chute
	chaque année, juste après le tirage : 4 identifiants différents, au moins un Desk.gains, au moins un Desk.affordable, aucun closed
test_draw_survives_misery:  # dette au plafond + 50, capital 0, toutes les mesures prises cette année sauf celles sans pause
	same(desk.ids.has("commission"), true) et les garanties tiennent
test_same_seed_same_desk: deux parties identiques → mêmes ids pendant 15 ans
test_off_desk_is_refused: Turn.options(s, id absent).reason == "desk" ; act decide → error ; avec desk null → accepté
test_keep_one:
	keep(a) puis fin d'année → a dans les ids suivants, kept redevenu null
	keep(a), keep(b) → seul b est gardé ; keep(b) deux fois → null
	keep(mesure prise cette année) et keep(id hors du bureau) → error
test_urgent_needs_come_up: 200 graines, vars.energy = 10 au départ et maintenu ;
	en 5 ans, une mesure avec effects.energy > 0 a été proposée dans au moins 90 % des pays
test_extremes_have_a_place: palier 0 et palier 6, aucune mesure rare en pause → au moins une mesure rare parmi les ids
```

Dans `test_save.gd` : `test_save_keeps_desk` (aller-retour avec un dossier gardé, `desk` et `deskSeen` identiques) ; une sauvegarde dont `desk.ids` contient un identifiant inconnu est ignorée ; une sauvegarde de version 2 est `outdated`.

- [ ] **Step 2: Vérifier l'échec.** Run: `T desk` — Expected: échec, `Desk` inconnu.

- [ ] **Step 3: Ajouter les données.** Dans `rules.json` :

```json
"desk": {"source": "invented", "size": 4, "seenLastYear": 0.25, "seenRecently": 0.5, "boost": 3,
  "needs": {"energy": {"below": 35}, "chips": {"below": 30}, "materials": {"below": 30}, "education": {"below": 40},
    "stability": {"below": 40}, "trust": {"below": 35}, "capital": {"below": 2},
    "anger": {"above": 45}, "corruption": {"above": 50}, "debt": {"above": 70}}}
```

et la mesure de secours : `{"id": "commission", "domain": "politique", "cost": 0, "capital": 1, "delay": 1, "pause": 1, "fallback": true, "effects": {"trust": -1}}`. Texte : « Commission de réflexion » / « Elle rendra ses conclusions à la commission suivante. » / « La commission conclut qu'il faudrait une commission. »

- [ ] **Step 4: Écrire `Desk`.** `closed` est extrait de `Turn.options`, qui l'appelle ensuite. `options` renvoie la raison `"desk"` si `s.desk != null` et que l'identifiant n'y est pas. Ordre de `draw`, avec le flux `State.year_rng(s, "desk")` :
  1. candidats = mesures non `fallback`, `Turn.available` et non `closed` ;
  2. le dossier gardé, s'il est encore candidat ;
  3. une mesure rare (`tierMin` ou `tierMax`), s'il y en a et qu'aucune n'est prise ;
  4. si rien ne `gains` : une mesure qui `gains` et `affordable`, sinon la commission ;
  5. si rien n'est `affordable` : une mesure `affordable`, sinon la commission ;
  6. compléter jusqu'à quatre. S'il manque des candidats, en laisser moins de quatre.

  Tirage pondéré avec `Rng.weighted` : poids 1, × `boost` pour chaque besoin du tableau que la mesure améliore (`cost < 0` et `debt` négatif améliorent la dette), × `seenLastYear` ou × `seenRecently` (2 ans) selon `deskSeen`. `gains` : `capital > 0`, `cost < 0`, `effects.gdp > 0` ou `effects.receipts > 0`. `affordable` : peut payer la dette et le capital (`Turn._can_pay`).

- [ ] **Step 5: Brancher.** `State.start_game` et la fin de `_end_year` appellent `Desk.draw` (dans `_end_year`, seulement si `s.desk != null`, après `_draw_event`). `Save.VERSION = 3`, clés vérifiées. `Council` n'affiche que les mesures dont la raison n'est pas `"desk"`, pour rester jouable. `test_content_is_complete` : 25 mesures communes.

- [ ] **Step 6: Vérifier.** Run: `T desk` puis `npm run -s godot:test` — Expected: 0 échec, sauf `test_balance` si l'équilibre bouge. Dans ce cas, ne pas toucher aux chiffres : noter l'écart dans le journal et marquer ce seul test en attente jusqu'à la tâche 4.

- [ ] **Step 7: Commit** « Tire quatre dossiers par an au lieu de montrer toutes les mesures »

---

### Task 2: Le Conseil en étapes

**Files:**
- Create: `godot/ui/event_view.gd`, `godot/ui/budget_choice.gd`, `godot/ui/desk_view.gd`
- Modify: `godot/ui/council.gd`, `godot/engine/budget.gd`, `godot/main.gd`, `godot/ui/preview_rooms.gd`, `godot/data/game-texts.json`
- Test: `godot/tests/test_council.gd` (réécrit), `godot/tests/test_budget_vote.gd`

**Interfaces:**
- Consumes: `s.desk`, `Desk.keep`, `Turn.options`
- Produces:
  - `Budget.preset(s: Dictionary, direction: int) -> Dictionary` (−1 ceinture, +1 dépenser)
  - `Council.open(s: Dictionary, step := "") -> void`, `Council.step: String` parmi `event, dashboard, budget, desk, drawer`
  - `BudgetChoice` : signal `voted(budget, mode)`, boutons `renew`, `tighten`, `spend`, `details`, et `detail: BudgetView`
  - `DeskView` : signaux `decided(id, mode)`, `kept(id)`, `leave`, `drawer` ; `folders: {id: Button}` ; `show_folder(id: String)` ; `opened: Control|null`
  - `EventView` : signal `answered(choice)`
  - `Council` garde ses signaux actuels et ajoute `kept(id)`

- [ ] **Step 1: Tests du budget tout prêt** (`test_budget_vote.gd`)

```gdscript
test_presets_pass_without_debate:   # 100 graines, les deux directions
	check(Budget.valid(b)); check(Budget.vote_cost(s, b).free)
	signf(dépenses(b) - dépenses(s.budget)) == direction ; impôts inchangés ; aucun poste négatif
	Budget.change_size(s.budget, b) >= 1.9   # sauf si un poste bute sur sa limite
test_preset_repeats_until_zero: 60 fois direction −1 → toujours valide
```

- [ ] **Step 2: Vérifier l'échec**, puis écrire `Budget.preset` : total des dépenses ± (`budgetVote.free` − 0,01), réparti au prorata des postes, borné à `[0, maxSpending]`. Run: `T preset` — Expected: PASS.

- [ ] **Step 3: Tests du Conseil.** Remplacer ceux qui comptent toutes les cartes ou lisent `tabs` ; garder les autres garanties (colère masquée, double clic pour partir, réponse « vous n'en avez pas les moyens », prêteurs qui refusent).

```gdscript
test_steps_follow_each_other: événement → "event" ; après réponse → "budget" ; après reconduction → "desk"
test_desk_shows_closed_folders: 4 chemises ; leur texte contient le nom et le prix politique, pas la blague ni les effets
test_folder_opens: show_folder(id) → blague, effets, délai, boutons Négocier / 49.3 / Garder pour l'an prochain
test_only_one_folder_open: ouvrir b referme a
test_taken_folder_stays_signed: après decide, la chemise est là, marquée « Signé », sans bouton
test_budget_three_choices: 3 choix + « Détailler » ; un clic sur tighten émet (preset(−1), "free")
test_details_open_the_full_budget: details → BudgetView complet, retour possible
test_can_always_leave: dette au plafond, capital 0, aucune mesure possible → bouton « Sortir sur le terrain » actif
test_regime_change_with_drawn_desk: bureau contenant "elections", passage en autoritaire → « Impossible sous ce régime. »,
	aucun texte « Colère » ni « 49.3 »
test_longest_names_fit: pour chaque mesure, la chemise (250 px) a une hauteur minimale ≤ 200 px
```

- [ ] **Step 4: Vérifier l'échec.** Run: `T council` — Expected: échecs sur les étapes.

- [ ] **Step 5: Écrire les trois vues et le nouveau `Council`.** `open(s)` sans étape choisit : `event` si `s.event`, sinon `budget` si `s.budgetYear != s.year`, sinon `desk`. L'étape `dashboard` arrive à la tâche 3. Textes exacts : « Reconduire », « Se serrer la ceinture », « Dépenser plus », « Détailler les impôts et les dépenses », « Garder pour l'an prochain », « Signé », « Sortir sur le terrain ». Sous chaque choix de budget : le déficit prévu (`Budget.deficit`) et « Services en baisse » ou « Services en hausse ». La proposition de quête, « Abandonner la quête » et « Quitter le pouvoir » restent à l'étape `desk` jusqu'à la tâche 3. Image de chaque chemise : une couleur et un symbole dessiné par domaine, sans fichier.

- [ ] **Step 6: Placer les étapes.** `budget` et `event` : panneau à droite, comme aujourd'hui. `desk` : panneau large en bas, le bureau 3D visible au-dessus ; une chemise ouverte remplace la rangée, avec « Retour aux dossiers ». Adapter `main.gd` (`_decide`, `kept`, `_autoplay`) et `preview_rooms` (`--view=council --step=budget|desk --open=<id>`).

- [ ] **Step 7: Vérifier et regarder.** Run: `npm run -s godot:test`, puis des captures des étapes pour les graines 0 (dictature) et 4 (démocratie). Expected: 0 échec hors `test_balance` en attente ; rien de coupé ni de défilant en 1280 × 720.

- [ ] **Step 8: Commit** « Découpe le Conseil en étapes, avec quatre dossiers à ouvrir »

---

### Task 3: Le tableau de bord et le bandeau allégé

**Files:**
- Create: `godot/engine/snapshot.gd`, `godot/ui/dashboard.gd`, `godot/tests/test_dashboard.gd`
- Modify: `godot/engine/state.gd`, `godot/engine/turn.gd`, `godot/ui/hud.gd`, `godot/ui/council.gd`, `godot/ui/desk_view.gd`, `godot/world/leader.gd`, `godot/main.gd`, `godot/game/save.gd`
- Test: `godot/tests/test_screens.gd`, `godot/tests/test_save.gd`

**Interfaces:**
- Produces:
  - `s.opening` et `s.last` : photos `{clé: nombre}` ; `s.last` vaut `null` la première année
  - `Snapshot.take(s) -> Dictionary` : toutes les `State.VARS`, plus `prosperity, autonomy, growth, rank, receipts, spending, deficit, ceiling`
    (`receipts` devient ici les recettes totales ; l'effet cumulé des mesures se nomme `extraReceipts`)
  - `Snapshot.changes(s) -> Dictionary` : photo du moment moins `s.last`, vide sans `s.last`
  - `Snapshot.headline(s) -> Dictionary` `{"best": clé|null, "worst": clé|null}`
  - `Dashboard.new(s: Dictionary, in_council: bool)` : signaux `close`, `quest(action)`, `resign`
  - Action d'entrée `"dashboard"` (Tab)

- [ ] **Step 1: Écrire les tests**

```gdscript
test_changes_compare_with_last_year: première année → {} ; après une fin d'année puis vars.trust += 7 → changes.trust == valeur actuelle − valeur à l'ouverture précédente
test_headline: stabilité +12 et confiance −9 imposées → best "stability", worst "trust" ; aucun changement ≥ 1 → null, null
	candidats : prosperity, autonomy, stability, anger, trust, corruption, education ; la colère et la corruption comptent à l'envers
test_headline_never_tells_anger_in_dictatorship: seule la colère bouge, angerHidden → null, null
test_dashboard_shows_everything: les 6 titres de blocs et chaque valeur du tableau de la spec, voisins compris
test_dashboard_hides_anger: dictature → « Non disponible », aucun écart à côté
test_arrow_colors: dette en hausse → Style.BAD ; école en hausse → Style.GOOD ; sans photo → aucune flèche
test_quest_and_resign_live_here: Accepter, Refuser, Abandonner, Quitter le pouvoir (deux clics) présents si in_council, absents sinon
test_hud_is_light: le bandeau contient année, palier, capital, dette ou réserves, colère, stabilité ; ni Prospérité, ni Autonomie, ni quête
test_council_starts_on_dashboard: open(s) sans événement → "dashboard" une fois par année, puis "budget"
```

- [ ] **Step 2: Vérifier l'échec.** Run: `T dashboard` — Expected: `Snapshot` inconnu.

- [ ] **Step 3: Écrire `Snapshot`.** `State.new_game` : `opening = take(s)`, `last = null`. Fin de `_end_year` : `s.last = s.opening`, `s.opening = Snapshot.take(s)`. Vérifier les deux clés dans `Save`.

- [ ] **Step 4: Écrire `Dashboard` et alléger `Hud`.** Six blocs sur trois colonnes et deux rangées, largeur 1180 au plus, contenu exactement conforme au tableau de la partie 4 de la spec. Deux boutons du Conseil : « Passer au budget » (ou « Retour aux dossiers » si le budget est voté) et, depuis chaque étape, « Tableau de bord ». Retirer la quête et le départ de `DeskView`.

- [ ] **Step 5: La touche Tab.** Seulement si `session.phase == "season"` et qu'aucun autre écran n'est ouvert : souris libérée, dirigeant figé, foule en pause, temps de saison arrêté. Tab ou Échap referme et rend l'état précédent, souris comprise. Ajouter `test_season_freezes_behind_dashboard` dans `test_dashboard.gd` pour la règle pure `Dashboard.allowed(phase: String, screen_open: bool) -> bool` : vrai seulement pour `("season", false)`.

- [ ] **Step 6: Vérifier et regarder.** Run: `npm run -s godot:test`, puis captures (graine 4 après 3 ans, graine 0, palier 0, palier 6) et une ouverture et fermeture de Tab dans le jeu lancé. Expected: lisible sans défilement.

- [ ] **Step 7: Commit** « Ajoute le tableau de bord du pays et allège le bandeau »

---

### Task 4: Dix mesures, et de quoi agir

**Files:**
- Modify: `godot/data/rules.json`, `godot/data/game-texts.json`, `godot/tools/bots.gd`, `godot/tools/run_bots.gd`
- Test: `godot/tests/test_content.gd`, `godot/tests/test_balance.gd`

**Interfaces:**
- Consumes: `s.desk`, `Desk.affordable`
- Produces: politique de robot `"ordinaire"` ; résultat `choice` dans `Bots.table` : part des années (à partir de la 2e) où au moins **deux** dossiers sont `affordable` à l'ouverture. Deux, car l'un des deux est le dossier garanti.

- [ ] **Step 1: Tests.** `test_content_is_complete` : 35 mesures communes. `test_every_measure_has_a_catch` couvre déjà la contrepartie. Dans `test_balance.gd` : `check(r.ordinaire.choice >= 0.8, …)`, et `ordinaire` soumis au plafond de 10 % de superpuissances.

- [ ] **Step 2: Vérifier l'échec.** Run: `T content` et `T balance` — Expected: 25 au lieu de 35 ; `ordinaire` absent.

- [ ] **Step 3: Ajouter les mesures**, avec ces valeurs de départ :

| id | domaine | cost | capital | delay | pause | effects |
|---|---|---|---|---|---|---|
| `marches` | politique | 0,5 | +2 | 1 | 3 | stability −2 |
| `ferie` | politique | 0 | +2 | 1 | 5 | anger −6, gdp −1,5 |
| `union` | politique | 0 | +3 | 1 | 8 | stability +5, corruption +4, spending.admin +0,3 |
| `prime` | politique | 2,5 | +2 | 1 | 4 | anger −9 |
| `referendum` | politique | 0,5 | +2 | 1 | 5 | trust −5 |
| `dimanche` | economique | 0 | −1 | 1 | 8 | gdp +3, anger +6 |
| `tourisme` | economique | 1 | −1 | 2 | 5 | gdp +2,5, receipts +0,2, anger +4 |
| `peche` | geopolitique | −2,5 | 0 | 1 | 5 | materials −6, quatre blocs +3 |
| `loterie` | economique | 0,3 | −1 | 1 | 8 | receipts +0,3, trust −4 |
| `vente` | economique | −4 | −1 | 1 | 6 | receipts −0,35 |

Textes : nom et blague de la spec, plus une phrase `done` drôle pour chacune.

- [ ] **Step 4: Le robot ordinaire.** Budget de `correcte` ; une mesure les années paires, deux les années impaires, seulement sans passage en force, choisies avec `worth`.

- [ ] **Step 5: Régler.** Leviers, dans cet ordre : `politics.capital` (1 → 1,5 → 2), puis le prix des mesures à −4, puis les gains ci-dessus. Pour les extrêmes : les robots `parfaite` et `pire` peuvent garder un dossier (`keep`) quand le meilleur n'est pas payable. Ne pas toucher à `maxCapital` ni aux valeurs tirées des études. Noter chaque réglage dans le journal. Enlever l'attente posée à la tâche 1.

- [ ] **Step 6: Vérifier.** Run: `caffeinate -s npm run godot:bots` et `npm run -s godot:test`. Expected: parfaite ≥ 60 % de superpuissances, pire ≥ 90 % de ruines, ordinaire `choice` ≥ 0,8, les autres ≤ 10 % de superpuissances, 0 bloquée, 0 infini ; tous les tests passent.

- [ ] **Step 7: Commit** « Ajoute dix mesures qui rapportent et rend le capital moins bloquant »

---

### Task 5: La caisse noire, dans le moteur

**Files:**
- Create: `godot/engine/purse.gd`, `godot/data/purse.json`, `godot/tests/test_purse.gd`
- Modify: `godot/engine/turn.gd`, `godot/engine/state.gd`, `godot/engine/data.gd`, `godot/data/game-texts.json`, `godot/game/save.gd`, `godot/tests/test_save.gd`

**Interfaces:**
- Produces:
  - `s.purse` : `{"cases": 0, "suspicion": 0.0, "warned": false, "nephew": false, "schemes": [{"id", "year"}], "offers": [3 ids], "bought": [ids], "dinner": 0, "scandals": 0}` (`dinner` : année du dernier dîner)
  - `GameData.purse() -> Dictionary`
  - `Purse.offer(s) -> void` (une magouille par domaine), `Purse.find_scheme(id)`, `Purse.find_good(id)`
  - `Purse.can_scheme(s, id) -> bool`, `Purse.can_buy(s, id) -> bool`, `Purse.can_dine(s) -> bool`
  - `Purse.chance(s) -> float` (en % par an), `Purse.year_end(s) -> Array` (signaux)
  - Actions `{"type": "scheme", "id"}`, `{"type": "buy", "id"}`, `{"type": "dinner"}`

- [ ] **Step 1: Écrire les données** `purse.json`, `"source": "invented"`. `"suspicion": {"fall": 8, "safe": 40, "divide": 6, "max": 10, "after": 10}`, `"dinner": {"cases": 2, "suspicion": -15}`.

| Magouille | domaine | cases | suspicion | effects |
|---|---|---|---|---|
| `pont` | economique | 3 | 14 | debt +2, works −2 |
| `cousin` | economique | 2 | 12 | receipts −0,2, corruption +4 |
| `neveu` (`"once": true`) | politique | 1 | 10 | stability −3, trust −3 |
| `conseillers` | politique | 2 | 12 | spending.admin +0,3, corruption +3 |
| `iles` | geopolitique | 3 | 14 | receipts −0,2, trust −4 |
| `passeports` | geopolitique | 2 | 10 | quatre blocs −4, corruption +4 |

| Achat | place | cases | needs | anger (démocratie) |
|---|---|---|---|---|
| `bureau` | office | 3 | – | – |
| `portrait` | office | 2 | – | – |
| `portrait2` | office | 3 | portrait | – |
| `trone` | office | 2 | – | – |
| `lustre` | office | 3 | – | – |
| `fontaine` | island | 3 | – | – |
| `statue` | island | 4 | – | +2 |
| `statue2` | island | 6 | statue | +2 |
| `statue3` | island | 8 | statue2 | +2 |

- [ ] **Step 2: Écrire les tests**

```gdscript
test_scheme_fills_the_purse: valises + cases, soupçons + suspicion, effets appliqués tout de suite, aucun capital dépensé
test_one_scheme_a_year: une deuxième la même année → error ; possible l'année suivante
test_only_offered_schemes: magouille hors des offers → error ; 3 offres, une par domaine ; mêmes graines, mêmes offres
test_nephew_once: prise une fois, jamais reproposée ; purse.nephew == true
test_buy: refusé sans valises, refusé sans l'achat précédent, refusé deux fois ; statue → colère +2 en démocratie, 0 en dictature
test_buying_never_helps_the_country: aucun achat n'améliore une seule valeur de vars
test_dinner_once_a_year: −2 valises, −15 soupçons (jamais sous 0)
test_suspicion_falls_without_scheme: année sans → −8 ; année avec → inchangée en fin d'année
test_chance: 40 → 0 ; 70 → 5 ; 100 → 10
test_warning_once: passage au-dessus de 40 → signal "suspicion" une fois ; retombé à 40 ou moins puis repassé → encore une fois
test_purse_never_touches_an_honest_game: partie sans magouille : purse vide, aucun signal, pendant 20 ans
test_actions_blocked: pendant un événement, après une chute ou après la fin → error
test_every_scheme_costs_the_country: au moins un effet nuisible chacune (Labels.effect_parts)
```

Dans `test_save.gd` : aller-retour avec valises et achats ; caisse abîmée (valises négatives, achat inconnu) → sauvegarde ignorée ; changer `purse.json` change `Save.rules_print()`.

- [ ] **Step 3: Vérifier l'échec.** Run: `T purse` — Expected: `Purse` inconnu.

- [ ] **Step 4: Écrire `Purse`** et les trois actions dans `Turn.act`. `State.new_game` pose la caisse vide ; `start_game` et la fin d'année appellent `Purse.offer` (flux `"purse"`). `Purse.year_end` est appelé dans `_end_year` avant `_draw_event`. `Save.rules_print` couvre `rules`, `purse`, `tiers` et `field`.

- [ ] **Step 5: Vérifier.** Run: `T purse` puis `npm run -s godot:test` — Expected: 0 échec.

- [ ] **Step 6: Commit** « Ajoute la caisse noire : magouilles, achats et soupçons »

---

### Task 6: Le scandale

**Files:**
- Modify: `godot/engine/purse.gd`, `godot/engine/turn.gd`, `godot/engine/power.gd`, `godot/engine/admin.gd`, `godot/ui/admin.gd`, `godot/data/purse.json`, `godot/data/game-texts.json`, `godot/tools/bots.gd`, `godot/game/save.gd`
- Test: `godot/tests/test_scandal.gd` (nouveau), `godot/tests/test_balance.gd`

**Interfaces:**
- Consumes: `s.purse`, `Purse.chance`
- Produces:
  - `s.event == "scandale"` ; `Purse.breaks_out(s) -> bool`
  - `Purse.choices(s) -> Array` de `{"id", "effects", "fail": Dictionary|null, "chance": float, "possible": bool, "falls": bool}`
  - `Turn.can_answer(s, choice)` et l'action `answer` acceptent `deny, intern, nephew` (démocratie et régime hybride) ou `prize` (régime autoritaire)
  - nouvelle chute `"scandale"` ; robot `"corrompue"`

- [ ] **Step 1: Données du scandale**

```json
"scandal": {"deny": {"chance": 50, "fail": {"trust": -14, "anger": 14}, "fallsAbove": 50},
  "intern": {"trust": -6}, "nephew": {"trust": -1}, "prize": {"gdp": -3, "trust": -8}}
```

- [ ] **Step 2: Écrire les tests**

```gdscript
test_never_before_warning: soupçons à 100 et warned == false → pas de scandale cette année-là, seulement l'avertissement
test_bankruptcy_comes_first: dette au-delà du plafond → "faillite", pas "scandale"
test_deny: trouver par balayage une graine qui réussit et une qui échoue ; réussite → vars inchangées ; échec → effets de fail
test_deny_can_topple: échec avec colère 60 avant la réponse → s.fall == "scandale" ; colère 40 → null ; falls annoncé dans choices
test_never_falls_in_dictatorship: seul choix "prize" ; s.fall == null ; aucun texte ne parle de colère
test_nephew_needs_a_nephew: possible seulement si purse.nephew ; ensuite nephew == false et la magouille ne revient pas
test_after_scandal: soupçons 10, warned false, scandals + 1, valises et achats intacts
test_clinging_after_scandal: cling fonctionne ; deuxième fois → régime autoritaire
test_scandals_are_rare:   # 400 graines, 20 ans, soupçons seuls (mêmes règles, sans autres événements)
	une magouille tous les 3 ans → 0 ; tous les 2 ans → ≤ 5 % ; tous les ans → entre 65 % et 90 %, jamais avant la 5e année
test_admin_can_trigger_scandal: Admin.trigger_event(s, "scandale") accepté
```

Dans `test_balance.gd` : `r.corrompue.score < r.correcte.score` (médianes) et aucun blocage.

- [ ] **Step 3: Vérifier l'échec.** Run: `T scandal` — Expected: échecs.

- [ ] **Step 4: Écrire le code.** `_draw_event` teste `breaks_out` juste après la faillite et la chute ; le hasard vient des flux `"scandal"` et `"deny"`. La colère comparée à `fallsAbove` est celle d'avant la réponse. Ajouter `"scandale"` à `Save.FALLS` et aux événements acceptés, aux textes `endings` et `cling`. `corrompue` : comme `correcte`, plus la magouille offerte qui rapporte le plus chaque année, et la réponse `intern`.

  Textes de base : titre « Le scandale du pont » (le nom suit la dernière magouille) ; « Nier : “Je n'ai jamais vu ce pont.” » ; « Accuser le stagiaire, arrivé mardi » ; « Sacrifier le neveu. Il retourne aux études, qu'il n'avait pas commencées » ; en dictature « Le journal officiel vous décerne le prix de la transparence. Vous étiez dans le jury. »

- [ ] **Step 5: Vérifier.** Run: `T scandal`, `T balance`, `npm run -s godot:test` — Expected: 0 échec.

- [ ] **Step 6: Commit** « Ajoute le scandale, rare et toujours annoncé »

---

### Task 7: Le tiroir et l'écran du scandale

**Files:**
- Create: `godot/ui/drawer_view.gd`, `godot/tests/test_drawer.gd`
- Modify: `godot/ui/council.gd`, `godot/ui/desk_view.gd`, `godot/ui/event_view.gd`, `godot/ui/ending.gd`, `godot/ui/report.gd`, `godot/ui/labels.gd`, `godot/ui/preview_rooms.gd`, `godot/main.gd`, `godot/data/game-texts.json`

**Interfaces:**
- Consumes: tout `Purse`
- Produces: `DrawerView.new(s)` avec signaux `acted(action: Dictionary)` et `close` ; étape `"drawer"` du Conseil ; `Council.acted(action)`

- [ ] **Step 1: Écrire les tests**

```gdscript
test_drawer_is_discreet: l'étape desk a un bouton « Le tiroir du bas », sans montrer ni valises ni soupçons
test_drawer_shows_the_risk: valises, soupçons sur 100, et « Risque de scandale : 5 % par an » à 70 ; « aucun » à 40
test_scheme_emits: un clic sur une magouille émet {"type": "scheme", "id": …} ; toutes désactivées après en avoir fait une
test_goods_show_why_locked: pas assez de valises → « Il manque 2 valises » ; achat précédent absent → « Il faut d'abord : Portrait géant »
test_scandal_screen: 3 réponses, effets et chances visibles avant le clic ; neveu désactivé sans neveu
test_scandal_warns_before_fall: colère 60 → le bouton Nier contient « vous pouvez perdre le pouvoir » ; colère 40 → non
test_scandal_in_dictatorship: un seul bouton, le mot « Colère » absent
test_ending_counts_cases: bilan final avec 3 valises → « 3 valises » ; sans magouille → pas de ligne
test_dashboard_stays_clean: le tableau de bord ne parle pas de la caisse noire
```

- [ ] **Step 2: Vérifier l'échec.** Run: `T drawer` — Expected: `DrawerView` inconnu.

- [ ] **Step 3: Écrire la vue** en panneau à droite, le bureau 3D visible à gauche. Deux parties : « Remplir » (3 magouilles) et « Dépenser » (achats par place, dîner avec la presse). Le signal `"suspicion"` s'affiche au bilan : « Un journaliste a demandé le prix du pont. Poliment. » Dans `main.gd`, `_act(action)` traite toutes les actions du tiroir, et `_answer` ouvre l'écran de chute si `s.fall != null`.

- [ ] **Step 4: Vérifier et regarder.** Run: `npm run -s godot:test`, puis captures `--view=council --step=drawer`, `--view=event --event=scandale`, graines 0 et 4. Expected: 0 échec ; rien ne déborde.

- [ ] **Step 5: Commit** « Ouvre le tiroir du bas et l'écran du scandale »

---

### Task 8: Les décorations en 3D

**Files:**
- Create: `godot/world/trophies.gd`, `godot/tests/test_trophies.gd`
- Modify: `godot/world/office.gd`, `godot/world/island.gd`, `godot/world/decor.gd`, `godot/engine/field.gd`, `godot/main.gd`, `godot/data/game-texts.json`

**Interfaces:**
- Consumes: `s.purse.bought`
- Produces: `Office.show_goods(bought: Array)`, `Trophies.setup(island)`, `Trophies.show_goods(bought: Array)`, `Trophies.spots() -> Dictionary` `{id: Vector2}`, `Island.show_goods(bought: Array)`

- [ ] **Step 1: Écrire les tests**

```gdscript
test_every_good_is_visible: chaque achat ajoute au moins un objet, au bureau ou sur l'île selon sa place
test_goods_survive_tier_change: 4 achats, show_tier(0) puis show_tier(6) → toujours là
test_spots_are_free: 40 graines → 4 places distinctes, sur la terre ferme, à plus de Decor.CLEAR de la porte, du départ et des chantiers, hors des maisons
test_decor_avoids_trophies: 40 graines, 7 paliers → aucun objet posé du décor à moins de 2 m d'une place réservée, achetée ou non
test_nothing_blocks_the_walk: aucun CollisionObject3D dans Trophies
test_show_goods_twice_is_stable: deux appels → même nombre d'objets
test_people_talk_about_statues: avec une statue, une plainte sur trois vient des textes "trophies" ; en dictature, de "trophiesHidden"
```

- [ ] **Step 2: Vérifier l'échec.** Run: `T trophies` — Expected: `Trophies` inconnu.

- [ ] **Step 3: Écrire `Trophies`** avec `Shapes`. Places tirées de la graine (`Rng.create(graine, "trophies")`), entre 8 et 30 m du palais, calculées avant le décor et ajoutées à ses zones dégagées. `statue3` regarde les deux autres. Les plaques : « À moi-même, la patrie reconnaissante », « La même, en mieux », « L'artiste a demandé à rester anonyme ».

- [ ] **Step 4: Décorer le bureau.** `bureau` recolore le bureau en or ; `portrait` agrandit le cadre ; `portrait2` ajoute un cadre qui montre le premier ; `trone` remplace la chaise ; `lustre` descend presque jusqu'à la table sans cacher la vue de la caméra. Appeler `show_goods` à l'entrée du Conseil, après chaque achat, à l'entrée de la saison et à la reprise d'une partie. Une nouvelle partie repart sans décoration.

- [ ] **Step 5: Vérifier et regarder.** Run: `npm run -s godot:test`, puis captures du bureau nu, du bureau complet, et de la place avec les quatre monuments de jour. Expected: 0 échec ; tout est reconnaissable à hauteur de marcheur.

- [ ] **Step 6: Commit** « Montre les achats de la caisse noire au bureau et sur l'île »

---

### Task 9: Réglage final, partie complète et documentation

**Files:**
- Modify: `godot/main.gd` (parties automatiques), `README.md`, `godot/project.godot` (version si elle y figure), données à régler
- Test: suite complète

- [ ] **Step 1: Parties automatiques.** `_autoplay` passe par chaque étape : tableau de bord, budget tout prêt, détail du budget, dossier ouvert, dossier gardé, tiroir avec une magouille et un achat, Tab sur l'île, scandale déclenché la dernière année. Run: `caffeinate -s Godot --path godot -- --seed=2034 --auto=<dossier>` et `--worst=<dossier>` — Expected: aucune erreur, toutes les captures regardées.

- [ ] **Step 2: Équilibre.** Run: `caffeinate -s npm run godot:bots` — Expected: objectifs de la tâche 4 toujours tenus, `corrompue` sous `correcte`.

- [ ] **Step 3: README.** Version 0.6, année en étapes, quatre dossiers, tableau de bord (Tab), tiroir du bas.

- [ ] **Step 4: Export et ancienne version.** Run: `npm run godot:export`, `npm test`, `npm run build`. Jouer une année dans la version web exportée. Expected: aucune erreur, 57 tests de l'ancienne version.

- [ ] **Step 5: Contrôle avant commit.** Recherche de données personnelles dans tout le diff de la branche : vide.

- [ ] **Step 6: Commit** « Termine la version 0.6 »
