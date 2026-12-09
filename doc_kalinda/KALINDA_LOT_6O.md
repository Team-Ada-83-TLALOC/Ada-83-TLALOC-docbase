# KALINDA — Lot 6o : revue de `CONTROLS`

Base : ton commit `3980ae5` (« revue de WINDOWS faite », identique au lot 6n). Patch : `KALINDA_LOT_6O.patch` (`git diff -M --binary 3980ae5 lot6o`), 11 fichiers (+2881 / −961 lignes).

Le lot tient en quatre documents :
- celui-ci : ce que la revue a trouvé, les règles qui en sortent, l'interface, et les blocs hors de `CONTROLS` ;
- `KALINDA_LOT_6O_MODULE_1.md` et `_2.md` : la partie récrite de `kalinda-controls-impl.adb`, entière ;
- `KALINDA_LOT_6O_BANC.md` : le banc, le scénario, les mutations, l'avant et l'après, la régression, les points à valider.

Dans `kalinda-controls-impl.adb`, les déclarations, la table des 27 entrées, les dessins des flèches, les neuf appels de la définition (`CALL_INIT` à `CALL_ACTION`) et l'élaboration ne changent pas. **Tout le reste est récrit** (du type `THUMBCONSTRAINTS` à `NEXT_OF`) : presque chaque routine gardait un renommage de la fiche du contrôle à travers une allocation (6o.1, défaut 5), et la corriger revenait à la récrire. Les profils ne changent pas.

Le patch s'applique **depuis la racine du dépôt** : `git apply KALINDA_LOT_6O.patch`. Il réunit les deux commits de la branche `lot6o` : le banc (qui se construit aussi sur le lot 6n, pour montrer l'avant), puis le lot. `kalinda-controls-impl.adb` et `finder_code.adb` sont en CRLF ; `kalinda.ads` et `kalinda-dialogs-impl.adb` en LF.

**Les applications n'ont pas à être reconstruites** : dans `kalinda.ads`, des commentaires changent et une constante s'ajoute (`NO_CONTROL`) ; une application ne se reconstruit que pour s'en servir. Le Bureau fait partie du système.

Tes validations sont notées : les quatre points du lot 6e et les deux du lot 6i (6i.5). `COPY_MASK` reste donc comme il est, et son commentaire dans `kalinda.ads` (« sans dilatation ») est corrigé dans ce lot, comme annoncé au lot 6i.

## Méthode

Celle des lots précédents. Lecture de `CONTROLS` (`kalinda-controls-impl.adb`), de sa définition standard et de tous les appelants (le Bureau, `DIALOGS`, `STANDARD_FILE`, `WINDOWS`, Bonjour). Puis un banc (`scripts/essai_controles.sh`) qui tient la place du Bureau, en sept scènes : la liste et la mémoire ; le tracé (port, découpe, stylo, police, cases et ronds) ; les valeurs, la place et la taille ; `TEST_CONTROL`, `FIND_CONTROL` et `TRACK_CONTROL` sans la souris ; le suivi à la souris, où le script agit sur l'écran par `xdotool` ; la zone serrée, où la fiche du contrôle est déplacée pendant chaque opération ; puis des opérations au hasard contre un modèle. Après chaque opération, le banc relit l'écran et le compare à un tracé complet, et à ce que dit le modèle.

Joué sur le lot 6n, le banc échoue dans **les sept scènes** (168 échecs pour une graine). Puis la correction, les mutations (66, dont 63 vues), les bancs voisins et la régression complète.

Tes décisions sont appliquées : un contrôle inactif rend `INACTIVE` à `TEST_CONTROL` et à `FIND_CONTROL`, et `NOTHING` à `TRACK_CONTROL` ; `DISPOSE_CONTROL` remet son argument à nul ; le dessin des cases et des ronds est corrigé ; `GET_NEW_CONTROL` n'est pas fait et rend un contrôle nul.

## 6o.1 Ce que la revue a trouvé

S : la scène du banc qui le montre (`KALINDA_LOT_6O_BANC.md`) ; X : le scénario `controles`.

