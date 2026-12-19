# Version 0.5 : un monde crédible, du paradis au désastre

## Pourquoi
Après avoir joué à la 0.4, l'auteur constate trois choses :
- il y a trop peu de décisions et d'événements, et plus rien à faire une fois le budget vide ;
- la promesse ne doit pas être l'objectif principal ;
- le jeu doit reposer sur de vraies théories plutôt que sur des chiffres inventés.

**Le principe : les théories donnent la direction, le jeu exagère l'ampleur.** Un monde crédible et complexe, où l'on comprend pourquoi les choses arrivent, mais où l'on peut aussi réussir la partie parfaite ou la pire partie possible. Le jeu n'est pas là pour enseigner.

**C'est réussi si :**
- il y a chaque année une vraie décision à prendre, même sans argent ;
- on peut transformer une petite île en superpuissance, ou en pays le plus mal géré du monde, et les deux sont drôles ;
- rater est aussi amusant que réussir : on relance une partie juste pour faire pire ;
- la même décision n'a pas le même effet dans un pays riche et dans un pays pauvre.

## Ce qui change pour le joueur

### 1. La partie libre
- La limite de 20 ans disparaît. Tous les 10 ans, un bilan s'affiche et la partie continue.
- **L'effondrement n'est plus une fin** : c'est le dernier palier, et on continue à gouverner les ruines.
- On peut **quitter le pouvoir** quand on veut, et lire ses mémoires.
- Battu aux élections, censuré ou renversé, le dirigeant choisit : **partir** (fin de la partie dans la 0.5, exil dans la 0.6) ou **s'accrocher au fauteuil**.
- **S'accrocher marche toujours, et abîme toujours le pays** : stabilité, confiance, richesse et relations baissent. Annuler une élection perdue, ou s'accrocher une deuxième fois, rend le régime autoritaire. Sans cela, une révolte couperait la « pire partie » bien avant la ruine.

### 2. Les promesses deviennent des quêtes
- Une quête est proposée à l'arrivée au pouvoir. On peut la **refuser**.
- Réussie, elle rapporte du capital politique et une scène. Ratée, elle coûte un peu de popularité et une moquerie. Elle ne termine jamais la partie.
- Une fois la quête finie, abandonnée ou refusée, une nouvelle est proposée l'année suivante, adaptée à l'état du pays (par exemple « Faire passer la dette sous 60 % »).

### 3. Un vrai budget chaque année
Le Conseil s'ouvre sur le budget. Il reprend celui de l'année précédente : **un clic suffit pour le reconduire**, donc personne n'est obligé de tout régler.

```
BUDGET 2031                         pour 100 de richesse produite
Recettes                  Dépenses
 Impôt sur le revenu  16   École                 4,5  [-] [+]
 Taxe sur les achats  13   Santé                 8    [-] [+]
 Impôt des sociétés    5   Retraites et aides   15    [-] [+]
                           Routes, ports, réseaux 3   [-] [+]
                           Police et armée       3    [-] [+]
                           Administration        5    [-] [+]
                           Intérêts de la dette  1,7
 Total                34   Total                40,2
 Déficit : 6,2. « Votre banquier demande à vous voir. Avec un témoin. »

 La conseillère Offre prévoit :    croissance 1,4 %
 Le conseiller Demande prévoit :   croissance 2,1 %
```
- Si le budget est en déficit, l'État **emprunte**. Il n'y a plus de « budget vide », mais une dette, des intérêts, et des prêteurs qui finissent par refuser.
- **Un changement léger est gratuit.** Un changement important passe au Parlement : il coûte du capital politique, ou un 49.3. En régime autoritaire, c'est un décret à signer.
- Les deux conseillers prévoient l'effet de chaque changement, chacun avec sa théorie. Quand les chercheurs ne sont pas d'accord, la vraie valeur est tirée par la graine du pays, dans la fourchette connue : selon le pays, c'est l'un ou l'autre qui voit le plus juste. Le bilan dit qui avait raison.

