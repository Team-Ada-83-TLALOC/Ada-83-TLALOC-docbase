# KALINDA — Lot 6f, suite : banc, régression, bilan de la revue de `DRAW`

Suite de `KALINDA_LOT_6F.md`, mêmes conventions : numéros de ligne après le lot 6e, commentaires `--|` ramenés en colonne 61 dans les blocs.

## 6f.5 Ce qui n'a pas changé

`SET_ORIGIN`, `SET_CLIP`, `GET_CLIP`, `CLIP_RECT`, `PORT_SIZE`, `LOCAL_TO_GLOBAL`, `GLOBAL_TO_LOCAL`, la plume (`HIDE_PEN` à `LINE`) et les routines `TEXT_*` qui posent les champs du port étaient justes : le banc les essaie (6f.6). `OPEN_PORT` pose toujours la découpe au `PORT_RECT`, et non sur tout le plan comme le Macintosh (point à valider 5).

## 6f.6 Le banc `essai_trace`, étendu

Le banc tire maintenant 27 sortes d'opérations au lieu de 23.
- **Le texte** : `DRAW_STRING`, `DRAW_CHAR` un à un ou `DRAW_TEXT`, de 0 à 12 caractères. Ce sont surtout des imprimables, et parfois un caractère quelconque, un blanc, un jambage (`g`, `j`, `p`, `q`, `y`, la virgule) ou un caractère hors de la police (253 à 255). Les polices : Chicago, Geneva, Monaco, `APPL_FONT` ou une famille absente, en taille 0, 9, 12 ou de 1 à 30. Un style deux fois sur trois (chaque attribut une fois sur trois) ; le mode, parmi les huit ; `SPACE_EXTRA` de 0 à 3. La ligne de base est dans la zone, la plume part un peu avant ; elle est cachée une fois sur huit. Le banc vérifie les pixels, la plume d'arrivée, `STRING_WIDTH`, `CHAR_WIDTH` et `GET_FONT_INFO`.
- **L'origine** : `SET_ORIGIN` d'un écart de −60 à 60, la découpe déplacée d'autant (`GET_CLIP`, `OFFSET_RGN`, `SET_CLIP`), puis un rectangle peint, effacé, inversé ou rempli aux coordonnées nouvelles. Le banc vérifie le `PORT_RECT`, le cadre du plan, le point global du coin, puis, l'origine rendue, les pixels.
- **Les ports** : `MOVE_PORT_TO` vers un point global quelconque, `LOCAL_TO_GLOBAL` et `GLOBAL_TO_LOCAL` de cinq points, `PORT_SIZE`.
- **Le curseur** : un curseur tiré au hasard (dessin, masque, point chaud), montré puis caché. L'écran sous lui est lu par `GET_PIXEL` et comparé à la règle, puis à l'écran d'avant. Le banc ouvre pour cela le pilote de la souris (`DRVR` 0), dont `SHOW_CURSOR` lit la position. Sous Xvfb, la souris reste en (0, 0) : le curseur est en partie hors de l'écran, ce qui éprouve aussi le bord.

**Le modèle du texte** est écrit à part dans le banc. Le banc choisit lui-même la police, avec les règles de 6f.2. Il lit les dessins dans la police, compose l'encre et le cadre, applique le style selon les règles de 6f.1, puis le mode sur le cadre. Pour `DRAW_CHAR`, chaque caractère est un transfert à part : deux dessins qui se chevauchent n'y sont pas réunis.

**Les résultats.**

| | Lot 6f |
|---|---|
| Graines | 12 sur 12, dont 4 dans un plan en mémoire |
| Opérations | 7 200, de 27 sortes (environ 265 de chaque) |
| Pixels relus | 37 millions |

Le banc des régions du lot 6b passe toujours.

**Le banc du lot 6f sur le système du lot 6e** échoue dans les quatre premières graines. Dans les trois premières, c'est `CONSTRAINT_ERROR` au premier texte dans une police absente (famille 8, ou `APPL_FONT`). Dans la quatrième, c'est au premier `MOVE_PORT_TO` (opération 2), qui déplaçait le `PORT_RECT`.

**La sensibilité.** Le code a été faussé d'une façon à la fois, et le banc rejoué sur quatre graines de 250 opérations (dont une en mémoire) :