| | Défaut | Avant | Depuis le lot 6o |
|---|---|---|---|
| 1 | **`DISPOSE_CONTROL` retirait un autre contrôle de la liste, et ne rendait rien** | le test de la recherche était inversé (`exit when … /= THE_CONTROL`) : détruire le premier contrôle de la liste en retirait le deuxième ; détruire un autre en retirait le premier ; détruire le dernier ne retirait rien. Ni la fiche ni le titre n'étaient rendus, et l'argument gardait sa valeur (S1) | le contrôle est caché, retiré de la liste de sa fenêtre et rendu (ce que sa définition a à rendre, le titre, la fiche) ; l'argument revient à nul (décision) |
| 2 | **`KILL_CONTROLS` laissait un contrôle dans la liste** | suite du défaut 1 : le dernier restait, sans être rendu ; `CLOSE_WINDOW` remettait ensuite la liste à nul. La mémoire : vingt fois trois contrôles créés et détruits, 14688 octets perdus ; vingt fois trois contrôles créés puis `KILL_CONTROLS`, 14048 octets perdus ; dix fenêtres détruites avec trois contrôles, 7552 octets perdus (S1) | tous les contrôles sont rendus, depuis la tête de la liste |
| 3 | **Un titre vide levait `CONSTRAINT_ERROR`** | `NEW_STRING( "" )` rend une poignée nulle : `GET_C_TITLE`, et le tracé d'un bouton, d'une case ou d'un rond sans titre, la déréférençaient (S1, S2, S7). Les barres du Bureau ont un titre vide, mais une barre ne trace pas son titre | un titre vide est un titre de longueur nulle |
| 4 | **`SET_C_TITLE` d'une tranche de chaîne** | `SET_STRING` écrit `T( A .. B )` avec les bornes de la chaîne reçue : une tranche qui ne part pas de 1 (`X( 3 .. 4 )`) sortait de la table du titre (S2) | la chaîne est ramenée à des bornes qui partent de 1 avant `SET_STRING` (le défaut reste dans `TOOL_UTILS`, pour sa revue) |
| 5 | **Une allocation pouvait déplacer la fiche sous un renommage** | la règle « blocs relogeables » du lot 6n. `HIDE_CONTROL` renommait la fiche, allouait une région, puis écrivait `VISIBLE` à l'ancienne place : le contrôle restait visible. `MOVE_CONTROL` et `SIZE_CONTROL` écrivaient le cadre à l'ancienne place. `NEW_CONTROL` allouait le titre pendant qu'il remplissait la fiche, puis la région du curseur sous un renommage. `SET_C_TITLE` passait le champ du titre en `in out` à `SET_STRING`, qui alloue. Le tracé lisait la fiche renommée après `GET_CLIP` et `NEW_RGN` (S6, S7) | aucune routine ne garde un renommage de la fiche à travers un appel : ce qui est lu l'est dans une copie, ce qui est écrit l'est par `C.all.all.O` après les allocations |
| 6 | **Le tracé prenait la découpe du port courant et la rendait au port de la fenêtre** | `GET_CLIP` était appelé avant `SET_PORT` : quand le port courant n'était pas celui de la fenêtre du contrôle, la découpe de la fenêtre devenait celle de l'autre port (S2) | la découpe est lue et rendue dans le port de la fenêtre |
| 7 | **Un bouton ignorait la découpe du port** | le tracé posait `CLIP_RECT( cadre )` : un bouton, une case ou un rond hors de la découpe étaient tracés quand même (S2) | le tracé est découpé par le cadre du contrôle **et** par la découpe du port, pour les quatre variantes |
| 8 | **Le tracé se faisait avec le stylo du port, et le déplaçait** | une barre était tracée avec la taille, le motif et le mode du stylo que l'application avait laissés ; le titre d'un bouton déplaçait le stylo (`MOVE_TO`) sans le remettre (S1 à S7) | stylo ordinaire pendant le tracé (`PEN_NORMAL`) ; le stylo du port est rendu, sa place comprise |
| 9 | **Le titre était mesuré dans une police et tracé dans une autre** | la largeur était mesurée dans la police du port, puis le titre tracé dans celle du système : mal centré dès que le port avait une autre police. La police du système restait ensuite au port, avec le style et la taille de l'application (S2) | le titre est mesuré et tracé en police du système, style ordinaire ; la police, la taille, le style et le mode du port sont rendus |
| 10 | **Le dessin des cases et des ronds** | le titre partait à 32 pixels du bord (décalé deux fois) ; la croix dépassait le cadre d'un pixel en bas à droite ; la marque d'une case ou d'un rond inactif n'était pas tracée ; l'épaississement d'un rond marqué était tracé dans le point (S1, S2) | titre à 16 pixels ; croix dans le cadre ; marque gardée et grisée ; cercle épaissi autour du point (décision) |
| 11 | **`SET_C_TITLE` ne retraçait pas le contrôle** | le nouveau titre n'apparaissait qu'au tracé suivant (S2) | le contrôle est retracé (Inside Macintosh I-321) |
| 12 | **`HILITE_CONTROL` retraçait toujours, et laissait une flèche allumée** | le contrôle était retracé même quand l'état ne changeait pas ; quand l'exergue passait d'une flèche à une page (`UP_ARROW` puis `PAGE_UP`), rien n'était tracé et la flèche restait allumée à l'écran (S2, S7) | rien si l'état ne change pas (Inside Macintosh I-322) ; sinon l'ancienne partie est retracée éteinte, puis la nouvelle allumée ; le contrôle entier quand il devient inactif ou cesse de l'être |
| 13 | **`TRACK_CONTROL` d'un contrôle inactif rendait `INACTIVE`** | et `DIALOG_SELECT` prenait tout retour autre que `NOTHING` pour un clic (S4, S5) | `NOTHING`, sans rien suivre (décision) ; un contrôle caché ou nul aussi |
| 14 | **Un bouton enfoncé puis relâché dehors fermait le dialogue** | `DIALOG_SELECT` déclarait l'élément touché avec un numéro nul, que `MODAL_DIALOG` rendait à l'application : dans le dialogue d'ouverture de Bonjour, enfoncer Annuler puis relâcher à côté arrêtait Bonjour sur `CONSTRAINT_ERROR` (X) | un élément dont le contrôle n'a rendu aucune partie n'est pas touché (une ligne de `DIALOGS`) |
| 15 | **`TRACK_CONTROL` perdait le port après une action** | une action qui change le port courant sans le remettre faussait le suivi : le pointeur était converti dans le mauvais port, et la partie semblait quittée (S5) | le port de la fenêtre du contrôle est repris après chaque appel de l'action ; le port courant d'avant l'appel est rendu à la fin |
| 16 | **`FIND_CONTROL` fouillait une fenêtre cachée** | et levait `CONSTRAINT_ERROR` pour `NO_WINDOW` (S4) | rien dans une fenêtre cachée (Inside Macintosh I-323) ou nulle |
| 17 | **`GET_NEW_CONTROL` rendait une ressource comme un contrôle** | la poignée d'une ressource `'CNTL'` convertie telle quelle (S1) | pas fait : un contrôle nul (décision, comme `GET_NEW_WINDOW`) |
| 18 | **`DRAG_CONTROL` tirait dans le port courant** | le point de départ et les cadres sont en coordonnées de la fenêtre du contrôle | dans le port de cette fenêtre ; le port courant est rendu |
| 19 | **Le Bureau ne retraçait ses barres que par accident** | la mise à jour d'une fenêtre dossier efface tout son port ; pour la fenêtre de devant seulement, elle appelle ensuite `ACTIVATE_SCROLLERS`, dont les `HILITE_CONTROL` retraçaient les barres parce qu'ils retraçaient toujours (défaut 12). Une fenêtre qui n'était pas devant perdait donc ses barres à sa première mise à jour (scénarios `ouverts` et `dossiers`, 6o.7) | la mise à jour appelle `DRAW_CONTROLS`, comme sur le Macintosh, pour toute fenêtre dossier |
| 20 | Un contrôle nul | la plupart des routines levaient `CONSTRAINT_ERROR` (S1, S4) | ne font rien, ou rendent 0, `NOTHING`, nul (6o.8, point 1) |

