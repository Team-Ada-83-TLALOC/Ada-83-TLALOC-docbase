# KALINDA — Lot 6e, suite : pilote vidéo, banc, régression

Suite de `KALINDA_LOT_6E.md`, mêmes conventions : numéros de ligne après le lot 6d, commentaires `--|` ramenés en colonne 61 dans les blocs.

## 6e.4 Le pilote vidéo : les écritures masquées

Les primitives du tampon d'image écrivent et avancent (`PIX_NOIR`, `PIX_BLANC`) ou avancent seulement (`INC_X`). Dans `SERV_WRITE_MASKED_LINES` et `SERV_WRITE_MASKED_PAT_LINES`, les modes `SRC_OR`, `SRC_BIC`, `NOT_SRC_OR` et `NOT_SRC_BIC` écrivaient le pixel seulement s'il devait changer, sans avancer sinon. Le reste de la ligne était alors écrit un pixel trop à gauche. Les modes `COPY` et `XOR`, qui écrivent toujours, n'avaient pas le défaut : le curseur (`SRC_COPY`) ne l'a jamais montré. Le moteur des transferts écrit dans les huit modes, et le banc l'a vu (mutation M1, 6e.6). Dans `NOT_SRC_BIC` du motif masqué, le motif était aussi lu sans `mod 8`.

`src/hide/video_drvr.adb`, ligne 265 après le lot 6d. **Ancre :** `if PLAN_SRC( IL, IK ) then PIX_NOIR; end if;`

Bloc à remplacer :
```ada
          if PLAN_SRC( IL, IK ) then PIX_NOIR; end if;       --| ENCRER SI SRC ENCRE SINON LAISSER
```
Bloc à insérer :
```ada
          if PLAN_SRC( IL, IK ) then PIX_NOIR; else INC_X; end if;  --| ENCRER SI SRC ENCRE SINON LAISSER (LOT 6E : L'AVANCE MANQUAIT)
```

`src/hide/video_drvr.adb`, ligne 291 après le lot 6d. **Ancre :** `if PLAN_SRC( IL, IK ) then PIX_BLANC; end if;`

Bloc à remplacer :
```ada
          if PLAN_SRC( IL, IK ) then PIX_BLANC; end if;      --| EFFACER SI SRC ENCREE
```
Bloc à insérer :
```ada
          if PLAN_SRC( IL, IK ) then PIX_BLANC; else INC_X; end if;  --| EFFACER SI SRC ENCREE (LOT 6E : L'AVANCE MANQUAIT)
```

`src/hide/video_drvr.adb`, ligne 317 après le lot 6d. **Ancre :** `if not PLAN_SRC( IL, IK ) then PIX_NOIR; end if;`

Bloc à remplacer :
```ada
          if not PLAN_SRC( IL, IK ) then PIX_NOIR; end if;   --| ENCRER SI NON SRC
```
Bloc à insérer :
```ada
          if not PLAN_SRC( IL, IK ) then PIX_NOIR; else INC_X; end if;  --| ENCRER SI NON SRC (LOT 6E : L'AVANCE MANQUAIT)
```

`src/hide/video_drvr.adb`, ligne 343 après le lot 6d. **Ancre :** `if not PLAN_SRC( IL, IK ) then PIX_BLANC; end if;`

Bloc à remplacer :
```ada
          if not PLAN_SRC( IL, IK ) then PIX_BLANC; end if;  --| EFFACER SI NON SRC
```
Bloc à insérer :
```ada
          if not PLAN_SRC( IL, IK ) then PIX_BLANC; else INC_X; end if;  --| EFFACER SI NON SRC (LOT 6E : L'AVANCE MANQUAIT)
```

`src/hide/video_drvr.adb`, ligne 514 après le lot 6d. **Ancre :** `if P( IL mod 8, IK mod 8 ) then PIX_NOIR; end if;`

Bloc à remplacer :
```ada
          if P( IL mod 8, IK mod 8 ) then PIX_NOIR; end if;  --| ENCRER SI SRC ENCRE SINON LAISSER
```
Bloc à insérer :
```ada
          if P( IL mod 8, IK mod 8 ) then PIX_NOIR; else INC_X; end if;  --| ENCRER SI SRC ENCRE SINON LAISSER (LOT 6E : L'AVANCE MANQUAIT)
```