### 4. Plus de mesures et d'événements
- **De 12 à 24 mesures, et de 15 à 30 événements**, plus 6 de chaque réservés aux paliers extrêmes. Les nouveautés portent surtout sur l'économie. Les autres domaines seront enrichis quand ils seront refaits.
- Une mesure est une réforme ou un chantier. Son prix est en part de la richesse nationale. Les mesures actuelles sont converties avec l'équivalence déjà présente dans le moteur : 1 point de budget = 0,5 % du PIB.
- L'auteur trie la liste proposée en annexe avant qu'elle soit codée.

### 5. Du désastre à la superpuissance
Le pays a un palier, et une place dans le **classement mondial** des 195 pays, affichée chaque année.

| Palier | Ce qu'on voit sur l'île | Ce que dit la population |
|---|---|---|
| **Superpuissance** | Tours, drapeaux, port plein, dirigeants étrangers qui font la queue au palais | « Les autres pays nous demandent l'heure. » |
| **Puissance montante** | Chantiers partout, vitrines neuves | « Mon loyer a doublé. C'est bon signe, paraît-il. » |
| **Pays qui va bien** | Maisons propres, habitants détendus | « Rien à signaler. C'est suspect. » |
| **Pays moyen** | L'île actuelle | « On a vu pire. On a vu mieux. » |
| **Pays qui se dégrade** | Façades ternes, nids-de-poule, lampadaires éteints | « Le trou devant chez moi a fêté ses deux ans. » |
| **Pays en crise** | Magasins fermés, graffitis, files d'attente, poubelles pleines | « Le bus passe. Enfin, il est passé. En mars. » |
| **Ruine** | Palais fissuré, statue penchée, coupures de courant, chèvre au ministère | « La chèvre a été nommée ministre. Pour l'instant, c'est la meilleure. » |

- **Les effets font boule de neige.** Quand tout va bien, la confiance attire les investissements, qui créent de la richesse et de la confiance. Quand tout va mal, la **défiance** fait fuir l'argent et les diplômés, nourrit la fraude, et vide encore les caisses.
- **Chaque palier a ses mesures et ses événements.** En haut : accueillir les sommets, racheter la dette des autres, lancer un programme spatial. En bas : payer les fonctionnaires en noix de coco, imprimer des billets de plus en plus longs, louer le drapeau à une marque de soda.
- **On peut toujours remonter ou retomber.** Une ruine peut se relever, avec du temps. Une superpuissance s'endort si on la néglige.
- **La population se plaint à tous les paliers**, dans la rue et dans un petit fil de messages au bilan. Seul le sujet change.
- Deux titres spéciaux récompensent les extrêmes : **« Première puissance mondiale »** et **« 195e sur 195 »**. Le second donne droit à une cérémonie, dans une salle sans électricité.
- La blague vise l'État et le dirigeant, jamais la misère des habitants. Le chiffre reste écrit à part de la blague.

## La version 0.6 : l'exil et le retour
Juste après la 0.5, car cette partie forme un jeu en soi.

1. **La chute.** Battu ou renversé, le dirigeant part en exil dans un studio à l'étranger, avec une valise et un portrait officiel trop grand pour le mur.
2. **L'exil.** Un successeur gouverne, bien ou mal, et le pays change sans nous. Chaque année, on choisit une ou deux actions pour gagner des soutiens : l'armée, la population, les pays étrangers, l'argent.
3. **Le retour.**
   - **Par les urnes**, si le pays est une démocratie. C'est plus lent, mais le pays reste stable.
   - **Par la force**, à tout moment. Les chances de réussite sont affichées et dépendent des soutiens.
4. **Les conséquences de la force.** Réussie, elle rend le régime autoritaire : décrets sans Parlement et colère masquée, mais relations abîmées, investisseurs en fuite, et des soutiens qui réclament leur dû. Ratée, elle prolonge l'exil. Au troisième échec, retraite définitive et publication des mémoires.

Le ton reste celui du dessin animé : casquettes trop grandes, char en panne à un rond-point, discours coupé par la météo. Aucune violence montrée.

## Le modèle économique
**Deux niveaux séparés.** Les valeurs du tableau viennent des études. Par-dessus, trois réglages de jeu, tous inventés, les amplifient :
- **Le rythme** : les effets lents vont environ 3 fois plus vite que dans la réalité.
- **La boule de neige** : la confiance et la défiance déplacent le niveau que le pays peut atteindre.
- **L'usure** : un pays qu'on ne dirige pas se dégrade doucement vers le bas du palier moyen.

