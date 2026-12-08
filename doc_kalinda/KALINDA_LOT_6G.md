# KALINDA — Lot 6g : revue de `TEXT_EDIT` — le corps réécrit

Base : lot 6f (`KALINDA_LOT_6F.patch` appliqué sur le commit « Lot 6E »). Patch : `KALINDA_LOT_6G.patch` (`git diff -M lot6f lot6g`), 7 fichiers (+2245 / −1512 lignes).

Comme convenu, le corps de `TEXT_EDIT` (`src/impl_sys/kalinda-text_edit-impl.adb`) est réécrit et donné **en entier** dans `KALINDA_LOT_6G_MODULE_1.md` et `KALINDA_LOT_6G_MODULE_2.md` : un remplacement de presque toutes ses lignes serait illisible en ancres. Seul l'en-tête est repris tel quel : les déclarations des 27 routines et la table de saut. Le seul autre changement du système, dans `DRAW_DIALOG`, est donné ici en ancres (6g.7). Le banc (`src/essais/essai_texte.adb`, `essai_texte_aux.ads`, `essai_texte_aux.adb`, `scripts/essai_texte.sh`, décrit dans la suite) est seulement dans le patch.

Les numéros de ligne se rapportent à l'état après le lot 6f. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture.

Le patch s'applique **depuis la racine du dépôt** : `git apply KALINDA_LOT_6G.patch`. Les deux sources changées sont en LF.

**Les applications n'ont pas à être reconstruites** : la spécification `kalinda.ads` (dont `TE_REC`) et la table de saut de `TEXT_EDIT` ne changent pas.

## Le plan de la revue

| Lot | Objet |
|---|---|
| 6a | `MEMORY` |
| 6b à 6f | `DRAW` : régions, tracé, polygones et arcs, transferts, texte, polices, curseur, ports |
| **6g** (ce lot) | `TEXT_EDIT` |

La suite de la revue est `FILES`, avec la question de la casse des noms.

## Objet

Le corps de `TEXT_EDIT` avait des défauts de structure plus que des fautes isolées. Deux recalculs des lignes coexistaient, avec des conventions contraires : dans l'un, une ligne qui suit un retour commençait *sur* le retour ; et `RECAL_LINES` comptait les lignes ajoutées dans un chemin, les lignes retirées dans l'autre. `RECALCUL_TEXTE_CONTRAINT` levait `CONSTRAINT_ERROR` dès que `RECAL_BACK` valait −1 : c'était le cas de `TE_INSERT` sur un éditeur neuf (contourné au lot 5h dans le presse-papiers du Finder) et de `TE_CUT` sans sélection. L'affichage ignorait la justification, traçait le retour comme un caractère, rallumait la sélection d'un éditeur inactif. Les corrections au cas par cas n'auraient pas fini : le corps est réécrit, sur les conventions d'Inside Macintosh.

