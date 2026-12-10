# KALINDA — Passation de session (après le lot 6t), seconde partie

Suite de `KALINDA_PASSATION.md` (§ 1) et de `KALINDA_PASSATION_3.md` (§ 2 et 3).

## 4. Banc d'essai

- `scripts/essai_x11.sh SCENARIO` lance KALINDA sur Xvfb, joue le scénario à la souris et écrit dans `essais/DATE_SCENARIO/` : captures, `console.txt`, `resume.txt`, `piles.txt`.
  - Il y a **46 scénarios** (le lot 6k ajoute `lancements`, le lot 6m `commandes`, le lot 6n `fenetres`, le lot 6o `controles`, le lot 6p `choix`, le lot 6q `dialogues`). `arret`, `barres` et `refus` finissent sur le code 0 ; les autres restent « vivants ».
  - **`FA.xz`** est un volume vierge de 1,44 Mo nommé `DISQUE_1`, fait par KALINDA (lot 5g). Pour le refaire : insérer un fichier de 1 474 560 zéros, Initialiser sous `DISQUE_1`, Éteindre, puis `xz -9`.
  - Dans la console, `BUREAU : EXCEPTION X` est une erreur du Bureau rattrapée par `REPRISE`, donc à traquer. `… TERMINE, CONSTRAINT_ERROR_RAISED` vient de Bonjour, qui déclenche exprès une exception sur la touche E (`application`, `multiprogramme`). `ZONE INVALIDE` vient de `VALIDATION_ZONE`.
  - **Depuis le lot 6h, `FILES` n'écrit plus de trace** : l'invite `DISK (I(nsert) nom > ` du lecteur de disquettes peut donc précéder, sur la même ligne, la première sortie d'un programme. Un script qui cherche une ligne par son début doit d'abord retirer l'invite (`sed 's/DISK (I(nsert) nom > //g'`) : `pose_appli.sh` et `essai_catalogue.sh` ont été corrigés ainsi.
- `tout.sh` (25 minutes, à lancer en arrière-plan) rejoue les 46 scénarios (`/tmp/regression.txt`), puis `persistance2.sh` à `persistance7.sh` et `scripts/essai_catalogue.sh` (`/tmp/tout.txt`). Il faut ensuite chercher les exceptions dans les consoles :

  ```
  for s in …; do d=$(ls -td essais/*_$s|head -1); grep -ah "BUREAU :\|_RAISED\|raised\|ZONE INVALIDE" $d/console.txt; done
  ```
  Si des scénarios n'ont ni « VIVANT » ni code de sortie, lire leur `appli.txt` : la pose d'une application a échoué.
- Pour comparer les captures à celles d'un autre état du système : une copie de la base (`git worktree`), sa propre régression (les deux ne peuvent pas tourner ensemble : `regression.sh` tue tous les `systeme_x86_64_X11`), puis `compare` d'ImageMagick capture par capture (`compare_regression6f.sh` en donne le modèle).
- **`scripts/essai_fichiers.sh [GRAINES] [OPERATIONS] [PREMIERE] [TRACE]`** (lot 6h) : le banc de `FILES`, sous Xvfb (`:79`, ou `KALINDA_ECRAN`), sortie dans `/tmp/essai_fichiers.txt` (ou `KALINDA_SORTIE`). Par défaut 20 graines de 600 opérations (une minute). Une exécution par graine, sur une copie neuve de `FA.xz`, puis `verifie_volume.py -c -v` sur l'image.
  - Chaque graine commence par 300 ouvertures et fermetures (les blocs de contrôle doivent être rendus). Les graines multiples de 5 ont un lest (volume presque plein) ; celles qui valent 5 modulo 10 ont en plus un catalogue chargé ; celles qui valent 1 modulo 3 finissent sans fermer ni démonter.
  - Pour une graine en échec : `scripts/essai_fichiers.sh 1 N GRAINE 1` écrit chaque opération ; `KALINDA_GARDE=/chemin` garde l'image du volume. Pour une exception : jouer `essai_fichiers_x86_64_X11` sous gdb avec `rbreak ^__gnat_rcheck_` (l'entrée standard doit donner `I FA`, et le répertoire courant porter `FA` et `ESSAI_FICHIERS.PARAM`).
  - La campagne du lot 6h : `80 800 1` puis `40 2500 101` (120 graines, 164 000 opérations, dix minutes en tout), sans échec ; `bilan6h.py` en fait les totaux.