Les montants sont en pourcentage du PIB. Un tour = un an.

| Mécanisme | Règle | Valeur de départ | Fourchette et source |
|---|---|---|---|
| **Rattrapage** | Chaque pays se rapproche de son propre niveau de long terme | 2 % de l'écart par an | 1,7 à 2,4 % : Barro |
| **Niveau de long terme** | Dépend de l'école, des équipements, de la corruption et des impôts | Voir les lignes suivantes | Modèle de croissance de Solow élargi : Mankiw, Romer et Weil |
| **École** | Une année d'études de plus élève le niveau de long terme. L'effet met des années à venir. | +9 % | Environ 9 % de salaire en plus : Psacharopoulos et Patrinos. L'appliquer à tout le pays est une simplification. |
| **Équipements publics** | Le stock s'use et s'entretient | Élasticité 0,106 | 0,083 à court terme, 0,122 à long terme : Bom et Ligthart |
| **Corruption** | Abaisse le niveau de long terme et les impôts encaissés | Inventée | Source à trouver |
| **Dépense publique, court terme** | Multiplicateur : 1 de dépense produit moins ou plus de 1 d'activité | 0,8 | 0,6 à 1 : Ramey |
| **Ouverture** | Dans un petit pays ouvert, une partie de l'effet file à l'étranger | × 0,6 (inventée) | Le sens est établi par Ilzetzki, Mendoza et Végh |
| **Impôts, court terme** | Une hausse freine l'activité | Tirée par la graine, entre 0,5 et 3 | La plupart des estimations vont de 2 à 3 selon Ramey. La borne basse est inventée, source à trouver. C'est le désaccord entre les deux conseillers. |
| **Impôts, réaction des gens** | On travaille ou on déclare un peu moins quand l'impôt monte | Élasticité 0,25 | 0,12 à 0,4 : Saez, Slemrod et Giertz |
| **Impôts encaissés** | Un pays pauvre ou corrompu n'encaisse qu'une partie de l'impôt voté | Inventée, réglée sur les moyennes réelles | 10 à 20 % du PIB dans les pays pauvres, environ 40 % dans les riches : Besley et Persson |
| **Chômage** | Baisse quand l'activité dépasse la normale (loi d'Okun) | 0,4 | 0,15 au Japon, 0,45 aux États-Unis, 0,85 en Espagne : Ball, Leigh et Loungani |
| **Dette** | dette = dette × (1 + intérêt) / (1 + croissance) + déficit hors intérêts | Calcul exact | Égalité comptable, reprise par Blanchard |
| **Taux d'intérêt** | Monte avec la dette au-dessus d'un seuil | +0,035 point par point de dette | 0,03 à 0,04 : Laubach, pour les États-Unis. Le seuil et la hausse plus forte pour un pays fragile sont inventés. |

**Le lien avec la politique, en attendant la version dédiée :**
- Le chômage et la baisse du niveau de vie font monter la colère, et la croissance aide aux élections (vote économique : Lewis-Beck et Stegmaier).
- En démocratie, couper les dépenses fâche bien plus qu'augmenter les impôts (Ponticelli et Voth).

### Ce que l'essai des formules a montré
Un [script jetable](essais/modele-economie.py) a simulé 40 ans dans 400 pays tirés au hasard, riches ou pauvres, avec six stratégies. Il sert de référence pour les formules et les valeurs. Le score du pays va de 0 à 100 ; il vaut 48 au départ pour un pays médian.

| Stratégie | Score final (médiane) | Richesse par habitant | Extrême atteint |
|---|---|---|---|
| Partie parfaite | 89 | × 4,9 | Superpuissance (80) dans 71 % des pays, vers l'an 25 |
| Correcte | 57 | × 1,8 | Non |
| Tout dépenser | 55 | × 1,1, avec 5 faillites | Non |
| Reconduire chaque année | 28 | × 0,6 | Non |
| Tout couper | 9 | × 0,1 | Ruine |
| Pire partie | 2 | × 0,1 | Ruine (18) dans tous les pays, vers l'an 18 |