| | Lot 6f | Lot 6g |
|---|---|---|
| Lignes | deux recalculs incrémentaux contradictoires ; une ligne après un retour commençait sur le retour | une seule règle (6g.1) ; la table refaite à chaque modification, les lignes changées seules retracées |
| `TE_NEW` | sélection en 1 sur un texte vide ; interligne sans le `LEADING` ; `TX_MODE` pris à la plume ; le premier clic pris pour un double clic | sélection en 0 ; interligne `ASCENT + DESCENT + LEADING` ; le mode du texte ; aucun clic précédent |
| `TE_INSERT` | `CONSTRAINT_ERROR` sur un éditeur neuf ; la sélection devenait un point | inséré avant la sélection, qui suit son texte (comme `TEInsert`) |
| `TE_CUT` sans sélection | `CONSTRAINT_ERROR` | le TEScrap vidé, le texte intact |
| `TE_PASTE` en position 0 | `CONSTRAINT_ERROR` possible (position déclarée `POSITIVE`) | collé |
| TEScrap | 256 caractères quelconques avant toute copie ; tailles comparées à la longueur logique | vide au départ ; taille physique |
| Justification (`TE_SET_JUST`, `TEXT_BOX`) | rangée, jamais appliquée | appliquée au tracé, à la sélection, au trait et au clic |
| Retour | tracé (le symbole manquant) ; une largeur | ni tracé ni mesuré |
| Police de l'éditeur | celle du port courant au moment de l'opération | celle de l'éditeur (prise par `TE_NEW`), posée puis rendue au port |
| Sélection | allumée par `TE_UPDATE` même sur un éditeur inactif ; clic étendu avant la sélection réduite à rien ; bornes `POSITIVE` (0 : `CONSTRAINT_ERROR`) | montrée seulement si l'éditeur est actif ; changée par différence (6g.3) ; clic étendu depuis le bout le plus loin |
| `TE_SET_SELECT` | bornes ni ramenées au texte ni ordonnées | ramenées et ordonnées |
| Flèches haute et basse | sans effet | ligne d'au-dessus ou d'au-dessous, même abscisse |
| `TE_UPDATE` | tout le texte retracé, sans effacer le bas de la vue | la zone demandée, dans la vue, effacée puis retracée avec sa sélection |
| `TE_SCROLL` | la partie découverte invalidée (sans effet hors d'une fenêtre) | retracée aussitôt (comme `TEScroll`) |
| `TEXT_BOX` | la poignée de `TE_NEW` perdue, le texte détruit avant l'éditeur qui le gardait | le texte recopié dans l'éditeur, détruit avec lui ; la boîte effacée |
| `TE_IDLE` | un éditeur inactif clignotait | seulement l'éditeur actif |
| `TE_SET_SCRAP_LENGTH` | ne faisait rien | pose la longueur du TEScrap |
| `TE_SET_TEXT` d'une poignée nulle (`NEW_STRING("")`) | `CONSTRAINT_ERROR` | un texte vide |
| `TE_DEACTIVATE`, `TE_DISPOSE` | effaçaient l'éditeur actif de la tâche même si c'en était un autre ; `TE_DISPOSE` le laissait | seulement s'il s'agit de lui |
| `DRAW_DIALOG` | réactivait le champ sous la découpe du dernier élément tracé | sous la découpe de départ (6g.7) |

![TEXT_EDIT au lot 6g (programme demo6g), le banc essai_texte](KALINDA_LOT_6G.png)

## 6g.1 Les conventions

**Positions.** Une position est un trait d'insertion, de 0 à la longueur `E` du texte. Le caractère d'indice `I` (0 à `E` − 1) est `H_TEXT.T( I + 1 )`. `SEL_START` et `SEL_END` sont des positions, avec `SEL_START ≤ SEL_END`.

**La table des lignes** (la table de `TE_RECS`, qui suit `TE_REC`) a `NLINES + 1` entrées, comme `lineStarts` : `T( 1 ) = 0`, `T( I )` est le début de la ligne `I`, `T( NLINES + 1 ) = E`. Elle grandit au besoin, par 128 entrées.

**La coupure** (`FIN_DE_LIGNE`). La ligne qui commence en `S` se lit caractère par caractère :
- un retour termine la ligne, et en fait partie ;
- un caractère autre qu'un blanc qui dépasserait la largeur du `DEST_RECT` coupe la ligne après la dernière suite de caractères cassants (au sens de la routine `WORD_BREAK` de l'éditeur) ; s'il n'y en a pas, avant lui ; et si c'est le premier caractère de la ligne, après lui : une ligne a au moins un caractère ;
- les blancs ne coupent pas : ils peuvent dépasser le bord droit, et restent en fin de ligne.

Après un retour final vient une ligne vide, où va le point d'insertion. Avec `CR_ONLY /= 0`, la ligne ne se coupe qu'au retour.

La position d'un début de ligne est sur cette ligne : le point d'insertion à la fin d'une ligne coupée (sans retour) s'affiche au début de la suivante, comme sur le Macintosh.

## 6g.2 La mesure et le tracé

**Le contexte d'une opération** (`ENTRER`, `SORTIR`). Chaque opération qui mesure ou trace :
- passe au port de l'éditeur (`IN_PORT`) ;
- y pose la police, le style, la taille et le mode de l'éditeur (pris au port par `TE_NEW`), et `SPACE_EXTRA` à 0 ;
- verrouille l'éditeur et son texte (une allocation, par exemple d'une région de découpe, pouvait les déplacer) ;
- mesure une fois les 256 caractères (`CHAR_WIDTH`) ; le retour a une largeur nulle.

