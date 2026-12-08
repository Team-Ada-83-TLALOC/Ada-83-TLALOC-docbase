# KALINDA — Lot 6g, suite : le banc `essai_texte`, la régression, les points à valider

Suite de `KALINDA_LOT_6G.md`. Le corps de `TEXT_EDIT` est dans `KALINDA_LOT_6G_MODULE_1.md` et `KALINDA_LOT_6G_MODULE_2.md`.

## 6g.8 Le banc `essai_texte`

Sur la méthode des lots 6a à 6f : `TEXT_EDIT` seul, hors du bureau, au hasard, contre un modèle écrit à part. `scripts/essai_texte.sh [GRAINES] [OPERATIONS] [PREMIERE]` le construit avec les sources de la cible X11 et le joue sous Xvfb (écran `:78`). Les routines que `TEXT_EDIT` appelle par leur adresse (un `WORD_BREAK` qui ne casse qu'aux blancs, un `CLICK_LOOP` qui compte ses tours) sont dans un paquetage à part, `ESSAI_TEXTE_AUX` : appelées sans lien statique, elles ne peuvent pas être dans la procédure du banc.

**L'éditeur.** À chaque graine, un éditeur est ouvert dans un port sur tout l'écran :
- une police, une taille, un style et un mode tirés au hasard : Chicago, Geneva, Monaco ou `APPL_FONT` ; taille 0, 9, 12 ou 10 (absente) ; gras, italique, souligné, condensé ou étendu une fois sur trois ; `SRC_COPY` ou `SRC_OR` ;
- un `DEST_RECT` de 12 à 300 points de large ; un `VIEW_RECT` égal, plus haut, quelconque, ou qui dépasse à droite ;
- autour, l'aire peinte d'un motif tiré au hasard.

**Les opérations** (25 sortes) :
- `TE_KEY` : un caractère (lettres, blancs parfois en suites, ponctuation, jambages, chiffres, accentués, retours, tabulations, caractères de 128 à 191), l'effacement, la suppression, les quatre flèches (majuscule une fois sur trois), le caractère nul ;
- `TE_INSERT` (jusqu'à 25 caractères, ou un mot de 15 à 60 lettres), `TE_DELETE`, `TE_CUT`, `TE_COPY`, `TE_PASTE`, `TE_SET_SELECT` (bornes au-delà du texte, dans le désordre, égales) ;
- `TE_CLICK` en un point de la vue ou autour : simple, étendu, double (deux clics au même point), suivi sans relâche du bouton et arrêté par `CLICK_LOOP` après 1 à 3 tours. Le banc fixe `CLICK_TIME` avant chaque clic pour décider s'il est double, et poste le relâchement (`POST_EVENT( MOUSE_UP )`) ;
- `TE_ACTIVATE`, `TE_DEACTIVATE` ;
- `TE_UPDATE` d'un rectangle quelconque, après un gribouillage (noir ou inversion) dans ce rectangle ;
- `TE_SCROLL` de −40 à 40 points, ou de plus que la hauteur de la vue ;
- `TE_SET_JUST`, `TE_SET_TEXT` (jusqu'à 1 000 caractères, ou une poignée nulle), un `DEST_RECT` et un `VIEW_RECT` nouveaux puis `TE_CAL_TEXT`, `SET_WORD_BREAK`, `CR_ONLY` ; chaque fois suivis de `TE_UPDATE` ;
- `TE_IDLE` après 0,6 s ; `TE_SET_SCRAP_LENGTH` ; `TEXT_BOX` (jusqu'à 300 caractères) dans une boîte à part ;
- la police du port changée, avec `SPACE_EXTRA` de 0 à 3 : l'éditeur doit garder la sienne ;
- un éditeur neuf (`TE_DISPOSE`, `TE_NEW`, `TE_INSERT`, parfois `TE_ACTIVATE`).

**Le contrôle**, après chaque opération :
- le texte, sa longueur et `TE_LENGTH` ; la sélection ; `TE_GET_TEXT` ;
- `LINE_HEIGHT`, `FONT_ASCENT`, `NLINES` et la table des lignes ;
- `ACTIVE`, l'éditeur actif de la tâche ; `CARET_STATE` (jamais vrai sans point d'insertion actif ; vrai après une frappe, un clic ou un changement de sélection) ; `CARET_BUSY` revenu à faux ;
- le TEScrap ; le port courant et son texte inchangés ;
- **les pixels** : l'aire (344 × 264 points) est lue d'un `COPY_BITS` de l'écran vers un plan en mémoire, et comparée à l'image du modèle. Le modèle la trace dans un autre plan, avec `DRAW` : le motif hors de la vue ; dans la vue, le blanc, chaque ligne d'un `DRAW_TEXT` à sa place, puis la sélection inversée ou le trait. Pour `TEXT_BOX`, de même dans sa boîte. Au premier écart, le banc montre les deux images autour du point.

**Le modèle** suit les règles de 6g.1 à 6g.5, écrites une seconde fois dans le banc, pour le texte comme pour l'écran.

**Les résultats.**

| | Lot 6g |
|---|---|
| Graines | 120 sur 120 (deux campagnes de 60, `60 600 1` et `60 600 61`) |
| Opérations | 72 000, de 25 sortes (de 362 `TE_IDLE` à 16 000 caractères tapés) |
| Pixels comparés | 7,1 milliards (l'aire, 344 × 264 points, après chaque opération ; la boîte de `TEXT_BOX` en plus) |
| Lignes au plus dans un éditeur | 379 (la table des lignes grandit au-delà de ses 64 entrées de départ) |

**Le banc sur l'ancien corps** échoue à la première opération de chaque graine : `TE_NEW` met la sélection en 1. Une fois cette valeur corrigée à la main, il échoue aussi à la première opération, sur l'interligne sans le `LEADING` et sur `TE_UPDATE`, qui n'efface pas la vue d'un texte vide.

**La sensibilité.** Le corps nouveau a été faussé d'une façon à la fois (`mutations6g.py`, trente-trois mutations), et le banc définitif rejoué sur quatre graines de 250 opérations, puis sur douze pour celles qu'il n'avait pas vues :

| | Mutation | Vue par le banc |
|---|---|---|
| M1 | un blanc ne dépasse plus le bord droit | oui, 4 graines sur 4 |
| M2 | une coupure après chaque cassant | oui, 1 sur 4 |
| M3 | pas de ligne vide après un retour final | oui, 4 sur 4 |
| M4 | le retour garde sa largeur | non : mutation équivalente (la largeur du retour n'est jamais additionnée : il finit sa ligne, et la justification l'écarte) |
| M5 | `SPACE_EXTRA` du port gardé | oui, 4 sur 4 |
| M6 | les blancs de fin comptent dans la justification | oui, 4 sur 4 |
| M7 | l'abscisse pas bornée au bord droit | oui, 2 sur 4 |
| M8 | le clic sans la demi-largeur | oui, 3 sur 4 |
| M9 | le clic après le retour de fin de ligne | oui, 4 sur 4 |
| M10 | la plage pas étendue au bord gauche à un début de ligne | oui, 2 sur 4 |
| M11 | la plage qui finit au début d'une ligne la prend | sur 12 graines : 4 |
| M12 | les lignes d'avant le changement supposées intactes | oui, 3 sur 4 |
| M13 | les lignes d'après supposées intactes | oui, 1 sur 4 |
| M14 | les lignes ajoutées pas tracées | oui, 4 sur 4 |
| M15 | les lignes en trop pas effacées | oui, 4 sur 4 |
| M16 | le changement de sélection n'inverse pas la fin | oui, 2 sur 4 |
| M17 | `TE_SCROLL` ne déplace pas le `DEST_RECT` en H | oui, 4 sur 4 |
| M18 | `TE_INSERT` réduit la sélection à un point (l'ancien code) | oui, 4 sur 4 |
| M19 | le clic étendu ancré au début de la sélection | sur 12 graines : 3 |
| M20 | pas de double clic | oui, 4 sur 4 |
| M21 | rien entre deux cassants au double clic | oui, 1 sur 4 |
| M22 | `TE_SET_SELECT` sans remise dans l'ordre | oui, 4 sur 4 |
| M23 | le retour tracé | oui, 3 sur 4 |
| M24 | la police du port pas rendue | oui, 4 sur 4 |
| M25 | `TE_CUT` ne copie rien | oui, 4 sur 4 |
| M26 | un éditeur inactif clignote | oui, 2 sur 4 |
| M27 | la flèche haute reste sur la première ligne | oui, 2 sur 4 |
| M28 | l'interligne sans le `LEADING` | oui, 4 sur 4 |
| M29 | `CLICK_LOOP` ignorée | oui : le suivi ne finit pas (le banc est arrêté) |
| M30 | `TE_SET_TEXT` laisse la sélection allumée | oui, 4 sur 4 |
| M31 | `TE_UPDATE` montre la sélection d'un éditeur inactif (l'ancien code) | oui, 1 sur 4 |
| M32 | `TE_DELETE` supprime aussi sans sélection | oui, 4 sur 4 |
| M33 | l'abscisse pas bornée au bord gauche | sur 12 graines : 1 |

Au fil du travail, le tirage a été renforcé quand une mutation échappait : des suites de blancs et des vues qui dépassent le `DEST_RECT` à droite (M7), un clic étendu une fois sur deux quand il y a une sélection (M19), des `DEST_RECT` plus étroits qu'un caractère, la sélection de tout le texte, des copies de plus de 256 caractères (pour la couverture).

**Un défaut du corps nouveau** a été trouvé par la campagne large, à la graine 55 : en `CR_ONLY`, une ligne justifiée à droite plus large que le `DEST_RECT` a un décalage négatif, et une position pouvait tomber à gauche du bord gauche. Inverser `A .. M` puis `M .. B` ne revenait plus à inverser `A .. B`, et l'inversion par différence laissait des traces. L'abscisse est maintenant ramenée entre les deux bords (`X_DE` ; M33 l'éprouve). **Trois défauts du banc lui-même** : un compteur de pixels sur 32 bits, débordé vers la 49e graine ; un collage de 796 caractères qui dépassait la taille du modèle ; une poignée nulle (`NEW_STRING("")`) que le banc passait à `TE_SET_TEXT`, ce qui a montré que `TE_SET_TEXT` ne l'acceptait pas (corrigé dans le corps).

**La couverture** (gcov, `couverture6g.sh`, 12 graines de 600 opérations) : 708 des 719 lignes exécutables du corps sont exécutées. Les onze autres :
- les bornes extrêmes de `BORNE` (± 32 000) et un clic au-delà de la position 32 767 : inatteignables avec les textes du banc ;
- dans `TE_IDLE`, le curseur qui reste visible quand la souris a bougé : sous Xvfb, elle ne bouge pas ;
- `TE_FROM_SCRAP` et `TE_TO_SCRAP`, qui ne font rien ;
- l'agrandissement du TEScrap par `TE_SET_SCRAP_LENGTH` : le banc ne fait que le raccourcir (le contenu au-delà serait indéfini).

## 6g.9 La régression

`tout.sh` sur le système du lot 6g :
- les 40 scénarios : 37 restent vivants, et `arret`, `barres` et `refus` finissent sur le code 0, comme attendu ;
- les persistances 2 à 7 : deux sessions chacune, code 0 ;
- le banc du catalogue : 63 puis 11 contrôles réussis, aucun échec.

Les consoles ne montrent que les exceptions voulues de Bonjour (`application`, `multiprogramme`).

Une première régression, faite avant la correction de `DRAW_DIALOG`, a montré le défaut du dialogue (6g.7). Six de ses scénarios n'avaient pas démarré (« cannot open DISPLAY ») : les mutations, jouées en même temps, chargeaient la machine, et Xvfb ne redémarrait pas à temps. La régression a été refaite seule.

**Les captures.** Les 347 captures des scénarios ont été comparées pixel à pixel à celles du lot 6f. 75 diffèrent :
- l'heure de l'Horloge, les dates des fenêtres d'information, le clignotement du point d'insertion (comme aux lots précédents) ;
- l'interligne : les textes de plusieurs lignes des alertes et des dialogues (« Au sujet de KALINDA », « Remplacer ? », Initialiser, Éteindre…) ont une ligne tous les 16 points au lieu de 15 ; aucun n'est coupé par sa boîte ;
- la zone de Bonjour : « Ma zone : 250 Ko libres » au lieu de 249 (`TE_NEW` alloue une table de 64 lignes au lieu de 256) ;
- le dialogue Enregistrer : le nom proposé, « Copie de Lettre », apparaît choisi, comme sur le Macintosh. Il ne l'était pas : l'activation se faisait sous la découpe du dernier élément (6g.7) ;
- une alerte d'Éteindre (`barres`) coupe sa première ligne après « fin. » au lieu d'avant : le mot tient tout juste, et le blanc qui le suit ne compte plus dans la largeur (6g.1).

## Restes, pour les lots suivants

- Le presse-papiers du Finder recopie lui-même le TEScrap dans la poignée de son éditeur, puis appelle `TE_SET_TEXT` (lot 5h) : `TE_INSERT` sur un éditeur neuf marche maintenant, le contournement pourrait être retiré.
- La table des lignes est refaite du début à chaque modification : c'est sans conséquence pour les textes de KALINDA (des noms, des champs de dialogue, le presse-papiers). Pour un long texte, il faudrait reprendre au début du paragraphe touché.
- `TE_SET_TEXT` partage la poignée du texte au lieu de la recopier (point à valider 3).
- `TE_FROM_SCRAP`, `TE_TO_SCRAP` : il n'y a pas de gestionnaire du presse-papiers.

## Points à valider

1. **L'interligne** est maintenant `ASCENT + DESCENT + LEADING` (16 points en Chicago 12, au lieu de 15) : les textes de plusieurs lignes des alertes et des dialogues sont plus aérés d'un point par ligne. La ligne de base reste à `ASCENT + LEADING` sous le haut de la ligne. Le Macintosh la met à `ASCENT`, le `LEADING` étant en bas : le suivre remonterait d'un point tous les textes des champs et des alertes.
2. **La ligne coupée** : le point d'insertion à la fin d'une ligne coupée sans retour s'affiche au début de la ligne suivante, comme sur le Macintosh. Un clic à droite d'une telle ligne y place donc le point d'insertion.
3. **`TE_SET_TEXT`** partage la poignée reçue, comme avant, au lieu de recopier le texte comme `TESetText`. Les dialogues échangent les textes de leurs champs par ce partage ; le changer demanderait de reprendre les dialogues.
4. **`TE_UPDATE`** efface toute la zone demandée dans la vue, y compris sous la dernière ligne, et `TEXT_BOX` efface sa boîte.
5. **Le trait d'insertion** reste allumé un intervalle après chaque frappe ou clic : il ne clignote pas pendant la frappe.