- **`scripts/verifie_volume.py IMAGE [-v] [-l] [-c]`** (lot 6h) : la cohérence d'une image de volume, lue sans `FILES`. `-l` liste le catalogue. Utile aussi pour regarder ce qu'un scénario a laissé sur son `FA`.
- **`scripts/essai_texte.sh [GRAINES] [OPERATIONS] [PREMIERE]`** (lot 6g) : le banc de `TEXT_EDIT` (`:78`). Par défaut 10 graines de 600 opérations.
- **`scripts/essai_trace.sh [GRAINES] [OPERATIONS] [PREMIERE]`** (lots 6c à 6f) : le banc du tracé de `DRAW` (`:77`), 27 sortes d'opérations ; `12 600` prend six minutes. **`scripts/essai_regions.sh`** (lot 6b) : les régions ; 20 graines de 2000 opérations en une demi-minute. Leurs paramètres passent par un fichier `.PARAM` ; les programmes sont tués après leur bilan.
- **`scripts/essai_memory.sh [GRAINES] [OPERATIONS] [ZONE_KO]`** (lot 6a) : le banc de torture de `MEMORY`, sans écran ni volume ; une minute par défaut.
- **`scripts/essai_catalogue.sh`** (lot 2d) : le catalogue en deux sessions sur un même volume ; 64 puis 11 contrôles.
- La couverture d'un banc : compiler une copie avec `-cargs -fprofile-arcs -ftest-coverage -largs … -lgcov -Wl,-u,__gcov_dump`, puis `gdb -p PID -batch -ex 'call (void)__gcov_dump()'` pour un programme qui ne finit pas seul.
- **Les durées dépendent de la machine de la session** : le 7 décembre au soir, la régression prenait 20 minutes, `tout.sh` 35, la campagne du banc de `RESOURCES` 2, les 44 mutations 7 ; les 28 mutations du lot 6k, 10. Le 8 décembre (lot 6m) : la régression de la base 25 minutes, `tout.sh` 35 ; les mutations du banc des événements sont lentes (plus d'une heure pour 27), car la scène du pilote X11 attend les actions du script. Lot 6n : les 35 mutations du banc des fenêtres, une demi-heure (moins d'une minute chacune). Un `rm -rf` avec un joker est refusé par l'environnement : travailler dans des répertoires neufs.
- **Une commande ne peut pas dépasser dix minutes au premier plan, et l'environnement peut redémarrer** (lot 6i : la régression lancée en arrière-plan a été coupée au 32e scénario). Les fichiers restent. On reprend alors les scénarios absents de `/tmp/regression.txt` un à un, au premier plan, puis les persistances et le catalogue ; pour comparer les captures, le scénario interrompu a un répertoire de trop dans `essais/`.
- **`scripts/essai_ressources.sh [GRAINES] [OPERATIONS] [PREMIERE] [TRACE]`** (lot 6j) : le banc de `RESOURCES`, sous Xvfb (`:76`), sortie dans `/tmp/essai_ressources.txt`. Par défaut 20 graines de 600 opérations (deux minutes). Les graines multiples de 4 travaillent dans une petite zone, les multiples de 5 sur un volume presque plein. Après chaque graine, `verifie_volume.py` puis `verifie_ressources.py -a` sur l'image. `KALINDA_GARDE=/chemin` garde l'image et le récit d'une graine en échec ; `1 N GRAINE 1` écrit chaque opération. La campagne du lot 6j : `100 800 1` puis `40 2500 101` (140 graines, 180 000 opérations, deux minutes sur la machine de la session du 7 décembre au soir, vingt sur la précédente), sans échec ; `bilan6j.py` en fait les totaux.
- **`scripts/verifie_ressources.py IMAGE [-v] [-l] [-s] [-a FICHIER]`** (lot 6j) : les fichiers de ressources d'une image, lus sans KALINDA. `-l` liste les ressources, `-s` exige un fichier tassé et sans adresse (ce que le lot 6j écrit) ; un fichier sans pointeur de carte (le `#Desktop` vide de `FA.xz`) est un fichier vide d'avant le lot, signalé par une remarque. **Depuis le lot 6j, un scénario qui finit sur le code 0 et les persistances écrivent une ligne `RESSOURCES`** après la ligne `VOLUME`.
- Ne jamais lancer `pkill`, ni reconstruire le système ou une application, pendant qu'une régression tourne. Ne pas jouer de mutations en même temps : la machine n'a que deux cœurs, et les scénarios sont réglés à la seconde.
  - **`regression.sh` fait `pkill -f systeme_x86_64_X11` entre deux scénarios : toute commande dont la ligne contient ce nom est tuée**, y compris le shell d'une commande qui le cite (code de sortie 144) et une construction (`-o ../systeme_x86_64_X11`). S'il faut vraiment reconstruire pendant une régression : `construit.sh`, qui construit sous un autre nom et renomme, lancé seul.
