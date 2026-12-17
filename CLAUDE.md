# Règles du projet

- Répondre en français. Code et noms de variables en anglais, textes du jeu en français.
- Une seule version à la fois. Ne pas coder en avance les idées des versions suivantes.
- `src/engine/` n'importe jamais React et n'utilise ni `Math.random()` ni la date : tout passe par la graine.
- `godot/engine/` suit les mêmes règles : aucun nœud, aucune scène, aucun hasard hors de la graine (`rng.gd`), aucune date. Il doit redonner exactement les résultats de `src/engine/` (parties de référence de `npm run godot:fixtures`).
- Même graine et mêmes décisions : même résultat.
- Les chiffres d'équilibrage vivent dans `src/data/`. Un chiffre inventé est marqué `"source": "invented"`.
- Tester chaque règle du moteur : `npm test`, `npm run build`, puis `npm run godot:test`.
- L'humour vise le pouvoir et la bureaucratie, jamais les victimes. Un effet chiffré est toujours écrit à part de la blague.
- `prototype/`, `maquette/` et `godot-essai/` sont jetables : ne pas les importer depuis `src/` ni depuis `godot/`.
- Les données de `godot/data/` sont des copies de `src/data/` : modifier `src/data/`, puis `npm run godot:sync`.