À la sortie, le port retrouve son texte, les poignées leur état, et le port courant redevient celui d'avant. `CARET_BUSY` est vrai pendant l'opération.

**Les lignes à l'écran.** La ligne `I` occupe la bande de hauteur `LINE_HEIGHT` qui commence à `DEST_RECT.TOP + ( I − 1 ) × LINE_HEIGHT`. Sa ligne de base est à `FONT_ASCENT` sous le haut de la bande. Elle commence à `DEST_RECT.LEFT` plus le décalage de la justification : rien (à gauche), la moitié (au centre) ou la totalité (à droite) de la place qui reste sur la largeur du `DEST_RECT`, sans compter les blancs ni le retour de fin de ligne. Le retour n'est pas tracé.

**Tracer des lignes** (`TRACER_LIGNES`) : dans le `VIEW_RECT`, la bande de chaque ligne est effacée sur toute la largeur de la vue, puis son texte tracé d'un seul `DRAW_TEXT`. Les lignes au-delà de `NLINES` sont seulement effacées : c'est ainsi que disparaissent les lignes en trop après une suppression.

**L'interligne.** `LINE_HEIGHT` vaut `ASCENT + DESCENT + LEADING` (c'était `ASCENT + DESCENT` : avec le Chicago 12, qui a un `LEADING` de 1, la dernière rangée des jambages d'une ligne était recouverte par la ligne suivante). `FONT_ASCENT` reste `ASCENT + LEADING` : la base d'une ligne seule ne bouge pas (point à valider 1).

**L'abscisse d'une position** (`X_DE`) est le début de sa ligne plus la largeur des caractères qui la précèdent sur la ligne, ramenée entre les deux bords du `DEST_RECT` : les blancs de fin de ligne peuvent dépasser à droite, et une ligne trop large (en `CR_ONLY`, ou un seul caractère plus large que la ligne), justifiée au centre ou à droite, commence à gauche du bord. Sans cette borne, l'inversion par différence de 6g.3 ne tombe plus juste.

## 6g.3 La sélection et le trait d'insertion

La sélection n'est montrée que si l'éditeur est actif.

**La plage en exergue** (`INVERSER_PLAGE`, par `HIGH_HOOK`) `A .. B` couvre :
- sur sa première ligne : depuis `A`, ou depuis le bord gauche du `DEST_RECT` si `A` commence la ligne ;
- sur sa dernière ligne : jusqu'à `B` ; si `B` commence une ligne, la plage s'arrête à la ligne d'avant, jusqu'au bord droit ;
- entre les deux : d'un bord à l'autre du `DEST_RECT`.

Avec ces règles, inverser `A .. M` puis `M .. B` revient à inverser `A .. B`, pour tout `M` entre les deux. Un changement de sélection d'`OS .. OE` à `NS .. NE` inverse donc seulement les deux écarts, de `OS` à `NS` et de `OE` à `NE` (`CHANGER_SELECTION`) : c'est le suivi à la souris, sans clignotement.

**Le trait d'insertion** (`INVERSER_TRAIT`, par `CARET_HOOK`) est un rectangle d'un point de large sur la hauteur de la ligne, à l'abscisse de `SEL_START`. `CARET_STATE` dit s'il est tracé. Il n'est jamais tracé si l'éditeur est inactif ou si la sélection n'est pas vide. Après une frappe, un clic ou un changement de sélection, il est allumé et le reste un intervalle (0,5 s) : il ne clignote pas pendant la frappe.

La routine par défaut de `CARET_HOOK` garde la découpe de l'appelant, déjà réduite à la vue : elle la remplaçait par le `VIEW_RECT`, et un trait retracé par `TE_UPDATE` débordait de la zone à mettre à jour.

## 6g.4 Les modifications