- **`scripts/essai_chargeur.sh [SCENES]`** (lot 6k) : le banc de `SEGMENT_LOADER`, sous Xvfb (`:75`), sortie dans `/tmp/essai_chargeur.txt`. Dix-sept scènes, une exécution chacune, 120 secondes au plus par scène (`KALINDA_TEMPS`). Il construit le banc (`banc_chargeur.adb`, lié comme le système : `-bargs -shared … -ldl`) et neuf bibliothèques (`eprouvette_a` à `_i`), les pose avec `Enorme`, `Minuscule`, `Tordue`, `Nue`, `Fantome`. `KALINDA_MODELE=/tmp/modele` garde le volume où tout est posé : quinze secondes au lieu d'une minute (le modèle porte les chemins des bibliothèques : un par copie du dépôt). Pour une exception : jouer `essai_chargeur_x86_64_X11` sous gdb avec `rbreak ^__gnat_rcheck_`, le répertoire courant portant `FA` (une copie du modèle) et `ESSAI_CHARGEUR.PARAM` (le numéro de la scène), l'entrée standard donnant `I FA`.
- **`scripts/essai_polices.sh [GRAINES] [OPERATIONS] [PREMIERE]`** (lot 6l) : le banc de `FONTS`, sous Xvfb (`:74`), sortie dans `/tmp/essai_polices.txt`. Par défaut 10 graines de 400 opérations (deux minutes). Sept scènes ; il crée lui-même les fichiers de polices `PA` et `PB` sur le volume. Il passe d'abord `scripts/verifie_polices.py` sur le source ; `verifie_polices.py SOURCE CHICAGO_12:253` montre le dessin d'un caractère. Le banc du chargeur a depuis ce lot **dix-huit scènes** (la dix-huitième : `POLI`).
- **`scripts/essai_evenements.sh [GRAINES] [OPERATIONS] [PREMIERE]`** (lot 6m) : le banc de `EVENTS`, sous Xvfb (`:73`, ou `KALINDA_ECRAN`), sortie dans `/tmp/essai_evenements.txt` (ou `KALINDA_SORTIE`). Par défaut 10 graines de 2000 opérations. Neuf scènes ; la huitième demande `xdotool`. Le banc du chargeur a depuis ce lot **dix-neuf scènes** (la dix-neuvième : `MASQ`), et `essai_x11.sh` **42 scénarios** (le dernier : `commandes`).
- **`scripts/essai_fenetres.sh [GRAINES] [OPERATIONS] [PREMIERE] [SCENE]`** (lot 6n) : le banc de `WINDOWS`, sous Xvfb (`:72`, ou `KALINDA_ECRAN`), sortie dans `/tmp/essai_fenetres.txt` (ou `KALINDA_SORTIE`). Par défaut 10 graines de 300 opérations, toutes les scènes (`SCENE` 1 à 7 pour une seule). Sept scènes ; la sixième demande `xdotool` ; le script range le pointeur en (1020, 760). Le banc du chargeur a depuis ce lot **vingt scènes** (la vingtième : `CACH`), et `essai_x11.sh` **43 scénarios** (le dernier : `fenetres`).
- **`scripts/essai_outils.sh [GRAINES] [OPERATIONS] [PREMIERE] [SCENE]`** (lot 6r) : le banc de `TOOL_UTILS`, sous Xvfb (`:72`, ou `KALINDA_ECRAN`), sortie dans `/tmp/essai_outils.txt` (ou `KALINDA_SORTIE`). Par défaut 10 graines de 300 opérations ; neuf scènes (1 virgule fixe, 2 bits et entiers longs, 3 chaînes, 4 `MUNGER`, 5 `PACK_BITS`, 6 angles, 7 icônes et motifs, 8 chaînes en zone serrée, 9 `SHIELD_CURSOR`). Chaque routine est comparée à un modèle du banc. À la scène 9 le banc écrit `ACTION N M X Y` et le script amène le pointeur en X, Y. En zone serrée, la procédure de gain de place **écrase l'ancienne place du bloc déplacé** (sans cela une lecture à l'ancienne adresse passe par chance) ; une chaîne « dans un bloc » se donne par une vue (`for VUE use at`), pas par une conversion, que GNAT peut passer par copie. Dix graines : une trentaine de secondes chacune.
- **`scripts/essai_noyau.sh [GRAINES] [OPERATIONS] [PREMIERE] [SCENE]`** (lot 6t) : le banc de `NOYAU`, sous Xvfb (`:70`, ou `KALINDA_ECRAN`), sortie dans `/tmp/essai_noyau.txt` (ou `KALINDA_SORTIE`). Par défaut 10 graines de 300 opérations ; six scènes (1 au démarrage, 2 déclarer et rendre, 3 les refus, 4 le jeton, 5 hasard, 6 le Toolbox suit la tâche courante). Il tient un modèle des tâches en service, de leurs globales, de la tâche courante et des numéros rendus, et le compare à `NOYAU` après chaque opération. Dix graines : moins d'une minute.
- **`scripts/essai_pilotes.sh [GRAINES] [OPERATIONS] [PREMIERE] [SCENE]`** (lot 6s) : le banc de `DEVICES`, sous Xvfb (`:69`, ou `KALINDA_ECRAN`), sortie dans `/tmp/essai_pilotes.txt` (ou `KALINDA_SORTIE`). Par défaut 10 graines de 300 opérations ; six scènes (1 ouvrir et fermer, 2 les refus, 3 routine absente et lecture, 4 noms et indicateurs, 5 hasard, 6 la « ROM »). Il pose vingt pilotes d'essai (`'DRVR'` 100 à 119) dont les routines sont les siennes, et compare les deux tables à son modèle après chaque opération. Dix graines : une minute et demie. Sur un système d'avant le lot, les scènes 1, 3, 5 et 6 ne finissent pas (liste circulaire, appel à l'adresse nulle) : les jouer une à une avec `KALINDA_TEMPS=60`.
- **`scripts/essai_dialogues.sh [GRAINES] [OPERATIONS] [PREMIERE] [SCENE] [MODE]`** (lot 6q) : le banc de `DIALOGS`, sous Xvfb (`:71`, ou `KALINDA_ECRAN`), sortie dans `/tmp/essai_dialogues.txt` (ou `KALINDA_SORTIE`). Par défaut 10 graines de 300 opérations ; huit scènes (1 création, 2 tracé, 3 items, 4 `DIALOG_SELECT`, 5 `MODAL_DIALOG` à la souris et au clavier, 6 alertes, 7 zone serrée, 8 hasard). **La scène 5 dure trois minutes** et n'est jouée qu'à la première graine ; `SCENE` négatif joue toutes les scènes sauf celle-là ; `MODE` 1 fige les textes de `PARAM_TEXT` dans la scène au hasard (relevé sur un système d'avant le lot 6q). Le banc écrit `ACTION N PAS …` (`C X Y` un clic, `K TOUCHE` une touche) avant d'entrer dans `MODAL_DIALOG` ; il poste les autres touches lui-même (`POST_EVENT`), et un filtre de garde rend l'item 99 après huit secondes. Dix graines : 20 minutes.
- **`scripts/essai_menus.sh [GRAINES] [OPERATIONS] [PREMIERE] [SCENE]`** (lot 6p) : le banc de `MENUS`, sous Xvfb (`:70`, ou `KALINDA_ECRAN`), sortie dans `/tmp/essai_menus.txt` (ou `KALINDA_SORTIE`). Par défaut 10 graines de 300 opérations, toutes les scènes (`SCENE` 1 à 7 pour une seule). Il tient un modèle de six menus, de la barre et du menu allumé, et compare la barre à l'écran à celle qu'il trace lui-même d'après son modèle. À la scène 5, le banc écrit `SONDE N X Y L H MIN MAX` et `ACTION N X0 Y0 X1 Y1 … [SECOURS XS YS]` : le script enfonce le bouton, mène le pointeur, **capture l'écran pendant que le menu est déroulé**, y mesure la part de noir de chaque sonde, puis relâche ; `KALINDA_GARDE=répertoire` garde ces captures ; `KALINDA_TEMPS` borne une graine (300 secondes).
  - **Mesurer l'écran pendant qu'une routine ne rend pas la main** (lot 6p) : le banc, arrêté dans `MENU_SELECT`, ne peut rien lire ; c'est le script qui capture et mesure, d'après des rectangles que le banc a annoncés avant le geste. Un texte grisé se voit à sa part de noir (16 centièmes contre 32).
  - **Un secours pour une routine qui peut ne pas revenir** : le script refait, quelques secondes après, le geste qui débloque l'ancien défaut (passer le pointeur sur un titre), et le banc mesure le temps : il dit « n'est revenu qu'au passage sur un titre » au lieu de s'arrêter.
  - **Une routine entière qui manque** (`GET_ITEM` vide) noie tous les contrôles suivants sous le même échec : le banc le dit une fois par scène et ne compare plus ce qu'elle rend.
- **`scripts/essai_controles.sh [GRAINES] [OPERATIONS] [PREMIERE] [SCENE]`** (lot 6o) : le banc de `CONTROLS`, sous Xvfb (`:71`, ou `KALINDA_ECRAN`), sortie dans `/tmp/essai_controles.txt` (ou `KALINDA_SORTIE`). Par défaut 10 graines de 300 opérations, toutes les scènes (`SCENE` 1 à 7 pour une seule ; 8 : la scène de la planche, qui ne contrôle rien). Sept scènes ; la cinquième demande `xdotool` ; la sixième et, sur les graines paires, une partie de la septième se jouent en zone serrée. Deux minutes par graine. `essai_x11.sh` a depuis ce lot **44 scénarios** (le dernier : `controles`).
  - Le 8 décembre au soir, la machine de la session était lente : la régression de la base a pris 50 minutes, une mutation près de trois minutes (soixante-six mutations en une heure et demie, dans deux copies du dépôt).
- Les positions connues (écran KALINDA 1024 × 768) sont en tête des scénarios.
  - Alerte −2 : OK en (377, 288), Annuler en (471, 288).
  - Standard File : liste des dossiers en (330, 202) ; boutons à x = 685 (Bureau y = 204, Éjecter 236, Annuler 406).
  - Bonjour : Fichier en x = 145 (Ouvrir 30, Enregistrer 48, Quitter 84).
  - Bureau : menu Fichier en x = 135, Remettre en place y = 137 et Imprimer y = 224 ; menu Édition en x = 195 (Copier 83, Presse-papiers 172).
  - Dossiers posés par `dossiers`, `liste` et `ouverts` : Vide 93, Ancien 176, Dossiers 260, Partant 338 (y = 100, ou 452 quand la fenêtre du volume est descendue).
  - La barre du Bureau (scénario `choix`) : le titre `Fichier` en (135, 10), sa ligne `Fermer` à la hauteur 65 ; (900, 10) est dans la barre, à droite des titres ; la corbeille en (960, 705).
  - Standard File ouvert par Bonjour (scénario `controles`) : Ouvrir en (685, 374), Éjecter en (685, 236), tous deux grisés quand rien n'est choisi ; Annuler en (685, 406).
- **Mise au point** : voir les fichiers `gdb_*.gdb`. On s'attache au processus après le lancement du scénario, en arrière-plan :

  ```
  P=$(pgrep -n -f "systeme_x86_64_X11$")
  timeout 150 gdb -batch -p $P -x gdb_contraintes.gdb
  ```
  C'est ainsi qu'a été trouvée, au lot 6h, l'exception du Bureau dans `ouverts` (`GET_VOL_INFO` d'un volume démonté).

## 5. Points d'architecture à garder en tête

- **Coopératif.** Un jeton (`JETON`) cédé dans `GET_NEXT_EVENT` ; `CUR_TSK` désigne son détenteur ; `GLOBALES.GLOBS( GADR( T ) )` donne les globales d'un programme.
- **Les menus** (lot 6p) : un menu est un bloc relogeable (un en-tête `MENU_INFO` : numéro, taille, indicateurs d'activité dont celui de la ligne 0 pour le menu entier, définition ; puis une table de caractères : le titre, et par ligne une longueur, le texte et quatre caractères, icône, équivalent, marque, style). Une barre par programme (`GLOBALES.GLOBS( … ).BARRE`), créée à la demande, dont les deux premiers menus sont ceux du système (les programmes, numéro 1 ; la plume, numéro 2), refaits par `DRAW_MENU_BAR` quand `GLOBALES.VERSION_PROGRAMMES` ou `VERSION_ACCESSOIRES` change. `MENU_SELECT` sert lui-même les deux menus du système et rend alors (0, 0).
- **Les contrôles** (lot 6o) : une liste par fenêtre (`CONTROL_LIST_OF`, `NEXT_OF`), le dernier créé en tête ; le Bureau y trouve la barre horizontale de ses fenêtres dossier en tête, la verticale ensuite. Une seule définition, la standard, pour les quatre variantes ; ses routines sont atteintes par une table de décalages (`CALL_INIT` à `CALL_TRACK`). `DIALOGS` crée un contrôle par bouton, case ou rond d'un dialogue et trace par `DRAW_CONTROLS` ; `CLOSE_WINDOW` appelle `KILL_CONTROLS`.
- **`FRONT_WINDOW`** rend la première fenêtre **visible** de la tâche courante (lot 6n : une fenêtre cachée reste à sa place dans la liste et est ignorée partout). Seul le programme au premier plan a une fenêtre allumée ; un module qui garde un état dans son corps (`WIN_LIST`) s'atteint par une entrée interne de sa table (43 pour `WINDOWS`). `TYPE_OF`, `LIST_OF` et `INFO` lisent la constante de référence comme une information du Bureau : jamais sur une fenêtre d'un programme.
- **Listes du Bureau.** Elles forment un arbre depuis `DESKTOP_LIST` : la liste d'une fenêtre a pour `NEXT` la liste parente, et pour `E.ORIG_ELT_IDX` l'élément ouvert dans cette parente. Un élément parti reste dans sa liste, invisible. `REATTACHE` (lot 5g) change l'origine d'une fenêtre.
- **Le Bureau garde des numéros de volume** (`BOOT_VOL`, `VOLUMES_DU_BUREAU`) après avoir démonté le volume. `GET_VOL_INFO` d'un volume démonté le dit hors ligne (lot 6h) ; les autres opérations lèvent `NAME_ERROR`.
- **Mise à jour sans fenêtre.** Une mise à jour dont le message est `NO_WINDOW` est celle du fond du bureau.
- **Catalogue.** `VERSION_CATALOGUE` compte les changements faits par les programmes ; le Bureau l'utilise pour `RELIT_FENETRES`. `VERSION_CATALOGUE_TOUS` compte tous les changements ; Standard File l'utilise pour `RELIS`.
- **`MODAL_DIALOG`** compte `EN_DIALOGUE` ; un filtre nul veut dire le filtre standard ; il diffère les mises à jour des autres fenêtres jusqu'à la fin du dialogue, sauf celles que le filtre a déjà tracées (lot 5g).
- **`MEMORY`** (lot 6a) : une zone est un tableau d'en-têtes de 32 octets ; un bloc relogeable désigne son maître, qui le désigne ; `IALLOC` doit rester une frontière de bloc ; les blocs fixes vont en bas, les relogeables en haut des trous.
- **`SEGMENT_LOADER`** (lot 6k) :
  - un programme a une fiche (`FICHES`), une tâche Ada, une zone prise dans la zone origine, ses globales et une fiche de tâche de `NOYAU` (lot 6t : plus de bloc programme ; la table a 31 fiches, celle du Bureau comprise) ;
  - à sa fin, **sa tâche** rend ce qu'il a laissé (`FERME_TOUT` : fenêtres, `RSRC_ZONE_INIT`, `CLOSE_FILES_OF`), passe le premier plan (`QUITTE`) et rend le jeton ; **le Bureau** rend le reste en le relevant (`GET_EXITED`) ;
  - un chemin d'accès (`FCB`) note la tâche qui l'a ouvert (`OUVREUR`, `NO_TSK` pour les arbres du volume) ;
  - `LAUNCH` ne lève pas d'exception ; un lancement abandonné passe par `RENONCE`, qui rend tout et oublie les documents ;
  - `EXIT_TO_SHELL` pose `FIN_FORCEE` puis lève une exception interne ; `GET_NEXT_EVENT` la relève (`FIN_IMPOSEE`).
- **`RESOURCES`** (lot 6j) :
  - un fichier de ressources « #NOM » : l'en-tête à l'octet 0, le pointeur de carte à l'octet 257 (« RMAP », l'octet de la carte, son nombre d'éléments), les données à partir de l'octet 269, chacune précédée de sa taille, puis la carte (56 octets d'en-tête, 32 par élément : l'image d'un `MAPS.OBJET`), puis le bloc des noms. Après une mise à jour il n'y a pas de trou. Un fichier sans pointeur est vide ;
  - chaque programme a sa chaîne de cartes (`RES_GLOBS.TOP_MAP`), qui finit par celle de la « ROM », commune ; `CUR_MAP` est le fichier courant ;
  - les ressources de la « ROM » sont des données du corps de `RESOURCES` : leur poignée désigne ces données (`INROM`), sans bloc ;
  - le Bureau garde un `Desktop` ouvert par volume (`DESKTOPS`), fermé à l'éjection ; le chargeur ouvre la partie ressources d'un programme dans les globales de ce programme.
- **`FILES`** (lot 6h) :
  - le volume : bloc 3, l'enregistrement de volume ; bloc 4, la carte des blocs d'allocation ; à partir du bloc 5, les blocs d'allocation (un bloc logique chacun). Les deux arbres sont des fichiers (identificateurs 3 et 4), 22 blocs chacun au départ ;
  - le catalogue a trois sortes d'enregistrements, classés par dossier, sorte, puis nom ou identificateur : le lien remontant d'un dossier (son parent et son nom), l'enregistrement bureau d'un élément (`FINFO`), l'enregistrement fichier (fins et trois premières extensions de chaque partie). Une feuille en porte 5 ;
  - l'arbre des extensions porte les triplets au-delà des trois premières extensions, y compris ceux du catalogue ; il ne dépasse jamais son propre triplet ;
  - la racine est le dossier 1, la Corbeille le dossier 2, le premier identificateur libre 17 ;
  - `FILES` lève les exceptions de `IO_EXCEPTIONS` : `NAME_ERROR` (absent, nom incorrect), `USE_ERROR` (nom pris, occupé, volume plein), `STATUS_ERROR`, `MODE_ERROR`, `END_ERROR`, `DEVICE_ERROR` (structure incohérente) ; et `VOLOFFLINE`, la seule des siennes.
- **Les dialogues** (lot 6q) : un dialogue est un bloc relogeable (`DIALOG_RECORD` : la fenêtre, l'éditeur `TEXT_H` du champ de saisie courant, `EDIT_FIELD`, `EDIT_OPEN`, `A_DEF_ITEM` le bouton par défaut, `ICONE` et `CONTOUR` pour une alerte) suivi de la table de ses items. `TEXT_H` partage le texte et la boîte du champ courant et n'existe que s'il y a un champ ; les textes fixes sont tracés par `TEXT_BOX`, les `^0` à `^3` remplacés à ce moment. Tout changement de champ courant passe par `CHAMP_COURANT` et `CHARGE_CHAMP`. Chaque programme a un bloc d'état (paramètres, stade et numéro de la dernière alerte, procédure de son, police, liste de ses dialogues chaînés par le champ `NEXT` du bloc), créé au premier besoin, dont la poignée est le champ `DIALOGUES` de ses globales. Les modèles sont des données de la « ROM » (`DLOG` −1 à −5 dans `kalinda-resources-impl.adb`, chaînes dans les `STR#` −1 et −2).
- **Les outils** (lot 6r) : `TOOL_UTILS` n'a pas d'état. Les bits sont numérotés comme dans TAHX (octet N / 8, bit N mod 8, 0 = poids faible) ; les calculs sur les 32 bits d'un `LONG` passent par `LONG_LONG` (`NON_SIGNE`, `SIGNE`, `MOT`) ; une chaîne reçue en argument est copiée avant toute allocation ; une table vide de `MEMORY.TABLES` a les bornes 2 .. 1 ; `SHIELD_CURSOR` passe par `DRAW.HIDE_CURSOR_IN`, parce que le niveau et l'image du curseur sont dans `DRAW`.

- **Les pilotes** (lot 6s) : deux tables dans le corps de `DEVICES`, communes à tout le système, 16 pilotes et 32 périphériques, chacune avec sa liste libre (la dernière fiche est donnée la première). Un pilote est une ressource `'DRVR'` : six adresses de routines, des propriétés, un nom. Une fiche de pilote est en service quand `CHARGE` est vrai, une fiche de périphérique quand elle a un pilote ; `EN_SERVICE` et `PILOTE_OUVERT` sont les seuls contrôles, `RETIRE` le seul endroit où des fiches sont rendues. `INPUT` et `OUTPUT` sont dans le corps de saut (donc dans chaque application) et prennent le code du pilote par l'entrée interne 15. Le Bureau ouvre tous les pilotes par `OPEN_ALL_DRIVERS` ; `DEVICES` est élaboré avant `RESOURCES` et `DRAW` et ne peut pas le faire lui-même. Un dialogue a une icône par `DIALOGS.SET_DIALOG_ICON` (le champ `ICONE` de sa fiche).

- **Le noyau** (lot 6t) : `NOYAU` n'ordonnance rien. Il tient la table des tâches (31 fiches, une liste libre ; une fiche = en service ou non, l'adresse des globales), la tâche courante et les globales du système. Une « tâche » est un programme (ses globales, ses fenêtres ; ses tâches Ada appellent le Toolbox en son nom). Six routines, table de sauts 0 à 5 : `GO( CODE, GLOBS )` (déclare la tâche du Bureau avec ses globales, la rend courante, appelle le code ; une seule fois), `DECLARE_TSK( GLOBS )` (`NO_TSK` sans globales ou table pleine), `DISPOSE_TSK` (une tâche nulle ou rendue : rien, le paramètre revient à `NO_TSK`), `CUR_TSK`, `SET_CUR_TSK` (réservée à `JETON`), `GADR` (les globales du système pour `NO_TSK` seulement). `NO_TSK_GIVEN` est levée par `GADR` d'une tâche rendue, `SET_CUR_TSK` d'une tâche nulle ou rendue, `DISPOSE_TSK` de la tâche courante, `GO` sans globales. Il n'y a plus de `SET_GADR` : le Bureau et les bancs donnent leurs globales à `GO`.

## 6. Ce qui reste

**Après le lot 6t** (`NOYAU`), voir 6t.8 :
- les quatorze points à valider de `KALINDA_LOT_6T_BANC.md` (6t.8) : `TSK` est le programme, les globales dès la déclaration, les cas de `NO_TSK_GIVEN`, `GADR( NO_TSK )`, le refus silencieux de `DISPOSE_TSK`, le second `GO`, la table renumérotée, les valeurs des globales du système, `SEMA` et `REMA` gardées, `INFOAPPLITACHE` retiré, les 31 fiches, l'IDE retiré, l'adaptateur du banc, le contrôle inutile laissé dans `MENUS` ;
- **à faire, convenu avec Vincent** : renommer `TSK` en `PROG` (`CUR_PROG`, `NEW_PROG`, `DISPOSE_PROG`… environ 150 appels, un lot à part, purement mécanique) ; réduire la table des tâches (31 fiches, 9 suffisent) ;
- pas fait : deux mutations ne sont pas vues (S3 : `RENONCE` qui ne rendrait pas la tâche d'un lancement abandonné, il faudrait trente abandons ; N31 : `GO` sans globales, que le banc ne peut pas essayer) ; les pilotes de l'hôte ; `essai_memory.adb` ne compile pas en Ada 83 ;
- restent au plan : les pilotes de l'hôte (point 14 du lot 6s), les avertissements à risque (§ 6 de l'état des lieux), la préparation TLALOC (lot 7).

**Après le lot 6s** (`DEVICES`), voir 6s.8 (les quatorze points sont **validés** depuis le 10 décembre 2026) :
- les quatorze points de `KALINDA_LOT_6S_BANC.md` (6s.8) : `OPEN_ALL_DRIVERS` appelée par le Bureau (ou par `NOYAU.GO` ?), `SET_DIALOG_ICON`, les quatre codes que personne ne rend, les exceptions d'un pilote avalées par `OPEN_DRIVER` et `CLOSE_DRIVER`, la fermeture appelée seulement si le pilote est ouvert, `CHARGE` protégé, `DEVICE_ERROR`, l'ordre de `FIRST_PERIPHERAL`, `RELEASE_RESOURCE` à la fermeture, `GET_NAME`, les propriétés `CAN`, les applications à reconstruire, les boucles des bancs et de l'IDE, les pilotes de l'hôte ;
- pas fait : les pilotes de l'hôte (`FLOPPY_STATUS` vide, `STATUS_ERROR` d'un lecteur vide, `CMD_FORMAT`) ; `DEVICES` ne sait pas si un volume se sert d'un pilote qu'on ferme ; les bancs et l'IDE gardent leur boucle d'ouverture ; l'IDE n'a pas été reconstruit ;
- les dix-sept points 6r.8 sont validés (10 décembre 2026) ;
- ~~pour `NOYAU`~~ : fait au lot 6t (les pilotes restent ouverts par le Bureau ; les blocs programme, les routines sans appelant et `ASM_CODE.SWITCH` sont retirés).

**Après le lot 6r** (`TOOL_UTILS`), voir 6r.8 :
- les dix-sept points à valider de `KALINDA_LOT_6R_BANC.md` (6r.8) : l'arrondi de la virgule fixe, le dénominateur nul, les numéros de bit négatifs, le compte de `BIT_SHIFT` modulo 32, l'ordre des champs de `INT_64_BIT`, `SET_STRING` et la chaîne vide, la chaîne vide comme pointeur nul de `MUNGER`, `DST_BYTES`, les angles, l'entrée `DRAW.HIDE_CURSOR_IN`, les chaînes copiées sur la pile, les routines du volume IV, `DIALOGS.CHAINE_DE` ;
- pas fait : les routines du volume IV (`FIX_DIV`…) ; `DIALOGS.CHAINE_DE` double `GET_IND_STRING` ; personne n'appelle `SHIELD_CURSOR` ; l'IDE n'a pas été reconstruit ;
- pour les modules suivants : `MOVE_HHI` ne fait rien dans `MEMORY` ; `SELECT_WINDOW` change le port courant.

**Après le lot 6q** (`DIALOGS`), voir 6q.8 :
- ~~les dix-huit points à valider de `KALINDA_LOT_6Q_BANC.md` (6q.8)~~ **validés par Vincent le 9 décembre 2026, tels quels** : `MODAL_DIALOG` rend un `ITEM_ID`, plus d'exception pour un dialogue nul, le filtre qui rend l'item 0, les touches avalées par le filtre standard, la touche avec Commande ignorée, le contrôle d'un item inactif non suivi, l'état par programme et le champ `DIALOGUES` des globales (une ligne dans l'agrégat de l'IDE), `ERROR_SOUND( NULL_ADDRESS )`, `ICONE` et `CONTOUR` dans `DIALOG_RECORD`, `TEXT_BOX` pour les textes fixes, la géométrie du contour, le champ courant qui disparaît, `SET_I_TEXT` qui retrace, Tab avec un seul champ, l'invite de Standard File, `IS_DIALOG_EVENT` ;
- pas fait : les images (`PICT_ITEM`, pas de `DRAW_PICTURE`), les contrôles de ressource, couper, copier et coller au clavier dans un dialogue modal ; le Bureau, `DISK_INIT` et Standard File tracent encore eux-mêmes l'icône du dialogue −2 (elle n'est pas retracée ; il suffirait de poser le champ `ICONE`) ;
- pour la revue de `TOOL_UTILS` : `GET_IND_STRING` (liste absente, indice hors de la liste), `SET_STRING` (indices de la chaîne reçue), `NEW_STRING` (nul pour une chaîne vide) ; `MOVE_HHI` ne fait rien dans `MEMORY` ; `SELECT_WINDOW` change le port courant ;
- l'IDE (`src/ide`) n'a pas été reconstruit avec le lot (une ligne de son agrégat de globales est touchée) ; **tout programme ou banc qui écrit un agrégat de `PROG_TASK_GLOBS` doit recevoir chaque nouveau champ** (le banc du chargeur ne se construisait plus).

