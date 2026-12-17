# Souveraineté (titre provisoire)

Dirigez un pays imaginaire, entre prospérité, autonomie et stabilité. Version 0.3 : une partie complète de 20 ans dans le navigateur, sur une île en 3D générée pour chaque pays.

## Lancer le jeu
Il faut Node 22.18 ou plus récent.

```bash
npm install
npm run dev          # le jeu, dans le navigateur
npm run play         # le même jeu, dans le terminal
npm run play -- 2034 # même chose, avec un pays précis
```

Une même graine recrée toujours le même pays, et l'adresse de la page la contient : partager l'adresse, c'est partager le pays. La partie en cours est sauvegardée dans le navigateur.

- `npm test` : tests
- `npm run bots` : parties automatiques, pour surveiller l'équilibre
- `npm run build` : vérification des types et version à publier

## Mode admin
Ajoutez `?admin` à l'adresse (`http://localhost:5173/?admin`), ou tapez `admin` dans le terminal. Ce mode ouvre les outils de test : ressources illimitées, valeurs modifiables, événements, avance rapide, retour en arrière. La partie est alors marquée « test ».

## Ancien prototype en texte
Aucune installation.

```bash
cd prototype
npm run play
```

Pour choisir la population et la graine : `npm run play -- frondeuse 12`

Dans le dossier `prototype` :
- `npm test` : tests
- `npm run bots` : 1 000 parties automatiques par stratégie

## Maquette
- `maquette/index.html` : essai visuel jetable de l'île en 3D

Tous les chiffres et les noms sont inventés.
