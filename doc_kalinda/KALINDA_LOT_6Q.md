# KALINDA — Lot 6q : revue de `DIALOGS`

Base : ton commit `48c8ae9` (« revue CONTROLS ok », identique au lot 6p). Patch : `KALINDA_LOT_6Q.patch` (`git diff -M --binary 48c8ae9 lot6q`), 17 fichiers (+3356 / −1004 lignes).

`src/impl_sys/kalinda-dialogs-impl.adb` est récrit en entier (il est donné dans `KALINDA_LOT_6Q_MODULE_1.md` à `_3.md`). Le reste est petit : le paquetage `DIALOGS` de `kalinda.ads` (deux champs de plus dans la fiche d'un dialogue, `NO_DIALOG`, le type rendu par `MODAL_DIALOG`, les commentaires), un champ dans les globales d'un programme (et une ligne dans cinq agrégats), Standard File (son invite), le guide des applications. Le banc et sa description sont dans `KALINDA_LOT_6Q_BANC.md`.

Tes quatre décisions sont faites comme tu les as prises :

1. **`PARAM_TEXT`** : les `^0` à `^3` d'un texte fixe sont remplacés **au tracé**, à toutes leurs occurrences ; le texte de l'item garde ses `^0`.
2. **Le clavier du filtre standard** : Tab passe au champ de saisie suivant ; Entrée vaut Retour ; Échap et Commande-point rendent l'item 2 si c'est un bouton actif.
3. **Le contour épais** entoure le bouton par défaut des **alertes** seulement.
4. **La frappe dans un champ de saisie actif** (`ENABLED`) fait revenir `MODAL_DIALOG` à chaque touche, avec le numéro du champ ; un champ inactif est édité sans retour.

## Méthode

Comme aux lots 6n à 6p : lecture du module et de ses appelants, puis un banc qui tient la place du Bureau et un modèle du dialogue à l'essai (`scripts/essai_dialogues.sh`, huit scènes). Après chaque opération il compare le système à son modèle : les items (`GET_D_ITEM`, `GET_I_TEXT`), le champ de saisie courant et son éditeur, et **le contenu de la fenêtre lu à l'écran** contre l'image que le modèle trace dans un plan en mémoire. La scène 5 joue `MODAL_DIALOG` avec la souris et le clavier de `xdotool` ; la scène 6 regarde les alertes pendant qu'elles sont à l'écran, depuis leur filtre.

Joué sur le lot 6p, le banc échoue dans **les huit scènes** (195 échecs pour une graine), et la scène au hasard échoue sur les dix graines entre les opérations 1 et 5. Puis la correction, les mutations (125, dont 125 vues), les bancs voisins, la régression complète (46 scénarios, avec le nouveau scénario `dialogues`) et la comparaison de ses captures avec celles de la base.

## 6q.1 Ce que la revue a trouvé

Chaque ligne a été relue contre l'ancien source ; la colonne de droite dit où le banc la montre sur le lot 6p (S1 à S8 : ses scènes). « Lecture » : le défaut se lit dans le source, mais sur le lot 6p la scène qui l'essaie s'arrête avant (une exception, ou un écart précédent) ; la mutation qui le remet dans le nouveau code est vue.

| | Défaut du lot 6p | Vu |
|---|---|---|
| 1 | **Un dialogue nul, une ressource absente, un item hors de la table** levaient `CONSTRAINT_ERROR` : `DRAW_DIALOG`, `DISPOSE_DIALOG`, `MODAL_DIALOG`, `DIALOG_SELECT`, `GET_D_ITEM`, `SET_D_ITEM`, `HIDE_D_ITEM`… d'un dialogue nul ; `GET_NEW_DIALOG`, `COULD_DIALOG`, `ALERT` d'un numéro sans ressource ; `GET_D_ITEM` et `SET_D_ITEM` d'un numéro hors de la table ; `GET_I_TEXT` d'une poignée nulle. | S1, S6 |
| 2 | **`NEW_DIALOG` renommait le modèle, la fiche et la table du dialogue à travers ses allocations** (`NEW_WINDOW`, `NEW_CONTROL`, `NEW_STRING`, `TE_NEW`) : quand la zone se tasse pendant la création, il lit et écrit dans des blocs qui ne sont plus là. | S7 |
| 3 | **La poignée de texte créée par `TE_NEW` était perdue** à chaque dialogue qui a un texte (`TE_SET_TEXT` la remplace sans la rendre) : 192 octets par alerte. | S6 |
| 4 | **L'éditeur unique changeait de texte à chaque tracé** (un `TE_SET_TEXT` par texte fixe, puis le retour au champ) : `HIDE_D_ITEM` laissait `EDIT_FIELD` sur le champ caché, `SEL_I_TEXT` et `SHOW_D_ITEM` ne posaient pas la boîte du champ dans l'éditeur, et un `SET_I_TEXT` du champ courant laissait à l'éditeur les longueurs de l'ancien texte. | S3 |
| 5 | **`HIDE_D_ITEM` ne cachait pas le contrôle** de l'item (le bouton restait à l'écran et répondait) ; **`SHOW_D_ITEM` validait** la place de l'item au lieu de l'invalider : l'item ne revenait pas à l'écran. | S3 |
| 6 | **`SET_I_TEXT` ne retraçait rien** (Inside Macintosh : le texte est posé et tracé), et passait par `SET_STRING`, qui écrit aux indices de la chaîne reçue et non à partir de 1. | S3 |
| 7 | **`DIALOG_SELECT` ramenait le point du clic au port courant**, quel qu'il soit, et réduisait la découpe de ce port à la boîte de l'item sans la rendre. Avec un autre port courant que celui du dialogue, le clic ne trouvait pas son item : `MODAL_DIALOG` ne répondait plus à la souris. | S4, S5, S8 |
| 8 | **Un clic sur un texte, une icône ou un item utilisateur actif rendait `HIT` avec l'item 0** ; `MODAL_DIALOG`, qui rend un `ITEM_NUM`, levait alors `CONSTRAINT_ERROR`. De même pour un filtre d'application qui rend `GOT` sans item. | S4, S5 |
| 9 | **Un clic sur un autre item fermait le champ de saisie pour de bon** : la frappe était perdue ensuite, et un clic dans ce même champ ne le rouvrait pas. | lecture |
| 10 | **La frappe** : `HIT` n'était jamais rendu (décision 4) ; la touche répétée (`AUTO_KEY`) était ignorée par `MODAL_DIALOG` ; une touche tapée avec Commande était écrite dans le champ ; Tab aussi. | S4, S5 |
| 11 | **Le filtre standard rendait l'item 1 sur Retour sans regarder** si c'est un bouton, ni s'il est actif ; Entrée, Échap et Commande-point n'étaient pas traités. | S5 |
| 12 | **L'activation ou la désactivation d'une autre fenêtre** ouvrait ou fermait le champ du dialogue (`DIALOG_SELECT` ne regardait pas la fenêtre de l'événement). `IS_DIALOG_EVENT` refusait la mise à jour et la désactivation d'un dialogue qui n'est pas devant. | S4, lecture |
| 13 | **`DRAW_DIALOG` supposait que le port courant était celui du dialogue**, et le cadre d'un champ de saisie remplaçait la découpe du port (`CLIP_RECT`) au lieu de la réduire. `UPDATE_DIALOG` ne rendait jamais la découpe. | lecture |
| 14 | **L'icône d'une alerte était tracée une fois**, hors de toute mise à jour : elle disparaissait dès que la fenêtre était retracée. Le stade (`BOLD_ITM`) qui désigne le bouton par défaut était ignoré, et il n'y avait pas de contour (décision 3). Une alerte dont le modèle est invisible le restait, et le port courant d'avant l'alerte n'était pas rendu. | S6 |
| 15 | **`ERROR_SOUND( NULL_ADDRESS )` puis un son : un saut à l'adresse nulle.** La procédure de son, les textes de `PARAM_TEXT`, le stade des alertes et la police étaient communs à tous les programmes : l'adresse de la procédure de son d'un programme fini restait appelée. | lecture |
| 16 | **`SET_DA_FONT` restait sans effet sur les textes** : la police était posée dans le port après la création de l'éditeur, qui avait déjà pris celle d'avant. | lecture |
| 17 | **`DISPOSE_DIALOG` rendait deux fois un texte partagé par deux items**, et ne remettait pas son argument à nul. | lecture |
| 18 | **`PARAM_TEXT` d'un texte de plus de 255 caractères levait `CONSTRAINT_ERROR`** (la longueur était bornée, pas la copie). À l'élaboration, la boucle sur les quatre textes n'initialisait que le deuxième (`DASTRINGS( 1 )` à chaque tour). | S2, lecture |

Trouvé par le banc pendant la correction, dans le nouveau code cette fois : l'éditeur partagé gardait l'heure et le lieu du dernier clic en passant d'un champ à l'autre, si bien qu'un clic dans un champ suivant de près un clic dans un autre était pris pour un double clic. `CHARGE_CHAMP` les oublie.

## 6q.2 Les règles depuis le lot 6q

### Tes décisions, dans le code

- **Au tracé** (`SUBSTITUE`, appelée par `TRACE_ITEM`) : le texte fixe est copié, les `^0` à `^3` y sont remplacés en une passe (le texte d'un paramètre n'est pas relu), et c'est `TEXT_BOX` qui trace. Un `^` suivi d'autre chose reste tel quel. Les champs de saisie ne sont pas concernés.
- **Le clavier** : `STD_FILTER` traite Retour et Entrée (le bouton par défaut, `A_DEF_ITEM`), Échap et Commande-point (l'item 2). Si l'item visé est un bouton visible, actif (`ENABLED`) et non grisé, il s'allume un instant et son numéro est rendu ; sinon la touche est avalée : elle n'est pas écrite dans le champ. Tab est dans `DIALOG_SELECT` (Inside Macintosh) : le champ de saisie visible suivant devient courant, tout sélectionné ; avec un seul champ, il est resélectionné.
- **Le contour** : `ALERT`, `STOP_ALERT`, `NOTE_ALERT` et `CAUTION_ALERT` posent dans la fiche le bouton par défaut du stade, l'icône et le contour ; `TRACE` les retrace à chaque mise à jour. Trois points d'épaisseur, à quatre points du bouton.
- **La frappe** : `DIALOG_SELECT` rend `HIT` avec le numéro du champ si l'item est actif. Aucun dialogue de la « ROM » n'a de champ actif, sauf le nom de Standard File, qui traite son clavier lui-même.

### Les autres règles

- **Rien ne casse** : un dialogue nul, un item hors de la table, une ressource absente ne font rien. `GET_NEW_DIALOG` et `NEW_DIALOG` rendent `NO_DIALOG`, `MODAL_DIALOG` et les alertes rendent 0, `GET_D_ITEM` rend un item utilisateur inactif sans poignée.
- **Les blocs bougent** : aucune routine ne garde un renommage de la fiche ou de la table d'un dialogue à travers une allocation ; elles sont relues par la poignée.
- **Le port et la découpe sont rendus** par toutes les routines, sauf `NEW_DIALOG` qui laisse courant le port du dialogue (comme `NEW_WINDOW` ; les appelants qui tracent une icône après `DRAW_DIALOG` en dépendent).
- **L'éditeur du dialogue (`TEXT_H`) ne sert qu'au champ de saisie courant**, dont il partage le texte et la boîte ; il est créé quand il y a un champ. Les textes fixes et les autres champs sont tracés par `TEXT_BOX`. `EDIT_OPEN` dit que l'éditeur est actif.
- **Chaque programme a son état** : les textes de `PARAM_TEXT`, le stade et le numéro de sa dernière alerte, sa procédure de son (`ERROR_SOUND( NULL_ADDRESS )` : le silence, comme sur le Macintosh), la police de ses dialogues, la liste de ses dialogues. C'est un bloc de sa zone, créé au premier besoin ; sa poignée est le champ `DIALOGUES` de ses globales.
- **Un item caché** a sa boîte décalée de 16384 (c'était déjà la convention) ; son contrôle est caché aussi ; s'il était le champ courant, le champ visible suivant le devient.
- **`SET_I_TEXT` retrace l'item** : le dialogue de l'item est retrouvé dans la liste du programme.

## 6q.3 L'interface

- `DIALOG_RECORD` reçoit deux champs en fin de fiche, `ICONE` et `CONTOUR` (l'alerte). Standard File, qui lit `TEXT_H`, n'est pas touché par cet ajout.
- `NO_DIALOG : constant DIALOG := null`.
- **`MODAL_DIALOG` rend un `ITEM_ID`** (c'était `ITEM_NUM`, qui exclut 0) : 0 pour un dialogue nul. Les appelants qui rangent le résultat dans un `ITEM_NUM` compilent toujours.
- Un filtre qui rend `GOT` avec l'item 0 a traité l'événement : la boucle continue.
- Les profils des procédures de l'application (item utilisateur, son, filtre) sont écrits en commentaire à la fin du paquetage ; celui du filtre était faux.

## 6q.4 Les blocs

### `src/impl_sys/kalinda-dialogs-impl.adb`

Le fichier entier est donné dans `KALINDA_LOT_6Q_MODULE_1.md` (l'en-tête, les règles, l'état du programme, les textes, le champ courant, la création et la destruction), `_2.md` (le tracé, les événements, `MODAL_DIALOG`) et `_3.md` (les alertes, les items, l'élaboration). Il remplace celui de ton commit `48c8ae9`.

### `src/api/kalinda.ads`

Le paquetage `DIALOGS` (les profils sont les mêmes, sauf le type rendu par `MODAL_DIALOG`) :

La fiche d'un dialogue (deux champs de plus) et celle d'un item :

`src/api/kalinda.ads`, lignes 1357–1373 de ton commit. **Ancre :** `STATIC_TEXT, EDIT_TEXT,`

Bloc à remplacer :
```ada
                                             STATIC_TEXT, EDIT_TEXT,
                                             ICON_ITEM, PICT_ITEM, USER_ITEM );

  type DIALOG_RECORD                    is record
                                          WIN               : WINDOWS.WINDOW;  --| LA FENETRE ASSOCIEE
                                          TEXT_H            : TE_HDL;
                                          EDIT_FIELD        : ITEM_ID;
                                          EDIT_OPEN         : BOOLEAN;
                                          A_DEF_ITEM        : SHORT;
                                        end record;

  type ITEM_RECORD                      is record            --| ELEMENT DE DIALOGUE EN MEMOIRE
                                          KIND              : ITEM_TYPE;
                                          ENABLED           : BOOLEAN;
                                          BOUNDS            : RECT;  --| LIMITES DE L'ITEM
                                          H                 : MEMORY.HDL;
                                        end record;
```
Bloc à insérer :
```ada
                                             STATIC_TEXT, EDIT_TEXT,
                                             ICON_ITEM, PICT_ITEM, USER_ITEM );

  type DIALOG_RECORD                    is record
                                          WIN               : WINDOWS.WINDOW;  --| LA FENETRE ASSOCIEE
                                          TEXT_H            : TE_HDL;  --| L'EDITEUR DU CHAMP DE SAISIE COURANT (LOT 6Q :
                                                             --| DE LUI SEUL ; SON TEXTE EST CELUI DE L'ITEM)
                                          EDIT_FIELD        : ITEM_ID;  --| LE CHAMP DE SAISIE COURANT, 0 : AUCUN
                                          EDIT_OPEN         : BOOLEAN;  --| SON EDITEUR EST ACTIF (LA FRAPPE Y VA)
                                          A_DEF_ITEM        : SHORT;  --| LE BOUTON PAR DEFAUT (RETOUR, ENTREE)
                                          ICONE             : MEMORY.HDL;  --| LOT 6Q : L'ICONE D'UNE ALERTE (NULLE : AUCUNE)
                                          CONTOUR           : BOOLEAN;  --| LOT 6Q : LE BOUTON PAR DEFAUT EST ENTOURE (ALERTE)
                                        end record;

  type ITEM_RECORD                      is record            --| ELEMENT DE DIALOGUE EN MEMOIRE
                                          KIND              : ITEM_TYPE;
                                          ENABLED           : BOOLEAN;  --| ACTIF : MODAL_DIALOG REND SON NUMERO
                                          BOUNDS            : RECT;  --| LIMITES DE L'ITEM (DECALEES DE 16384 S'IL EST CACHE)
                                          H                 : MEMORY.HDL;  --| LE CONTROLE, LE TEXTE (STRING_HDL), L'ICONE, OU
                                                             --| L'ADRESSE D'UNE VARIABLE QUI PORTE CELLE DE LA
                                                             --| PROCEDURE D'UN ITEM UTILISATEUR
                                        end record;
```


`NO_DIALOG`, les stades, le modèle :

`src/api/kalinda.ads`, lignes 1378–1403 de ton commit (26 lignes, voir le patch). **Ancre :** `renames DIALOGS_HDLS."=";`

Bloc à insérer à la place :
```ada
    renames DIALOGS_HDLS."=";
  NO_DIALOG                             : constant DIALOG   := null;  --| LOT 6Q : LE DIALOGUE NUL (RESSOURCE ABSENTE, ET
                                                             --| CE QUE REND DISPOSE_DIALOG)

  type STAGE_NUM                        is range 0..3;                                    for STAGE_NUM'SIZE use 2;
  type STAGE                            is record
                                          BOLD_ITM, BOX_DRWN:BOOLEAN;  --| BOLD_ITM : LE BOUTON PAR DEFAUT EST L'ITEM 1 (OK),
                                                             --| SINON L'ITEM 2 (ANNULER) ; BOX_DRWN : LA BOITE
                                                             --| EST MONTREE A CE STADE
                                          SOUND             :STAGE_NUM;  --| LE NUMERO DU SON
                                        end record;                                       pragma PACK (STAGE);
  type STAGE_LIST                       is array ( STAGE_NUM ) of STAGE;                  pragma PACK( STAGE_LIST );

  type DIALOG_TEMPLATE                  is record
                                          TITLE_IDX         : SHORT;  --| INDICE DE LA CHAINE TITRE DANS LA STR# ; <= 0 :
                                                             --| PAS DE TITRE, CADRE D'ALERTE
                                          STRS_ID           : SHORT;  --| RES ID DE STR# (TITRE, CONTENU DES BOUTONS...)
                                          BOUNDS            : RECT;
                                          PROC_ID           : SHORT;  --| LE CADRE D'UN DIALOGUE A TITRE
                                          VISIBLE           : BOOLEAN;
                                          GO_AWAY           : BOOLEAN;
                                          STAGES            : STAGE_LIST;  --| LES QUATRE STADES D'UNE ALERTE
                                          REF_CON           : MEMORY.HDL;  --| PLACE LIBRE
                                        end record;

  type ITEM_TEMPLATE                    is record            --| ELEMENT DE DIALOGUE DANS LE MODELE RESSOURCE
                                          KIND              : ITEM_TYPE;
                                          ENABLED           : BOOLEAN;
                                          ID                : SHORT;  --| LE NUMERO DE LA CHAINE DANS LA STR# (BOUTONS,
                                                             --| CASES, TEXTES), SINON LE RES ID (ICONE, IMAGE)
                                          BOUNDS            : RECT;  --| LIMITES DE L'ITEM
                                        end record;
```


Les routines de création et des événements :

`src/api/kalinda.ads`, lignes 1408–1429 de ton commit. **Ancre :** `STD_FILTER_PROC : ADDRESS;`

Bloc à remplacer :
```ada
  STD_FILTER_PROC                       : ADDRESS;

                    --  INITIALIZATION

  procedure ERROR_SOUND                 ( SOUND_PROC :ADDRESS );
  procedure SET_DA_FONT                 ( FONT_NUM :SHORT );

                    --  CREATING AND DISPOSING OF DIALOGS

  function  NEW_DIALOG                  ( TEMPLATE :DLOGS.HDL; BEHIND :WINDOW := NO_WINDOW )        return DIALOG;
  function  GET_NEW_DIALOG              ( DIALOG_ID :SHORT; BEHIND :WINDOW := NO_WINDOW )           return DIALOG;
  procedure DISPOSE_DIALOG              ( THE_DIALOG :in out DIALOG );
  procedure COULD_DIALOG                ( DIALOG_ID :SHORT );
  procedure FREE_DIALOG                 ( DIALOG_ID :SHORT );

                    --  HANDLING DIALOG EVENTS

  function  MODAL_DIALOG                ( D :DIALOG; FILTER_PROC :ADDRESS := STD_FILTER_PROC )      return ITEM_NUM;
  function  IS_DIALOG_EVENT             ( THE_EVENT :EVENT_RECORD )                                 return BOOLEAN;
  function  FIND_D_ITEM                 ( PT :POINT; DANS :DIALOG )                                 return ITEM_ID;
  procedure DIALOG_SELECT               ( THE_EVENT :EVENT_RECORD; THE_DIALOG :DIALOG;
                                          ITEM_HIT :out ITEM_ID; HIT :out BOOLEAN );
```
Bloc à insérer :
```ada
  STD_FILTER_PROC                       : ADDRESS;           --| LE FILTRE STANDARD (PROFIL DE MY_FILTER, PLUS BAS)

                    --  INITIALIZATION

  procedure ERROR_SOUND                 ( SOUND_PROC :ADDRESS );  --| LA PROCEDURE DE SON DU PROGRAMME ; NULLE : LE
                                                             --| SILENCE (LOT 6Q)
  procedure SET_DA_FONT                 ( FONT_NUM :SHORT );  --| LA POLICE DES DIALOGUES CREES ENSUITE

                    --  CREATING AND DISPOSING OF DIALOGS

  function  NEW_DIALOG                  ( TEMPLATE :DLOGS.HDL; BEHIND :WINDOW := NO_WINDOW )        return DIALOG;  --| LE PORT DU DIALOGUE DEVIENT COURANT ; LE PREMIER
                                                             --| CHAMP DE SAISIE EST COURANT, TOUT SELECTIONNE.
                                                             --| MODELE NUL : NO_DIALOG (LOT 6Q)
  function  GET_NEW_DIALOG              ( DIALOG_ID :SHORT; BEHIND :WINDOW := NO_WINDOW )           return DIALOG;  --| RESSOURCE 'DLOG' ABSENTE : NO_DIALOG (LOT 6Q)
  procedure DISPOSE_DIALOG              ( THE_DIALOG :in out DIALOG );  --| FENETRE, CONTROLES, EDITEUR ET TEXTES RENDUS ;
                                                             --| L'ARGUMENT REVIENT A NO_DIALOG (LOT 6Q)
  procedure COULD_DIALOG                ( DIALOG_ID :SHORT );
  procedure FREE_DIALOG                 ( DIALOG_ID :SHORT );

                    --  HANDLING DIALOG EVENTS

  function  MODAL_DIALOG                ( D :DIALOG; FILTER_PROC :ADDRESS := STD_FILTER_PROC )      return ITEM_ID;  --| L'ITEM ACTIF TOUCHE ; 0 POUR NO_DIALOG. LOT 6Q :
                                                             --| LA FRAPPE DANS UN CHAMP ACTIF REND LE CHAMP A
                                                             --| CHAQUE TOUCHE ; TAB PASSE AU CHAMP SUIVANT ; LE
                                                             --| FILTRE STANDARD REND LE BOUTON PAR DEFAUT POUR
                                                             --| RETOUR ET ENTREE, L'ITEM 2 POUR ECHAP ET
                                                             --| COMMANDE-POINT, SI C'EST UN BOUTON ACTIF ; UN
                                                             --| CLIC HORS DU DIALOGUE FAIT LE SON 1
  function  IS_DIALOG_EVENT             ( THE_EVENT :EVENT_RECORD )                                 return BOOLEAN;
  function  FIND_D_ITEM                 ( PT :POINT; DANS :DIALOG )                                 return ITEM_ID;  --| LE PREMIER ITEM QUI CONTIENT PT (LOCAL), 0 SINON
  procedure DIALOG_SELECT               ( THE_EVENT :EVENT_RECORD; THE_DIALOG :DIALOG;  --| HIT : L'ITEM ITEM_HIT EST TOUCHE ET ACTIF. LE
                                          ITEM_HIT :out ITEM_ID; HIT :out BOOLEAN );  --| PORT COURANT EST RENDU (LOT 6Q)
```


Les alertes et les items :

`src/api/kalinda.ads`, lignes 1434–1459 de ton commit (26 lignes, voir le patch). **Ancre :** `procedure DRAW_DIALOG ( THE_DIALOG :DIALOG );`

Bloc à insérer à la place :
```ada
  procedure DRAW_DIALOG                 ( THE_DIALOG :DIALOG );  --| LOT 6Q : QUEL QUE SOIT LE PORT COURANT, QUI EST
                                                             --| RENDU, COMME LA DECOUPE DU PORT DU DIALOGUE
  procedure UPDATE_DIALOG               ( THE_DIALOG :DIALOG; RGN_UPDATE : RGN_HDL );  --| DANS LA REGION SEULEMENT

                    --  INVOKING ALERTS

  function  ALERT                       ( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID;  --| L'ITEM TOUCHE ; 0 SI LE STADE N'A PAS DE BOITE
  function  STOP_ALERT                  ( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID;  --| OU SI LA RESSOURCE 'DLOG' MANQUE. LOT 6Q : LE
  function  NOTE_ALERT                  ( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID;  --| BOUTON PAR DEFAUT DU STADE EST ENTOURE D'UN TRAIT
  function  CAUTION_ALERT               ( ALERT_ID :SHORT; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID;  --| EPAIS ; LE PORT COURANT EST RENDU
  procedure COULD_ALERT                 ( ALERT_ID :SHORT );
  procedure FREE_ALERT                  ( ALERT_ID :SHORT );

                    --  MANIPULATING ITEMS IN DIALOGS AND ALERTS

  procedure PARAM_TEXT                  ( PARAM0 :STRING; PARAM1, PARAM2, PARAM3 :STRING := "" );  --| LOT 6Q : LES ^0 A ^3 DES TEXTES FIXES SONT
                                                             --| REMPLACES AU TRACE, TOUTES LES OCCURRENCES ; LES
                                                             --| TEXTES SONT CEUX DU PROGRAMME
  procedure GET_D_ITEM                  ( THE_DIALOG :DIALOG; ITEM_NO :ITEM_ID;  --| HORS DE LA TABLE : UN ITEM UTILISATEUR INACTIF,
                                          ITEM_TYP :out ITEM_TYPE; ENABLED :out BOOLEAN;  --| SANS POIGNEE, DE BOITE VIDE (LOT 6Q)
                                          ITEM :out HDL; BOX :out RECT );
  procedure SET_D_ITEM                  ( THE_DIALOG :DIALOG; ITEM_NO :ITEM_ID;  --| HORS DE LA TABLE : RIEN (LOT 6Q) ; RIEN N'EST
                                          ITEM_TYP :ITEM_TYPE; ENABLED :BOOLEAN; ITEM :HDL; BOX :RECT );  --| TRACE
  procedure HIDE_D_ITEM                 ( THE_DIALOG: DIALOG; THE_ITEM :ITEM_NUM );  --| LOT 6Q : LE CONTROLE EST CACHE AUSSI
  procedure SHOW_D_ITEM                 ( THE_DIALOG :DIALOG; THE_ITEM :ITEM_NUM );
  procedure GET_I_TEXT                  ( ITEM :HDL; TEXT :in out STR255 );  --| LES 255 PREMIERS CARACTERES AU PLUS
  procedure SET_I_TEXT                  ( ITEM :HDL; TEXT : STRING );  --| LOT 6Q : L'ITEM EST RETRACE
  procedure SEL_I_TEXT                  ( THE_DIALOG :DIALOG; ITEM_NO :ITEM_NUM; STRT_SEL, END_SEL :NATURAL );  --| UN CHAMP DE SAISIE VISIBLE : IL DEVIENT COURANT
  function  GET_ALRT_STAGE                                                                          return SHORT;  --| 0 A 3 ; -1 AVANT LA PREMIERE ALERTE
```


Les profils des procédures de l'application :

`src/api/kalinda.ads`, lignes 1464–1472 de ton commit. **Ancre :** `-- PROCEDURE MY_ITEM ( THE_WINDOW :WINDOW; ITEM_NO :ITEM_NUM );`

Bloc à remplacer :
```ada
  -- PROCEDURE MY_ITEM        ( THE_WINDOW :WINDOW; ITEM_NO :ITEM_NUM );

-- SOUND PROCEDURE

  -- PROCEDURE MY_SOUND       ( SOUND_NO :SHORT );

-- FILTER_PROC FUNCTION FOR MODAL DIALOGS AND ALERTS

  -- PROCEDURE MY_FILTER      ( THE_DIALOG :DIALOG THE_EVENT :OUT EVENT_RECORD; ITEM_HIT :OUT SHORT; GOT :OUT BOOLEAN );
```
Bloc à insérer :
```ada
  -- PROCEDURE MY_ITEM        ( THE_WINDOW :WINDOW; ITEM_NO :ITEM_NUM );                                                --| LE PORT DU DIALOGUE EST COURANT, SA DECOUPE
                                                             --| REDUITE A LA BOITE DE L'ITEM
-- SOUND PROCEDURE

  -- PROCEDURE MY_SOUND       ( SOUND_NO :SHORT );                                                                      --| 0 A 3

-- FILTER_PROC FOR MODAL DIALOGS AND ALERTS

  -- PROCEDURE MY_FILTER      ( THE_DIALOG :DIALOG; THE_EVENT :EVENT_RECORD; ITEM_HIT :out ITEM_ID; GOT :out BOOLEAN ); --| GOT : L'EVENEMENT EST TRAITE ; AVEC UN ITEM, IL
                                                             --| EST RENDU ; AVEC L'ITEM 0, LA BOUCLE CONTINUE
```


### `src/api_bdy/kalinda-dialogs.adb`

`src/api_bdy/kalinda-dialogs.adb`, lignes 109–113 de ton commit. **Ancre :** `function MODAL_DIALOG ( D :DIALOG; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_N`

Bloc à remplacer :
```ada
function MODAL_DIALOG ( D :DIALOG; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_NUM is

  JMP_TBL : DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  function JMP_MODAL_DIALOG ( D :DIALOG; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_NUM;
```
Bloc à insérer :
```ada
function MODAL_DIALOG ( D :DIALOG; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID is

  JMP_TBL : DIALOGS_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_DIALOGS );

  function JMP_MODAL_DIALOG ( D :DIALOG; FILTER_PROC :ADDRESS := STD_FILTER_PROC ) return ITEM_ID;
```


### `src/hide/globales.ads` et les cinq agrégats

Le champ de l'état des dialogues, à la fin de `PROG_TASK_GLOBS` :

`src/hide/globales.ads`, ligne 111 de ton commit. **Ancre :** `--| L'UTILISATEUR)`

Bloc à remplacer :
```ada
                                                             --| L'UTILISATEUR)
```
Bloc à insérer :
```ada
                                                             --| L'UTILISATEUR)

                                --| GLOBALES DIALOGS

                                DIALOGUES           : MEMORY.HDL                  := null;  --| LOT 6Q : L'ETAT DE SES DIALOGUES (PARAM_TEXT, STADE D'ALERTE, SON, POLICE, LISTE), BLOC DE SA ZONE CREE PAR DIALOGS

```


Et une ligne `DIALOGUES => null,` après `EN_DIALOGUE => 0,` dans les cinq agrégats de globales : `src/impl_sys/kalinda-noyau-impl.adb`, `src/impl_sys/kalinda-segment_loader-impl.adb`, `src/finder/finder_code.adb`, `src/ide/ide_code.adb` (l'IDE est gelé : c'est sa seule ligne touchée, sans elle il ne compile plus) et `src/essais/banc_chargeur.adb` (le banc du chargeur).

### `src/impl_sys/kalinda-standard_file-impl.adb`

L'invite du dialogue d'enregistrement était donnée par `PARAM_TEXT` au texte fixe « ^0 ». Avec le remplacement au tracé, l'alerte « Un fichier de ce nom existe déjà », ouverte par-dessus le dialogue, change le paramètre : l'invite aurait pris le texte de l'alerte à la mise à jour suivante. Elle est donc écrite dans l'item :

`src/impl_sys/kalinda-standard_file-impl.adb`, lignes 963–966 de ton commit. **Ancre :** `PARAM_TEXT( PROMPT );`

Bloc à remplacer :
```ada
    if ENREGISTRER then
      PARAM_TEXT( PROMPT );
    end if;
    C.D              := GET_NEW_DIALOG( ID );                --| LES ITEMS UTILISATEUR SE TRACERONT A LA MISE A JOUR
```
Bloc à insérer :
```ada
    C.D              := GET_NEW_DIALOG( ID );                --| LES ITEMS UTILISATEUR SE TRACERONT A LA MISE A JOUR
    if ENREGISTRER then                                      --| LOT 6Q : L'INVITE EST ECRITE DANS LE TEXTE FIXE QUI
      for I in 1 .. ITEM_ID( C.D.all.all.T'LENGTH ) loop     --| VAUT "^0" (PARAM_TEXT VAUT MAINTENANT AU TRACE : UNE
        declare                                              --| ALERTE OUVERTE PAR-DESSUS LE DIALOGUE, QUI CHANGE LE
          TYP       : ITEM_TYPE;                             --| PARAMETRE, AURAIT CHANGE L'INVITE)
          EN        : BOOLEAN;
          H         : MEMORY.HDL;
          B         : RECT;
          S         : STR255;
        begin
          GET_D_ITEM( C.D, I, TYP, EN, H, B );
          if TYP = STATIC_TEXT then
            GET_I_TEXT( H, S );
            if S.LEN = 2 and then S.S( 1 .. 2 ) = "^0" then SET_I_TEXT( H, PROMPT ); end if;
          end if;
        end;
      end loop;
    end if;
```


### Le banc et le scénario

Dans le patch (premier commit) : `src/essais/banc_dialogues.adb`, `banc_dialogues.ads`, `essai_dialogues.adb`, `scripts/essai_dialogues.sh`, le scénario `dialogues` de `scripts/essai_x11.sh`, la ligne `/essai_dialogues_x86_64_X11` du `.gitignore`. Ils sont décrits dans `KALINDA_LOT_6Q_BANC.md`.

### `doc/KALINDA_APPLICATIONS.md`

Dans le patch : un paragraphe « Les règles des dialogues (lot 6q) » après celui des dialogues et alertes dans une application.

## Ce qui n'est pas fait

- **Les images (`PICT_ITEM`) ne sont pas tracées** : KALINDA n'a pas de `DRAW_PICTURE`. L'item existe, répond au clic, sa place reste blanche.
- **Les contrôles d'une ressource (`USER_CONTROL`)** : `GET_NEW_CONTROL` n'est pas fait (pas de ressource `CNTL`), l'item n'a pas de contrôle.
- **Couper, copier, coller au clavier dans un dialogue modal** : une touche tapée avec Commande n'est plus écrite dans le champ, mais elle ne fait rien non plus (`DLG_CUT`, `DLG_COPY`, `DLG_PASTE` existent pour l'application).
- **Le son standard** reste une suite de bips bloquants ; le banc ne l'entend pas (il pose sa propre procédure de son).
- **Les appelants qui tracent eux-mêmes une icône** après `DRAW_DIALOG` (le Bureau, `DISK_INIT`, Standard File, pour le dialogue −2) restent tels quels : l'icône n'est pas retracée après une mise à jour, comme avant. Ce n'est pas le module ; voir 6q.8.

La suite est dans `KALINDA_LOT_6Q_BANC.md` : le banc (6q.5), les mutations (6q.6), la régression (6q.7) et les points à valider (6q.8).