**Après le lot 6p** (`MENUS`), voir 6p.8 :
- ~~les quatorze points à valider de `KALINDA_LOT_6P_BANC.md` (6p.8)~~ **validés par Vincent le 9 décembre 2026, tels quels** : `INSERT_MENU` avant un menu du système, la ligne vide ignorée, `GET_M_HDL` nul pour les menus du système, `GET_MENU_BAR` qui rend la barre elle-même, l'icône d'une ligne pas tracée, `FLASH_MENU_BAR`, `MENU_SELECT` d'un programme en arrière-plan, le titre qui reste allumé, le menu inactif qui se déroule, les noms des accessoires, les applications à reconstruire, les textes coupés à 255 caractères, l'IDE, `ACCESSOIRE_DEMANDE` ;
- les ressources `'MENU'` et `'MBAR'` ne sont pas lues (`GET_MENU`, `ADD_RES_NAMES`, `GET_NEW_M_BAR`) ; pas de définition de menu autre que la standard ; pas de défilement d'un menu plus haut que l'écran ;
- l'IDE (`src/ide`) n'a pas été reconstruit avec le lot.

**Après le lot 6o** (`CONTROLS`), voir 6o.8 :
- ~~les douze points à valider de `KALINDA_LOT_6O_BANC.md` (6o.8)~~ **validés par Vincent le 9 décembre 2026, tels quels** : un contrôle nul accepté partout, `NO_CONTROL`, la valeur par défaut `WHOLE` de `HILITE_CONTROL`, le bouton à coins droits, la croix d'une case inactive réduite à une diagonale, la barre dont le minimum vaut le maximum, l'action pendant le tirage du curseur, la définition unique, `KILL_CONTROLS` qui efface avant la fermeture, la découpe de `DIALOG_SELECT`, `SET_STRING`, `ACTIVATE_SCROLLERS` ;
- `GET_NEW_CONTROL` n'est pas fait (pas de ressource `'CNTL'`) ; `DRAG_CONTROL` n'a pas d'appelant et n'est essayé que sans bouton enfoncé ;
- le banc ne regarde pas le contour gris pendant le tirage du curseur.

