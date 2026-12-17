# Prototype en texte : document de conception

Date : 17 décembre 2026. Statut : **à valider**.

## 1. But

Vérifier, avant de construire l'interface et le générateur, que :
1. les choix font vraiment hésiter ;
2. le 49.3 est tentant, mais dangereux ;
3. les textes font sourire sans gêner la compréhension.

Le prototype est **jetable**. On garde ce qu'il apprend, les textes et éventuellement les chiffres, mais pas forcément le code.

### Inclus
- Un pays fixe, l'Isvarne, de 2034 à 2043 : 10 tours d'un an, joués dans le terminal.
- 3 domaines, 9 décisions, 6 événements.
- Le 49.3 et deux tempéraments de population : docile et frondeuse.
- Une graine : même graine et mêmes décisions donnent la même partie.

### Exclu
- Générateur de pays, interface graphique, données réelles, sauvegarde, IA.
- Régime autoritaire, population rancunière et mode admin : prévus pour plus tard.
- Équilibrage fin : il suffit qu'aucune stratégie simple ne soit toujours la meilleure.

### Ce qui serait un échec
- Le joueur peut tout acheter sans renoncer à rien.
- Le 49.3 est toujours, ou jamais, le bon choix.
- Une blague cache une information utile.

## 2. Approches envisagées

| Approche | Avantage | Inconvénient |
|---|---|---|
| **TypeScript seul, en texte (choisie)** | Rapide, testable automatiquement, proche du futur moteur | Peu attirant visuellement |
| Godot dès le départ | Outils visuels puissants | Plus long avant de savoir si le jeu est amusant |
| Moteur TypeScript et affichage Godot | Le meilleur des deux à terme | Deux projets à maintenir dès le début |

Choix retenu : TypeScript d'abord, Godot réexaminé à la fin de la 0.3.

## 3. Déroulement d'un tour

1. **Événement** éventuel, avec 2 réponses possibles.
2. **Décisions** : autant que le budget et le capital politique le permettent.
3. **Fin d'année** : recettes, effets arrivés à terme, réaction de la population.
4. **Bilan** : les 3 causes principales de ce qui a changé.

```
ISVARNE, 2036     Budget 7   Capital politique 3
Prospérité 54   Autonomie 41   Stabilité 49   Colère 32

ÉCONOMIQUE
 4. Construire une centrale       10 Md, capital 4  prête 6 ans après
 5. Éoliennes en mer              6 Md, capital 2   prêtes 2 ans après

Commandes : 5 = négocier, 5! = passer en force (49.3), fin = année suivante
```

La colère est visible dans ce prototype, car les deux pays testés ne sont pas autoritaires.

## 4. Règles

### Départ
Budget 10, capital politique 2, prospérité 50, autonomie 45, stabilité 52, colère 20.
Les quatre jauges vont de 0 à 100. Le capital politique est plafonné à 10.

### Chaque année
- Recettes : prospérité ÷ 25, arrondi à l'entier inférieur, moins les charges permanentes.
- Capital politique : +1.
- Colère : −3.
- Si le budget devient négatif : stabilité −5 par an, et aucune dépense possible.

### Décisions
Chaque décision ne peut être prise qu'une fois. Montants en milliards (Md). Tous les chiffres sont inventés.

| Décision | Domaine | Budget | Capital | Délai | Effets |
|---|---|---|---|---|---|
| Parquet anticorruption | Politique | −3 | −4 | 1 an | Stabilité +8, prospérité +2, colère −5 |
| Pouvoir aux régions | Politique | −5 | −3 | 2 ans | Stabilité +5, prospérité +3, recettes −1 par an |
| Avancer les élections | Politique | −1 | −2 | 1 an | Si colère < 40 : capital +3. Sinon : stabilité −8 |
| Centrale | Économique | −10 | −4 | 6 ans | Autonomie +12, prospérité +4 |
| Éoliennes en mer | Économique | −6 | −2 | 2 ans | Autonomie +7 |
| Baisser les impôts | Économique | −2 | +2 | 1 an | Prospérité +4, colère −8, recettes −1 par an |
| Puces à prix réduit | Géopolitique | +3 | 0 | 1 an | Prospérité +5, autonomie −10, déclenche le chantage |
| Diversifier les achats | Géopolitique | −6 | −2 | 1 an | Autonomie +8, met fin au chantage |
| Base navale alliée | Géopolitique | +6 | −3 | 2 ans | Autonomie −8, stabilité −3, colère +6 |