`src/hide/video_drvr.adb`, ligne 540 après le lot 6d. **Ancre :** `if P( IL mod 8, IK mod 8 ) then PIX_BLANC; end if;`

Bloc à remplacer :
```ada
          if P( IL mod 8, IK mod 8 ) then PIX_BLANC; end if;  --| EFFACER SI SRC ENCREE
```
Bloc à insérer :
```ada
          if P( IL mod 8, IK mod 8 ) then PIX_BLANC; else INC_X; end if;  --| EFFACER SI SRC ENCREE (LOT 6E : L'AVANCE MANQUAIT)
```

`src/hide/video_drvr.adb`, ligne 566 après le lot 6d. **Ancre :** `if not P( IL mod 8, IK mod 8 ) then PIX_NOIR; end if;`

Bloc à remplacer :
```ada
          if not P( IL mod 8, IK mod 8 ) then PIX_NOIR; end if;  --| ENCRER SI NON SRC
```
Bloc à insérer :
```ada
          if not P( IL mod 8, IK mod 8 ) then PIX_NOIR; else INC_X; end if;  --| ENCRER SI NON SRC (LOT 6E : L'AVANCE MANQUAIT)
```

`src/hide/video_drvr.adb`, ligne 592 après le lot 6d. **Ancre :** `if not P( IL, IK ) then PIX_BLANC; end if;`

Bloc à remplacer :
```ada
          if not P( IL, IK ) then PIX_BLANC; end if;         --| EFFACER SI NON SRC
```
Bloc à insérer :
```ada
          if not P( IL mod 8, IK mod 8 ) then PIX_BLANC; else INC_X; end if;  --| EFFACER SI NON SRC (LOT 6E : L'AVANCE MANQUAIT)
```


`WRITE_MASKED_PAT_LINES` n'a plus d'appelant (le seul était `TRANSFERT_RGN_MASQUE_NON_PROTEGE`), ni `TRANSFER_LINES` (l'ancien `STD_BITS` et l'ancien `SCROLL_RECT`). Elles sont gardées dans le pilote.

## 6e.5 Ce qui n'a pas changé

`COPY_BITS`, les entrées de l'interface et la table de `DRAW`. Les formes (lots 6c et 6d) ne changent pas : elles arrivent à `REMPLIR_RECT` et `REMPLIR_RGN`, qui savent maintenant écrire en mémoire.

## 6e.6 Le banc `essai_trace`, étendu

Le banc tire maintenant 23 sortes d'opérations au lieu de 18.
- **Une graine sur trois** fait tracer le port dans un plan en mémoire, `BITS_PLANE( 72 .. 247, 96 .. 303 )`, rempli au hasard. Il contient l'aire du modèle, et ses coins sont des multiples de 8 : le motif reste calé comme à l'écran. Toutes les opérations des lots 6c et 6d y passent. `GET_PIXEL` relit le plan, et le banc vérifie aussi que rien n'a été écrit dans le plan hors de l'aire.
- **`COPY_BITS` du plan du port à lui-même** : un rectangle source dans l'aire (en mémoire, il déborde aussi du plan), une destination de même taille, de taille quelconque (mise à l'échelle) ou retournée. Une fois sur deux, elle est un petit déplacement de la source, qu'elle recouvre. Huit modes ; une fois sur trois, une région de masque tirée au hasard.
- **`COPY_BITS` d'un plan source au plan du port** : un plan tiré au hasard à chaque opération ; la source déborde souvent de son plan, à cheval sur son bord gauche une fois sur deux.
- **`COPY_BITS` du plan du port à un plan destination** à part, qui n'est donc pas découpé par la découpe du port. Le banc compare tout ce plan à son modèle.
- **`COPY_MASK`** : une source (le plan du port ou le plan source), un plan de masque aux bornes négatives (`−20 .. 39`, `−30 .. 49`), qui vaut 1 deux fois sur trois, et une destination (le port ou le plan à part).
- **`SCROLL_RECT`** : un rectangle autour de la zone (parfois toute la zone et plus), un déplacement de −40 à 40 (parfois nul sur un axe ou sur les deux), une région de mise à jour une fois sur trois nulle. Le banc compare les pixels, puis la région rendue à son modèle.