**Après le lot 6n** (`WINDOWS`), voir 6n.8 (validés tels quels par Vincent) :
- les neuf points à valider de `KALINDA_LOT_6N_BANC.md` (6n.8) : la place d'une fenêtre qu'un programme en arrière-plan met devant, `GROW_WINDOW` qui rend la taille inchangée, le port rendu courant par `NEW_WINDOW` et `SELECT_WINDOW`, `DISPOSE_WINDOW` qui ne remet pas son argument à `NO_WINDOW`, l'entrée interne 43, `GET_NEW_WINDOW` et `WINDOW_PIC` non faits, les `renames` de fiche qui restent, la fenêtre allumée après `BRING_TO_FRONT`, le cadre d'alerte ;
- **`BRING_TO_FRONT` n'active plus** : pour mettre une fenêtre devant et l'activer, `SELECT_WINDOW`.

**Après le lot 6m** (`EVENTS`), voir 6m.8 (validés tels quels par Vincent) :
- les sept points à valider de `KALINDA_LOT_6M_BANC.md` (6m.8) : `GET_MOUSE` global, les codes X11 de `GET_KEYS`, `MENU_KEY` (articles désactivés, place dans la barre), le masque de `DYN_EVENT`, `EVERY_EVENT` dans les globales du système, le double clic, le bouton que demandent `STILL_DOWN` et `WAIT_MOUSE_UP` ;
- **Commande est la touche Alt** de l'hôte (`MODIFIERS.ALT`) ; `CTRL` et `ALT_GR` existent aussi.

