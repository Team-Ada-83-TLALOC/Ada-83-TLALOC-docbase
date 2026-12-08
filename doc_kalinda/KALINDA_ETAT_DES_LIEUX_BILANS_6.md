# KALINDA — État des lieux : bilans des lots 6a à 6i

Suite de `KALINDA_ETAT_DES_LIEUX.md` (§ 5), comme `KALINDA_ETAT_DES_LIEUX_BILANS.md` pour les lots 1 à 5h. Séparés après les lots 6e (6a à 6c), 6f (6d), 6g (6e), 6h (6f et 6g) et 6j (6h et 6i) pour garder l'état des lieux à une taille qu'on peut relire d'un seul tenant.

## 5 vicies septies. Bilan du lot 6a

**Revue de `MEMORY`**, la première de la revue module par module. Elle part d'un **banc de torture** (`scripts/essai_memory.sh`) : une zone, des opérations tirées au hasard (poignées, blocs fixes, tables typées, retailles, verrous, purges, compactions, procédure de gain de place), un modèle témoin du contenu, et après chaque opération le contrôle complet de la zone par `MEMORY.CONTROLE` (chaîne des blocs, maîtres, `IALLOC`, `CBFREE`). Avec le `MEMORY` du lot 5h, les dix premières graines échouent dès la création de la zone, et, ce contrôle retiré, avant la 34e opération ; avec le lot 6a, 660 graines et 4,2 millions d'opérations passent.

**Erreurs.** `ERR := MEMORY_FULL` n'affectait qu'une variable entière (et `MEMORY_FULL` n'avait pas de valeur) : le traitement continuait. `ERREUR` note le code puis lève `STORAGE_ERROR` quand il n'y a plus de place (zone et bloc intacts), `CONSTRAINT_ERROR` pour un mauvais usage. Les codes sont des constantes aux valeurs d'Inside Macintosh (−108 à −117). Les échecs muets de `SET_HANDLE_SIZE` et `SET_PTR_SIZE` (l'appelant écrivait au-delà de son bloc ; un bloc fixe agrandi écrasait la zone), le `null` de `NEW_HANDLE`, les `CZ( 0 )` de `NEW_PTR`, `NEW_ZONE`, `REALLOC_HANDLE` et `MORE_MASTERS` deviennent `STORAGE_ERROR`. `GET_HANDLE_SIZE` d'une poignée vide rend 0 (c'était une violation d'accès), et celle d'une ressource de la ROM sa longueur.

**Corruptions.**
- `IALLOC`, le point de départ des allocations, pouvait tomber dans les données d'un bloc agrandi ou dans la place que `DEGAGE_LES_MOBILES` immobilise : la recherche partait d'une fausse en-tête, et pouvait allouer deux blocs l'un sur l'autre. `RECADRE_IALLOC` est appelé après chaque fusion ou agrandissement.
- `DEGAGE_LES_MOBILES` en échec laissait un bloc fixe perdu ; le bloc qu'elle déplace est verrouillé pendant qu'on lui cherche une place, et garde ses attributs et sa taille en octets.
- `ESPACE_VIDE` n'était pas tenu par la retaille : `GET_HANDLE_SIZE`, dont se sert le Resource Manager, rendait l'ancienne taille.

**Comptes.** `CBFREE` (`FREE_MEM`) était faux de 32 octets dès la création, puis dérivait sur cinq chemins ; il est exact.

**Purge.** Le trou fait par la purge est pris ; la recherche par tous moyens compacte de nouveau après une purge, puis appelle la procédure de gain de place.

**Interface.** `SET_HANDLE_SIZE` a le profil de la spécification (`H :HDL`) ; `TABLES.SET_HANDLE_SIZE` d'une table purgée n'est plus refusé si elle est verrouillée et garde ses attributs ; `TABLES.REALLOC_HANDLE` ne détruit plus la poignée ; `GZ_SAVE_HND` passe par la table (entrée 29), une application lisait sa copie nulle. `MAX_BLOCK`, `MAX_MEM` et `COMPACT_MEM` rendent la taille allouable.

`doc/KALINDA_APPLICATIONS.md` a un paragraphe « Mémoire » (section 1). Régression : 40 scénarios, persistances 2 à 7 et catalogue sans défaut ; seules les exceptions voulues de Bonjour.

**Reste.**
- `MOVE_HHI` est vide ; la procédure d'avertissement de purge n'est jamais appelée (à voir avec `RESOURCES` : une ressource purgeable modifiée peut-elle être perdue ?) ; pas de `MEM_ERROR`.
- `VALIDATION_ZONE` (déverminage) pourrait reprendre les contrôles de `MEMORY.CONTROLE`.
- Les fonctions `MEMCPY` et `MEMCMP` en commentaire dans `memory.adb` (§ 4) : elles servaient à un GNAT sans runtime ; à garder pour les cibles nues gelées ou à retirer.
- ~~Prochaine étape : la revue de `DRAW`~~ (lot 6b, en cours).

