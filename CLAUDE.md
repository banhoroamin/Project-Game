# Règles du projet

- Répondre en français. Code et noms de variables en anglais, textes du jeu en français.
- Une seule version à la fois. Ne pas coder en avance les idées des versions suivantes.
- `src/engine/` n'importe jamais React et n'utilise ni `Math.random()` ni la date : tout passe par la graine.
- Même graine et mêmes décisions : même résultat.
- Les chiffres d'équilibrage vivent dans `src/data/`. Un chiffre inventé est marqué `"source": "invented"`.
- Tester chaque règle du moteur : `npm test`, puis `npm run build`.
- L'humour vise le pouvoir et la bureaucratie, jamais les victimes. Un effet chiffré est toujours écrit à part de la blague.
- `prototype/` et `maquette/` sont jetables : ne pas les importer depuis `src/`.