**Le modèle**, pixel par pixel : la règle de 6e.2 sur les valeurs d'avant le transfert, et celle de 6e.3 pour le défilement. Le plan destination à part est placé aux coordonnées de l'aire, si bien que les régions de masque du banc lui servent aussi.

**Les résultats.**

| | Lot 6e |
|---|---|
| Graines | 12 sur 12, dont 4 dans un plan en mémoire |
| Opérations | 7 200, de 23 sortes (environ 310 de chaque) |
| Pixels relus | 43 millions |

Le banc des régions du lot 6b passe toujours (20 graines de 2 000 opérations).

**Le banc du lot 6e sur le système du lot 6d** échoue dans les quatre premières graines, dès les premières opérations : la zone n'est pas blanche après `ERASE_RECT` dans le plan en mémoire (graine 3), `CONSTRAINT_ERROR` dans un `COPY_BITS` vers le plan à part (graine 1, opération 4) et dans un `COPY_BITS` avec une région de masque (graine 2, opération 2), un pixel faux dans le plan à part (graine 4, opération 7).

**La sensibilité.** Le code a été faussé d'une façon à la fois, et le banc rejoué sur quatre graines de 250 opérations (dont une en mémoire) :

| | Mutation | Vue par le banc |
|---|---|---|
| M1 | pilote : l'avance retirée en `SRC_OR` masqué | oui (graine 4, opération 89 : `COPY_BITS` d'un plan source en `SRC_OR`) |
| M2 | `APPLIQUE` : `SRC_BIC` devient `D or not S` | oui, 3 graines sur 4 (en mémoire et dans le plan à part) |
| M3 | mise à l'échelle : rapport inversé | oui, 4 sur 4 (dès l'opération 6) |
| M4 | pas de `CADRE_DE_TRACE` pour le plan du port | oui, 4 sur 4 |
| M5 | pas de `RESTREINDRE` (visibilité et découpe quelconques) | oui, 4 sur 4 |
| M6 | région de masque réduite à son rectangle | oui, 4 sur 4 |
| M7 | toujours `WRITE_LINES` : les pixels sans source sont écrits | oui, 3 sur 4 |
| M8 | le masque de `COPY_MASK` ignoré | oui, 4 sur 4 |
| M9 | `SCROLL_RECT` n'efface pas | oui, 4 sur 4 |
| M10 | `SCROLL_RECT` rend les pixels déplacés au lieu des pixels effacés | oui, 4 sur 4 |
| M11 | motif décalé d'une ligne dans un plan en mémoire | oui, dans la graine en mémoire (graine 3, opération 48) |
| M12 | source non bornée par son plan | oui, 4 sur 4 |
| M13 | défilement dans le sens opposé | oui, 4 sur 4 |
| M14 | destination non bornée par son plan | oui, 4 sur 4 |
| M15 | source relue en place à chaque ligne (pas de copie) | d'abord non ; puis dans une graine en mémoire sur deux (voir ci-dessous) |
| M16 | `REMPLIR_RGN` écrit toujours à l'écran | oui, dans la graine en mémoire (graine 3, opération 22) |

Une mutation a d'abord échappé au banc : la source relue en place à chaque ligne (M15). Elle ne se voit qu'en mémoire, quand la destination recouvre la source plus bas dans le plan. Depuis, pour `COPY_BITS` du plan du port à lui-même, le banc tire une fois sur deux un petit déplacement qui recouvre la source. Sur six graines, la mutation est alors vue dans l'une des deux graines en mémoire (graine 6, opération 217).

**La couverture** (gcov, les 12 graines de 600 opérations) : toutes les lignes d'`APPLIQUE`, `REMPLIR_RECT`, `REMPLIR_RGN`, `TRANSFERER`, `STD_BITS`, `DEFILER`, `SCROLL_RECT` et `COPY_MASK` sont exécutées. Dans `SERV_WRITE_MASKED_LINES`, les huit modes le sont ; seul le passage à la ligne suivante ne l'est pas, car le moteur écrit une ligne par appel. Les vues de la zone de la planche montrent des taches de bruit : ce sont des copies du plan source tiré au hasard.

## 6e.7 Régression