Toute modification du texte passe par `REMPLACER( A, B, TEXTE, NS, NE )` : le texte de `A` à `B` remplacé par `TEXTE`, puis la sélection `NS .. NE`.
1. La sélection (ou le trait) est éteinte.
2. Le texte est déplacé et complété ; sa poignée est agrandie au besoin, ou réduite si elle a plus de 1 024 caractères de trop.
3. La table des lignes est refaite du début, et comparée à une copie de l'ancienne.
4. Sont retracées les lignes de la première qui a changé à la dernière qui a changé. Une ligne d'avant le changement est intacte si ses deux bornes n'ont pas bougé. Une ligne d'après est intacte si ses deux bornes ont bougé de la longueur ajoutée. Si le nombre de lignes change, tout ce qui suit est retracé, et les lignes en trop sont effacées.
5. La nouvelle sélection est allumée (ou le trait).

| Routine | Remplacement |
|---|---|
| `TE_KEY` d'un caractère | la sélection par le caractère ; le point d'insertion après lui |
| `TE_KEY` effacement (8) | la sélection, sinon le caractère d'avant le point d'insertion |
| `TE_KEY` suppression (127) | la sélection, sinon le caractère d'après |
| `TE_CUT` | la sélection copiée dans le TEScrap (vide s'il n'y en a pas), puis supprimée |
| `TE_PASTE` | la sélection par le TEScrap ; le point d'insertion après lui |
| `TE_DELETE` | la sélection, s'il y en a une |
| `TE_INSERT` | rien n'est remplacé : le texte est mis avant la sélection, qui le suit |

Les flèches (28 à 31, comme le pilote X11) ne modifient pas le texte. La gauche et la droite gardent leur sens d'avant : sans majuscule, réduire une sélection à son bord, ou déplacer le point d'insertion ; avec majuscule, déplacer la fin de la sélection. La haute et la basse vont à la même abscisse sur la ligne d'au-dessus ou d'au-dessous, au début du texte depuis la première ligne et à sa fin depuis la dernière. Le caractère nul ne fait rien.

## 6g.5 Le clic

`TE_CLICK` place une ancre `AS .. AE` :
- **clic simple** : le point cliqué ;
- **double clic** (même position que le clic précédent, dans le délai `GET_DBL_TIME`) : le mot autour du point. Le mot va du dernier caractère cassant d'avant au premier d'après ; entre deux cassants, c'est le caractère qui suit ;
- **clic étendu** (majuscule) : le bout de la sélection le plus loin du point.

La sélection va de l'ancre à la position de la souris (au mot près après un double clic), tant que le bouton reste enfoncé (`WAIT_MOUSE_UP`). La routine `CLICK_LOOP` est appelée à chaque tour ; si elle rend faux, le suivi s'arrête comme si le bouton était relâché.

**Le point cliqué** (`POSITION_DU_POINT`) :
- au-dessus du `DEST_RECT` : la position 0 ;
- au-dessous de la dernière ligne : la fin du texte ;
- sinon, dans sa ligne, avant le premier caractère dont la moitié gauche est à droite du point ; au plus avant le retour de fin de ligne.

## 6g.6 Les autres routines

- **`TE_NEW`** alloue le texte avant d'écrire l'enregistrement (une allocation pouvait déplacer le bloc pendant qu'on l'écrivait) ; voir aussi le tableau d'objet.
- **`TE_SET_TEXT`** éteint la sélection affichée, puis remplace la poignée du texte : elle est partagée, pas recopiée, car les dialogues échangent ainsi les textes de leurs champs. Le point d'insertion va en fin de texte et les lignes sont refaites. Rien n'est tracé : c'est le rôle de `TE_UPDATE`. Une poignée nulle (`NEW_STRING` d'une chaîne vide) vaut un texte vide.
- **`TE_CAL_TEXT`** refait les lignes, et ramène la sélection au texte (il a pu changer dans la poignée).
- **`TE_UPDATE( R )`** efface `R` dans la vue, retrace les lignes, puis la sélection ou le trait s'il est tracé, le tout découpé par `R`.
- **`TE_SCROLL`** fait glisser la vue (`SCROLL_RECT`), déplace le `DEST_RECT` d'autant, puis retrace aussitôt la partie découverte.
- **`TEXT_BOX`** recopie le texte dans un éditeur neuf, pose la justification, efface la boîte et y trace le texte, puis détruit l'éditeur et son texte.
- **`TE_DISPOSE`** ne détruit pas le texte, qui peut être partagé (dialogues).
- **`SET_WORD_BREAK( NULL_ADDRESS )`** remet la routine par défaut, `DEFAULT_WORD_BREAK`, qui ne change pas.
- **`TE_FROM_SCRAP`, `TE_TO_SCRAP`** ne font rien : KALINDA n'a pas de gestionnaire du presse-papiers, le TEScrap en tient lieu.

