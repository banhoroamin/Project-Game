# Version 0.4 : le jeu en 3D dans Godot

## Pourquoi
L'auteur veut un vrai jeu en 3D, pas seulement des décisions : incarner le dirigeant, se promener dans son pays, alterner décisions et temps libre, avec des graphismes plus poussés. L'essai `godot-essai/` lui a donné envie de continuer dans cette voie.

**C'est réussi si** l'auteur joue une année entière dans Godot (Conseil, Parlement, puis promenade), retrouve les règles de la 0.3, et a envie de relancer pour une autre saison sur le terrain.

## Ce que voit le joueur
Une année se joue en deux temps.

1. **Le Conseil des ministres.** Le dirigeant est dans son bureau, au palais. Il règle d'abord l'événement de l'année, s'il y en a un, puis choisit ses mesures dans les trois domaines, comme dans la 0.3.
2. **Le vote.**
   - En démocratie, une mesure négociée passe par le Parlement : une courte scène de vote (5 secondes environ, que l'on peut passer).
   - Un 49.3 donne la même salle, mais des députés qui huent.
   - En régime autoritaire, la scène est une signature de décret au bureau.
3. **La saison sur le terrain.** Le dirigeant sort du palais et se promène librement sur l'île, pendant environ 5 minutes de jeu. Il peut à tout moment revenir au bureau et terminer l'année. Pendant la saison, il peut :
   - **inaugurer** les chantiers terminés (capital politique en plus) ;
   - **écouter les habitants**, qui donnent un indice sur ce qui menace l'année suivante ;
   - en dictature, **lire la colère cachée dans la rue** : graffitis, habitants qui s'éloignent, silence.
4. **Le bilan de l'année**, comme dans la 0.3. Puis l'année suivante commence.

Au début : fiche du pays, récit d'arrivée au pouvoir et choix de la promesse. À la fin : bilan et promesse tenue ou non. Les règles, les textes et les chiffres de la 0.3 sont repris tels quels.

## La foule selon la popularité
**Règle fixée par l'auteur : la foule ne ralentit jamais le joueur et ne lui bloque jamais le passage.** L'hostilité se voit et s'entend seulement.

| Popularité | Ce qu'on voit |
|---|---|
| Haute | Applaudissements, demandes de selfies, confettis aux inaugurations |
| Moyenne | Indifférence, quelques remarques |
| Basse, en démocratie | Huées, pancartes, lancers de tomates et d'œufs. Les taches restent sur le costume jusqu'à l'année suivante. |
| Basse, en dictature | Les habitants s'éloignent, se taisent, et les murs se couvrent de graffitis. Les chiffres officiels, eux, restent parfaits. |

La popularité vient de l'état du moteur (colère, stabilité). Les animations n'ont aucun effet chiffré.

## Graphismes
- Personnages animés (marche, course, applaudissements, lancer, huées), bâtiments et décors tirés de **modèles 3D gratuits et libres** (licence CC0 : Kenney, Quaternius ou KayKit). Leur téléchargement sera demandé à l'auteur avant de le faire, avec le nom et la taille de chaque fichier.
- Île générée par la graine, comme dans la 0.3, avec des terrasses en pente douce sur lesquelles on peut marcher.
- Eau animée, ombres, lumière de jour. Le style reste cartoon semi-réaliste.

## Approches
| Approche | Verdict |
|---|---|
| **Traduire le moteur en GDScript, et garder la version TypeScript comme référence (choisie)** | Le jeu tourne partout où Godot exporte, navigateur compris. La version TypeScript vérifie la traduction. |
| Garder le moteur TypeScript et le faire appeler par Godot | Ne marche que dans la version navigateur. Exclu, car le jeu doit aussi être téléchargeable. |
| Réécrire en C# | Pas d'avantage pour ce jeu, et l'export navigateur de Godot est moins sûr en C#. Exclu. |

## Comment c'est construit
- **Dossier `godot/`** : le projet Godot du jeu. `godot-essai/` reste jetable et n'est pas importé.
- **`godot/engine/`** : le moteur traduit en GDScript (graine, générateur de pays, île, six systèmes, ambitions, décisions, événements, bilan). Mêmes règles que `src/engine/` : pas de hasard hors de la graine, pas de date, aucune dépendance à l'affichage.
- **Le hasard** : `createRng` utilise des calculs sur 32 bits. En GDScript, les entiers font 64 bits, il faut donc les ramener à 32 bits à chaque étape. Le premier test compare les 1 000 premiers tirages des deux versions.
- **Les données** : les JSON de `src/data/` restent la seule source. Un script les copie dans `godot/data/`, et un test vérifie que les copies sont identiques.
- **La vérification croisée** : la version TypeScript enregistre des parties de référence (graine, décisions, état de chaque année). Le moteur GDScript doit retrouver exactement les mêmes nombres, à un millionième près.
- **Les nouveautés de la 0.4** (inaugurer, écouter les habitants) vivent seulement dans le moteur GDScript, avec leurs propres tests et leurs chiffres marqués `"source": "invented"`. Les parties de référence n'en utilisent pas.
- **Les tests Godot** se lancent sans fenêtre (`godot --headless`), avec un petit lanceur maison : rien à télécharger.
- **Exports** : une version navigateur, pour faire tester facilement, et une version Mac à télécharger.
- **Sauvegarde** de la partie, et **mode admin** comme en 0.3.
- **`CLAUDE.md`** est mis à jour pour que ses règles du moteur s'appliquent aussi à `godot/engine/`.

## Hors de la 0.4
Plusieurs îles ou pays terrestres, véhicules, téléphone, prise de pouvoir jouable, rééquilibrage des promesses (repoussé à la 0.5). La version navigateur actuelle (React) reste en ligne mais n'évolue plus.

## À éviter
- Un jeu où la promenade n'a aucun effet sur la partie.
- Un jeu où la foule gêne les déplacements.
- Une traduction du moteur qui donne des résultats différents de la 0.3 sans qu'on le sache.

## Choix faits pendant la relecture (à vérifier par l'auteur)
- Les décisions se prennent seulement au Conseil. Revenir au bureau pendant la saison termine l'année et ouvre le bilan.
- La saison n'est pas coupée de force : au bout de 5 minutes environ, un conseiller rappelle qu'il est temps de rentrer.
- Les chantiers avancent d'une année à l'autre, comme dans le moteur, pas pendant la promenade. Chaque chantier s'inaugure une seule fois.
- La popularité affichée vient de la formule de l'essai : 100 − 1,2 × colère − 0,3 × (100 − stabilité), bornée de 5 à 95.
- La version navigateur sera publiée seulement avec l'accord de l'auteur.

## Laissé au choix de la personne qui construit
Le découpage en scènes Godot, le choix exact des modèles 3D dans les paquets libres, la forme de l'indice donné par les habitants, la durée exacte de la saison (environ 5 minutes) et les chiffres des nouveautés, à marquer comme inventés.