`tout.sh` sur le système du lot 6e :
- les 40 scénarios : 37 restent vivants, et `arret`, `barres` et `refus` finissent sur le code 0, comme attendu ;
- les persistances 2 à 7 : deux sessions chacune, code 0 ;
- le banc du catalogue : 63 puis 11 contrôles réussis, aucun échec.

Les consoles ne montrent que les exceptions voulues de Bonjour (`application`, `multiprogramme`), une de chaque.

Les 347 captures des scénarios ont été comparées pixel à pixel à celles du lot 6d. 50 diffèrent :
- 40 par l'heure de l'Horloge, les dates des fenêtres d'information et le clignotement du point d'insertion ;
- 7 dans `barres` : la flèche haute de la barre de défilement de la fenêtre du disque, qui est derrière la fenêtre de Bonjour, débordait de 4 lignes sur la barre de titre de Bonjour. Elle est maintenant découpée ;
- 3 dans `refus` : sous l'alerte « Bonjour va se terminer », la ligne de texte de Bonjour qui touche le haut de l'alerte écrasait son cadre, et le bord gauche de l'alerte avait un trait parasite. Ils ont disparu.

Les deux cas ont la même cause, un défaut de l'ancien `COPY_BITS` d'une mémoire vers l'écran. La flèche est une image copiée par `COPY_BITS`, comme chaque lettre du texte (`STD_TEXT`). Quand la visibilité réduisait le rectangle à un rectangle plus petit, l'écriture gardait les dimensions d'avant : la copie passait sur la fenêtre de devant.

Au premier essai du lot, `barres` et `liste` levaient `CONSTRAINT_ERROR` dans le moteur. Quand la visibilité ou la découpe n'est pas un rectangle, la destination découpée peut quand même en être un ; or le parcours par bandes ne lit pas une région rectangulaire, qui n'a pas de données. Le moteur reprend maintenant ce cas comme un rectangle (`RECTANGULAIRE( X )`).

La démonstration `demo6e` (dans les outils, hors dépôt) dessine la planche. Un visage est dessiné par le port dans un plan en mémoire (ovale au motif, cadre d'ovale à la plume de 2, arc), et un disque dans un plan de masque. Le visage est copié à l'écran à 1:1, ×2, ×3, étiré, écrasé, et une partie agrandie. Il est copié dans les huit modes sur un fond rayé, puis par le disque (`COPY_MASK`) et par une croix (région de masque). La planche montre aussi une grille défilée de (25, 18) avec sa région à mettre à jour, et une bande défilée à gauche puis vers le bas.

## Restes, pour les lots suivants

- **6f** : le texte, le curseur, les ports ; `MOVE_PORT_TO` change le `PORT_RECT` au lieu du cadre du plan.
- `ROW_BYTES` n'est pas lu : un plan en mémoire doit être un `BITS_PLANE` tassé aux bornes de son cadre. Un plan du Macintosh, aux lignes complétées à un nombre pair d'octets, n'est pas lu tel quel.
- Le moteur calcule chaque pixel (report, lecture, mode). Une copie sans mise à l'échelle vers l'écran pourrait écrire directement depuis la copie de la source, si la vitesse le demande.
- `WRITE_MASKED_PAT_LINES` et `TRANSFER_LINES` n'ont plus d'appelant dans le pilote.
- `EQUAL_RECT`, `SET_RAND_SEED` et `GET_RAND_SEED` manquent toujours dans l'interface (une seule modification de la table de `DRAW`, avec des applications reconstruites).

## Points à valider

1. **La découpe de `COPY_BITS` vers le plan du port** suit celle de tout tracé, `PORT_RECT` compris. Inside Macintosh ne parle que de la visibilité, de la découpe et du cadre du plan. La différence ne se voit que si la visibilité déborde du `PORT_RECT`.
2. **La mise à l'échelle** prend le pixel source au report par défaut, sans mélange : une réduction saute des pixels.
3. **`COPY_MASK` met à l'échelle**, comme `COPY_BITS`. Le commentaire de `kalinda.ads` dit « sans dilatation » : il serait à revoir au prochain changement de l'interface, à moins de revenir à une copie sans mise à l'échelle.
4. **Le motif dans un plan en mémoire** est calé sur le coin du plan, comme à l'écran.
