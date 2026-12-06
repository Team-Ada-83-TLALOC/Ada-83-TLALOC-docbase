# KALINDA — Passation de session (après le lot 6e)

Document pour reprendre le travail dans une nouvelle session. L'état du système est décrit dans `KALINDA_ETAT_DES_LIEUX.md`, et les lots dans les `KALINDA_LOT_*.md`.

## 1. Où en est-on

- Les lots 5g et 5h sont livrés (5 décembre 2026) ; Vincent les a poussés (commit « perfectionnements lot 5H »).
- **Le lot 6a est livré le même jour : la revue de `MEMORY`**, première de la revue module par module. Texte en trois documents (`KALINDA_LOT_6A.md`, `KALINDA_LOT_6A_SUITE.md`, `KALINDA_LOT_6A_BANC.md`), `KALINDA_LOT_6A.patch` et la planche `KALINDA_LOT_6A.png`. Il apporte un banc de torture, `scripts/essai_memory.sh`.
- Vincent a poussé le lot 6a (commit « revue MEMORY faite lot 6A »).
- **Le lot 6b est livré le même jour : la revue de `DRAW`, première partie, les régions.** Texte en deux documents (`KALINDA_LOT_6B.md`, `KALINDA_LOT_6B_SUITE.md`), `KALINDA_LOT_6B.patch` et la planche `KALINDA_LOT_6B.png`. Il apporte un banc, `scripts/essai_regions.sh`, et le plan de la revue de `DRAW` en cinq lots (6b à 6f, voir le début de `KALINDA_LOT_6B.md`).
- **Le lot 6c est livré le 6 décembre 2026 : la revue de `DRAW`, deuxième partie, le tracé.** Texte en deux documents (`KALINDA_LOT_6C.md`, `KALINDA_LOT_6C_SUITE.md`), `KALINDA_LOT_6C.patch` et la planche `KALINDA_LOT_6C.png`. Il apporte `GET_PIXEL` et un banc, `scripts/essai_trace.sh`. Les arcs et `PT_TO_ANGLE` sont reportés au lot 6d, avec les polygones (plan revu au début de `KALINDA_LOT_6C.md`).
- Vincent a poussé le lot 6b (commit « revue draw régions »).
- **Le lot 6d est livré le 6 décembre 2026 : la revue de `DRAW`, troisième partie, polygones, arcs et reports.** Texte en deux documents (`KALINDA_LOT_6D.md`, `KALINDA_LOT_6D_SUITE.md`), `KALINDA_LOT_6D.patch` (à appliquer après celui du lot 6c) et la planche `KALINDA_LOT_6D.png`. Il étend le banc `essai_trace` et laisse quatre points à valider (fin de `KALINDA_LOT_6D_SUITE.md`).
- Après le lot 6d, Vincent a tout mis à jour et validé les quatre points du lot (`SET_RAND_SEED` et `GET_RAND_SEED` viendront avec `EQUAL_RECT`, en une seule modification de la table de `DRAW`).
- **Le lot 6e est livré le 6 décembre 2026 : la revue de `DRAW`, quatrième partie, transferts de bits, tracé dans un plan en mémoire et défilement.** Texte en deux documents (`KALINDA_LOT_6E.md`, `KALINDA_LOT_6E_SUITE.md`), `KALINDA_LOT_6E.patch` (à appliquer après celui du lot 6d) et la planche `KALINDA_LOT_6E.png`. Il étend le banc `essai_trace` et laisse quatre points à valider (fin de `KALINDA_LOT_6E_SUITE.md`).
- **Étape suivante convenue** : la suite de la revue, dans cet ordre :
  1. ~~`MEMORY`~~ (lot 6a) ;
  2. `DRAW` : ~~les régions~~ (lot 6b), ~~le tracé et `GET_PIXEL`~~ (lot 6c), ~~les polygones, les lignes obliques dans une région, les arcs, `PT_TO_ANGLE` et `MAP_*`~~ (lot 6d), ~~les transferts de bits, le tracé dans un plan en mémoire et `SCROLL_RECT`~~ (lot 6e), puis le texte, le curseur et les ports (6f) ;
  3. `TEXT_EDIT` (avec `TE_INSERT` sur un éditeur neuf) ;
  4. `FILES`, avec la question de la casse des noms.
