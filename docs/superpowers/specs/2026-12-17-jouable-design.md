# Version 0.3 : jouable dans le navigateur

**But :** une partie complète, avec une direction choisie par le joueur. C'est réussi quand un ami finit une partie et veut en relancer une.

## Approches pour donner une direction
| Approche | Verdict |
|---|---|
| **Une ambition choisie au départ parmi 3 (choisie)** | Donne un but clair et des parties différentes |
| Un score unique | Simple, mais pousse tout le monde vers la même stratégie |
| Aucun but, seulement survivre | C'était la 0.2 : on pouvait perdre, pas gagner |

## Parcours
1. Fiche du pays, puis « Prendre le pouvoir ».
2. Court récit d'arrivée selon le régime, puis choix de l'ambition.
3. 20 ans de jeu.
4. Bilan : promesse tenue, à moitié tenue ou oubliée.

## Ambitions
| Ambition | Objectif |
|---|---|
| L'Indépendant | Gagner de l'autonomie |
| Le Bâtisseur de fortune | Augmenter la richesse par habitant |
| Le Grand Nettoyage | Faire chuter la corruption sans perdre la stabilité |
| L'Ami de tout le monde | Être apprécié des 4 blocs à la fois |
| La Force tranquille | Garder la colère basse presque chaque année ; absente en régime autoritaire, où elle est masquée |
| L'Indéboulonnable | Multiplier les passages en force et rester en place |

L'objectif part de la situation du pays. Une promesse n'est tenue que si le mandat va à son terme.

## Contenu
12 actions (4 par domaine) et 15 événements.

## Interface
- À gauche : budget, capital, décisions par domaine, état du pays.
- À droite : l'île en 3D, générée avec la graine, la superficie et le climat. Chaque décision y apparaît en magenta pendant les travaux, puis prend sa couleur définitive.
- Sans 3D disponible, le jeu reste complet.
- La partie est sauvegardée dans le navigateur.
- Mode admin : ajouter `?admin` à l'adresse.

## Exclu
Prise de pouvoir jouable, gouvernement suivant après une chute, carte du monde, animations poussées.
