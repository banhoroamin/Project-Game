# Version 0.2 : moteur de jeu

**But :** jouer 20 ans avec n'importe quel pays généré, dans le terminal. C'est réussi quand une partie se termine et que la même graine, avec les mêmes décisions, la reproduit.

## Approches
| Approche | Verdict |
|---|---|
| **Systèmes séparés qui lisent le même état et proposent des changements (choisie)** | Facile à tester et à étendre ; chaque changement garde sa cause |
| Agrandir le prototype | Rapide, mais chaque ajout compliquerait tout le reste |
| Simulation économique complète | Trop lourde et illisible à ce stade |

## Une année
1. Les effets promis arrivent à terme.
2. Les 6 systèmes lisent le même état et proposent leurs changements. Leur ordre ne compte pas.
3. Les changements sont appliqués un par un, pour mesurer l'effet de chacun sur les jauges : ce sont les « causes » montrées au joueur.
4. Chute, élections ou fin de partie, puis événement éventuel.

## Les 6 systèmes
- **Démographie :** population, vieillissement, éducation. Un pays âgé paie des retraites.
- **Économie :** croissance et recettes, selon l'éducation, la corruption, la stabilité et les relations.
- **Énergie :** la part non produite sur place est achetée à un prix mondial variable.
- **Technologie :** 3 couches (matériaux, puces, logiciels). Risque = dépendance × tension avec le fournisseur × difficulté à le remplacer. Une rupture touche les couches suivantes.
- **Politique :** colère, stabilité, capital politique, grèves.
- **Relations :** 4 blocs fictifs (Nord, Sud, Est, Ouest). Se rapprocher d'un bloc éloigne son rival.

## Jauges affichées
- **Prospérité :** richesse par habitant, sur une échelle logarithmique.
- **Autonomie :** 40 % énergie, 35 % technologie, 25 % équilibre entre les blocs.
- **Stabilité** et **colère** : calculées par le système politique. La colère est masquée en régime autoritaire.

Le budget est en points. Un point représente 0,5 % de la richesse annuelle du pays : les coûts restent ainsi comparables entre petits et grands pays.

## Politique
- Passer en force (49.3, ou « décret » en régime autoritaire) épargne le capital politique, mais augmente la colère. Les usages des 5 dernières années aggravent la facture ; une population rancunière n'oublie jamais.
- Élections tous les 5 ans, sauf en régime autoritaire. Les perdre met fin à la partie.
- Fins : motion de censure, révolte, élections perdues, effondrement, fin de mandat.

## Mode admin
Ressources illimitées, modification d'une valeur, déclenchement d'un événement, avance rapide, retour en arrière. La partie est alors marquée « test ».

## Exclu
Interface graphique, 12 actions et 15 événements (0.3), équilibrage fin (0.4), données réelles (0.5).