- **Méthode éprouvée au lot 6a**, à reprendre pour les modules suivants quand c'est possible : un banc hors système qui exerce le module seul, au hasard, contre un modèle témoin, avec un contrôle de cohérence de ses structures après chaque opération ; puis la correction jusqu'à ce que le banc passe ; puis la régression complète. Le lot 6b l'a reprise pour les régions de `DRAW`, le lot 6c pour le tracé (le banc relit l'écran par `GET_PIXEL`), le lot 6d pour les polygones, les arcs et les reports. **Vérifier aussi que le banc voit les erreurs** : fausser le code de quelques façons (une mutation à la fois) et regarder le banc échouer. Au lot 6d, cela a montré que les arcs n'étaient pas assez éprouvés (il fallait des carrés et des multiples de 45°) ; au lot 6e, qu'un recouvrement en mémoire n'était pas tiré (`mutations6e.py`).

## 2. Démarrer la nouvelle session

1. **Le dépôt.** Cloner `Team-Ada-83-TLALOC/ada-83-kalinda`. Il doit contenir le lot 6e appliqué et poussé par Vincent. Sinon, partir du dernier commit poussé et appliquer dans l'ordre les patchs qui manquent (`KALINDA_LOT_6C.patch`, `KALINDA_LOT_6D.patch`, `KALINDA_LOT_6E.patch` ; `git apply`, depuis la racine ; le lot 6b est poussé).
   - Le dépôt n'a qu'une branche, `main`. Après le clonage, créer `git branch lot6e` sur le commit du lot 6e, puis travailler sur une branche `lot6f`.
   - Les sessions précédentes pouvaient lire le dépôt, mais pas y pousser : l'application GitHub Claude n'est pas installée pour l'organisation. Les lots passent donc par Vincent. Les commits des lots 6a à 6e n'ont été faits que dans le clone de la session, pour produire le patch.
   - Ne pas committer l'exécutable reconstruit, ni `essai_memory`, ni `essai_regions_x86_64_X11`, ni `essai_trace_x86_64_X11` (dans le `.gitignore`).
