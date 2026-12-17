# Prototype en texte : plan d'implémentation

> **Pour les agents :** exécution dans la session avec superpowers:executing-plans, tâche par tâche.

**But :** une partie de 10 tours jouable dans le terminal, pour vérifier que les choix font hésiter.

**Architecture :** un moteur pur (`engine.ts`) transforme un état JSON en un nouvel état. Les chiffres sont dans `data.json`, les textes dans `texts.json`. Le terminal et les bots utilisent les mêmes fonctions du moteur.

**Outils :** Node 22 exécute directement les fichiers `.ts` ; tests avec `node:test`. Aucune dépendance.

**Conception :** `docs/superpowers/specs/2026-12-17-prototype-texte-design.md`

## Contraintes générales
- Le moteur n'affiche rien et n'utilise ni `Math.random()` ni la date.
- Même graine et mêmes décisions : même partie.
- Un effet chiffré est toujours affiché à part de la blague.
- Code en anglais, textes du jeu en français.

## Points à surveiller
1. Saisie inconnue, vide ou avec des espaces (`5 !`) : message clair, aucun changement.
2. Entrée fermée en cours de partie : sortie propre.
3. Réponse à un événement trop chère : refusée ; la réponse B reste toujours possible.
4. Budget négatif : dépenses bloquées, mais les décisions qui rapportent restent possibles.
5. Action après la fin de la partie ou avant d'avoir répondu à l'événement : refusée.

## Précisions sur les règles
- `endYear` passe à l'année suivante dans cet ordre : effets arrivés à terme, recettes, colère −3, grève, budget négatif, crise, fin de partie, tirage de l'événement.
- Les effets prévus pour 2044 comptent dans le bilan de fin 2043.
- Le chantage est un événement prioritaire, au début de l'année « puces + 3 », si les achats n'ont pas été diversifiés.

## Interfaces
```ts
type Temper = 'docile' | 'frondeuse'; type Mode = 'negotiate' | 'force';
nextRandom(state: number): [value: number, state: number]          // rng.ts
newGame(seed: number, temper: Temper): State                        // engine.ts
options(s: State, id: string): { negotiate: boolean; force: boolean; reason: string | null }
forceAnger(s: State): number
canAnswer(s: State, choice: 'a' | 'b'): boolean
decide(s: State, id: string, mode: Mode): State
answerEvent(s: State, choice: 'a' | 'b'): State
endYear(s: State): { state: State; report: Entry[] }
profile(s: State): string
```

## Tâches
- [x] **1. Moteur** (`rng.ts`, `data.json`, `engine.ts`, `engine.test.ts`) : écrire un test par règle de la section 4, constater l'échec, implémenter, `npm test` vert, commit.
- [x] **2. Jeu** (`texts.json`, `play.ts`, `play.test.ts`) : tester une partie complète par entrée redirigée, les saisies invalides et l'entrée fermée ; implémenter ; commit.
- [x] **3. Bots** (`bots.ts`, `bots.test.ts`) : 1 000 parties par stratégie et par tempérament ; aucune des 4 stratégies n'est la meilleure sur les trois axes dans les deux pays. Ajuster `data.json` si besoin et reporter les changements dans la conception ; commit.
- [x] **4. Vérification** : jouer une partie par tempérament dans le terminal et relire les textes.
