# Version 0.1 : générateur de pays

**But :** un bouton « Nouveau pays » affiche la fiche d'un pays crédible. C'est réussi quand 20 pays générés semblent tous crédibles et différents.

## Approches
| Approche | Verdict |
|---|---|
| **Génération par étapes, chacune lisant les précédentes (choisie)** | Crédible et explicable |
| Tirer chaque valeur séparément | Simple, mais produit des pays absurdes |
| Choisir parmi des pays écrits à la main | Crédible, mais vite répétitif |

## Étapes
1. Position : 12 emplacements en mer, écrits à la main.
2. Climat : déduit de la latitude et de l'humidité.
3. Taille : limitée par la place disponible à cet endroit.
4. Ressources : hydrocarbures, renouvelables, minerais, terres agricoles, eau (de 0 à 100).
5. Population : déduite de la taille, du climat, des terres et de l'eau ; âge, croissance, éducation, tempérament.
6. Économie : richesse, secteurs, 2 avantages comparatifs.
7. Institutions : régime, stabilité, corruption.
8. Deux traits, dont certains exigent une condition.
9. Difficulté : calculée à la fin, avec ses 3 causes principales.

## Décisions
- Chaque étape a son propre hasard, dérivé de la graine : modifier les traits ne change pas la population.
- La graine est affichée, modifiable et présente dans l'adresse de la page.
- Tempéraments : docile, frondeuse, rancunière. Ils ne dépendent ni de la position ni du climat, pour éviter les clichés.
- Le régime autoritaire masque la colère de la population. La fiche l'annonce.
- Tous les chiffres sont inventés et vivent dans `src/data/`. Zod les vérifie au chargement.
- L'humour porte sur les devises, les traits et le pouvoir. Les chiffres restent clairs.

## Exclu
Carte, tours de jeu, données réelles, sauvegarde, IA.