2. **Les outils.** La session du lot 6e en a fait `outils_claude_6e.tar.gz` (voir son `LISEZMOI.md`) :
   - les recopier dans `/home/claude/tools` ;
   - créer les liens `/home/claude/team-ada-83-tlaloc/ada-83-kalinda` **et** `/home/claude/ada-83-kalinda` vers le clone (les scripts y sont écrits en dur ; `tout.sh` passe par le second pour le catalogue) ;
   - mettre à jour `BASE, CIBLE` dans `blocs_diff.py` (`"lot6e", "lot6f"`).

   Les outils nouveaux du lot 6e : `fix6e.py` (les corrections du lot, rejouables depuis le lot 6d), `fix6e_banc.py` (l'extension du banc), `mutations6e.py` (les seize mutations, jouées une à une par le banc), `couverture6e.sh` (le banc sous gcov), `compare6e.sh` (captures de scénarios comparées à une régression précédente), `demo6e.adb` et `demo6e.sh` (la démonstration de la planche), `planche6e.sh` et `lot6e_modele.md`.

   Les outils nouveaux du lot 6d : `fix6d.py` (les corrections du lot, rejouables depuis le lot 6c ; il retire à la fin les blancs finaux des lignes que `git diff` voit ajoutées, ce qui couvre les lignes déplacées), `fix6d_banc.py` (l'extension du banc), `demo6d.adb` (les formes du lot, pour la planche), `planche6d.sh` et `lot6d_modele.md`.

   Les outils nouveaux du lot 6c : `fix6c.py` (les corrections de `DRAW` du lot, rejouables depuis le lot 6b ; le banc et son script sont à part), `gdb_banc.sh` (joue un banc sous Xvfb et gdb, et donne la pile à chaque `__gnat_rcheck_`), `planche6c.sh` et `lot6c_modele.md`.

   Les outils nouveaux du lot 6b : `fix6b.py` (les corrections du lot, rejouables depuis le lot 6a ; il retire à la fin les blancs finaux des lignes changées, que `rb.py` reprend des originaux), `planche6b.sh` et `lot6b_modele.md`.

   Les outils nouveaux du lot 6a :
   - `rb.py` : `R( FICHIER, ANCIEN, NOUVEAU )` remplace un bloc repéré **à blancs près** (on peut le recopier d'une vue `expand -t10`) ; les lignes inchangées sont reprises à l'identique, les nouvelles converties en tabulations et alignées en colonne 121 ; une ligne qui commence par `--` en colonne 0 reste telle quelle. `RE( FICHIER, DEBUT, FIN, NOUVEAU )` remplace une plage de la ligne `DEBUT` à la ligne `FIN`. Codage et fins de ligne conservés ;
   - `fix6a.py` : toutes les corrections du lot 6a, rejouables depuis le lot 5h (`RACINE=/chemin python3 fix6a.py`) : un exemple de lot écrit comme un script ;
   - `planche6a.sh`, `lot6a_modele.md`.
3. **Les paquets** : `gnat-13` (GNAT 13.3, `-gnat83`), `libx11-dev`, `xdotool` ; `xvfb`, `imagemagick`, `xz-utils`, `gdb` et `python3` étaient déjà là.
4. **La construction** :
   - `./make_x86_64_linux_X11.sh` (la cible de référence) ;
   - `./make_appli_x86_64_X11.sh bonjour` (de même pour `horloge` et `dossiers`).

## 3. Conventions de travail

- **Livraison d'un lot** :
  - un texte « ancre, bloc à remplacer, bloc à insérer » en français, produit par `doc5b.py` depuis un modèle ; une procédure réécrite se donne entière (`{{L fichier /début/ /fin/}}`, ancres de début et de fin) ;
  - un patch `git diff -M --binary lotN lotN+1`, vérifié sur une copie de la base (`git worktree add --detach`), qui doit se construire, sans avertissement « space before tab » ni blanc de fin (`git -c core.whitespace=cr-at-eol diff --check`) ;
  - une planche de captures ;
  - la mise à jour de `KALINDA_ETAT_DES_LIEUX.md` (§ 1, un bilan « 5 vicies… », § 7) et de `doc/KALINDA_APPLICATIONS.md` si l'interface change.
- **Mise en forme** :
  - tabulations de 10 colonnes ; commentaires `--|` en colonne 121 ;
  - sources en ASCII, les accents passent par les constantes de `TYPES` (`E_AIGU`…) ;
  - fins de ligne mixtes : les sources du Bureau et la plupart des autres sont en CRLF ; `globales.ads`, `dialogs-impl`, `events-impl`, `segment_loader-impl`, `src/appli/*`, `src/api/memory.ads` et `src/essais/*` sont en LF. `ed.py` et `rb.py` conservent celles de chaque fichier.
  - Si un patch bute chez Vincent, voir d'abord les fins de ligne : `sed -i 's/\r*$/\r/' fichier`.
- **Ada 83**, à respecter pour TLALOC :
  - pas de déclaration d'objet après un corps ;
  - pas de mélange de `or` et `or else` sans parenthèses ;
  - dans `FILES` et `STANDARD_FILE`, les opérateurs de `NOYAU.TSK` s'écrivent `NOYAU."/="( … )` ;
  - aucune lecture de paramètre `out` ;
  - pas d'attribut `'MIN` ni `'MAX` : c'est de l'Ada 95, que GNAT accepte pourtant en `-gnat83`.
  - **Un sous-programme appelé par son adresse** (filtre de `MODAL_DIALOG`, `FILE_FILTER`, action de contrôle, procédure de gain de place de `MEMORY`) doit être de niveau bibliothèque : il n'a pas de lien statique.
  - Les outils de l'hôte peuvent être en Ada 2012 (le banc de `MEMORY` a une unité enfant), jamais le système.
- **Ajouter un champ aux globales de programme** (`GLOBALES.PROG_TASK_GLOBS`) : il faut aussi le mettre dans les quatre agrégats, ceux de `kalinda-noyau-impl.adb`, `finder_code.adb` (`FINDER_GLOBS`), `ide_code.adb` et `kalinda-segment_loader-impl.adb`.
- **Ajouter une entrée d'interface** :
  - la déclarer dans la spécification `src/api/kalinda.ads` (ou `memory.ads`) ;
  - dans `src/api_bdy/…`, agrandir la TOC et ajouter le corps de saut ;
  - dans `src/impl_sys/…-impl.adb`, ajouter la déclaration numérotée, l'adresse dans la TOC et le corps.
  - Une **variable** de la spécification est une copie propre à chaque application, jamais mise à jour par le système (`STD_FILTER_PROC`, `MEMORY.ERR`, et `GZ_ROOT_HDL` avant le lot 6a) : ce que le système tient doit passer par la table.
  - Les tables de sauts ne vérifient pas les profils : comparer à la main la spécification et l'implantation (`SET_HANDLE_SIZE` avait `in out` d'un côté, `in` de l'autre).
- **`DRAW` depuis le lot 6b** :
  - une région est en **forme normale** : rectangle sans données, vide en `((0,0),(0,0))`, cadre au plus juste. `EQUAL_RGN` n'est juste qu'à cette condition. Toute routine qui fabrique une région doit finir par `NORMALISER` (ou passer par `FABRIQUER`, `TRANSFEREREGION`, `RECT_RGN`) ;
  - le contenu d'une région se lit comme des **points d'inversion** : le pixel `(h, v)` est dedans si les points `(Vi, Hi)` avec `Vi <= v` et `Hi <= h` sont en nombre impair ;
  - `POINT_2D` = V × 65536 + H, H signé ;
  - le port graphique est **verrouillé** (`INIT_PORT`) : on peut le renommer. Une région, un collecteur, une police ne le sont pas : ne pas garder un `renames X.all.all` à travers une allocation ;
  - `PT_IN_RECT` exclut le bord droit et le bord bas ;
  - après une modification du calcul des régions, passer `scripts/essai_regions.sh` (20 graines de 2000 opérations, une demi-minute).
- **`DRAW` depuis le lot 6c** :
  - tout tracé passe par le cœur commun de `std_procs` : la forme devient une région en coordonnées locales, `CADRE_DE_TRACE` et `RESTREINDRE` la découpent, `CHOISIR` donne le motif et le mode du verbe, `REMPLIR_RECT` ou `REMPLIR_RGN` l'écrivent. Une forme nouvelle (polygone, arc) n'a qu'à fabriquer sa région, par lignes avec `REGION_DE_RANGEES` (`DRAW_RGNS`) ;
  - une visibilité ou une découpe nulle (port fait par `INIT_PORT` seul) ne restreint rien ;
  - ~~`REMPLIR_*` écrivent toujours à l'écran~~ (lot 6e : l'écran ou le plan en mémoire) ;
  - les coordonnées d'un calcul d'ovale passent par `LONG_LONG` (de `TYPES`) ;
  - après une modification du tracé, passer `scripts/essai_trace.sh` (10 graines de 1000 opérations, une vingtaine de minutes ; `3 300` suffit pour un premier avis).
- **`DRAW` depuis le lot 6d** :
  - une forme faite d'arêtes passe par un collecteur (`NOUVEAU_COLLECTEUR`, `AJOUTE_ARETE`, `REGION_DU_COLLECTEUR`) ; l'arête laisse à sa droite les pixels dont le centre est à droite ou dessus ; une bande `VMIN .. VMAX` borne le calcul au visible ;
  - un collecteur a au plus 32 767 points, une région fabriquée au plus 16 383 points d'inversion (`STORAGE_ERROR` au-delà) ;
  - les angles sont rapportés au rectangle, par la table `SINUS` (2⁻²⁴) ; `DANS_SECTEUR` fixe le sort des points sur les rayons ; `PT_TO_ANGLE` et les arcs parlent des mêmes secteurs ;
  - la graine de `RANDOM` est `RAND_SEED`, globale de programme (les quatre agrégats) ;
  - un point d'un polygone se lit `P.all.all.T( P.all.all.T'FIRST + K )` : la table `POLYGONS` est indicée en `SHORT`, à partir de −32 768.
- **`DRAW` depuis le lot 6e** :
  - un plan en mémoire est un `BITS_PLANE` dont les indices sont les coordonnées de son cadre, lu par superposition à `BASE_ADDR` ; `ROW_BYTES` n'est pas lu ;
  - `REMPLIR_RECT` et `REMPLIR_RGN` écrivent à l'écran ou dans le plan du port ; le motif est calé sur le coin du plan (pour l'écran, comme avant) ;
  - tout transfert passe par `STD_PROCS.TRANSFERER` (`COPY_BITS` par `STD_BITS`, `COPY_MASK`, `SCROLL_RECT` par `DEFILER`) : découpe par le cadre de la destination et la région de masque, et comme un tracé si la destination est le plan du port (`DST_BITS = PORT_BITS`) ; mise à l'échelle par divisions entières ; source et masque copiés d'abord ;
  - le curseur n'est caché que si l'écran est en jeu ;
  - `UNPROTECTED_FILL_*`, `TRANSFERT_RGN_MASQUE_NON_PROTEGE`, `DEPLACE_RECT_NON_PROTEGE` et `UNPROTECTED_MOVE_RGN_HDL` n'existent plus.
- **`MEMORY` depuis le lot 6a** :
  - plus de place : `STORAGE_ERROR`, bloc intact ; mauvais usage : `CONSTRAINT_ERROR` ; `ERR` note le code (valeurs d'Inside Macintosh) ;
  - toute opération qui fait grandir un bloc par-dessus les en-têtes qui le suivent doit appeler `RECADRE_IALLOC` ;
  - garder l'adresse des données d'une poignée à travers un appel qui alloue suppose de la verrouiller (`HLOCK`) ;
  - après une modification de `memory-impl.adb`, passer `scripts/essai_memory.sh` (une minute par défaut).
- **Les docs du projet** :
  - `project_write` avec `local_path` exige d'avoir lu ou écrit le fichier en entier dans la session ; un fichier produit par un script doit donc être relu avec l'outil de lecture ; les chemins permis sont `/mnt/user-data/outputs` ou le répertoire de travail ;
  - un document de plus de 35 Ko environ se coupe (le lot 6a est en trois parties, les lots 6b et 6c en deux) ; l'outil de lecture refuse d'un seul tenant au-delà de 25 000 jetons, et une lecture en plusieurs morceaux ne compte pas pour `project_write` : c'est pourquoi, après le lot 6b, les bilans des lots 1 à 5h sont passés de l'état des lieux à `KALINDA_ETAT_DES_LIEUX_BILANS.md`, et après le lot 6e ceux des lots 6a à 6c à `KALINDA_ETAT_DES_LIEUX_BILANS_6.md` ;
  - réécrire un document existant peut être refusé une première fois : on lit, puis on recommence.
- **Prudence avec les copies de travail** : une branche ne peut être prise que par une seule (`git worktree add --detach` pour la base) ; écrire `cd … || exit` avant une commande qui modifie des fichiers par chemin relatif (au lot 6a, un `cd` raté a fait retoucher le banc du dépôt au lieu de celui de la copie).

## 4. Banc d'essai

- `scripts/essai_x11.sh SCENARIO` lance KALINDA sur Xvfb, joue le scénario à la souris et écrit dans `essais/DATE_SCENARIO/` : captures, `console.txt`, `resume.txt`, `piles.txt`.
  - Il y a **40 scénarios**. `arret`, `barres` et `refus` finissent sur le code 0 ; les autres restent « vivants ».
  - **`FA.xz`** est un volume vierge de 1,44 Mo nommé `DISQUE_1`, fait par KALINDA (lot 5g). Pour le refaire : insérer un fichier de 1 474 560 zéros, Initialiser sous `DISQUE_1`, Éteindre, puis `xz -9`.
  - Dans la console, `BUREAU : EXCEPTION X` est une erreur du Bureau rattrapée par `REPRISE`, donc à traquer. `… TERMINE, CONSTRAINT_ERROR_RAISED` vient de Bonjour, qui déclenche exprès une exception sur la touche E (`application`, `multiprogramme`). `ZONE INVALIDE` vient de `VALIDATION_ZONE` (déverminage de `MEMORY`).
- `tout.sh` (environ 50 minutes, à lancer en arrière-plan) rejoue les 40 scénarios (`/tmp/regression.txt`), puis `persistance2.sh` à `persistance7.sh` et `scripts/essai_catalogue.sh` (`/tmp/tout.txt`). Il faut ensuite chercher les exceptions dans les consoles :

  ```
  for s in …; do d=$(ls -td essais/*_$s|head -1); grep -h "BUREAU :\|_RAISED\|raised\|ZONE INVALIDE" $d/console.txt; done
  ```
- **`scripts/essai_memory.sh [GRAINES] [OPERATIONS] [ZONE_KO]`** (lot 6a) : le banc de torture de `MEMORY`, sans écran ni volume. Par défaut 50 graines, 4 000 opérations, 64 Ko (une minute). La campagne du lot 6a : `300 5000 64`, `300 5000 16`, `60 20000 256` (dix minutes). Au premier défaut, il affiche l'opération, le défaut et la carte de la zone ; `./essai_memory GRAINE OPERATIONS ZONE T` trace chaque opération. Le banc reconstruit `essai_memory` à chaque lancement : ne pas toucher à ses sources pendant une campagne.
- **`scripts/essai_regions.sh [GRAINES] [OPERATIONS] [PREMIERE]`** (lot 6b) : le banc des régions de `DRAW`, sous Xvfb (l'élaboration du système ouvre l'écran). Par défaut 20 graines de 2000 opérations. La campagne du lot 6b : `200 3000` (six minutes). Au premier défaut d'une graine, il affiche l'opération et le défaut ; `scripts/essai_regions.sh 1 N GRAINE` rejoue une graine jusqu'à l'opération N.
  - Ses paramètres passent par le fichier `ESSAI_REGIONS.PARAM` : l'entrée standard appartient à la tâche du lecteur de disquettes.
  - Le programme ne s'arrête pas seul : `X11_INPUT.LISTEN` attend une première entrée. Le script le tue après le bilan.
  - La couverture : compiler une copie avec `-cargs -fprofile-arcs -ftest-coverage -largs … -lgcov -Wl,-u,__gcov_dump` dans un répertoire à part, puis, après le bilan, `gdb -p PID -batch -ex 'call (void)__gcov_dump()'` (le programme ne finit pas normalement, les compteurs ne seraient pas écrits). Tous les corps séparés de `KALINDA` sont dans `kalinda.gcda`.
- **`scripts/essai_trace.sh [GRAINES] [OPERATIONS] [PREMIERE]`** (lot 6c) : le banc du tracé de `DRAW`, sous Xvfb (`:77`, ou `KALINDA_ECRAN`). Par défaut 10 graines de 1000 opérations. La campagne du lot 6c : `12 600`. Il trace dans une zone de 160 × 120 pixels et relit l'écran par `GET_PIXEL` ; au premier défaut d'une graine, il affiche l'opération et le premier pixel faux.
  - Mêmes façons que le banc des régions : paramètres dans `ESSAI_TRACE.PARAM`, programme tué après le bilan, couverture par gcov et gdb.
  - Pour trouver une exception : `gdb_banc.sh BINAIRE ESSAI_TRACE.PARAM "1 300 GRAINE"` (outils).
  - Il montre un écran : on peut le regarder pendant qu'il tourne (`import -window root -display :77`), la zone est en (136, 116) dans la fenêtre X.
  - Depuis le lot 6d, 18 sortes d'opérations ; la campagne du lot 6d : `12 600` (un quart d'heure).
  - Depuis le lot 6e, 23 sortes ; une graine sur trois (`GRAINE mod 3 = 0`) trace dans un plan en mémoire, que l'écran ne montre pas. La campagne du lot 6e : `12 600` (neuf minutes).
- Ne jamais lancer `pkill`, ni reconstruire le système ou une application, pendant qu'une régression tourne : les scénarios reconstruisent Bonjour, l'Horloge et Dossiers. Le banc de `MEMORY` peut tourner à côté, mais la charge peut troubler les délais des scénarios : mieux vaut l'éviter.
- Les positions connues (écran KALINDA 1024 × 768) sont en tête des scénarios.
  - Alerte −2 : OK en (377, 288), Annuler en (471, 288).
  - Standard File : liste des dossiers en (330, 202) ; boutons à x = 685 (Bureau y = 204, Éjecter 236, Annuler 406).
  - Bonjour : Fichier en x = 145 (Ouvrir 30, Enregistrer 48, Quitter 84).
  - Bureau : menu Fichier en x = 135, Remettre en place y = 137 et Imprimer y = 224 ; menu Édition en x = 195 (Copier 83, Presse-papiers 172).
  - Dossiers posés par `dossiers`, `liste` et `ouverts` : Vide 93, Ancien 176, Dossiers 260, Partant 338 (y = 100, ou 452 quand la fenêtre du volume est descendue).
- **Mise au point** : voir les fichiers `gdb_*.gdb`. On s'attache au processus après le lancement du scénario, en arrière-plan :

  ```
  P=$(pgrep -n -f "systeme_x86_64_X11$")
  timeout 100 gdb -batch -p $P -x gdb_contraintes.gdb
  ```
  Depuis le lot 6a, `MEMORY` lève lui-même ses erreurs (`__gnat_rcheck_CE_Explicit_Raise`, `__gnat_rcheck_SE_Explicit_Raise`) : `rbreak ^__gnat_rcheck_CE_` pour ne s'arrêter que sur les `CONSTRAINT_ERROR`. Pour le banc, poser d'abord un point d'arrêt sur `essai_memory.une_operation`, puis armer les autres (la phase des erreurs en lève exprès).

## 5. Points d'architecture à garder en tête

- **Coopératif.** Un jeton (`JETON`) cédé dans `GET_NEXT_EVENT` ; `CUR_TSK` désigne son détenteur ; `GLOBALES.GLOBS( GADR( T ) )` donne les globales d'un programme.
- **`FRONT_WINDOW`** rend la première fenêtre **de la tâche courante**. `TYPE_OF`, `LIST_OF` et `INFO` lisent la constante de référence comme une information du Bureau : jamais sur une fenêtre d'un programme. Pour trouver les fenêtres du Bureau, on passe par ses listes (`FENETRE_DU_VOLUME`, `FENETRE_PERDUE`, `LISTE_DU_DOSSIER`).
- **Listes du Bureau.** Elles forment un arbre depuis `DESKTOP_LIST` : la liste d'une fenêtre a pour `NEXT` la liste parente, et pour `E.ORIG_ELT_IDX` l'élément ouvert dans cette parente. Un élément parti reste dans sa liste, invisible (les indices ne bougent pas). `REATTACHE` (lot 5g) change l'origine d'une fenêtre.
- **Mise à jour sans fenêtre.** Une mise à jour dont le message est `NO_WINDOW` est celle du fond du bureau.
- **Catalogue.** `VERSION_CATALOGUE` compte les changements faits par les programmes ; le Bureau l'utilise pour `RELIT_FENETRES`. `VERSION_CATALOGUE_TOUS` compte tous les changements ; Standard File l'utilise pour `RELIS`.
- **`MODAL_DIALOG`** :
  - il compte `EN_DIALOGUE` ;
  - un filtre nul veut dire le filtre standard ;
  - il diffère les mises à jour des autres fenêtres jusqu'à la fin du dialogue, sauf celles que le filtre a déjà tracées (lot 5g).
- **Dans une application**, les variables de l'interface comme `STD_FILTER_PROC` ou `MEMORY.ERR` sont des copies propres à l'application, jamais initialisées par le système.
- **`MEMORY`** (lot 6a) :
  - une zone est un tableau d'en-têtes de 32 octets (`CZ`) ; un bloc est une en-tête suivie de ses données, sa taille physique compte en en-têtes ; un bloc relogeable désigne son maître (`H_NEXT_FREE`), qui le désigne (`ADATA`) ; les maîtres sont rangés par 32 dans des blocs fixes ;
  - `IALLOC` est une indication : l'en-tête d'où l'on cherche un trou. Elle doit rester une frontière de bloc (`RECADRE_IALLOC`) ;
  - `CBFREE` est la somme des blocs libres, en-têtes comprises ; `ESPACE_VIDE` les octets inutilisés de la dernière en-tête d'un bloc ;
  - les blocs fixes vont en bas (`RESRV_MEM`, qui dégage les relogeables), les relogeables en haut des trous ;
  - les ressources de la ROM ont des poignées marquées `INROM`, dont les données, dans `ROM_DATA`, sont précédées de leur longueur.
- **`FILES`.** Toute fonction qui cherche dans le B-arbre doit rendre `NAME_ERROR` et non `LEAFNOTFOUND`. `GET_CAT_INFO`, `GET_F_INFO`, `SET_F_INFO` et `TRANSLATE` sont corrigées ; c'est à vérifier partout à la revue.

## 6. Ce qui reste

**Après le lot 6e** (`DRAW`, transferts, tracé en mémoire, défilement) :
- `ROW_BYTES` n'est pas lu (plan tassé aux bornes de son cadre) ;
- le moteur des transferts calcule chaque pixel : une copie sans mise à l'échelle vers l'écran pourrait aller plus vite ;
- `WRITE_MASKED_PAT_LINES` et `TRANSFER_LINES` du pilote n'ont plus d'appelant ;
- les quatre points à valider de `KALINDA_LOT_6E_SUITE.md`.

**Après le lot 6d** (`DRAW`, polygones, arcs, reports) :
- une application ne peut pas changer la graine de `RANDOM` : une entrée d'interface à décider avec Vincent, avec `EQUAL_RECT` ;
- une grande forme oblique enregistrée dans une région peut dépasser 16 383 points d'inversion (`STORAGE_ERROR`) ;
- ~~les quatre points à valider de `KALINDA_LOT_6D_SUITE.md`~~ (validés).

**Après le lot 6c** (`DRAW`, le tracé) :
- ~~lot 6d : les arcs et `PT_TO_ANGLE` ; les lignes obliques dans une région ; les polygones~~ (lot 6d) ;
- ~~lot 6e : le tracé dans un plan en mémoire ; `SCROLL_RECT`~~ (lot 6e) ;
- lot 6f : `MOVE_PORT_TO` change le `PORT_RECT` au lieu du cadre du plan ;
- ~~le motif aligné sur l'écran et non sur le plan du port~~ (lot 6e : calé sur le coin du plan) ; les ovales de plus de 32 767 pixels.

**Après le lot 6b** (`DRAW`, les régions) :
- ~~`FRAME_RGN` et `STD_RGN` pendant `OPEN_RGN` n'ajoutent pas le contour~~ (lot 6c) ;
- `EQUAL_RECT` manque dans l'interface ;
- renommages au travers d'une allocation ~~dans `TRANSFERT_RGN_MASQUE_NON_PROTEGE`~~ (retirée au lot 6e) et pour la police (6f) ;
- `X11_INPUT.LISTEN` ne s'arrête pas sans une première entrée.

**Après le lot 6a** (`MEMORY`) :
- `MOVE_HHI` est vide ;
- la procédure d'avertissement de purge n'est jamais appelée : à la revue de `RESOURCES`, vérifier qu'une ressource purgeable modifiée ne peut pas être perdue ;
- pas de `MEM_ERROR` (il faudrait remettre `ERR` à `NO_ERR` à chaque entrée) ;
- `VALIDATION_ZONE` pourrait reprendre les contrôles de `MEMORY.CONTROLE` ;
- `MEMCPY` et `MEMCMP` en commentaire dans `memory.adb` : à garder pour les cibles nues ou à retirer.

**Après le lot 5h** :
- Un dossier ouvert rangé dans un dossier fermé perd sa fenêtre, alors que le Finder la gardait. Il faudrait des fenêtres hors de l'arbre des listes ; sa position, elle, est notée (lot 5h).
- Un dossier posé sur le bureau et déplacé par un programme n'est pas suivi.
- Le dépôt suit des exécutables et le `FA` de travail : `git rm --cached` à décider avec Vincent.

**Plus anciens, toujours ouverts** (voir les « Reste » de l'état des lieux) :
- une application qui tourne ne peut pas être rangée : il faudrait que `FILES` déplace un fichier ouvert ;
- la place des applications dans le `Desktop` (`'APPL'`) ;
- le `Desktop` n'est écrit qu'à l'éjection ou à l'arrêt ;
- `COMPACT_RES_FILE` ;
- un masque dessiné à part dans la pose ;
- la fenêtre Corbeille sur tous les volumes ; les articles du menu Fichier (Lire les informations, Dupliquer, Remettre en place) ne sont jamais regrisés ;
- les images de la ROM et les polices à redessiner (lot 3g) ;
- les noms internes ;
- le Pascal restant en commentaire (`cleanup`, `icons`) ;
- les blocs d'Ada désactivés (lot 4 du § 7) ;
- les avertissements GNAT (§ 6).

**Revue des modules**, dans l'ordre convenu : ~~`MEMORY`~~ (lot 6a), `DRAW` (régions au lot 6b, tracé au lot 6c, polygones et arcs au lot 6d, transferts au lot 6e ; 6f à venir), `TEXT_EDIT`, puis `FILES`.
- Pour `TEXT_EDIT` : `TE_INSERT` sur un éditeur neuf échoue dans `RECALCUL_TEXTE_CONTRAINT` (`RECAL_BACK - DELTAL` négatif) ; le presse-papiers le contourne par `TE_SET_TEXT` (lot 5h).
- Pour `FILES` : la casse des noms (HFS ne la distinguait pas, mais changer l'ordre des clés touche les volumes existants) ; le B-arbre sans rééquilibrage complet ; l'arbre des extensions.
