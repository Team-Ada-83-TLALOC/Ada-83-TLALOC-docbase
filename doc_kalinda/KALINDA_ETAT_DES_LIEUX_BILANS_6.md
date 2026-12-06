# KALINDA — État des lieux : bilans des lots 6a à 6c

Suite de `KALINDA_ETAT_DES_LIEUX.md` (§ 5), comme `KALINDA_ETAT_DES_LIEUX_BILANS.md` pour les lots 1 à 5h. Séparés après le lot 6e pour garder l'état des lieux à une taille qu'on peut relire d'un seul tenant.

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