Les pays très pauvres n'atteignent pas tous la superpuissance en 40 ans : il leur faut plus de temps. La technologie, les relations et l'autonomie sont simplifiées dans le script, donc le réglage sera refait dans le vrai jeu.

L'essai a aussi montré quatre pièges :

| Piège | Réponse |
|---|---|
| **Ne rien faire rapportait trop.** | L'usure : sans réforme pendant plus d'un an, l'école, l'honnêteté et la confiance baissent chaque année. |
| **Sans limite, la dette s'emballe, et dépenser toujours plus gagnait.** | Les prêteurs refusent à partir d'un niveau propre au pays. La faillite coûte très cher en confiance, et laisse une trace durable. On peut faire faillite plusieurs fois. |
| **Couper une dépense sans rôle est gratuit**, donc toujours gagnant. | Chaque poste a un rôle, et les habitants attendent plus de chacun quand le pays s'enrichit. |
| **Accumuler un trésor sans fin** est possible. | Les habitants réclament de le dépenser : la colère monte quand l'État est très riche. |

## Le catalogue de sources
C'est un outil de construction, **invisible dans le jeu** : il sert à garder un monde cohérent.
- Il vit dans `godot/data/sources.json`. Chaque entrée contient : un identifiant, la référence complète, un lien, ce qu'on en tire, la fourchette, les limites et le niveau de confiance (solide, débattu, fragile).
- **Chaque chiffre du moteur cite une entrée du catalogue, ou porte `"source": "invented"`.** Un test échoue si ce n'est pas le cas, ou si la valeur sort de la fourchette. Les trois réglages de jeu sont rangés à part.
- On reprend des idées et des ordres de grandeur, on les reformule et on les cite. On ne recopie aucun cours : par exemple, les manuels CORE Econ, gratuits en ligne, sont sous une licence qui interdit l'usage commercial et les adaptations.
- Données réelles pour les vérifications : Banque mondiale (WDI) et Penn World Table, sous licence CC BY 4.0. Certaines séries de la Banque mondiale ont une autre licence, à contrôler une par une.

### Premières sources
« Article » : chiffre lu dans l'article. « Résumé » : chiffre vu dans un résumé ou un extrait trouvé par la recherche, **à relire dans l'article avant de coder la règle**.