Les routines internes `TE_DO_TEXT` et `TE_RECAL` (les « hooks » de bas niveau du Macintosh) n'avaient pas de moyen d'être remplacées : elles disparaissent.

## 6g.7 `DRAW_DIALOG`

Le dialogue désactivait son champ actif dans la boucle des éléments, sous la découpe du premier élément. Il le réactivait après la boucle, mais avant de rendre la découpe de départ, donc sous celle du dernier élément tracé. L'ancien `TEXT_EDIT` rallumait la sélection à chaque `TE_UPDATE`, ce qui masquait le défaut. Avec le corps nouveau, le nom proposé par le dialogue d'initialisation n'apparaissait plus choisi. Le champ est maintenant désactivé une fois avant la boucle, et réactivé après le retour à la découpe de départ, qui est aussi libérée (sa copie était perdue).

`src/impl_sys/kalinda-dialogs-impl.adb`, ligne 743 après le lot 6f. **Ancre :** `CONTROLS.DRAW_CONTROLS ( D.WIN );`

Bloc à remplacer :
```ada
  CONTROLS.DRAW_CONTROLS ( D.WIN );                          --| COMMENCER PAR TOUS LES CONTROLES
```
Bloc à insérer :
```ada
  CONTROLS.DRAW_CONTROLS ( D.WIN );                          --| COMMENCER PAR TOUS LES CONTROLES
  if D.EDIT_OPEN then                                        --| LOT 6G : LE CHAMP ACTIF EST DESACTIVE UNE FOIS, AVANT LA BOUCLE,
    TE_DEACTIVATE ( D.TEXT_H );                              --| SOUS LA DECOUPE DE DEPART (C'ETAIT DANS LA BOUCLE, SOUS CELLE
  end if;                                                    --| DU PREMIER ELEMENT)
```


`src/impl_sys/kalinda-dialogs-impl.adb`, lignes 756–758 après le lot 6f. **Ancre :** `when STATIC_TEXT..EDIT_TEXT => (les trois lignes qui suivent, dans la boucle de DRAW_DIALOG)`

Bloc à supprimer :
```ada
        if D.EDIT_OPEN then                                  --| S'IL Y A UN ACTIF
          TE_DEACTIVATE ( D.TEXT_H );                        --| LE DESACTIVER (PLUS DE CARET NI D'HILITE)
        end if;
```


`src/impl_sys/kalinda-dialogs-impl.adb`, lignes 818–822 après le lot 6f. **Ancre :** `end DRAW_DIALOG;` (les cinq lignes qui précèdent)

Bloc à remplacer :
```ada
  if D.EDIT_OPEN then                                        --| SI LE CHAMP ETAIT OUVERT
    TE_ACTIVATE ( D.TEXT_H );                                --| L'ACTIVER
  end if;

  SET_CLIP ( SAVE_CLIP );                                    --| REMETTRE LE CLIP D'ORIGINE
```
Bloc à insérer :
```ada
  SET_CLIP ( SAVE_CLIP );                                    --| REMETTRE LE CLIP D'ORIGINE (LOT 6G : AVANT L'ACTIVATION, QUI
  DISPOSE_RGN ( SAVE_CLIP );                                 --| INVERSAIT LA SELECTION SOUS LA DECOUPE DU DERNIER ELEMENT : LE
  if D.EDIT_OPEN then                                        --| NOM PROPOSE D'UN DIALOGUE N'APPARAISSAIT PAS CHOISI ; LA COPIE
    TE_ACTIVATE ( D.TEXT_H );                                --| DE LA DECOUPE ETAIT PERDUE)
  end if;
```