**Après le lot 6l** (`FONTS`), voir 6l.8 (validés tels quels par Vincent) :
- les sept points à valider de `KALINDA_LOT_6L_BANC.md` (6l.8) : le format des polices venues d'un Macintosh, la famille 1, le compteur unique, `SET_FONT_LOCK`, les limites de `VALIDE`, des polices de plus dans la « ROM », les écrans d'une application qui trace un caractère ou une famille absents ;
- la « ROM » n'a que trois polices ; pas de mise à l'échelle.

**Après le lot 6k** (`SEGMENT_LOADER`), voir 6k.9 (validés tels quels par Vincent) :
- `NOYAU` n'est pas revu (trois routines touchées) ;
- ~~le Bureau ne dit rien quand il ne peut pas changer la taille mémoire d'une application qui tourne~~ (une alerte, suite du lot 6k ; il reconnaît l'application par son nom seul, sans le dossier) ; son traite-exceptions autour de `LAUNCH` ne sert plus ;
- `CLOSE_FILES_OF` est visible des applications ; un fichier dont le volume est éjecté reste ouvert, sans propriétaire ;
- le banc ne voit pas si la bibliothèque d'un lancement abandonné est déchargée ;
- les points 2 et 5 à 8 de `KALINDA_LOT_6K_BANC.md` (6k.9) ; les points 1, 3 et 4 ont leur réponse.