| Source | Contrôle |
|---|---|
| [Saez, Slemrod et Giertz, 2012, The Elasticity of Taxable Income](https://eml.berkeley.edu/~saez/saez-slemrod-giertzJEL09elasticity.pdf) | Article (version de 2009) |
| [Barro, 2015, Convergence and Modernisation](https://www.nber.org/papers/w18295) | Résumé |
| [Mankiw, Romer et Weil, 1992, A Contribution to the Empirics of Economic Growth](https://www.nber.org/papers/w3541) | Résumé |
| [Psacharopoulos et Patrinos, 2018, Returns to Investment in Education](https://documents1.worldbank.org/curated/zh/442521523465644318/pdf/WPS8402.pdf) | Résumé |
| [Bom et Ligthart, 2014, Productivity of Public Capital](https://econpapers.repec.org/RePEc:bla:jecsur:v:28:y:2014:i:5:p:889-916) | Résumé |
| [Ramey, 2019, Ten Years after the Financial Crisis](https://www.nber.org/papers/w25531) | Résumé |
| [Ilzetzki, Mendoza et Végh, 2013, How Big (Small?) are Fiscal Multipliers?](https://www.nber.org/papers/w16479) | Résumé |
| [Besley et Persson, 2014, Why Do Developing Countries Tax So Little?](https://eprints.lse.ac.uk/66002/) | Résumé |
| [Trabandt et Uhlig, 2011, The Laffer Curve Revisited](https://www.nber.org/papers/w15343) | Résumé |
| [Ball, Leigh et Loungani, 2017, Okun's Law: Fit at 50?](https://www.nber.org/papers/w18668) | Résumé |
| [Blanchard, 2019, Public Debt and Low Interest Rates](https://www.nber.org/papers/w25621) | Résumé |
| [Laubach, 2009, Interest Rate Effects of Budget Deficits and Debt](https://www.federalreserve.gov/econres/feds/new-evidence-on-the-interest-rate-effects-of-budget-deficits-and-debt.htm) | Résumé, par une source secondaire |
| [Lewis-Beck et Stegmaier, 2000, Economic Determinants of Electoral Outcomes](https://iro.uiowa.edu/esploro/outputs/journalArticle/Economic-Determinants-of-Electoral-Outcomes/9984025658302771) | Résumé |
| [Ponticelli et Voth, 2020, Austerity and Anarchy](https://www.kellogg.northwestern.edu/faculty/ponticelli/files/Ponticelli_05_AusterityAnarchy_JCEC.pdf) | Résumé |

## Approches
| Approche | Verdict |
|---|---|
| A. Garder le moteur et remplacer les chiffres inventés | Rapide, mais on reste bloqué sans budget et l'effet est le même partout. Exclue. |
| **B. Un petit modèle reconnu par domaine, tous reliés (choisie par l'auteur)** | La complexité vient des liens, et chaque effet reste explicable. Demande de refaire une grande partie du moteur. |
| C. Un modèle de niveau recherche, avec des milliers de ménages simulés | Très long à régler et difficile à expliquer. Possible plus tard, un domaine à la fois. |

## Comment c'est construit
- **Godot devient la seule version** (accord de l'auteur). `src/` ne reçoit plus de nouveautés. Les parties de référence et la copie des données s'arrêtent : `godot/data/` devient la seule source. `CLAUDE.md`, le README et les commandes de test sont mis à jour en conséquence.
- **Un fichier par domaine** dans `godot/engine/`. Chaque domaine lit l'état au début de l'année et rend des changements avec leur cause. C'est ce qui permettra d'en remplacer un plus tard (approche C) sans toucher aux autres.
- **Les règles du moteur restent** : aucun nœud, aucun hasard hors de la graine, aucune date. Même graine et mêmes décisions, même résultat.
- **Les prévisions des conseillers** utilisent le vrai moteur avec leurs propres valeurs, prises dans les fourchettes du catalogue. Elles ne révèlent pas les événements à venir.
- **Les anciennes sauvegardes** ne peuvent pas être converties. Le jeu le dit clairement et propose une nouvelle partie.
- **Le mode admin** reste, avec l'accès à la dette et aux taux.
- **Les visuels** des paliers se font avec les modèles actuels, des changements de couleur et des formes simples. Les tours peuvent venir du paquet Kenney City Kit (Commercial), déjà téléchargé.

### Vérifications
- Un test par mécanisme, avec un cas calculé à la main.
- Des **parties simulées** : 1 000 pays sur 40 ans, sans nombre infini ni blocage.
- Des **joueurs automatiques** aux stratégies simples (tout couper, tout dépenser, ne rien faire, reconduire). Aucune ne doit gagner presque toujours. En 40 ans, « partie parfaite » doit atteindre la superpuissance dans au moins 60 % des pays, et « pire partie » la ruine dans au moins 90 %.
- Une **comparaison avec de vrais pays**, de 1990 à 2019, avec les réglages de jeu coupés : on attend le bon ordre de grandeur.

## L'ordre des versions
1. **0.5, ce document.** D'abord la partie libre et les quêtes, puis le budget et le modèle, puis les paliers et l'état visible de l'île, enfin les mesures, les événements et le réglage. Le jeu reste jouable à chaque étape.
2. **0.6 Exil et retour au pouvoir**, décrite plus haut.
3. **0.7 Démographie** : population par âge, naissances, retraites, migrations.
4. **0.8 Politique** : groupes d'électeurs, partis, presse, soutiens du régime.
5. **0.9 Géopolitique** : commerce selon la taille et la distance, alliances, sanctions, rivalités de superpuissance.

Les versions 0.6 à 0.9 auront chacune leur propre document. Les étapes « monde actuel », « récit » et « mode histoire » prévues avant viennent ensuite.

## Hors de la 0.5
Monnaie, inflation et banque centrale ; ménages simulés ; refonte de la démographie, de la politique et de la géopolitique ; changement du rôle du capital politique, que l'auteur préfère laisser tel quel pour l'instant ; nouveau style visuel ; l'exil et la reprise du pouvoir, prévus en 0.6.

## À éviter
- Un tableur : on doit pouvoir jouer sans lire une formule.
- Une leçon : pas de cours, pas de fiche, pas de « saviez-vous ».
- Un jeu tiède : si toutes les parties finissent au milieu, c'est raté.
- Une punition : la ruine doit offrir autant de choses à faire et à voir que le succès.
- Une idéologie : le jeu ne dit pas quelle école a raison quand les chercheurs ne sont pas d'accord.
- Une blague aux dépens des victimes : elle vise le pouvoir, les conseillers et les banquiers.

## Choix faits par le rédacteur (à vérifier par l'auteur)
- Trois impôts et six postes de dépenses : assez pour faire des choix, assez peu pour tenir sur un écran.
- Un bilan tous les 10 ans.
- Sept paliers et un classement mondial. Les 194 autres pays ne sont pas simulés : leur richesse suit une liste fixe.
- Le palier combine richesse, stabilité, autonomie et influence (relations et technologie) : être riche ne suffit pas pour devenir une superpuissance.
- L'exil dans une version à part, pour que la 0.5 reste faisable.
- Un changement important de budget utilise le capital politique ou le 49.3, avec les règles actuelles. Seul l'usage est étendu.
- Deux conseillers économiques, « Offre » et « Demande ». Leurs noms et leurs caractères restent à inventer.
- Les promenades, la foule et les tomates ne changent pas.

## Laissé au choix de la personne qui construit
La disposition exacte de l'écran du budget, le seuil entre changement léger et important, les quêtes supplémentaires, les valeurs marquées « inventées » et le choix des vrais pays de comparaison.

## Annexe : idées de mesures et d'événements à trier

**Douze mesures nouvelles**

| Mesure | Ce qu'elle fait | Le piège |
|---|---|---|
| Retraite plus tardive | Moins de dépenses, plus de travailleurs | Grosse colère tout de suite, gain lent |
| Salaire minimum | Plus de revenus en bas de l'échelle | Effet sur l'emploi débattu par les conseillers |
| Chasse à la fraude fiscale | Plus d'impôts encaissés | Découvre des amis du pouvoir |
| Privatiser une entreprise publique | Argent immédiat | Recettes perdues ensuite |
| Nationaliser une entreprise | Recettes futures | Chère, et les voisins se vexent |
| Simplifier l'administration | Impôts mieux encaissés, moins de paperasse | Commence par la création d'une commission |
| Droits de douane | Recettes et usines protégées | Prix en hausse, représailles |
| Zone franche portuaire | Investissements | Moins d'impôts, réputation douteuse |
| Grand plan de formation | Niveau scolaire en hausse | Rien de visible avant des années |
| Banque publique d'investissement | Plus d'équipements | Prête surtout à la ville du ministre |
| Aide aux plus pauvres | Colère et pauvreté en baisse | Coût permanent |
| Renégocier la dette | Moins d'intérêts | Prêteurs méfiants pendant des années |

Les mesures et événements propres aux paliers extrêmes s'y ajoutent : trois mesures et trois événements pour « Superpuissance », autant pour « Ruine ».

**Quinze événements nouveaux**
1. La note de la dette est abaissée, par une agence qui s'est trompée de pays l'an dernier.
2. Une multinationale demande une exception fiscale, « juste cette fois », pour la quatrième fois.
3. Grève des contrôleurs des impôts : la population les soutient étrangement.
4. Un économiste célèbre recommande l'inverse de ce qu'il recommandait l'an dernier.
5. Une banque trop importante pour faire faillite fait faillite.
6. Le pont tout neuf relie deux endroits où personne n'habite.
7. Les prix de l'énergie flambent.
8. Un touriste milliardaire veut s'installer, avec ses conditions.
9. Récession mondiale : le monde entier a pris froid.
10. Découverte d'une erreur de virgule dans le budget.
11. Les jeunes diplômés partent travailler à l'étranger.
12. Une monnaie locale à base de coquillages prend de la valeur.
13. Le fonds d'aide international propose son soutien et 412 conditions.
14. Trop-perçu d'impôts : rendre l'argent, ou « ouvrir une réflexion ».
15. Une usine veut fermer. Le ministre a déjà posé devant avec un casque.