## 5 vicies octies. Bilan du lot 6b

**Revue de `DRAW`, première partie : les régions.** L'inventaire de `DRAW` (116 routines, trois corps séparés) et le plan de sa revue en cinq lots (6b à 6f) sont dans `KALINDA_LOT_6B.md`. Ce lot part d'un banc, `scripts/essai_regions.sh`. Il fait tourner six régions et leur modèle en pixels, avec des opérations tirées au hasard :
- `RECT_RGN`, les quatre opérations ensemblistes (destination égale à une source comprise), `OFFSET_RGN`, `INSET_RGN` ;
- `OPEN_RGN` avec des cadres ou un chemin de `LINE_TO`, puis `CLOSE_RGN` ;
- un damier ;
- les questions.

Après chaque opération, le banc décode chaque région lui-même, la compare au modèle et contrôle sa forme normale. En fin de graine, il vérifie la place libre. Avec le `DRAW` du lot 6a, 30 graines sur 30 échouent avant la 7e opération ; avec le lot 6b, 200 graines et 600 000 opérations passent, et le calcul des régions est couvert à 99,8 %.

**Points.** `DECOMPOSE` débordait pour un `H` négatif, et `TRIER` mélangeait les lignes (bit 15 inversé sur un `H` signé). `POINT_2D` = V × 65536 + H, H signé, se trie directement.

**`CLOSE_RGN`.**
- `FABRIQUER` lisait au-delà du dernier point collecté ; `ELIMINER_LES_REDONDANTS` sortait de la table. La première est réécrite, la seconde passe par une pile.
- Sans point, le collecteur n'était pas libéré et `RGN_SAVE` restait.
- Seul `FRAME_RECT` ajoute son contour à la région (QuickDraw) ; `PAINT_RECT` et les autres verbes ne l'ajoutent plus.

**Forme normale.** Rectangle sans données, vide en `((0,0),(0,0))`, cadre au plus juste. Elle est tenue par `NORMALISER` (nouvelle) dans `FABRIQUER` et `TRANSFEREREGION`. `OFFSET_RGN` ne déplace plus une région vide.

**Opérations.**
- `COEUR_XOR` recevait résultat et temporaire intervertis, et laissait des lignes vides.
- Les tables de travail (1024 valeurs) sont à la mesure des sources. Un débordement est repris avec la plus grande table, puis `STORAGE_ERROR`.
- `INSET_RGN` est réécrit : il écrivait dans la région qu'il lisait.