**Chantage :** 3 ans après avoir accepté les puces, le Bloc Nord exige 5 Md ou inflige prospérité −10. Le joueur y échappe si les achats ont été diversifiés.

### Le 49.3
- Disponible pour toute décision qui coûte du capital politique, sauf les élections. Il concerne donc 6 décisions, y compris géopolitiques, pour rester fidèle à l'idée « n'importe quelle mesure ».
- Le capital politique n'est pas dépensé. Le budget l'est toujours.
- Colère de base : +10 au premier usage, puis 5 de plus à chaque nouvel usage (+15, +20, etc.).

| | Population docile | Population frondeuse |
|---|---|---|
| Colère due au 49.3 | × 0,5 | × 1,5 |
| Grève (−2 Md par an) | Jamais | Dès 50 de colère |
| Crise | Révolte soudaine dès 50 | Motion de censure dès 70 |
| Risque de chute, chaque année de crise | 50 % | 35 % |
| Signal avant la crise | Très discret | Clair et bruyant |

Un arrondi se fait toujours à l'entier supérieur.

### Événements
Un événement a 60 % de chances de se produire chaque année, sauf la première. Chacun n'arrive qu'une fois.

| Événement | Réponse A | Réponse B |
|---|---|---|
| Tempête sur la côte | Réparer : −3 Md | Attendre : prospérité −4, colère +5 |
| Ministre photographié en vacances dans un paradis fiscal | Renvoyer : capital −1 | Soutenir : colère +8 |
| Hausse du prix de l'énergie (seulement si autonomie < 50) | Aider les ménages : −3 Md | Laisser faire : colère +10 |
| Un géant du numérique veut s'installer | Accueillir : +3 Md, autonomie −5 | Refuser : prospérité −2 |
| Formulaire obligatoire pour obtenir un formulaire | Simplifier : −1 Md, stabilité +3 | Créer une commission : colère +4 |
| Tensions entre blocs | Rester neutre : capital −1 | Choisir un camp : +2 Md, autonomie −6 |

### Fin de partie
- **Chute :** motion de censure, révolte, ou stabilité à 0.
- **Fin du mandat en 2043 :** bilan sur la prospérité, l'autonomie et la stabilité, sans score unique, avec un titre humoristique selon le profil.

## 5. Ton

- On rit du pouvoir, de la bureaucratie et des conseillers, jamais des victimes.
- L'effet chiffré est toujours écrit à part de la blague.
- Au moins 2 textes différents par situation fréquente, pour limiter la répétition.

Exemple :
> **49.3, quatrième utilisation.** L'Assemblée envisage de remplacer les députés par des plantes vertes. Le débat n'a pas pu avoir lieu.
> Colère +25

## 6. Organisation

```
prototype/
├── engine.ts        règles pures : état + décisions + hasard → nouvel état
├── rng.ts           hasard avec graine
├── data.json        chiffres, décisions et événements
├── texts.json       textes humoristiques
├── play.ts          affichage et saisie dans le terminal
├── bots.ts          parties automatiques
└── engine.test.ts   tests
```

- `engine.ts` n'affiche rien et n'utilise ni `Math.random()` ni la date.
- L'état est du JSON simple.
- Node 22 exécute ces fichiers directement : aucune installation.

## 7. Vérifications

**Automatiques**
- Même graine et mêmes décisions : même partie.
- Chaque règle de la section 4 a au moins un test.
- Les jauges restent toujours entre 0 et 100.
- Des bots jouent 1 000 parties par tempérament avec 4 stratégies : ne rien faire, toujours négocier, toujours forcer, choisir au hasard. Aucune ne doit être la meilleure sur les trois axes à la fois, dans les deux pays.

**En jouant**
- Jouer au moins une partie avec chaque tempérament.
- Citer les moments où le choix était difficile. Objectif : au moins 3 par partie.
- Signaler les textes drôles, plats ou peu clairs.

## 8. Choix à relire

- Les recettes ont été réduites par rapport à la maquette, où l'argent s'accumulait au point de pouvoir tout acheter.
- **Ajustement après 1 000 parties automatiques par cas :** avec les premiers chiffres, négocier permettait de tout acheter dans 100 % des parties. Les coûts ont augmenté, et le capital de départ est passé de 5 à 2.
- La centrale, les éoliennes et la diversification coûtent maintenant du capital politique, sinon le 49.3 n'aurait aucun intérêt pour elles.
- La population frondeuse s'énerve plus vite, mais prévient. La docile prévient peu, et sa révolte est plus dangereuse.