**Les blocs relogeables** (défaut 5). Le banc le montre par sa scène 6 : avant chaque opération, il ne laisse de libre dans la zone que deux blocs d'un en-tête, l'un sous la fiche du contrôle, l'autre au-dessus. La première allocation de l'opération compacte donc la zone et **déplace la fiche de 32 octets** ; le reste de la place est rendu ensuite par la procédure de gain de place du banc. Sur le lot 6n : la première opération de la scène échoue : `HIDE_CONTROL F1.C1 (LA FICHE DEPLACEE PAR L'OPERATION) : LA CASE F1.C1 N'A PAS DE CONTROLE VISIBLE ET N'EST PAS BLANCHE`.

**La région du curseur** d'une barre (le champ `DATA`) n'existe plus : elle n'était qu'une copie du rectangle que `RECT_CURSEUR` calcule. La définition standard n'alloue donc plus rien à la création d'une barre, et n'a rien à rendre à sa destruction. Le champ `DATA` reste dans la fiche, à nul.

Ce qui est juste et ne change pas : la liste par fenêtre, le dernier créé en tête ; les neuf messages de la définition et leur table de décalages ; la géométrie de la barre (course, place du curseur, valeur d'une place) ; le test d'une barre ; les limites du tirage du curseur ; `SET_CTL_VALUE`, `SET_CTL_MIN` et `SET_CTL_MAX` (bornes et valeur ramenée) ; l'action de `TRACK_CONTROL` à trente appels par seconde ; les dessins des flèches.

## 6o.2 Les règles depuis le lot 6o

**La fiche.** Aucun `renames` de la fiche à travers un appel. Une routine qui trace prend une copie de la fiche (`K : constant CONTROL_REC := C.all.all.O`) et ne lit plus qu'elle ; une routine qui écrit le fait par `C.all.all.O.CHAMP := …`, après les appels qui allouent. Une poignée rangée dans la fiche (le titre) passe par une variable locale.

**Le tracé** (`STD_DRAW_PROC`) se fait dans le port de la fenêtre du contrôle, quel que soit le port courant ; avec un stylo ordinaire ; dans l'intersection du cadre du contrôle et de la découpe du port. Le port courant, le stylo, la police et la découpe sont ceux d'avant en sortant. Un contrôle caché n'est jamais tracé (`CALL_DRAW`).

**Les parties.** `HILITE` vaut `NOTHING` (actif, sans exergue), `INACTIVE` (grisé), ou la partie en exergue : `BUTTON_OR_BOX` pour un bouton, une case ou un rond ; `UP_ARROW` ou `DOWN_ARROW` pour une barre (les pages et le curseur ne s'allument pas). Le message de tracé reçoit la partie à tracer : une flèche, `THUMB` (la glissière et son curseur), ou tout le contrôle.

**Un contrôle inactif** rend `INACTIVE` à `TEST_CONTROL` et à `FIND_CONTROL` (le Bureau et `STANDARD_FILE` savent ainsi qu'un clic est tombé sur une barre grisée, pas dans le contenu), et `NOTHING` à `TRACK_CONTROL`. **Un contrôle caché** rend `NOTHING` aux trois.

**La mise à jour d'une fenêtre** doit appeler `DRAW_CONTROLS` : `HILITE_CONTROL`, `SET_CTL_VALUE`, `SET_CTL_MIN`, `SET_CTL_MAX` et `SHOW_CONTROL` ne tracent que si quelque chose change.

**Détruire** : `DISPOSE_CONTROL` efface le contrôle, demande la mise à jour de sa place, le retire de la liste, rend tout et remet l'argument à `NO_CONTROL`.

## 6o.3 L'interface

| Routine | | |
|---|---|---|
| `NO_CONTROL` | | constante nouvelle : le contrôle nul |
| `NEW_CONTROL` | 0 | `NO_WINDOW` : rend `NO_CONTROL` |
| `GET_NEW_CONTROL` | 1 | pas fait : `NO_CONTROL` |
| `DISPOSE_CONTROL` | 2 | rend tout ; l'argument revient à `NO_CONTROL` |
| `KILL_CONTROLS` | 3 | tous les contrôles |
| `SET_C_TITLE` | 4 | retrace le contrôle |
| `GET_C_TITLE` | 5 | `LEN` et les `LEN` premiers caractères de `S` ; un titre vide : `LEN` = 0 |
| `HILITE_CONTROL` | 9 | rien si l'état ne change pas |
| `FIND_CONTROL` | 10 | rien dans une fenêtre cachée ou nulle |
| `TRACK_CONTROL` | 11 | `NOTHING` pour un contrôle inactif, caché ou nul ; le port rendu |
| `TEST_CONTROL` | 12 | `NOTHING` pour un contrôle caché ou nul |
| `DRAG_CONTROL` | 14 | dans le port de la fenêtre du contrôle |
| les autres | | un contrôle nul : rien, ou 0, `NULL_ADDRESS`, nul |

Les profils ne changent pas. Le commentaire de l'action de `TRACK_CONTROL` donnait deux profils faux ; le vrai est `procedure MON_ACTION ( THE_CONTROL :CONTROL; PART :CONTROL_PART )`, de niveau bibliothèque.

## 6o.4 Les blocs

### `src/impl_sys/kalinda-controls-impl.adb`

La partie récrite est donnée entière dans `KALINDA_LOT_6O_MODULE_1.md` (le type `THUMBCONSTRAINTS`, la géométrie de la barre, la définition standard) et `KALINDA_LOT_6O_MODULE_2.md` (les routines de l'interface). Elle remplace, dans le fichier de ton commit `3980ae5` :
- les lignes 243 à 299 (du type `THUMBCONSTRAINTS` aux deux lignes vides qui suivent `RECT_CURSEUR`), par le premier morceau du premier document ;
- les lignes 385 à 1358 (de l'en-tête de `STD_INIT_PROC` aux lignes vides qui précèdent le `begin` de l'élaboration), par le second morceau du premier document puis le second document.

Entre les deux, les lignes 300 à 384 (les appels `CALL_INIT` à `CALL_ACTION`) restent telles quelles, comme les lignes 1 à 242 et l'élaboration (lignes 1359 à 1382).

### `src/impl_sys/kalinda-dialogs-impl.adb`

Un indicateur local dans `DIALOG_SELECT` (un paramètre `out` ne se relit pas en Ada 83) :

`src/impl_sys/kalinda-dialogs-impl.adb`, ligne 585 de ton commit. **Ancre :** `IT : ITEM_ID;`

Bloc à remplacer :
```ada
        IT          : ITEM_ID;
```
Bloc à insérer :
```ada
        IT          : ITEM_ID;
        RIEN        : BOOLEAN           := FALSE;            --| LOT 6O : LE CONTROLE N'A RENDU AUCUNE PARTIE
```


`src/impl_sys/kalinda-dialogs-impl.adb`, ligne 625 de ton commit. **Ancre :** `ITEM_HIT := 0;`

Bloc à remplacer :
```ada
                  ITEM_HIT := 0;                             --| PAS D'ID D'ITEM
```
Bloc à insérer :
```ada
                  ITEM_HIT := 0;                             --| PAS D'ID D'ITEM
                  RIEN := TRUE;
```


`src/impl_sys/kalinda-dialogs-impl.adb`, lignes 633–635 de ton commit. **Ancre :** `if T( IT ).ENABLED then`

Bloc à remplacer :
```ada
          if T( IT ).ENABLED then                            --| SI L'ELEMENT RAPPORTE CE QUI LUI ARRIVE
            HIT := TRUE;                                     --| RENDRE L'INDICATEUR DE VALIDITE DU ITEM_HIT
          end if;
```
Bloc à insérer :
```ada
          if T( IT ).ENABLED and not RIEN then               --| SI L'ELEMENT RAPPORTE CE QUI LUI ARRIVE
            HIT := TRUE;                                     --| (LOT 6O : PAS QUAND SON CONTROLE N'A RIEN
          end if;                                            --| RENDU : BOUTON INACTIF, RELACHE DEHORS)
```


### `src/finder/finder_code.adb`

La mise à jour d'une fenêtre dossier (`UPDATE_FOLDER_WINDOW`) retrace ses barres :

`src/finder/finder_code.adb`, ligne 1642 de ton commit. **Ancre :** `DRAW_GROW_ICON( F );`

Bloc à remplacer :
```ada
          DRAW_GROW_ICON( F );                               --| DESSINER L ICONE D AGRANDISSEMENT
```
Bloc à insérer :
```ada
          DRAW_GROW_ICON( F );                               --| DESSINER L ICONE D AGRANDISSEMENT
          CONTROLS.DRAW_CONTROLS( F );                       --| LOT 6O : ET LES BARRES DE DEFILEMENT (ELLES
                                                             --| N'ETAIENT RETRACEES QUE PAR HILITE_CONTROL,
                                                             --| DANS ACTIVATE_SCROLLERS)
```


### `src/api/kalinda.ads`

Le commentaire de `COPY_MASK` (point du lot 6e validé) :

`src/api/kalinda.ads`, ligne 502 de ton commit. **Ancre :** `SRC_RECT, MSK_RECT, DST_RECT :RECT );`

Bloc à remplacer :
```ada
                                          SRC_RECT, MSK_RECT, DST_RECT :RECT );  --| COPIE DE BITS CONDITIONNE PAR BITS MASQUE , SANS DILATATION NI TEST DE RECOUVREMENT
```
Bloc à insérer :
```ada
                                          SRC_RECT, MSK_RECT, DST_RECT :RECT );  --| LA SOURCE, LA OU LE MASQUE VAUT 1 ; MISE A L'ECHELLE ET DECOUPE DE COPY_BITS
```


Le paquetage `CONTROLS` : la constante `NO_CONTROL` et les commentaires.

`src/api/kalinda.ads`, ligne 993 de ton commit. **Ancre :** `type CONTROL is private;`

Bloc à remplacer :
```ada
  type CONTROL                          is private;
```
Bloc à insérer :
```ada
  type CONTROL                          is private;
  NO_CONTROL                            : constant CONTROL;  --| LOT 6O : LE CONTROLE NUL (CE QUE RENDENT
                                                             --| DISPOSE_CONTROL ET FIND_CONTROL)
```


`src/api/kalinda.ads`, lignes 1013–1033 de ton commit. **Ancre :** `REF_CON :MEMORY.HDL := null ) return CONTROL;`

Bloc à remplacer :
```ada
                                          REF_CON :MEMORY.HDL := null )                             return CONTROL;
  function  GET_NEW_CONTROL             ( CONTROL_ID :SHORT; THE_WINDOW :WINDOW )                   return CONTROL;
  procedure DISPOSE_CONTROL             ( THE_CONTROL :in out CONTROL );
  procedure KILL_CONTROLS               ( OF_WINDOW :WINDOW );

                    --  CONTROL DISPLAY

  procedure SET_C_TITLE                 ( THE_CONTROL :CONTROL; TITLE :STRING );
  procedure GET_C_TITLE                 ( THE_CONTROL :CONTROL; TITLE :in out STR255 );
  procedure HIDE_CONTROL                ( THE_CONTROL :CONTROL );
  procedure SHOW_CONTROL                ( THE_CONTROL :CONTROL );
  procedure DRAW_CONTROLS               ( OF_WINDOW :WINDOW );
  procedure HILITE_CONTROL              ( THE_CONTROL :CONTROL; PART :CONTROL_PART:= WHOLE );

                    --  MOUSE LOCATION

  procedure FIND_CONTROL                ( LOCAL_POINT :POINT; THE_WINDOW :WINDOW;
                                          WHICH_CONTROL :out CONTROL; PART :out CONTROL_PART );
  function  TRACK_CONTROL               ( THE_CONTROL :CONTROL; START_PT :POINT;
                                          ACTION_PROC :ADDRESS:= NULL_ADDRESS )                     return CONTROL_PART;
  function  TEST_CONTROL                ( THE_CONTROL :CONTROL; LOCAL_POINT :POINT)                 return CONTROL_PART;
```
Bloc à insérer :
```ada
                                          REF_CON :MEMORY.HDL := null )                             return CONTROL;  --| EN TETE DE LA LISTE DE LA FENETRE, TRACE SI
                                                             --| VISIBLE ; NO_WINDOW : NO_CONTROL
  function  GET_NEW_CONTROL             ( CONTROL_ID :SHORT; THE_WINDOW :WINDOW )                   return CONTROL;  --| PAS FAIT (PAS DE RESSOURCE 'CNTL') : NO_CONTROL
  procedure DISPOSE_CONTROL             ( THE_CONTROL :in out CONTROL );  --| LOT 6O : CACHE, RETIRE DE LA LISTE ET RENDU ;
                                                             --| L'ARGUMENT REVIENT A NO_CONTROL
  procedure KILL_CONTROLS               ( OF_WINDOW :WINDOW );  --| TOUS LES CONTROLES DE LA FENETRE

                    --  CONTROL DISPLAY

  procedure SET_C_TITLE                 ( THE_CONTROL :CONTROL; TITLE :STRING );  --| LOT 6O : LE CONTROLE EST RETRACE
  procedure GET_C_TITLE                 ( THE_CONTROL :CONTROL; TITLE :in out STR255 );  --| LEN ET LES LEN PREMIERS CARACTERES DE S
  procedure HIDE_CONTROL                ( THE_CONTROL :CONTROL );  --| EFFACE, ET SA PLACE A METTRE A JOUR
  procedure SHOW_CONTROL                ( THE_CONTROL :CONTROL );
  procedure DRAW_CONTROLS               ( OF_WINDOW :WINDOW );  --| LES CONTROLES VISIBLES ; LE PREMIER CREE DEVANT
  procedure HILITE_CONTROL              ( THE_CONTROL :CONTROL; PART :CONTROL_PART:= WHOLE );  --| NOTHING : ACTIF, SANS EXERGUE ; INACTIVE :
                                                             --| GRISE ; SINON LA PARTIE EN EXERGUE
                                                             --| (BUTTON_OR_BOX, UP_ARROW, DOWN_ARROW).
                                                             --| LOT 6O : RIEN SI L'ETAT NE CHANGE PAS

                    --  MOUSE LOCATION

  procedure FIND_CONTROL                ( LOCAL_POINT :POINT; THE_WINDOW :WINDOW;  --| LE CONTROLE VISIBLE QUI CONTIENT LE POINT ET
                                          WHICH_CONTROL :out CONTROL; PART :out CONTROL_PART );  --| SA PARTIE, INACTIVE S'IL EST INACTIF ; SINON
                                                             --| NO_CONTROL ET NOTHING (FENETRE CACHEE AUSSI)
  function  TRACK_CONTROL               ( THE_CONTROL :CONTROL; START_PT :POINT;  --| LA PARTIE OU LE BOUTON DE LA SOURIS EST
                                          ACTION_PROC :ADDRESS:= NULL_ADDRESS )                     return CONTROL_PART;
                                                             --| RELACHE, SI C'EST CELLE DE START_PT ; SINON
                                                             --| NOTHING. LOT 6O : NOTHING AUSSI POUR UN
                                                             --| CONTROLE INACTIF OU CACHE
  function  TEST_CONTROL                ( THE_CONTROL :CONTROL; LOCAL_POINT :POINT)                 return CONTROL_PART;
                                                             --| COMME FIND_CONTROL, POUR UN SEUL CONTROLE
```


`src/api/kalinda.ads`, lignes 1065–1070 de ton commit. **Ancre :** `-- PROCEDURE MY_ACTION;`

Bloc à remplacer :
```ada
  -- PROCEDURE MY_ACTION;
  -- PROCEDURE MY_ACTION      ( THE_CONTROL :CONTROL; PART_CODE :SHORT );

  -- CONTROL DEFINITION FUNCTION

  -- FUNCTION  MY_CONTROL     ( VAR_CODE :SHORT; THE_CONTROL :CONTROL;PART_CODE :SHORT ) RETURN LONG;
```
Bloc à insérer :
```ada
  -- PROCEDURE MY_ACTION      ( THE_CONTROL :CONTROL; PART :CONTROL_PART );                                             --| LOT 6O : LE PROFIL QUE TRACK_CONTROL APPELLE,
                                                             --| A 30 HZ TANT QUE LE BOUTON EST ENFONCE SUR LA
                                                             --| PARTIE (PAS POUR LE CURSEUR). APPELEE PAR SON
                                                             --| ADRESSE : DE NIVEAU BIBLIOTHEQUE
```


`src/api/kalinda.ads`, ligne 1099 de ton commit. **Ancre :** `type CONTROL is new CTRLS.HDL;`

Bloc à remplacer :
```ada
  type CONTROL                          is new CTRLS.HDL;
```
Bloc à insérer :
```ada
  type CONTROL                          is new CTRLS.HDL;
  NO_CONTROL                            : constant CONTROL  := null;
```


### Le banc et le scénario

Dans le patch (premier commit) : `src/essais/banc_controles.adb`, `banc_controles.ads`, `essai_controles.adb`, `scripts/essai_controles.sh`, le scénario `controles` de `scripts/essai_x11.sh`, la ligne `/essai_controles_x86_64_X11` du `.gitignore`. Ils sont décrits dans `KALINDA_LOT_6O_BANC.md`.

### `doc/KALINDA_APPLICATIONS.md`

Un paragraphe « Contrôles » est ajouté à la section 1 (dans le patch) : la mise à jour qui appelle `DRAW_CONTROLS`, les parties, un contrôle inactif, l'action de `TRACK_CONTROL`, `NO_CONTROL`.
