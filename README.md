# Souveraineté (titre provisoire)

Dirigez un pays imaginaire, entre prospérité, autonomie et stabilité. Version 0.1 : le générateur de pays. Un bouton crée un pays imaginaire et affiche sa fiche.

## Lancer la version 0.1
Il faut Node 22.18 ou plus récent.

```bash
npm install
npm run dev
```

Une même graine recrée toujours le même pays, et l'adresse de la page la contient : partager l'adresse, c'est partager le pays.

- `npm test` : tests
- `npm run build` : vérification des types et version à publier

## Jouer au prototype en texte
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