**Questions.**
- `PT_IN_RECT` exclut le bord droit et le bord bas (Inside Macintosh).
- `PT_IN_RGN` lisait la région au lieu du cumul ; elle compte maintenant la parité des points d'inversion.
- `RECT_IN_RGN` est vrai si un pixel est commun (c'étaient les deux coins).
- `PT_2_RECT` normalise.

**Blocs qui bougent.** `COPY_RGN`, `FABRIQUER`, `DEVELOPPE_EN_POINTS` et `AJOUTE_SEGMENT` renommaient un bloc au travers d'une allocation. Le port graphique, renommé dans 37 routines de `DRAW`, est verrouillé par `INIT_PORT`, comme un GrafPort du Macintosh.

Ni la spécification ni la table de `DRAW` ne changent : les applications n'ont pas à être reconstruites. Régression : 40 scénarios, persistances 2 à 7 et catalogue sans défaut ; seules les exceptions voulues de Bonjour.

**Reste.**
- ~~`FRAME_RGN` et `STD_RGN` pendant `OPEN_RGN`~~ (lot 6c) ; les lignes obliques dans une région, pas encore au banc (lot 6d, avec les polygones).
- `EQUAL_RECT` manque dans l'interface (il changerait la table).
- `TRANSFERT_RGN_MASQUE_NON_PROTEGE` (lot 6e) et la police (lot 6f) renomment encore un bloc au travers d'une allocation.
- La tâche `X11_INPUT.LISTEN` ne s'arrête pas sans une première entrée.
- ~~Prochaine étape : le lot 6c, le tracé~~ (lot 6c, livré).

## 5 vicies novies. Bilan du lot 6c

**Revue de `DRAW`, deuxième partie : le tracé.** Le lot commence par `GET_PIXEL`, qui rendait toujours FAUX : elle lit maintenant le pixel de l'écran (par le pilote vidéo) ou d'un plan en mémoire. Le banc `scripts/essai_trace.sh` trace au hasard dans une zone de l'écran et garde un modèle des pixels, calculé sans `DRAW`. Il tire au hasard :
- les cinq verbes sur des rectangles, des ovales, des rectangles arrondis et des régions ;
- des lignes ;
- la plume (taille, mode, motif), les motifs du fond et du remplissage ;
- des découpes et des visibilités rectangulaires ou quelconques ;
- la plume cachée ;
- des cadres pendant `OPEN_RGN`.

Après chaque tracé, il relit le rectangle de la forme et des pixels pris au hasard. Avec le `DRAW` du lot 6b, 30 graines sur 30 échouent ; avec le lot 6c, 12 graines et 7 200 opérations passent (42 millions de pixels relus), et tout le nouveau code de tracé est exécuté.

**Un cœur commun.** Chaque forme devient une région en coordonnées locales. Elle est réduite au cadre du plan, au `PORT_RECT`, à la visibilité et à la découpe, puis remplie avec le motif et le mode du verbe (Inside Macintosh I-153). Une visibilité ou une découpe nulle (port fait par `INIT_PORT` seul) ne restreint rien ; avant, tout tracé la déréférençait. Le remplissage d'une région a une table de travail à sa mesure (elle était de 512 valeurs).

**Formes.**
- L'ovale : les pixels dont le centre est dans l'ellipse inscrite, calculés en `LONG_LONG` ; `STD_OVAL` ne traçait rien.
- Le rectangle arrondi : l'ovale des coins promené dans le rectangle ; `STD_RRECT` était vide, et la taille des coins se perdait.
- La ligne : le segment de Bresenham, chaque pixel élargi de la plume. Les pentes étaient calculées en `FIXED`, qui est un entier : lignes fausses et `CONSTRAINT_ERROR`.
- Le cadre : la forme moins la forme rentrée de la plume. `FRAME_RECT` comparait la plume au rectangle déjà découpé, et un cadre en partie caché devenait un rectangle plein.
- Pendant `OPEN_RGN`, les cadres d'ovale, de rectangle arrondi et de région entrent dans la région en construction.

**Pilote vidéo.** Le mode `NOT_SRC_BIC` lisait le motif sans le modulo 8.

Ni la spécification ni la table de `DRAW` ne changent : les applications n'ont pas à être reconstruites. Régression : 40 scénarios, persistances 2 à 7 et catalogue sans défaut ; seules les exceptions voulues de Bonjour. Les 347 captures des scénarios, comparées pixel à pixel à celles du lot 6b, ne diffèrent que par les heures, les dates et le clignotement du point d'insertion.

**Reste.**
- ~~Les arcs et `PT_TO_ANGLE`, les polygones et les lignes obliques dans une région~~ (lot 6d).
- Tout tracé va à l'écran, quel que soit le plan du port (lot 6e) ; `SCROLL_RECT` : test inversé et mode d'effacement (lot 6e).
- `MOVE_PORT_TO` change le `PORT_RECT` au lieu du cadre du plan (lot 6f).
- Le motif est aligné sur l'écran, non sur le plan du port ; les ovales plus grands que 32 767 pixels ne sont pas pris en charge.
- ~~Prochaine étape : le lot 6d~~ (livré).

## 5 tricies. Bilan du lot 6d

**Revue de `DRAW`, troisième partie : polygones, arcs, reports.** Presque tout ce que touche ce lot était un bouchon : `OPEN_POLY` rendait `null`, les arcs et les polygones ne traçaient rien, `PT_TO_ANGLE` et `RANDOM` rendaient 0, les `MAP_*` ne faisaient rien. Personne ne s'en servait dans le système : aucun écran des scénarios ne change, et tout est prouvé au banc `scripts/essai_trace.sh`, étendu de 12 à 18 sortes d'opérations.

**Les régions de lignes.** Une ligne enregistrée pendant `OPEN_RGN`, ou une arête de polygone, est un escalier : sur chaque ligne de pixels, elle laisse à sa droite les pixels dont le centre est à droite de l'arête ou dessus (règle « haut-gauche »). `SAVE_IN_RGN`, qui calculait en `FIXED` (un entier), est retirée. Le collecteur est passé en paramètre (`AJOUTE_POINTS`) et grandit de moitié ; `REGION_DU_COLLECTEUR` sert à `CLOSE_RGN`, aux polygones et à `MAP_RGN`.

**Les polygones** sont enregistrés par les lignes pendant `OPEN_POLY`. Le cadre rejoue les lignes (sans refermer, comme sur le Macintosh). Les autres verbes remplissent la région du polygone fermé, par la parité, sur les seules lignes visibles. `FILL_POLY` posait son motif sur une copie du port. Le Pascal d'`UNPROTECTED_FILL_CONVEX_POLYGON` est retiré.

**Les arcs** sont l'ovale dans un secteur `[début, début + étendue[`. Les angles sont rapportés au rectangle (45° au coin), par une table des sinus arrondis à 2⁻²⁴ et des produits vectoriels en `LONG_LONG`. Le cadre d'un arc n'entre pas dans une région en construction (Inside Macintosh). `PT_TO_ANGLE` rend l'angle du secteur d'un degré qui contient le point.

**Les reports** : `MAP_PT` (partie entière par défaut), `MAP_RECT`, `MAP_RGN` (chaque point d'inversion reporté, la région refaite), `MAP_POLY`, `SCALE_PT` (au moins (1, 1)). **`RANDOM`** : le générateur de Lehmer ; la graine est une globale de programme (`RAND_SEED`), à 1 au départ. **`STUFF_HEX`** écrit les octets d'une chaîne hexadécimale.

**Le banc.** 12 graines de 600 opérations et 46 millions de pixels relus passent ; le banc des régions aussi. Les mutations essayées (escalier, fermeture du polygone, partie entière, `RANDOM`, `STUFF_HEX`, rayon de fin) sont vues dès les premières opérations, sauf deux mutations équivalentes. Celle d'un intervalle d'arc n'était vue qu'une fois sur trois : le banc tire maintenant des carrés, des multiples de 45° et souvent l'inversion, et la voit. Le banc a trouvé un défaut pendant le lot : `MAP_RGN` d'un rectangle vers une destination retournée donnait une région vide. Toutes les lignes des routines nouvelles sont exécutées, sauf deux gardes qu'on n'atteint pas.

Ni la spécification ni la table de `DRAW` ne changent : les applications n'ont pas à être reconstruites. Régression : 40 scénarios, persistances 2 à 7 et catalogue sans défaut ; seules les exceptions voulues de Bonjour ; les 347 captures ne diffèrent de celles du lot 6c que par les heures, les dates et le point d'insertion.

**Reste.**
- Une application ne peut pas encore changer la graine de `RANDOM` (à décider : une entrée d'interface, avec `EQUAL_RECT`).
- Une région enregistrée a au plus 16 383 points d'inversion : une grande forme oblique enregistrée lève `STORAGE_ERROR`.
- Points à valider : la règle des pixels des polygones et des arcs, la troncature de `PT_TO_ANGLE`, la plume remise à sa place par `FRAME_POLY` (`KALINDA_LOT_6D_SUITE.md`, à la fin).
- ~~Prochaine étape : le lot 6e, les transferts de bits et le tracé dans un plan en mémoire~~ (livré).

## 5 tricies semel. Bilan du lot 6e

**Revue de `DRAW`, quatrième partie : transferts de bits, tracé en mémoire, défilement.** Un port pouvait déjà viser un plan en mémoire (`SET_PORT_BITS`), mais tout allait à l'écran, aux coordonnées du plan. `COPY_BITS` ne mettait pas à l'échelle, ne copiait rien d'une mémoire à une mémoire ni au travers d'une découpe quelconque, et copiait de l'écran sans le mode. `COPY_MASK` avait les mêmes manques et une région jamais allouée. `SCROLL_RECT` ignorait son rectangle, ne déplaçait rien avec une découpe quelconque et effaçait dans le mode de la plume.

**Le tracé en mémoire.** `REMPLIR_RECT` et `REMPLIR_RGN`, par où passent toutes les formes, écrivent dans le plan quand il n'est pas l'écran (`APPLIQUE`, la table des huit modes). Le motif est calé sur le coin du plan, comme à l'écran.

**Le moteur des transferts** (`STD_PROCS.TRANSFERER`), d'après Inside Macintosh :
- le résultat est découpé par le cadre du plan destination et la région de masque, et comme tout tracé si la destination est le plan du port ;
- le pixel destination prend le pixel source reporté (divisions entières) ; un pixel sans source, ou dont le masque de `COPY_MASK` vaut 0, ne change pas ;
- la source et le masque sont copiés d'abord, si bien qu'un recouvrement est sans effet ;
- l'écran est écrit par ligne (`WRITE_LINES`, ou `WRITE_MASKED_LINES`), un plan en mémoire pixel par pixel.

`COPY_BITS`, `COPY_MASK` et `SCROLL_RECT` (`STD_PROCS.DEFILER`) l'appellent ; les écritures sans protection et l'ancien transfert masqué sont retirés.

**Pilote vidéo.** Dans les écritures masquées, les modes `OR`, `BIC` et leurs inverses n'avançaient pas sur un pixel du masque qui ne changeait pas : la suite de la ligne était décalée (le curseur, en `SRC_COPY`, ne le montrait pas).

**Le banc** `essai_trace` passe à 23 sortes d'opérations. Une graine sur trois trace dans un plan en mémoire. Il ajoute `COPY_BITS` (le plan du port vers lui-même, un plan source vers le port, le port vers un plan à part), `COPY_MASK` et `SCROLL_RECT`, contre un modèle en pixels. 12 graines de 600 opérations passent (43 millions de pixels relus), et le banc des régions aussi. Avec le système du lot 6d, les quatre premières graines échouent dès les premières opérations. Seize mutations sont vues ; l'une (la source relue en place) ne l'a été qu'après l'ajout de petits déplacements qui recouvrent la source. Toutes les lignes des routines nouvelles sont exécutées.

Ni la spécification ni la table de `DRAW` ne changent : les applications n'ont pas à être reconstruites. Régression : 40 scénarios, persistances 2 à 7 et catalogue sans défaut ; seules les exceptions voulues de Bonjour. Sur les 347 captures, comparées à celles du lot 6d, les heures, les dates et le point d'insertion mis à part, deux défauts visibles du lot 6d ont disparu. La flèche d'une barre de défilement d'une fenêtre de derrière débordait sur la barre de titre de la fenêtre de devant (`barres`). Les lettres d'une ligne de texte touchée par une alerte écrasaient son cadre (`refus`). Les deux venaient de l'ancien `COPY_BITS` d'une mémoire vers l'écran : il écrivait le rectangle d'avant la découpe par la visibilité.

**Reste.**
- `ROW_BYTES` n'est pas lu : un plan en mémoire est un `BITS_PLANE` tassé aux bornes de son cadre.
- Le moteur calcule chaque pixel ; une copie sans mise à l'échelle vers l'écran pourrait aller plus vite.
- `WRITE_MASKED_PAT_LINES` et `TRANSFER_LINES` n'ont plus d'appelant.
- Points à valider : la découpe de `COPY_BITS` par le `PORT_RECT`, la règle de mise à l'échelle, `COPY_MASK` qui met à l'échelle (« sans dilatation » dans `kalinda.ads`), le motif calé sur le coin du plan (`KALINDA_LOT_6E_SUITE.md`, à la fin).
- ~~Prochaine étape : le lot 6f, le texte, le curseur et les ports~~ (livré).

## 5 tricies bis. Bilan du lot 6f

**Revue de `DRAW`, cinquième et dernière partie : le texte, les polices, le curseur, les ports.** Le texte était tracé caractère par caractère, toujours en `SRC_COPY`, sans style ni `SPACE_EXTRA`, même la plume cachée. Le gestionnaire des polices figeait le style dans son cache, laissait `BOLD` sans valeur, levait `CONSTRAINT_ERROR` sur une police absente (taille 0, `APPL_FONT`) et sur son cache plein.

**Le texte.** `STD_TEXT` compose la chaîne dans deux plans : l'encre (les dessins en OU) et le cadre (leurs rectangles). Le style s'y applique : gras étalé d'une colonne, italique (la ligne `V` décalée de `plancher( −V / 2 )`), contour et ombre (l'élargi moins le dessin), souligné interrompu autour des jambages, surligné. L'encre passe ensuite au port par le moteur du lot 6e, avec le cadre pour masque et le mode du texte. L'avance d'un caractère compte le style et, pour un blanc, `SPACE_EXTRA`. La plume cachée avance sans tracer. Les mesures (`CHAR_WIDTH`, `STRING_WIDTH`, `TEXT_WIDTH`) sont cette avance, symbole manquant compris (elles comptaient −1 pour un caractère absent).

**Les polices.** `FM_SWAP_FONT` remplace la taille 0 par 12, `APPL_FONT` par Geneva, une taille absente par la plus proche (sans mise à l'échelle), une famille absente par le Chicago 12. Le style (`BOLD`, `ITALIC`, `SHADOW`, `EXTRA`) est calculé à chaque appel ; le cache recycle sa page la plus ancienne. `GET_FONT_INFO` compte le style.

**Le curseur** suit la règle du Macintosh : `( écran et non masque ) ou exclusif dessin` (l'inversion manquait là où le masque vaut 0). **`MOVE_PORT_TO`** déplace le cadre du plan, plus le `PORT_RECT` ; le port des fenêtres pose son `PORT_RECT` directement. **`INIT_PORT`** garde les régions d'un port déjà ouvert.

**Le banc** `essai_trace` passe à 27 sortes d'opérations : le texte (modèle écrit à part : polices, styles, modes, `SPACE_EXTRA`, plume cachée, mesures), `SET_ORIGIN` avant un tracé, `MOVE_PORT_TO`, `PORT_SIZE` et les conversions de coordonnées, le curseur (le banc ouvre le pilote de la souris). 12 graines de 600 opérations passent ; avec le système du lot 6e, les quatre premières graines échouent dès les premières opérations. Seize mutations sont essayées : treize sont vues, une est équivalente (la taille 0 : la ROM n'a qu'une taille par famille), et trois (l'ombre, le souligné, le symbole manquant) ne l'ont été qu'après le renforcement du tirage des styles et des caractères. Les premières campagnes ont aussi trouvé deux défauts du banc lui-même (le modèle de `DRAW_CHAR`, la plume des lignes après un texte).

Ni la spécification ni les tables de `DRAW` et de `FONTS` ne changent : les applications n'ont pas à être reconstruites. Régression : 40 scénarios, persistances 2 à 7 et catalogue sans défaut ; seules les exceptions voulues de Bonjour ; les 347 captures ne diffèrent de celles du lot 6e que par les heures, les dates et le point d'insertion : le texte composé d'un seul tenant donne les mêmes pixels.

**La revue de `DRAW`** (lots 6b à 6f) est terminée : toutes les routines de sa table sont écrites et passées au banc.

**Reste.**
- Pas de mise à l'échelle des polices ; `SPACE_EXTRA` en pixels entiers.
- Points à valider : le mode du texte par défaut (`SRC_COPY`, et non `SRC_OR`), la taille la plus proche sans mise à l'échelle, les règles des styles, `SPACE_EXTRA` en pixels, la découpe d'un port ouvert (`KALINDA_LOT_6F_SUITE.md`, à la fin). Validés par Vincent le 7 décembre 2026.
- ~~Prochaine étape : la revue de `TEXT_EDIT`~~ (lot 6g).

## 5 tricies ter. Bilan du lot 6g

**Revue de `TEXT_EDIT` : le corps réécrit**, donné en entier (`KALINDA_LOT_6G_MODULE_1.md` et `_2.md`), la spécification et la table de saut inchangées. Les défauts étaient de structure : deux recalculs des lignes aux conventions contraires (une ligne après un retour commençait sur le retour ; `RECAL_LINES` de signe variable), `CONSTRAINT_ERROR` dès que `RECAL_BACK` valait −1 (`TE_INSERT` sur un éditeur neuf, `TE_CUT` sans sélection), `TE_NEW` qui mettait la sélection en 1 sur un texte vide, un TEScrap de 256 caractères quelconques, la justification ignorée, le retour tracé, la sélection d'un éditeur inactif rallumée par `TE_UPDATE`, un clic étendu avant la sélection qui la réduisait à rien.

**Les conventions** (Inside Macintosh) : positions de 0 à la longueur ; table des lignes à `NLINES + 1` entrées ; une ligne se coupe après le dernier mot qui tient dans le `DEST_RECT`, les blancs pouvant dépasser, un mot trop long au caractère ; le retour termine sa ligne, n'est ni tracé ni mesuré, et un retour final est suivi d'une ligne vide. Une opération pose dans `IN_PORT` la police, le style, la taille et le mode de l'éditeur (pris par `TE_NEW`), `SPACE_EXTRA` à 0, verrouille l'éditeur et son texte, puis rend tout. Toute modification passe par `REMPLACER` : la sélection éteinte, le texte et la table refaits, seules les lignes changées retracées, la nouvelle sélection rallumée. La sélection est changée par différence (inverser `A .. M` puis `M .. B` revient à `A .. B`). Le clic pose une ancre (le point, le mot au double clic, le bout le plus loin au clic étendu) suivie jusqu'au relâchement, `CLICK_LOOP` pouvant l'arrêter. L'interligne compte le `LEADING` (16 points en Chicago 12) ; la ligne de base ne bouge pas.

**`DRAW_DIALOG`** réactivait son champ sous la découpe du dernier élément tracé : l'ancien `TEXT_EDIT` masquait le défaut en rallumant la sélection à chaque `TE_UPDATE`. Le champ est désactivé avant la boucle et réactivé après le retour à la découpe de départ.

**Le banc** `scripts/essai_texte.sh` : `TEXT_EDIT` seul, au hasard (25 sortes d'opérations, polices, styles, modes, rectangles, justifications), contre un modèle du texte, des lignes et de l'écran ; l'aire lue d'un `COPY_BITS` est comparée pixel à pixel à l'image du modèle tracée en mémoire. 120 graines de 600 opérations passent (7 milliards de pixels comparés). L'ancien corps échoue à la première opération de chaque graine. Trente-trois mutations : vingt-neuf vues sur quatre graines, trois autres sur douze (la plage qui finit au début d'une ligne, le clic étendu, la borne gauche de l'abscisse), une équivalente (la largeur du retour). Toutes les lignes exécutables du corps le sont, sauf onze inatteignables sous Xvfb ou vides. Les premières campagnes ont trouvé un défaut du corps nouveau (en `CR_ONLY` justifié à droite, une abscisse à gauche du bord défaisait l'inversion par différence) et trois du banc.

Ni la spécification ni la table de `TEXT_EDIT` ne changent : les applications n'ont pas à être reconstruites. Régression : 40 scénarios, persistances 2 à 7 et catalogue sans défaut ; seules les exceptions voulues de Bonjour. Sur les 347 captures, 75 diffèrent de celles du lot 6f : l'heure, les dates et le point d'insertion ; l'interligne de 16 dans les textes de plusieurs lignes des alertes ; 1 Ko de plus libre dans la zone de Bonjour (`TE_NEW` alloue moins) ; le nom proposé du dialogue Enregistrer apparaît choisi ; une ligne d'alerte garde « fin. », le blanc de fin ne comptant plus.

**Reste.**
- La table des lignes est refaite du début à chaque modification (sans conséquence pour les textes de KALINDA).
- Le presse-papiers du Bureau contourne encore `TE_INSERT` (lot 5h), qui marche maintenant.
- `TE_FROM_SCRAP`, `TE_TO_SCRAP` : pas de gestionnaire du presse-papiers.
- Points à valider : l'interligne et la ligne de base, le point d'insertion d'une ligne coupée, `TE_SET_TEXT` qui partage la poignée, `TE_UPDATE` qui efface toute la zone, le trait allumé pendant la frappe (`KALINDA_LOT_6G_SUITE.md`, à la fin). Validés par Vincent le 7 décembre 2026.
- ~~Prochaine étape : la revue de `FILES`~~ (lot 6h).

## 5 tricies quater. Bilan du lot 6h

**Revue de `FILES`**, la dernière de la revue module par module, avec la casse des noms réglée comme convenu le 7 décembre (§ 0). Texte en six documents (`KALINDA_LOT_6H.md`, `_SUITE.md` à `_SUITE_4.md`, `_BANC.md`).

**Les défauts.** Ils se montraient à la longue ou dans des cas que le Bureau évite.
- Un bloc de contrôle de fichier n'était jamais rendu : la 256e ouverture depuis le montage levait `CONSTRAINT_ERROR` ; deux chaînes étaient perdues à chaque ouverture, et à chaque démontage le cache (67 Ko), la table des blocs et une tâche.
- `MOUNT` ouvrait le catalogue avant l'arbre des extensions : un volume dont le catalogue a plus de trois extensions ne se remontait plus. La table des tiges de l'arbre des extensions dépassait le bloc (42 tiges de 16 octets).
- Deux chemins d'accès sur un fichier gardaient chacun leur fin, leurs extensions et leurs pages de cache : le dernier fermé écrasait au catalogue ce que l'autre avait alloué. Une page de cache reprise pouvait passer pour le bloc demandé.
- Sur un volume plein, une allocation s'arrêtait en route (compte des blocs libres faux), et une insertion au catalogue pouvait laisser une feuille hors de l'arbre.
- `INDEX` levait `CONSTRAINT_ERROR` au début d'un fichier, `SET_INDEX` ne pouvait pas y revenir et allouait des blocs au-delà de la fin ; `SET_SIZE` ne rendait rien.
- `FLUSH_VOL` n'écrivait ni les pages ni le catalogue des fichiers ouverts ; sur un volume éjecté, les opérations lisaient ou écrivaient le disque présent dans le lecteur ; quatre opérations gardaient le verrou du volume sur exception.
- `SET_F_INFO` écrivait la valence et l'identificateur lus plus tôt par l'appelant ; `SET_CAT_INFO` d'un dossier levait `CONSTRAINT_ERROR` ; `RENAME` laissait l'ancien nom au fichier ouvert, et acceptait de poser ou d'ôter le « # » ; `DELETE` d'un fichier ouvert sous « #NOM » détruisait « NOM » ; `CREATE` dans un dossier détruit laissait un orphelin ; la Corbeille vide avait une valence de 1.

**Les règles.** Les noms sont comparés à la casse près (`MAJUSCULE`, `MEME_NOM`, `CHERCHE_NOM`) dans `TRANSLATE`, `RENAME`, `CAT_MOVE` et `VOLNAMED`, les accents comptant. Les blocs de contrôle sont rendus (`LIBERE_FCB`), et `CONTROLE_FICHIER` lève `STATUS_ERROR` pour tout fichier qui n'est pas ouvert. Les chemins d'accès d'un fichier partagent son état (`PARTAGE`). Les pages du cache sont repérées par le bloc du disque. `SYNC_ALLOCATE` contrôle la place avant d'allouer, et `BTRESERVE` assure les nœuds d'une insertion avant qu'elle commence. La marque va de 0 à la fin (`NATURAL`). `RACCOURCIT` rend les blocs. `REPORTE_AU_CATALOGUE` et `SYNC_FLUSH` écrivent un volume cohérent, à `FLUSH_VOL` et à la fermeture d'un fichier modifié. `EN_LIGNE` lève `VOLOFFLINE`. Une écriture par un chemin `IN_FILE` lève `MODE_ERROR`.

**Le banc** `scripts/essai_fichiers.sh` : `FILES` seul, au hasard (18 sortes d'opérations, noms qui se heurtent à la casse près, plusieurs façons de désigner un élément, plusieurs chemins sur un fichier, volume plein, arrêt sans démonter), contre un modèle de l'arbre, des contenus et des marques ; une exécution par graine sur un volume neuf. **Le vérificateur** `scripts/verifie_volume.py` lit ensuite l'image du volume sans passer par `FILES` : B-arbres, catalogue, extensions, carte des blocs. Campagne : 120 graines, 164 000 opérations, 46 113 refus prévus, 120 volumes cohérents ; le lot 6g échoue à toutes les graines ; 37 mutations vues sur 40 (`mutations6h.py`).

La spécification change (`INDEX` et `SET_INDEX` en `NATURAL`) : les applications sont à reconstruire. Le format du disque ne change pas. Régression complète (40 scénarios, persistances 2 à 7, `essai_catalogue.sh`) sans défaut ; 347 captures comparées à celles du lot 6g, 45 différentes, toutes expliquées (heures et dates, une partie ressources qui n'occupe plus un groupe de trop, 1 Ko de plus dans la zone d'une application).

**Reste.**
- Le format du volume dépend de la disposition que GNAT donne à des types sans clause de représentation complète (`DSK_VOL_INFO`, `VOL_INFO`, `TREE`, `NODE`, `FINFO`) : à fixer avant TLALOC.
- La copie d'un `FILE_TYPE` fermé dont le bloc a été repris ; `UNMOUNT` avec des fichiers ouverts ; `EJECT` d'un volume déjà hors ligne ; les noms de plus de 31 caractères coupés ; 32 767 identificateurs.
- Les performances (traduction à chaque accès au cache, parcours du dossier quand la clé exacte manque, énumération par indice).
- Points à valider : la marque en `NATURAL`, les détails de la règle de la casse, le partage entre chemins d'accès, `MODE_ERROR`, `VOLOFFLINE`, `CLOSE` qui écrit le volume, `SET_SIZE` qui rend les blocs, le « # » de tête (`KALINDA_LOT_6H_BANC.md`, à la fin). Validés par Vincent le 7 décembre 2026 ; le format du volume est reporté à plus tard.
- La revue module par module convenue le 5 décembre est terminée. ~~La suite est à convenir~~ : les entrées en attente de `DRAW` (lot 6i), puis la revue de `RESOURCES`.

## 5 tricies quinquies. Bilan du lot 6i

**Trois entrées d'interface dans `DRAW`**, en attente depuis les lots 6b et 6d pour ne changer sa table qu'une fois (116 à 119 entrées) : `EQUAL_RECT` (les quatre côtés comparés, comme `EqualRect`), `SET_RAND_SEED` et `GET_RAND_SEED` (la graine de `RANDOM` du programme courant ; une graine hors de 1 à 2³¹ − 2 y est ramenée). Texte : `KALINDA_LOT_6I.md`. Les applications sont à reconstruire, comme après le lot 6h. Le banc `essai_trace` les essaie (12 graines de 600 opérations, trois mutations vues) ; régression complète sans défaut, les 347 captures ne diffèrent de celles du lot 6h que par les heures et les dates.

**Reste.**
- Points à valider : la graine ramenée plutôt que refusée, les noms des deux entrées (`KALINDA_LOT_6I.md`, à la fin) ; les quatre points du lot 6e y sont rappelés.
- Points validés par Vincent le 7 décembre 2026 (avec ceux du lot 6e).
- ~~Prochaine étape : la revue de `RESOURCES`~~ (lot 6j).