| | Mutation | Vue par le banc |
|---|---|---|
| M1 | le mode du texte ignoré (toujours `SRC_COPY`) | oui, 2 graines sur 4 |
| M2 | la plume cachée trace | oui, 1 sur 4 |
| M3 | `SPACE_EXTRA` ignoré | oui, 3 sur 4 |
| M4 | pas de gras | oui, 1 sur 4 |
| M5 | l'italique penche dans l'autre sens | oui, 1 sur 4 |
| M6 | l'ombre réduite au contour | d'abord non ; 2 graines sur 6 après le renforcement |
| M7 | le souligné sans interruption | d'abord non ; 1 sur 6 après |
| M8 | le symbole manquant pris au début de la police | d'abord non ; 5 sur 6 après |
| M9 | `APPL_FONT` pas remplacée par Geneva | oui, 3 sur 4 |
| M10 | `EXTRA` sans l'ombre | oui, 4 sur 4 |
| M11 | le curseur écrit comme avant (sans l'inversion) | oui, 4 sur 4 |
| M12 | `MOVE_PORT_TO` déplace le `PORT_RECT` (l'ancien code) | oui, 4 sur 4 |
| M13 | le cadre ignoré : tout le plan transféré | oui, 3 sur 4 |
| M14 | la taille 0 pas remplacée par 12 | non : mutation équivalente avec les polices de la ROM, qui n'ont qu'une taille par famille (la taille la plus proche de 0 est celle de 12) |
| M15 | les mesures sans le supplément du style | oui, 4 sur 4 |
| M16 | `SET_ORIGIN` ne déplace pas la visibilité | oui, 1 sur 4 |

Trois mutations ont d'abord échappé au banc (M6, M7, M8) : l'ombre, le souligné et les caractères hors de la police étaient trop rarement tirés et visibles. Le banc tire maintenant chaque attribut de style une fois sur trois. Il tire aussi des jambages (que le souligné contourne) et les caractères 253 à 255, et place la ligne de base dans la zone. Sur six graines, les trois mutations sont alors vues.

**La couverture** (gcov, les 12 graines de 600 opérations) : toutes les lignes de `GLYPHE`, `AVANCE`, `POLICE`, `STD_TEXT`, `STD_TX_MEAS`, `GET_FONT_INFO`, `FM_SWAP_FONT` (recyclage du cache compris), `MOVE_PORT_TO` et du calcul de l'image du curseur sont exécutées, sauf trois :
- le retour de boucle de `GLYPHE` : le caractère qui suit dans la police a toujours une colonne ;
- dans `INIT_PORT`, la reprise des régions d'un port déjà ouvert : le banc n'ouvre qu'un port ;
- dans `SHOW_CURSOR`, le traite-exception et la fin de l'obscurcissement.

**Deux défauts du banc lui-même**, trouvés par les premières campagnes. Le modèle composait toujours la chaîne entière, alors que `DRAW_CHAR` transfère chaque caractère à part : dans un mode comme `NOT_SRC_XOR`, deux dessins qui se chevauchent n'y sont pas réunis. Le modèle suit maintenant la façon dont le texte est tracé. Ensuite, le texte déplaçait la plume, et les lignes tirées ensuite par le banc partaient d'ailleurs : le banc remet la plume après le texte.

## 6f.7 Régression

`tout.sh` sur le système du lot 6f :
- les 40 scénarios : 37 restent vivants, et `arret`, `barres` et `refus` finissent sur le code 0, comme attendu ;
- les persistances 2 à 7 : deux sessions chacune, code 0 ;
- le banc du catalogue : 63 puis 11 contrôles réussis, aucun échec.

Les consoles ne montrent que les exceptions voulues de Bonjour (`application`, `multiprogramme`), une de chaque.

Les 347 captures des scénarios ont été comparées pixel à pixel à celles du lot 6e. 41 diffèrent, et seulement par l'heure de l'Horloge, les dates des fenêtres d'information et le clignotement du point d'insertion. Le texte, maintenant composé puis transféré d'un seul tenant, donne donc partout les mêmes pixels. Le port des fenêtres, posé autrement (6f.4), aussi.

La démonstration `demo6f` (dans les outils, hors dépôt) dessine la planche :
- les trois polices de la ROM et deux polices remplacées ;
- chaque style, puis trois combinaisons ;
- les huit modes sur un fond rayé ;
- une ligne avec `SPACE_EXTRA` et des caractères absents ;
- un curseur à moitié masqué, sur un fond rayé, amené à la souris par `xdotool`.

## Bilan de la revue de `DRAW`

| Lot | Objet | Banc |
|---|---|---|
| 6b | Régions | `essai_regions` : 600 000 opérations |
| 6c | Tracé | `essai_trace`, 12 sortes d'opérations |
| 6d | Polygones, arcs, reports | 18 sortes |
| 6e | Transferts, plan en mémoire, défilement | 23 sortes, une graine sur trois en mémoire |
| 6f | Texte, polices, curseur, ports | 27 sortes |

Toutes les routines de la table de `DRAW` sont maintenant écrites et essayées, sauf les images (`PIC_SAVE` : `OPEN_PICTURE` n'est pas dans la table de KALINDA).

## Restes, pour les lots suivants

- Les polices ne sont pas mises à l'échelle (`NUMER`, `DENOM`) : une taille absente prend la plus proche.
- `SPACE_EXTRA` est en pixels entiers.
- `TEXT_MODE` vaut `SRC_COPY` à l'ouverture d'un port, et non `SRC_OR` comme sur le Macintosh (point à valider 1).
- `OPEN_PORT` pose la découpe au `PORT_RECT` (point à valider 5).
- `ROW_BYTES` n'est pas lu (lot 6e) ; une région enregistrée a au plus 16 383 points d'inversion (lot 6d).
- `EQUAL_RECT`, `SET_RAND_SEED` et `GET_RAND_SEED` manquent dans l'interface (une seule modification de la table de `DRAW`, avec des applications reconstruites).
- Pour `TEXT_EDIT` : `TE_INSERT` sur un éditeur neuf (lot 5h).

## Points à valider

1. **Le mode du texte par défaut** reste `SRC_COPY`. Le Macintosh ouvre ses ports en `SRC_OR`. Le changer modifierait les écrans où du texte est tracé sur un fond qui n'est pas blanc : le fond des dessins ne serait plus écrit.
2. **La taille absente** prend la taille la plus proche de la famille, sans mise à l'échelle. Le Macintosh met à l'échelle la taille la plus proche.
3. **Les règles des styles** (6f.1) approchent celles de QuickDraw, sans les reproduire au pixel près : l'étalement du gras, la pente de l'italique, l'épaisseur de l'ombre, les interruptions du souligné.
4. **`SPACE_EXTRA`** est compté en pixels entiers : `FIXED` est un entier dans KALINDA (16.16 sur le Macintosh).
5. **La découpe d'un port ouvert** est le `PORT_RECT`. Le Macintosh la pose sur tout le plan (−32 768 à 32 767). Le gestionnaire des fenêtres se sert de la découpe du port des fenêtres comme d'une région de travail : on peut changer la règle, mais avec une régression.