**Après le lot 6j** (`RESOURCES`), voir 6j.15 (les points 6j.14 validés tels quels par Vincent) :
- une application ne rattrape pas une exception de `RESOURCES` par son nom ; le format du fichier dépend de la disposition que GNAT donne à `MAPS.OBJET` ;
- deux programmes sur un même fichier de ressources ; ~~les fichiers de ressources qu'une application laisse ouverts à sa fin~~ (lot 6k) ;
- `ROM_MAP_HDL` est alloué dans la spécification : chaque application en alloue une copie qui ne sert pas ;
- `PROG_MAP`, `INIT_RESOURCES`, `SET_RES_PURGE`, `MAP_COMPACT` n'ont pas d'emploi (`RSRC_ZONE_INIT` en a un depuis le lot 6k) ;
- après une exception de `CLOSE_RES_FILE` (ou de `FILES.CLOSE`), la variable de l'appelant n'est pas remise à « fermé » ;
- les neuf points à valider de `KALINDA_LOT_6J_BANC.md` (6j.14).

**Après le lot 6h** (`FILES`), voir 6h.13 :
- le format du volume dépend de la disposition que GNAT donne à des types sans clause de représentation complète ;
- la copie d'un `FILE_TYPE` fermé dont le bloc a été repris ; `UNMOUNT` avec des fichiers ouverts ; `EJECT` d'un volume déjà hors ligne ;
- un nom de plus de 31 caractères est coupé sans erreur ; 32 767 identificateurs par volume ;
- les performances du cache, de `CHERCHE_NOM` et de l'énumération par indice ;
- ~~les huit points à valider de `KALINDA_LOT_6H_BANC.md`~~ (validés) ; ~~les deux points de `KALINDA_LOT_6I.md`~~ (validés le 8 décembre).

