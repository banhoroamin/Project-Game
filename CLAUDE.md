# Règles du projet

- Répondre en français. Code et noms de variables en anglais, textes du jeu en français.
- Une seule version à la fois. Ne pas coder en avance les idées des versions suivantes.
- Godot est la seule version du jeu (`godot/`). `src/` est gelé : c'est la version 0.3, jouable dans le navigateur. Ne plus le modifier.
- `godot/engine/` : aucun nœud, aucune scène, aucun hasard hors de la graine (`rng.gd`), aucune date.
- Même graine et mêmes décisions : même résultat.
- Les chiffres d'équilibrage vivent dans `godot/data/`. Un chiffre inventé est marqué `"source": "invented"` ; un chiffre tiré d'une étude cite une entrée de `godot/data/sources.json` et reste dans sa fourchette.
- Tester chaque règle du moteur : `npm run godot:test`.
- L'humour vise le pouvoir et la bureaucratie, jamais les victimes. Un effet chiffré est toujours écrit à part de la blague.
- `prototype/`, `maquette/` et `godot-essai/` sont jetables : ne pas les importer depuis `src/` ni depuis `godot/`.
