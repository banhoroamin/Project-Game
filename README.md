# Souveraineté (titre provisoire)

Dirigez un pays imaginaire, entre prospérité, autonomie et stabilité. Version 0.5, en 3D dans Godot : vous décidez au palais, puis vous vous promenez sur votre île au milieu des habitants. L'ancienne version 0.3, dans le navigateur, reste jouable mais n'évolue plus.

## Lancer le jeu
Il faut Godot 4.8, installé dans `/Applications/Godot.app` (sinon, indiquez son chemin dans la variable `GODOT`).

```bash
/Applications/Godot.app/Contents/MacOS/Godot --path godot                      # jouer
/Applications/Godot.app/Contents/MacOS/Godot --path godot -- --seed=2034       # un pays précis
/Applications/Godot.app/Contents/MacOS/Godot --path godot -- --admin           # avec le mode admin
```

Une année se joue en trois temps :
- au palais, le Conseil des ministres : le budget (impôts et dépenses), les mesures, par domaine, et l'affaire urgente de l'année. Reconduire le budget demande un clic ; un grand changement passe au vote. Une mesure négociée passe devant le Parlement ; un 49.3 aussi, sous les huées ; en dictature, vous signez le décret vous-même, à la souris ou en maintenant Entrée ;
- sur l'île, la saison : les habitants réagissent à votre popularité. Ils applaudissent, manifestent, lancent des tomates ou s'écartent en silence. Ils ne vous ralentissent jamais. Allez inaugurer vos chantiers terminés, et écoutez ce qu'on vous dit ;
- de retour au palais, le bilan de l'année, avec les messages des habitants.

La partie est libre et sans durée fixe. De la ruine à la superpuissance, votre pays a sept paliers et une place parmi les 195 pays du monde : l'île, les habitants et certaines mesures changent avec lui. Des quêtes vous sont proposées ; les refuser ou les rater n'arrête jamais la partie. Battu ou renversé, vous pouvez partir, ou vous accrocher au fauteuil : cela marche toujours, et le pays paie. Vous pouvez aussi quitter le pouvoir quand vous voulez.

Commandes : ZQSD ou les flèches pour marcher, Maj pour courir, Espace pour sauter, la souris pour regarder, E pour agir (inaugurer, parler, rentrer au palais), Échap pour libérer la souris ou passer la scène du Parlement, F12 pour le mode admin dans une version de développement. Une manette fonctionne aussi.

La partie en cours est sauvegardée automatiquement. Une sauvegarde faite avec d'autres règles est ignorée.

- `npm run godot:test` : tests de la version Godot
- `npm run godot:bots` : six stratégies jouées sur 1 000 pays, pour surveiller l'équilibre (environ 2 minutes)
- option `-- --auto=dossier` ou `-- --worst=dossier` : le jeu se joue seul et enregistre des images
- `npm run godot:export` : versions à partager dans `godot/export/web/` et `godot/export/mac/` (il faut d'abord installer les modèles d'export de Godot 4.8)

Modèles 3D : Kenney (https://kenney.nl), licence CC0. Détail dans `godot/assets/CREDITS.md`.

## Ancienne version 0.3 (navigateur)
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

Les noms sont inventés. Une partie des chiffres économiques de la version 0.5 vient d'études, listées dans `godot/data/sources.json` ; les autres sont inventés et marqués comme tels.