**Après le lot 6g** (`TEXT_EDIT`) :
- la table des lignes refaite du début à chaque modification ;
- le presse-papiers du Bureau contourne encore `TE_INSERT` (lot 5h) ;
- `TE_FROM_SCRAP`, `TE_TO_SCRAP` vides (pas de gestionnaire du presse-papiers).

**Après les lots 6b à 6f** (`DRAW`) :
- pas de mise à l'échelle des polices ; `SPACE_EXTRA` en pixels entiers ;
- `ROW_BYTES` n'est pas lu ; le moteur des transferts calcule chaque pixel ; `WRITE_MASKED_PAT_LINES` et `TRANSFER_LINES` du pilote n'ont plus d'appelant ;
- une grande forme oblique enregistrée dans une région peut dépasser 16 383 points d'inversion ; les ovales de plus de 32 767 pixels ;
- `X11_INPUT.LISTEN` ne s'arrête pas sans une première entrée ;
- ~~les quatre points à valider de `KALINDA_LOT_6E_SUITE.md`~~ (validés le 8 décembre).

**Après le lot 6a** (`MEMORY`) :
- `MOVE_HHI` est vide ; pas de `MEM_ERROR` ;
- la procédure d'avertissement de purge n'est jamais appelée (`RESOURCES` n'en a plus besoin : une ressource modifiée n'est plus purgeable, lot 6j) ;
- `VALIDATION_ZONE` pourrait reprendre les contrôles de `MEMORY.CONTROLE` ; `MEMCPY` et `MEMCMP` en commentaire dans `memory.adb`.

**Après le lot 5h** :
- un dossier ouvert rangé dans un dossier fermé perd sa fenêtre (sa position est notée) ; un dossier posé sur le bureau et déplacé par un programme n'est pas suivi ;
- le dépôt suit des exécutables et le `FA` de travail : `git rm --cached` à décider avec Vincent.

**Plus anciens, toujours ouverts** (voir les « Reste » de l'état des lieux) :
- une application qui tourne ne peut pas être rangée : il faudrait que `FILES` déplace un fichier ouvert ;
- la place des applications dans le `Desktop` (`'APPL'`) ; le `Desktop` n'est écrit qu'à l'éjection ou à l'arrêt ;
- un masque dessiné à part dans la pose ;
- la fenêtre Corbeille sur tous les volumes ; les articles du menu Fichier (Lire les informations, Dupliquer, Remettre en place) ne sont jamais regrisés ;
- les images de la ROM et les polices à redessiner (lot 3g) ; les noms internes ;
- le Pascal restant en commentaire (`cleanup`, `icons`) ; les blocs d'Ada désactivés (lot 4 du § 7) ; les avertissements GNAT (§ 6).
