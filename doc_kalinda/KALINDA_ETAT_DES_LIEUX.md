# KALINDA — État des lieux et plan de remise en état

Relevé du 2 décembre 2026, sur le dépôt `Team-Ada-83-TLALOC/Ada-83-KALINDA` (commit « drvr X11 » du jour).
Construction et essais faits avec GNAT 13.3 (`-gnat83`) sous Ubuntu, affichage virtuel Xvfb.
Mis à jour après les lots 0 à 6t et les décisions de Vincent (§ 0).

## 0. Décisions du 2 décembre 2026

- **Compilateur de référence : GNAT `-gnat83`.** À terme, TLALOC doit pouvoir refermer le système. On minimise donc les particularismes GNAT et on les confine dans quelques unités « dépendantes ». Objectif immédiat : presque tout KALINDA passe l'analyse sémantique de TLALOC.
- **Micro-noyau marginalisé** autant que possible, au profit du tasking Ada. On ne sait pas encore si le runtime de TLALOC, qui n'a pas de tasking, aura besoin de services noyau de KALINDA. La piste MultiFinder du § 8 est retenue comme direction.
- **Cible unique : X11 sous Linux.** Une fenêtre Kalinda, un shell pour l'invite, les traces et gdb. Les cibles nues (PC x86, Raspberry Pi, RISC-V) et l'IDE sont gelées, mais on préserve la portabilité par des interfaces simples avec les pilotes.
- **Méthode : comme pour TLALOC.** Chaque lot comporte un texte « ancre, bloc à remplacer, bloc à insérer », archivé en documentation, plus un patch de lot.
- **Ménage du dépôt** raisonné, en commençant par FA (§ 5).
- **Inside Macintosh, volumes I à IV** : on s'en rapproche chaque fois que c'est possible (noms, champs, codes d'erreur).
- **Extension de `GET_CAT_INFO`** (champ `CATINFO.NAME`) : acceptée.
- **Parties ressources (3 décembre 2026)** : un fichier `NOM` a ses ressources dans un fichier à part `#NOM`, préfixe de reconnaissance à la manière des fichiers « point » de Linux, pour pouvoir côtoyer un système de fichiers Linux. Ce n'est pas le double « fork » de HFS, et c'est voulu.
- **Ordre des travaux (3 décembre 2026)** :
  1. terminer d'abord le Finder, qui est la première application : son Pascal traduit ou retiré ;
  2. puis les gestionnaires (dialogues, contrôles, alertes), dont toute application aura besoin ;
  3. ensuite le lancement d'applications (Segment Loader).

  Les défauts signalés (icône FB brouillée, exception de TextEdit ligne 580, point d'insertion qui ne clignote pas) sont corrigés au lot 3d.
- **Grille de rangement** : 80 points (3 décembre 2026).
- **Identité visible (3 décembre 2026)** : en vue d'un projet public, rien de ce qui appartient à Apple ne s'affiche. Le programme du bureau s'appelle « Bureau », une plume remplace la pomme, les menus sont en français ; le README mentionne les marques d'Apple. Les images de la ROM, recopiées des originaux, seront redessinées avant toute publication (inventaire au lot 3f).
- **Applications (4 décembre 2026)** :
  - une tâche Ada 83 par application ;
  - le programme principal reste une procédure sans paramètre : le chargeur écrit l'adresse des tables du système dans `DISPATCH.BASE_TOC` de l'application (version `src/impl_appl`) ;
  - KALINDA est construit avec GNAT, mais ce qui y attache est confiné (scripts, `CHARGEUR_HOTE`) pour pouvoir passer à TLALOC ;
  - sur Linux/X11, une application peut être construite hors de KALINDA et chargée depuis l'hôte (démonstrateur 4).
- **Multiprogramme (4 décembre 2026)** : modèle **coopératif de MultiFinder** (jeton cédé dans `GET_NEXT_EVENT`) ; lot 5 découpé en 5a (lancement asynchrone, plusieurs programmes, menu des programmes, fin en arrière-plan) puis 5b (barres de menus par programme, Éteindre avec des programmes ouverts, `WAIT_NEXT_EVENT`) ; application de démonstration : une Horloge.
- **Un seul exemplaire par application (4 décembre 2026)** : compte tenu du modèle coopératif, un second lancement de la même application est interdit. Celle qui tourne passe devant, et une application à plusieurs documents les reçoit tous.
- **Accessoires de bureau (4 décembre 2026)** : pas de genre de programme à part, comme les `DRVR` du Macintosh ; un accessoire est une application ordinaire rangée dans le dossier `Accessoires`. Standard File viendra quand Vincent aura retrouvé les sources Pascal.
- **Standard File (4 décembre 2026)** : d'après les sources Pascal CodeWarrior de 2009 (`StandardFile_Pack3`), le module `kalinda-standard_file-impl.adb` est livré en entier. Dossiers et fichiers sont dans **deux listes**. `SF_REPLY` est modernisé : il ne garde que ce qui sert à KALINDA, sans `V_REF_NUM`. Le Macintosh reste une source d'inspiration, et on améliore en Ada 83 quand c'est possible.
- **Revue (5 décembre 2026)** : quand le Bureau sera raisonnablement fini, une revue module par module, dans cet ordre : `MEMORY` (le plus critique), `DRAW` (certaines fonctions sont incomplètes), `TEXT_EDIT`, puis `FILES` (avec la casse des noms).
- **Volume de référence (5 décembre 2026)** : `FA.xz` est un volume vierge fait par KALINDA (lot 5g) et il est suivi dans le dépôt. Les scénarios y posent eux-mêmes ce dont ils ont besoin.
- **Casse des noms (7 décembre 2026)** : les noms ne distinguent plus la casse, comme sous HFS, **sans changer le format du disque**. L'ordre des clés du catalogue reste celui des codes de caractère, les volumes existants restent lisibles, et l'énumération d'un dossier reste dans cet ordre. Un nom absent sous sa forme exacte est cherché par un parcours du dossier (lot 6h).

## 1. Ce qui marche

- **Les deux cibles x86_64 compilent sans erreur** : `make_x86_64_linux_X11.sh` et `make_x86_64_linux_fb.sh` (seulement des avertissements).
- **Au lancement X11** : bureau tramé, barre de menus (« Bureau », plume, Fichier, Edition, Rangement, depuis le lot 3f), Corbeille.
- **Les menus se déroulent**, et leurs articles sont activés ou grisés.
- **Disquette** : la commande `I FA` dans le terminal monte le volume, qui apparaît en icône « DISQUE_1 ». (Les traces de `MOUNT` sont retirées au lot 6h.)
- **Le mécanisme de relance par TOC** (`DISPATCH.ADRS_TOC`) fonctionne de bout en bout, conformément à `doc/KALINDA_STRUCTURE.md`.
- **Depuis le lot 2** : ouverture et fermeture des volumes et des dossiers, New Folder, persistance après arrêt et relance.
- **Depuis le lot 2b** : renommage écrit sur disque (dossiers et volume, doublons refusés), valence tenue à la création, position des fenêtres mémorisée et fenêtres par défaut en escalier, retaille des fenêtres sans plantage.
- **Depuis le lot 2d** : catalogue de plusieurs centaines d'enregistrements (le fichier arbre grandit), suppression avec fusion et recyclage des nœuds, destruction de dossiers et de fichiers (`CAT_DELETE`, `DELETE`) avec blocs rendus au volume ; banc `scripts/essai_catalogue.sh` sans Finder.
- **Depuis le lot 2c** : barres de défilement actives (flèches, pages, curseur tiré), défilement des fenêtres du Finder, position de défilement conservée au déplacement, à la fermeture et d'une session à l'autre.
- **Depuis le lot 2e** : icônes tirées dans leur fenêtre ou sur le bureau, lieu enregistré ; édition des noms sûre (frappe, effacement, flèches, nom refusé) ; sélection des noms exacte ; fenêtres arrière sans barres (événements d'activation émis) ; région de mise à jour globale.
- **Depuis le lot 2f** : ranger un élément dans un dossier, un volume ou la fenêtre d'un autre dossier (cible survolée mise en évidence) ; jeter à la Corbeille, remettre, vider la Corbeille ; `FILES.CAT_MOVE`.
- **Depuis le lot 3b** : deux lecteurs de disquette (« I NOM » dans le premier libre), copie par tirage d'un volume à l'autre, Eject (icône grisée, réinsertion), volume jeté à la Corbeille ; l'arrêt n'attend plus l'invite disquette.
- **Depuis le lot 4a** : une application construite hors de KALINDA se lance par un double-clic sur son fichier APPL (Segment Loader) ; elle a sa tâche, sa zone et ses globales, et rend la main par fin normale, `EXIT_TO_SHELL` ou exception rattrapée.
- **Depuis le lot 5a** : plusieurs programmes à la fois, en coopératif (jeton cédé dans `GET_NEXT_EVENT`) ; `LAUNCH` revient aussitôt ; les programmes en arrière-plan reçoivent les événements nuls et les mises à jour (l'Horloge avance derrière) ; changement de premier plan par un clic ou par le menu des programmes ; fin d'un programme relevée par le Bureau.
- **Depuis le lot 5b** : chaque programme a sa barre des menus ; un seul exemplaire par application, qui reçoit les documents ouverts pendant qu'il tourne (`OPEN_EVENT`) ; Éteindre demande leur fin aux programmes (`STOP_EVENT`) et propose de forcer celle des retardataires ; `WAIT_NEXT_EVENT`.
- **Depuis le lot 5c** : accessoires de bureau dans la plume, qui sont les applications du dossier `Accessoires` du volume de démarrage, lancées par le Bureau depuis tout programme ; « Au sujet de KALINDA... » en service partout ; Dupliquer pose la copie à côté de l'original ; une application qui tourne n'est plus coupée en deux quand on tente de la ranger.
- **Depuis le lot 5d** : Standard File, les dialogues Ouvrir et Enregistrer (`SF_GET_FILE`, `SF_PUT_FILE`), avec un chemin déroulant, une liste de dossiers et une liste de fichiers, le niveau Bureau et « Remplacer ? » ; Bonjour ouvre et enregistre ; la compaction de la mémoire est sûre.
- **Depuis le lot 5e** : Éjecter dans Standard File (le Bureau éjecte) ; le Bureau relit ses fenêtres ouvertes quand un programme enregistre ; un dialogue créé invisible se montre en entier ; alertes centrées.
- **Depuis le lot 5f** : une application peut refuser l'arrêt (`CANCEL_SHUTDOWN`) ; Éteindre interroge les programmes un par un ; le Bureau ferme la fenêtre d'un dossier détruit par un programme, et suit son renommage ; Standard File relit ses listes ; le volume d'une application qui tourne ne s'éjecte pas.
- **Depuis le lot 5g** : un dossier ouvert se déplace avec sa fenêtre, tiré dans le Bureau ou rangé par un programme, dans un dossier que le Bureau montre ; un filtre de dialogue d'une application retrace ses fenêtres pendant le dialogue (Bonjour) ; icônes de Bonjour et de l'Horloge redessinées ; `FA.xz` vierge dans le dépôt.
- **Depuis le lot 5h** : la Corbeille pleine a son icône ; Remettre en place (⌘Y) ramène un élément posé sur le bureau ou jeté à la Corbeille dans son dossier d'origine ; la fenêtre Presse-papiers montre le texte copié ; un dossier ouvert rangé dans un dossier fermé garde sa position.
- **Depuis le lot 6a** : `MEMORY` revu ; une allocation ou une retaille impossible lève `STORAGE_ERROR` en laissant le bloc intact, un mauvais usage `CONSTRAINT_ERROR` ; plus de blocs superposés (`IALLOC`) ni de bloc fixe perdu ; tailles des poignées et place libre exactes ; banc de torture `scripts/essai_memory.sh` (4,2 millions d'opérations sans défaut).
- **Depuis le lot 6b** : le calcul des régions de `DRAW` revu (première partie de la revue de `DRAW`) ; régions justes en coordonnées négatives, forme normale tenue partout, `XOR_RGN`, `INSET_RGN`, `PT_IN_RGN` et `RECT_IN_RGN` corrects, `PT_IN_RECT` selon Inside Macintosh, plus de débordement des tables de travail ni de fuite dans `CLOSE_RGN` ; ports verrouillés ; banc `scripts/essai_regions.sh` (600 000 opérations sans défaut).
- **Depuis le lot 6c** : le tracé de `DRAW` revu ; `GET_PIXEL` lit l'écran et les plans en mémoire ; ovales et rectangles arrondis tracés ; lignes justes (Bresenham, élargies de la plume) ; cadres découpés correctement ; tout tracé passe par un cœur commun (forme en région, découpe, motif et mode du verbe) ; les cadres d'ovale, de rectangle arrondi et de région entrent dans la région en construction ; banc `scripts/essai_trace.sh` (7 200 opérations et 42 millions de pixels relus sans défaut).
- **Depuis le lot 6d** : polygones (`OPEN_POLY` à `KILL_POLY`, `OFFSET_POLY`, les cinq verbes), arcs et `PT_TO_ANGLE` (angles rapportés au rectangle, table des sinus en entiers), lignes obliques exactes dans une région (arêtes en escalier au centre des pixels), `MAP_PT`, `MAP_RECT`, `MAP_RGN`, `MAP_POLY`, `SCALE_PT`, `RANDOM` (une graine par programme), `STUFF_HEX` ; le banc `scripts/essai_trace.sh` les essaie tous (7 200 opérations sans défaut).
- **Depuis le lot 6e** : un port dessine dans un plan en mémoire (`SET_PORT_BITS`) ; `COPY_BITS` et `COPY_MASK` passent par un seul moteur : mise à l'échelle, huit modes, toutes les combinaisons d'écran et de mémoire, découpe exacte (région de masque, visibilité et découpe quelconques), source qui déborde de son plan, recouvrement sans effet ; `SCROLL_RECT` défile son rectangle et rend la région découverte ; les écritures masquées du pilote vidéo avancent dans tous les modes ; le banc `scripts/essai_trace.sh` les essaie tous (23 sortes d'opérations, une graine sur trois en mémoire).
- **Depuis le lot 6f** : le texte suit le mode du port, le style (gras, italique, souligné, contour, ombre, condensé, étendu), `SPACE_EXTRA` et la plume cachée ; les mesures du texte sont l'avance de la plume ; une police ou une taille absente est remplacée ; le curseur suit la règle du Macintosh ; `MOVE_PORT_TO` déplace le cadre du plan ; la revue de `DRAW` est terminée (banc `scripts/essai_trace.sh`, 27 sortes d'opérations).
- **Depuis le lot 6g** : `TEXT_EDIT` réécrit sur les conventions d'Inside Macintosh : lignes coupées au dernier mot qui tient, retour qui termine sa ligne, justification appliquée, sélection changée par différence, `TE_INSERT` sur un éditeur neuf, flèches haute et basse, `TE_SCROLL` qui retrace, `TEXT_BOX` sans fuite ; interligne avec le `LEADING` ; le nom proposé d'un dialogue apparaît choisi ; banc `scripts/essai_texte.sh` (72 000 opérations sans défaut, l'écran comparé au modèle).
- **Depuis le lot 6h** : `FILES` revu ; les noms ne distinguent plus la casse (format du disque inchangé) ; les blocs de contrôle de fichier sont rendus (plus de limite à 255 ouvertures par montage) ; plusieurs chemins d'accès sur un fichier partagent son état et son cache ; un volume plein refuse une opération avant de rien changer ; un volume au catalogue de plus de trois extensions se remonte ; la marque va de 0 à la fin ; `SET_SIZE` rend les blocs ; `FLUSH_VOL` écrit tout, fichiers ouverts compris ; un volume éjecté lève `VOLOFFLINE` ; banc `scripts/essai_fichiers.sh` et vérificateur de volume `scripts/verifie_volume.py` (164 000 opérations).
- **Depuis le lot 6i** : `EQUAL_RECT`, et la graine de `RANDOM` qu'une application peut poser et relire (`SET_RAND_SEED`, `GET_RAND_SEED`).
- **Depuis le lot 6j** : `RESOURCES` revu ; une ressource modifiée ne peut plus être perdue par une purge ; un volume plein ne détruit plus un fichier de ressources, que chaque mise à jour tasse ; une routine qui refuse lève une exception (`RES_NOT_FOUND`…) ; les noms de ressources sont tenus ; un fichier de ressources n'est ouvert qu'une fois par programme.
- **Depuis le lot 6k** : `SEGMENT_LOADER` revu ; on peut lancer plus de cinq programmes dans une session, et huit à la fois ; à la fin d'un programme ses fichiers sont fermés et ses fichiers de ressources écrits ; `EXIT_TO_SHELL` termine toujours ; `LAUNCH` ne lève plus d'exception ; la taille mémoire d'un programme en cours ne change pas.
- **Depuis le lot 6l** : `FONTS` revu ; une application peut apporter ses polices dans un fichier de ressources, et les nommer ; une famille absente est remplacée par Geneva de la taille la plus proche ; un caractère absent est tracé comme un rectangle seul, dans son avance (il traînait le ü avec lui) ; `GET_FONT_NAME`, `GET_F_NUM`, `REAL_FONT` et `SET_FONT_LOCK` font ce qu'elles disent ; une police mal formée est ignorée.
- **Depuis le lot 6m** : `EVENTS` revu ; **les équivalents clavier des menus marchent** (Commande-N, I, W, A… dans le Bureau, Commande-Q dans les applications) : les touches de modification n'arrivaient jamais dans les événements, et `MENU_KEY` ne trouvait presque rien ; Commande-glisser une fenêtre et Majuscule-flèche dans `TEXT_EDIT` aussi ; `BUTTON` dit si le bouton est enfoncé, et une boucle de glissement ne tourne plus après le relâchement quand le `MOUSE_UP` s'est perdu ; la file pleine garde le nouvel événement ; chaque programme a son masque ; `GET_KEYS` rend les touches tenues.
- **Depuis le lot 6n** : `WINDOWS` revu ; **une fenêtre cachée reste à sa place** dans la liste (elle en sortait et se perdait) et elle est ignorée partout (`FRONT_WINDOW`, `FIND_WINDOW`, les régions visibles) ; **la fenêtre active d'un programme est sa première fenêtre visible**, et chaque opération qui la change éteint et désactive l'ancienne, allume et active la nouvelle (pour le programme au premier plan : en arrière-plan, ses fenêtres restent éteintes) ; `SEND_BEHIND` ne perd plus de fenêtres et met au fond avec `NO_WINDOW` ; `BRING_TO_FRONT` ne fait que l'ordre, le Bureau passe à `SELECT_WINDOW` (un dossier déjà ouvert, rouvert, est activé) ; `CLOSE_WINDOW` est fait, `DISPOSE_WINDOW` ne perd plus le titre ; la retaille suit la souris et rend le stylo ; `FIND_WINDOW`, `SET_W_TITLE` et `SIZE_WINDOW` ne touchent plus le port courant ; les cadres simple et ombré sont à leur place ; les fenêtres à coins ronds (`PROC_ID` 16 à 23) existent.
- **Depuis le lot 6o** : `CONTROLS` revu ; **`DISPOSE_CONTROL` rend le contrôle** (il retirait un autre contrôle de la liste et ne rendait rien) et remet la variable à `NO_CONTROL` ; **le tracé d'un contrôle ne dépend plus du port courant, du stylo ni de la police de l'application**, respecte la découpe du port et rend tout ce qu'il a touché ; la fiche d'un contrôle n'est plus renommée à travers une allocation ; un titre vide ne lève plus d'exception ; `SET_C_TITLE` retrace ; `HILITE_CONTROL` ne retrace que si l'état change ; **un contrôle inactif rend `INACTIVE` à `FIND_CONTROL` et `NOTHING` à `TRACK_CONTROL`** ; un bouton d'un dialogue enfoncé puis relâché à côté n'est plus un clic (il arrêtait Bonjour) ; les cases à cocher et les ronds sont redessinés (titre à 16 pixels, marque gardée quand ils sont inactifs) ; la mise à jour d'une fenêtre du Bureau appelle `DRAW_CONTROLS`.
- **Depuis le lot 6p** : `MENUS` revu, son corps récrit ; **un menu est désigné par le numéro donné à `NEW_MENU`** (c'était sa place dans la barre), les menus du système portant les numéros 1 et 2 ; `GET_M_HDL`, `SET_ITEM`, `GET_ITEM` et `CALC_MENU_SIZE` sont faits ; **la ligne 0 est le menu entier** (`DISABLE_ITEM( MENU, 0 )` grise le titre et les lignes ; 31 lignes au plus) ; **`MENU_SELECT` revient au relâcher** hors des titres (le programme ne répondait plus jusqu'au passage du pointeur sur un titre), ne choisit plus de ligne quand le pointeur est à côté du menu, ramène dans l'écran un menu trop large ; `MENU_KEY` ne répond que pour une ligne qui peut se choisir ; `DISPOSE_MENU` retire le menu de la barre ; le menu allumé est noté dans la barre de chaque programme ; le style d'une ligne est tracé ; `APPEND_MENU` accepte une tranche de chaîne, un caractère de commande en fin de chaîne, une ligne vide, et une séparation est un texte qui commence par `#`.
- **Depuis le lot 6q** : `DIALOGS` revu, son corps récrit. Les `^0` à `^3` de `PARAM_TEXT` sont remplacés **au tracé** ; le filtre standard traite Retour, Entrée (le bouton par défaut), Échap et Commande-point (l'item 2) si c'est un bouton actif, Tab passe au champ suivant ; la frappe dans un champ actif fait revenir `MODAL_DIALOG` ; les alertes entourent leur bouton par défaut et gardent leur icône. Un dialogue nul ou une ressource absente ne lèvent plus d'exception (`NO_DIALOG`, `MODAL_DIALOG` rend un `ITEM_ID`) ; l'état des dialogues (paramètres, stade des alertes, son, police) est celui du programme (champ `DIALOGUES` de ses globales). Vincent a validé le 9 décembre 2026 les douze points 6o.8 et les quatorze points 6p.8 tels quels.
- **Depuis le lot 6r** : `TOOL_UTILS` revu, son corps récrit : les dix-sept routines vides sont écrites (les bits, les opérations logiques, `BIT_SHIFT`, `HI_WORD`, `LO_WORD`, `LONG_MUL`, `PACK_BITS`, `UNPACK_BITS`, `SHIELD_CURSOR`, `DELTA_POINT`, les angles). Les bits sont numérotés comme dans TAHX (le bit N mod 8, poids faible en 0, de l'octet N / 8) ; la virgule fixe passe par 64 bits, arrondit au plus près et est bornée ; `MUNGER` compte à partir de 1, rend 0 s'il ne trouve pas, et une chaîne vide y tient lieu du pointeur nul ; une chaîne donnée en argument est copiée avant toute allocation ; `NEW_STRING` d'une chaîne vide rend une poignée nulle ; une poignée nulle, une ressource absente, un indice hors d'une liste ne lèvent plus d'exception. `DRAW` reçoit l'entrée `HIDE_CURSOR_IN` (119), le moteur de `SHIELD_CURSOR`. Vincent a validé le 9 décembre 2026 les dix-huit points 6q.8 tels quels et poussé le lot 6q (`2a032e6`).
- **Depuis le lot 6s** : `DEVICES` revu, son corps récrit. Une fiche de pilote ou de périphérique rendue est remise à neuf et les listes libres sont justes (`CLOSE_DRIVER` rendait la liste des pilotes circulaire) ; aucune routine ne lève plus d'exception pour un pilote ou un périphérique nul ou rendu, une table pleine, une ressource absente (`NO_DRIVER`, `NO_PERIPHERAL`) ; une routine qu'un pilote n'a pas n'est plus appelée (c'était un appel à l'adresse nulle), ni celle d'un pilote fermé ; `FIRST_PERIPHERAL` rend les périphériques du pilote ; `INPUT` et `OUTPUT` lèvent `IO_EXCEPTIONS.DEVICE_ERROR` sans pilote ouvert ou sans routine. `DEVICES.OPEN_ALL_DRIVERS` (16) ouvre tous les pilotes, le Bureau l'appelle ; `DIALOGS.SET_DIALOG_ICON` (33) donne son icône à un dialogue, et les sept dialogues du Bureau, de `DISK_INIT` et de Standard File qui la traçaient eux-mêmes s'en servent. `STANDARD_FILE` a été relu : rien à reprendre.
- **Depuis le lot 6t** : `NOYAU` revu et réduit : le micro-noyau d'origine (tâches à priorités, entrées, rendez-vous, délais, tâches VBL, blocs programme, commutation de `ASM_CODE`) est retiré. Il reste six routines (`GO( CODE, GLOBS )`, `DECLARE_TSK( GLOBS )`, `DISPOSE_TSK`, `CUR_TSK`, `SET_CUR_TSK`, `GADR`), l'exception `NO_TSK_GIVEN`, une table de 31 tâches, la tâche courante et les globales du système. Une « tâche » (`TSK`) est un programme : ses globales, qu'il a dès sa déclaration (une déclaration sans globales est refusée, `SET_GADR` n'existe plus), et ses fenêtres, partagées par ses tâches Ada. Se servir d'une tâche rendue lève `NO_TSK_GIVEN` (`GADR`, `SET_CUR_TSK`, et `DISPOSE_TSK` de la tâche courante) ; les globales du système ne servent qu'à `NO_TSK`, avant `GO` ; `DISPOSE_TSK` deux fois ne rend plus la liste libre circulaire. Il n'y a plus de type `PROG` au-dessus de `TSK` : `SEGMENT_LOADER` tient seul ses fiches. Le champ `INFOAPPLITACHE` des globales est retiré. L'IDE est retiré du dépôt (projet séparé). **Tous les modules de `kalinda.ads` ont été revus.**
- **Depuis le lot 4c** : les applications et leurs documents ont leurs icônes, copiées de la liasse de l'application dans le fichier `Desktop` du volume ; Imprimer ; documents lâchés sur une application ; taille mémoire modifiable dans Lire les informations ; la partie ressources suit le rangement et le renommage.
- **Depuis le lot 4b** : un double-clic sur un document lance l'application de même créateur, qui reçoit le document (`COUNT_APP_FILES`, `GET_APP_FILES`) ; la zone d'un programme vient de sa ressource `'SIZE'`, affichée dans Lire les informations ; le Resource Manager écrit.
- **Depuis le lot 3f** : menus en français, « Bureau » et la plume à la place de « Finder » et de la pomme, textes accentués.
- **Depuis le lot 3e** : poser un élément sur le bureau (relu au montage, grisé à l'éjection) ; « Remplacer ? » quand un nom est pris à l'arrivée ; le curseur revient au mouvement pendant l'édition d'un nom ; titres et retours à la ligne exacts.
- **Depuis le lot 3d** : Initialize ; disque illisible proposé à l'initialisation ; alertes (« nom déjà pris », erreur système avec reprise) ; le point d'insertion clignote ; une copie de disque est un volume à part ; grille de rangement à 80 points.
- **Depuis le lot 3c** : Get Info (fenêtres Informations : type, taille, lieu, dates), Clean window, placement par rangées dans les fenêtres ; le Finder n'a plus de Pascal en commentaire hors lancement d'applications.
- **Depuis le lot 3a** : Dupliquer (copie en profondeur par le module `COPIE_FICHIERS`) ; touche Suppr et curseur obscurci pendant l'édition des noms.

## 2. Symptômes observés

| # | Symptôme | Remarque |
|---|----------|----------|
| S1 | ~~Le volume ne s'ouvre pas~~ | **réglé au lot 2** : ouverture et fermeture des volumes et des dossiers, New Folder, persistance après arrêt et relance. Cause : `BUILD_DIR_LIST` demandait `GET_CAT_INFO(":", <dossier du bureau>, 2)` ; la liste du bureau a `FOLD => NO_FOLDER`, donc `TRANSLATE` levait `NAME_ERROR`, et l'exception non traitée faisait attendre le runtime indéfiniment. |
| S2 | ~~Icône disquette toujours noire~~ | **fausse alerte** : `POST_MOUNT` sélectionne exprès le volume monté, et un clic sur le bureau le désélectionne bien |
| S3 | ~~90 % d'un cœur au repos~~ | **réglé au lot 1** : `GET_NEXT_EVENT` attend sur file vide, au plus un top (1/60 s), par un appel temporisé à `EXCLUSIVITE.ATTENDRE` ; CPU au repos 1 % |
| S4 | ~~Shutdown se termine par `TASKING_ERROR` puis gèle~~ | **réglé au lot 1** : les tâches serveurs se terminent par `terminate` au lieu de surveiller `HALTED` ; sortie propre, code 0 |
| S5 | ~~Frappe dans l'éditeur de nom : `CONSTRAINT_ERROR`~~ | **réglé au lot 2b** (TextEdit, `LINE_START`) |
| S6 | ~~Retaille d'une fenêtre : `CONSTRAINT_ERROR`~~ | **réglé au lot 2b** (`CURSRGN` masquée dans `STD_DRAW_PROC`, `OFFSET_RGN` sur région nulle) |
| S7 | ~~Les barres de défilement ne s'activent pas quand le contenu déborde~~ | **réglé au lot 2c** : test de clic du Window Manager (point global contre région locale), `TEST_CONTROL`, `TRACK_CONTROL`, messages du CDEF standard, transfert écran → écran du pilote vidéo, découpe du Finder |
| S8 | ~~Un nom sélectionné est surligné avec deux marges noires~~ | **réglé au lot 2e** : les noms étaient mesurés dans la police du port (Chicago 12) et tracés en Geneva 9 ; `POLICE_DES_NOMS` |
| S9 | ~~Tirer une icône : `CONSTRAINT_ERROR`~~ | **réglé au lot 2e** : `DROP_LIST` nul dans `TRACK_LIST_OVER_ELT`, `PORT_OF(NO_WINDOW)` au dépôt sur le bureau ; `DEPLACE_ELEMENTS` écrit |
| S10 | ~~Édition de nom : `CONSTRAINT_ERROR` dans certains cas~~ | **réglé au lot 2e** : `TE_REC` déplacé pendant la frappe (poignée non verrouillée), codes des flèches, tranches de `CUT`/`DELETE`/`PASTE`, glyphe absent dans `STD_TEXT` |

## 3. Concurrence : le tasking Ada 83 (le micro-noyau est retiré depuis le lot 6t)

**Modèle A : le micro-noyau maison — retiré au lot 6t.**
- Il gérait des PCB, TCB, RVB et NTB, des files READY par priorité, une liste DELAY, des tâches VBL et la commutation de pile en assembleur (`ASM_CODE.SWITCH`). Depuis les lots 4a et 5a plus rien ne commutait par lui : quinze de ses vingt-quatre routines n'avaient plus d'appelant.
- **Ses sources ne sont plus dans le dépôt** (Vincent : inutile d'archiver) ; elles sont dans son historique jusqu'au lot 6s. L'analyse du 4 décembre 2026 (lot 5e), ce noyau comme base d'un exécutif de tâches pour TLALOC, est dans `KALINDA_NOYAU_TLALOC.md` ; elle note que `SWITCH` ne sauve pas r12–r15 et dépend du cadre de pile (RBP).
- **`NOYAU` aujourd'hui** : la table des tâches (une « tâche » est un programme : ses globales, reçues à sa déclaration, et ses fenêtres ; le renommage de `TSK` en `PROG` est prévu dans un lot à part), la tâche courante (`CUR_TSK`, le détenteur du **jeton Toolbox** de `src/hide/jeton` : `JETON.PRENDRE` la positionne par `SET_CUR_TSK` et rétablit la zone de la tâche) et les globales du système. `NOYAU.GO( CODE, GLOBS )` déclare la tâche du Bureau avec ses globales et appelle son code directement, sur la pile courante.

**Modèle B : le tasking Ada 83**, déjà en service

| Tâche | Unité | Rôle |
|-------|-------|------|
| `LISTEN` | `x86_64_X11/x11_input.adb` | lit les événements X11, appelle `POST_EVENT`, `HIDE_CURSOR` et `SHOW_CURSOR` |
| `DETECTE_INSERTION_EJECTION` | `x86_64_linux/floppy_drvr.adb` | invite clavier, `POST_EVENT(DISK_EVENT)` |
| `SERVICE` | `hide/video_drvr.adb` | sérialise les accès à l'écran |
| `EXCLUSIVITE` | `kalinda-events-impl.adb` | sémaphore de la file d'événements |
| `CURSOR_ACCESS` | `kalinda-draw-impl.adb` | sémaphore du curseur |
| `SEMAPHORE` (type) | `kalinda-files-impl.adb` | sémaphores du File Manager |
| `GARDIEN` | `hide/jeton.adb` | jeton Toolbox (lot 5a) : un seul programme à la fois dans le Toolbox |
| `PROGRAMME` (type) | `kalinda-segment_loader-impl.adb` | une tâche par programme lancé (lot 5a) |

**Fragilités relevées dans le modèle B.** Les trois premières sont traitées au lot 1, pour `EXCLUSIVITE`, `CURSOR_ACCESS`, `SERVICE` et `SEMAPHORE`. Les appels `VTSK.ATT / FIN` du File Manager rendent le verrou sur exception depuis le lot 2 (`CREATE`, `RENAME`). Restent : la mort silencieuse de `LISTEN` ou de la tâche disquette sur exception ; et le `GET_LINE` bloquant de l'invite disquette, qui retarde l'arrêt si aucun disque n'a été inséré.
- **Verrou jamais rendu** : les sémaphores-tâches suivent le motif `DEBUT … FIN` sans traite-exception. Une exception entre les deux bloque définitivement la file.
- **Pas de terminaison** : `EXCLUSIVITE` boucle sans alternative `terminate`, donc le programme ne peut pas se terminer normalement. **Conséquence vérifiée (S1)** : toute exception non traitée devient un gel silencieux, parce que le runtime attend la fin de ces tâches dans `finalize_global_tasks`.
- **Lecture hors verrou** : `RETIRE_OU_DISPO_APPLICATION` teste `OLDEST = NO_EVT` sans prendre le verrou. La course est bénigne aujourd'hui.
- **Boucle d'attente** : `ASM_CODE.PROC_WAIT` vaut `null` sous Linux, donc la boucle finale de `SYSTEME` tourne à vide. Elle n'est atteinte qu'à l'arrêt.
- **Coopératif (lot 5a)** : un programme qui ne rappelle pas `GET_NEXT_EVENT` ou `WAIT_NEXT_EVENT` (calcul long, `delay`) garde le jeton et arrête tous les autres, comme sous MultiFinder. Éteindre ne peut imposer sa fin qu'à son prochain appel (lot 5b).

## 4. Code en commentaire : deux natures très différentes

Le recensement est heuristique (lignes `--` hors `--|` qui ressemblent à du code) et donne **environ 1 900 lignes**.

**(a) Pascal CodeWarrior jamais traduit.** On y trouve `_PB_GETCATINFO(@PB)`, `ALE^.FI`, `BEGIN … END`, `GOTO FIN`.

| Fichier | Lignes commentées | Contenu |
|---------|------------------:|---------|
| ~~`finder_code-moves.adb`~~ | ~~≈ 455 sur 579~~ | retiré au lot 3c (rôle tenu par `DEPLACE_ELEMENTS` et `COPIE_FICHIERS`) |
| ~~`finder_code-copy.adb`~~ | ~~≈ 312 sur 380~~ | fichier supprimé au lot 3c |
| `finder_code-lists.adb` | ≈ 150 | message d'ouverture ; `TROUVE_CREATEUR` (ébauche) retiré au lot 4b, réécrit dans `finder_code.adb` ; `DO_LIRE_INFOS` et `DISPOSE` traduits au lot 3c |
| `finder_code-cleanup_cmds.adb` | ≈ 107 | |
| `finder_code-icons.adb` | ≈ 59 | repli BNDL/FREF dans `SET_ICON` |
| ~~`kalinda-menus-impl.adb`~~ | | menu des programmes (`AJOUTE_…`, `ENLEVE_DU_MENU_PROGS`) : retiré au lot 5a, remplacé par `RECONSTRUIT_MENU_PROGS` |
| ~~`kalinda-windows-impl.adb`~~ | | `INTERACTIVE_TSK_WINS_IN_FRONT` : traduit au lot 5a |
| `kalinda-tool_utils-impl.adb` | | |

**(b) Ada volontairement désactivé**
- ~~`kalinda-dialogs-impl.adb` (vers 1009–1103) : traitement des exceptions par détournement de `__gnat_rcheck_*`~~. Retiré au lot 3d. Il est remplacé par un traite-exception Ada 83 dans la boucle du Finder, qui affiche une alerte d'erreur système avec reprise.
- Blocs plus petits dans `draw-impl-std_procs`, `draw-impl`, `windows-impl`, `memory.adb` (801–834 : `MEMCPY` et `MEMCMP` pour un GNAT sans runtime, laissés en l'état au lot 6a), `files-impl-sync`, `fonts-impl` et `text_edit-impl` : à revoir un par un.

Outil de recensement : `scripts/inventaire_commentaires.py` (lot 0).

## 5. Hygiène de l'arborescence

Tous les points ci-dessous sont **traités au lot 0**, sauf `impl_appl`, qu'on garde comme emplacement réservé. L'historique n'est pas réécrit : le pack ne fait que 12,7 Mio, et FA se compresse à 16 Ko.

- **`video_drvr.adb` en double** dans `hide/` et `x86_64_X11/`. C'est celui de `hide/` qui est compilé (`OP_OK_REFRESH`), parce qu'il passe en premier dans le chemin `-aI`. Celui de `x86_64_X11/` (`PRESENT`) a divergé et ne sert pas.
- **Répertoires absents ou non créés** : les scripts citent `src/impl_appl`, qui n'existe pas, et les répertoires `build_*` ne sont pas créés par les scripts.
- **Fichiers lourds versionnés** : binaires (`systeme_x86_64_*`, `go`, `ide_x86_64_linux`), le volume `FA` (100 Mo) et des objets dans `build_rpi1Bplus_nu/`.
- **Documentation obsolète** : le README pointe vers l'ancienne arborescence framagit, et `KALINDA_TREE.md` ne reflète plus `x86_64_linux_fb/` ni `x86_64_X11/`.

**Constaté au lot 5g.** Le dépôt suit de nouveau les exécutables `systeme_x86_64_X11`, `systeme_x86_64_linux_fb` et `ide_x86_64_linux`, ainsi que le `FA` de travail (100 Mo), malgré le `.gitignore` ; `FA.xz` en était absent. Le lot 5g ajoute `FA.xz` ; retirer les deux autres du suivi (`git rm --cached`) reste à décider.

## 5 bis à 5 vicies sexies. Bilans des lots 1 à 5h

Ils sont dans `KALINDA_ETAT_DES_LIEUX_BILANS.md`, séparés après le lot 6b pour garder ce document à une taille qu'on peut relire et réécrire d'un seul tenant.

## 5 vicies septies à 5 tricies quinquies. Bilans des lots 6a à 6i

Ils sont dans `KALINDA_ETAT_DES_LIEUX_BILANS_6.md`, séparés après les lots 6e à 6j pour la même raison.

## 5 tricies sexies à 5 quadragies sexies. Bilans des lots 6j à 6t

Dans `KALINDA_ETAT_DES_LIEUX_BILANS_6J.md` : `RESOURCES` (6j), `SEGMENT_LOADER` (6k), `FONTS` (6l), `EVENTS` (6m), `WINDOWS` (6n), `CONTROLS` (6o), `MENUS` (6p), `DIALOGS` (6q), `TOOL_UTILS` (6r), `DEVICES` (6s), `NOYAU` (6t).

## 6. Avertissements GNAT à examiner

| Emplacement | Avertissement | Appréciation |
|-------------|---------------|--------------|
| `memory-impl.adb:84` | la superposition `RAM use at RAM_BASE` est initialisée par défaut, car les champs accès valent `null` | sans danger sous Linux, où la RAM vient d'un `new` ; à surveiller sur machine nue. ~~`memory-impl.adb:776` : code inaccessible~~ (lot 6a) |
| `kalinda-dialogs-impl.adb:1067` | `STD_FILTER_PROC` peut être lu avant son initialisation | ordre d'élaboration |
| `types.adb:49,69,70` et `files-impl-sync.adb:236` | `UNCHECKED_CONVERSION` entre types de tailles différentes | |
| `files-impl.adb:175–194` | taille de `KTLEAF` non multiple de l'alignement | |
| ~~`finder_code-edit_cmds.adb` (`TAILLE`)~~ | variable lue sans avoir été affectée | un vrai défaut, corrigé au lot 5h (presse-papiers) ; celle de `finder_code-lists.adb` (`CI`, `TREEINFO`) a disparu au lot 3c |
| `finder_code.adb:1962` (`NOMS`) | peut être lue avant d'avoir une valeur | faux positif (lot 5h) : seuls les éléments `1 .. NB`, écrits, sont lus |

## 7. Organisation proposée (lots)

| Lot | Objet | Dépend de |
|-----|-------|-----------|
| 0 ✔ | **Socle** (livré : `KALINDA_LOT_0.md` et `.patch`) : scripts reproductibles, une seule source par unité, `.gitignore` des binaires et de `FA`, banc d'essai sans écran (Xvfb + xdotool + captures), doc d'arborescence à jour | — |
| 1 ✔ | **Concurrence et confinement** (livré : `KALINDA_LOT_1.md` et `.patch`) : tâches système terminables et traite-exception de dernier niveau (une exception devient un message, plus un gel), attente au repos (S3), `pragma IMPORT` remplacé par `pragma INTERFACE (C, …)` | — |
| 2 ✔ | **Finder sur un volume** (livré : `KALINDA_LOT_2.md` et `.patch`) : S1 (`BUILD_DIR_LIST` pour un volume posé sur le bureau), ouvrir et fermer les dossiers, nouveau dossier | 0 |
| 2b ✔ | **Renommage, valence, position des fenêtres** (livré : `KALINDA_LOT_2B.md` et `.patch`) : `FILES.RENAME`, volume renommable, doublons refusés, valence, fenêtres mémorisées et en escalier, retaille sûre (S5, S6) | 2 |
| 2c ✔ | **Control Manager et défilement** (livré : `KALINDA_LOT_2C.md` et `.patch`) : CDEF standard, `TRACK_CONTROL`, test de clic, transfert écran → écran, module `SCROLLERS` (S7) | 2b |
| 2d ✔ | **B-arbre, destruction, croissance des fichiers, cache** (livré : `KALINDA_LOT_2D.md` et `.patch`) : suppression avec fusion et recyclage, `SYNC_DELETE`, `SYNC_ALLOCATE`, cache des blocs, banc `essai_catalogue` | 2b |
| 2e ✔ | **Tirage, édition, mises à jour et sélection** (livré : `KALINDA_LOT_2E.md` et `.patch`) : icônes tirées et enregistrées, édition des noms sûre, sélection des noms (S8), région de mise à jour globale, événements d'activation | 2c |
| 2f ✔ | **Corbeille réelle et dépôts** (livré : `KALINDA_LOT_2F.md` et `.patch`) : `CAT_MOVE`, cibles de dépôt, ranger dans un dossier, jeter à la Corbeille, la vider | 2d, 2e |
| 3a ✔ | **Copie et édition** (livré : `KALINDA_LOT_3A.md` et `.patch`) : module `COPIE_FICHIERS`, Dupliquer, Suppr, curseur obscurci, marque de lecture et cache de `FILES` | 2f |
| 3b ✔ | **Second lecteur, copie entre volumes, éjection** (livré : `KALINDA_LOT_3B.md` et `.patch`) | 3a |
| 3c ✔ | **Le Finder en ordre** (livré : `KALINDA_LOT_3C.md` et `.patch`) : Get Info, Clean window, placement par rangées, `UPDATE_VOL_LIST`, listes libérées ; `COPY` et le Pascal de `moves` retirés | 3b |
| 3f ✔ | **Bureau, plume et menus en français** (livré : `KALINDA_LOT_3F.md` et `.patch`) : identité visible, textes accentués, README, inventaire des images | 3e |
| 3g | **Images de la ROM redessinées** (icônes, montre, polices avec majuscules accentuées), noms internes : avant toute publication | 3f |
| 3e ✔ | **Finitions du Finder** (livré : `KALINDA_LOT_3E.md` et `.patch`) : curseur, titres, `STD_RGN`, retour à la ligne, poser sur le bureau, Remplacer ? | 3d |
| 3 | **Traduction du Pascal restant** : ~~`moves`, `copy`~~ (lot 3c), `cleanup` (Initialize, avec les dialogues), `icons` (repli BNDL/FREF) ; ~~le Pascal du menu des programmes~~ (lot 5a) | 2d |
| 3d ✔ | **Dialogues et alertes en service, Initialize, défauts signalés** (livré : `KALINDA_LOT_3D.md` et `.patch`) : icône FB, TextEdit 580, clignotement, volumes désignés par leur référence, erreur système avec reprise | 3c |
| 4 | **Ada désactivé** dans les gestionnaires : pour chaque bloc, restaurer, réécrire ou supprimer, avec un journal des décisions | 0 |
| D4 ✔ | **Démonstrateur : application chargée de l'hôte** (livré : `KALINDA_DEMO_4.md` et `.patch`) : `impl_appl`, `CHARGEUR_HOTE`, `LANCEUR`, Bonjour | 3f |
| 4a ✔ | **Segment Loader** (livré : `KALINDA_LOT_4A.md` et `.patch`) : unité 18, `LAUNCH`, `EXIT_TO_SHELL`, tâche, zone et globales par programme, jeton, déchargement ; `FA.xz` réparé | D4 |
| 4b ✔ | **Documents et ressources des programmes** (livré : `KALINDA_LOT_4B.md` et `.patch`) : créateur, `COUNT_APP_FILES`, `GET_APP_FILES`, ressource de taille, partie ressources ouverte au lancement, Resource Manager en écriture | 4a |
| 4c ✔ | **Base du Bureau** (livré : `KALINDA_LOT_4C.md` et `.patch`) : liasses et icônes dans le `Desktop`, Imprimer (`APP_PRINT`), dépôt sur une application, taille modifiable, `#NOM` suit rangement et renommage | 4b |
| 5a ✔ | **Plusieurs programmes à la fois** (livré : `KALINDA_LOT_5A.md` et `.patch`) : jeton Toolbox, `LAUNCH` asynchrone, arrière-plan, menu des programmes, commutation par clic, fin en arrière-plan, Horloge | 4c |
| 5b ✔ | **Multiprogramme, suite** (livré : `KALINDA_LOT_5B.md` et `.patch`) : barre des menus par programme, un seul exemplaire et `OPEN_EVENT`, Éteindre avec des programmes ouverts (`STOP_EVENT`, fin imposée), `WAIT_NEXT_EVENT` | 5a |
| 5c ✔ | **Accessoires de bureau et fignolages** (livré : `KALINDA_LOT_5C.md` et `.patch`) : plume avec « Au sujet de KALINDA... » et les applications du dossier `Accessoires` ; séparation de menu, titre des fenêtres, Dupliquer, rangement d'une application qui tourne | 5b |
| 5d ✔ | **Standard File** (livré : `KALINDA_LOT_5D.md` et `.patch`) : dialogues Ouvrir et Enregistrer (`SF_GET_FILE`, `SF_PUT_FILE`) d'après le Pascal de 2009, deux listes, `SF_REPLY` modernisé ; recherche d'un trou et compaction de `MEMORY`, `"::"` de `FILES` | 5c |
| 5e ✔ | **Éjecter, fenêtres relues, corrections** (livré : `KALINDA_LOT_5E.md` et `.patch`) : Éjecter dans Standard File (par le Bureau), le Bureau relit ses fenêtres après un enregistrement, `SHOW_WINDOW`, alertes centrées, `GET_VOL_INFO`, touches sans caractère | 5d |
| 5f ✔ | **Refuser l'arrêt, dossiers et listes qui suivent le catalogue** (livré : `KALINDA_LOT_5F.md` et `.patch`) : `CANCEL_SHUTDOWN`, Éteindre un par un, fenêtres perdues fermées, Standard File relu, volume d'une application protégé ; `FILES` (`NAME_ERROR`), `MODAL_DIALOG`, `MEMORY` | 5e |
| 5g ✔ | **Dossiers ouverts déplacés, filtre de dialogue, icônes** (livré : `KALINDA_LOT_5G.md` et `.patch`) : `REATTACHE`, le Bureau tire un dossier ouvert, `RELIT_FENETRES` rattache au lieu de fermer ; filtre de Bonjour (`BONJOUR_FENETRE`), `MODAL_DIALOG` sans second tracé ; icônes de Bonjour et de l'Horloge ; `FA.xz` vierge | 5f |
| 5h ✔ | **Corbeille pleine, Remettre en place, presse-papiers** (livré : `KALINDA_LOT_5H.md` et `.patch`) : icône −8 dans la ROM, `SUIT_CORBEILLE`, Put Away (`A_L_ORIGINE`, `DOSSIER_D_ID`), `TAILLE` du presse-papiers, position d'un dossier rangé fermé ; `TE_INSERT` d'une chaîne vide | 5g |
| 6a ✔ | **Revue de `MEMORY`** (livré : `KALINDA_LOT_6A.md`, `_SUITE.md`, `_BANC.md` et `.patch`) : erreurs signalées (`STORAGE_ERROR`, `CONSTRAINT_ERROR`, codes d'Inside Macintosh), `IALLOC` recadré, `ESPACE_VIDE` et `CBFREE` tenus, `SET_SIZE` et `DEGAGE_LES_MOBILES` fiabilisés, purge, `TABLES`, `GZ_SAVE_HND` ; banc de torture `scripts/essai_memory.sh` | 5h |
| 6b ✔ | **Revue de `DRAW` (1), les régions** (livré : `KALINDA_LOT_6B.md`, `_SUITE.md` et `.patch`) : points signés, `CLOSE_RGN`, forme normale (`NORMALISER`), `XOR_RGN`, tables de travail à la mesure, `INSET_RGN` réécrit, `PT_IN_RECT`, `PT_IN_RGN`, `RECT_IN_RGN`, `PT_2_RECT`, renommages au travers des allocations, ports verrouillés ; banc `scripts/essai_regions.sh` | 6a |
| 6c ✔ | **Revue de `DRAW` (2), le tracé** (livré : `KALINDA_LOT_6C.md`, `_SUITE.md` et `.patch`) : `GET_PIXEL`, cœur commun du tracé (région, découpe, motif et mode du verbe), ovales, rectangles arrondis, lignes de Bresenham, cadres, cadres dans `OPEN_RGN`, `NOT_SRC_BIC` du pilote ; banc `scripts/essai_trace.sh` | 6b |
| 6d ✔ | **Revue de `DRAW` (3), polygones, arcs, reports** (livré : `KALINDA_LOT_6D.md`, `_SUITE.md` et `.patch`) : arêtes en escalier dans les régions (`AJOUTE_ARETE`, `SAVE_IN_RGN` retirée), polygones, arcs et `PT_TO_ANGLE`, `MAP_*`, `SCALE_PT`, `RANDOM` (graine par programme), `STUFF_HEX`, `FILL_POLY` ; banc `essai_trace` étendu | 6c |
| 6e ✔ | **Revue de `DRAW` (4), transferts de bits, tracé en mémoire, défilement** (livré : `KALINDA_LOT_6E.md`, `_SUITE.md` et `.patch`) : `REMPLIR_*` en mémoire, moteur `TRANSFERER` (mise à l'échelle, huit modes, écran et mémoire, découpe exacte, recouvrement), `COPY_BITS`, `COPY_MASK`, `SCROLL_RECT` (`DEFILER`), écritures masquées du pilote ; banc `essai_trace` étendu | 6d |
| 6f ✔ | **Revue de `DRAW` (5), texte, polices, curseur, ports** (livré : `KALINDA_LOT_6F.md`, `_SUITE.md` et `.patch`) : `STD_TEXT` (mode, style, `SPACE_EXTRA`, plume cachée), mesures, `FM_SWAP_FONT` (remplacement, style, cache), règle du curseur, `MOVE_PORT_TO`, `INIT_PORT` ; banc `essai_trace` étendu | 6e |
| 6g ✔ | **Revue de `TEXT_EDIT`** (livré : `KALINDA_LOT_6G.md`, `_SUITE.md`, `_MODULE_1.md`, `_MODULE_2.md` et `.patch`) : corps réécrit (lignes, affichage, sélection par différence, `REMPLACER`, clic, `TE_SCROLL`, `TEXT_BOX`, TEScrap), interligne, `DRAW_DIALOG` ; banc `scripts/essai_texte.sh` | 6f |
| 6h ✔ | **Revue de `FILES`** (livré : `KALINDA_LOT_6H.md`, `_SUITE.md` à `_SUITE_4.md`, `_BANC.md` et `.patch`) : casse des noms (format inchangé), blocs de contrôle rendus, chemins d'accès qui partagent leur état, cache par bloc du disque, volume plein, ordre du montage, marque en `NATURAL`, `SET_SIZE` qui rend les blocs, `FLUSH_VOL` complet, volume éjecté, `SET_F_INFO`, `SET_CAT_INFO` ; banc `scripts/essai_fichiers.sh`, vérificateur `scripts/verifie_volume.py` | 6g |
| 6i ✔ | **Entrées de `DRAW` en attente** (livré : `KALINDA_LOT_6I.md` et `.patch`) : `EQUAL_RECT`, `SET_RAND_SEED`, `GET_RAND_SEED` ; banc `essai_trace` étendu | 6h |
| 6j ✔ | **Revue de `RESOURCES`** (livré : `KALINDA_LOT_6J.md`, `_MODULE_1` à `_3`, `_BANC` et `.patch`) : routines récrites, exceptions, noms de ressources, `FILES.SAME_FILE`, mise à jour sûre et tassement ; banc `essai_ressources`, `verifie_ressources.py` | 6i |
| 6k ✔ | **Revue de `SEGMENT_LOADER`** (livré : `KALINDA_LOT_6K.md`, `_MODULE`, `_BANC` et `.patch`) : la fin d'un programme (`FILES.CLOSE_FILES_OF`, `RESOURCES.RSRC_ZONE_INIT`), `LAUNCH` sans exception, `EXIT_TO_SHELL`, la taille mémoire, les blocs programme de `NOYAU` ; banc `essai_chargeur` et ses éprouvettes ; scénario `lancements` | 6j |
| 6l ✔ | **Revue de `FONTS`** (livré : `KALINDA_LOT_6L.md`, `_MODULE`, `_BANC` et `.patch`) : module récrit (cache par programme invalidé par `GLOBALES.VERSION_RESSOURCES`, police chargée et contrôlée, Geneva pour une famille absente, noms, `REAL_FONT`, `SET_FONT_LOCK`) ; symbole manquant des polices de la « ROM » en 253 ; banc `essai_polices`, `verifie_polices.py`, scène 18 du chargeur | 6k |
| 6m ✔ | **Revue de `EVENTS`** (livré : `KALINDA_LOT_6M.md`, `_BANC` et `.patch`) : touches de modification par le pilote clavier (`KEYBOARD_MODIFIERS`), bouton suivi, `STILL_DOWN` et `WAIT_MOUSE_UP` d'Inside Macintosh, file pleine, masque par programme (`MASQUE_EVENEMENTS`), genres réservés ignorés, `ACTIVATION`, `GET_KEYS` ; `MENU_KEY` ; banc `essai_evenements`, scène 19 du chargeur, scénario `commandes` | 6l |
| 6n ✔ | **Revue de `WINDOWS`** (livré : `KALINDA_LOT_6N.md`, `_BANC` et `.patch`) : fenêtres cachées à leur place et ignorées partout, la fenêtre active (`CHANGE_D_ACTIVE`), `SEND_BEHIND`, `BRING_TO_FRONT` sans activation, `CLOSE_WINDOW`, `DISPOSE_WINDOW`, retaille, ports, cadres, coins ronds, entrée interne 43 pour le chargeur ; banc `essai_fenetres`, scène 20 du chargeur, scénario `fenetres` | 6m |
| 6o ✔ | **Revue de `CONTROLS`** (livré : `KALINDA_LOT_6O.md`, `_MODULE_1`, `_MODULE_2`, `_BANC` et `.patch`) : corps récrit sans renommage de la fiche, `DISPOSE_CONTROL` et `KILL_CONTROLS`, le tracé (port, découpe, stylo, police), cases et ronds, `HILITE_CONTROL`, `TRACK_CONTROL` d'un contrôle inactif, `NO_CONTROL`, `DIALOG_SELECT`, `DRAW_CONTROLS` dans le Bureau ; banc `essai_controles`, scénario `controles` | 6n |
| 6p ✔ | **Revue de `MENUS`** (livré : `KALINDA_LOT_6P.md`, `_MODULE_1` à `_3`, `_BANC` et `.patch`) : corps récrit, le numéro du menu, la ligne 0, `GET_M_HDL`, `SET_ITEM`, `GET_ITEM`, `CALC_MENU_SIZE`, `MENU_SELECT` (retour au relâcher, pointeur à côté du menu, menu ramené dans l'écran), `MENU_KEY`, le menu allumé par barre, `DISPOSE_MENU`, `APPEND_MENU` ; banc `essai_menus`, scénario `choix` | 6o |
| 6q ✔ | **Revue de `DIALOGS`** (livré : `KALINDA_LOT_6Q.md`, `_MODULE_1` à `_3`, `_BANC` et `.patch`) : corps récrit, `PARAM_TEXT` au tracé, le clavier du filtre standard, le contour et l'icône des alertes, la frappe rendue, `NO_DIALOG`, l'état par programme ; banc `essai_dialogues` (8 scènes), scénario `dialogues` ; 125 mutations sur 125 sont vues ; régression : 46 scénarios sans défaut, six persistances et le catalogue ; 74 captures sur 386 diffèrent de celles du lot 6p, dont 17 voulues (le contour des alertes, le scénario `dialogues`), 14 par conséquence (un kilo-octet d'état par programme) et 43 par l'heure | 6p |
| 6r ✔ | **Revue de `TOOL_UTILS`** (livré : `KALINDA_LOT_6R.md`, `_MODULE_1`, `_MODULE_2`, `_BANC` et `.patch`) : corps récrit, les dix-sept routines vides écrites, les bits numérotés comme dans TAHX, la virgule fixe sur 64 bits, `MUNGER`, `PACK_BITS`, les angles, `SHIELD_CURSOR` (entrée `DRAW.HIDE_CURSOR_IN`) ; banc `scripts/essai_outils.sh` | 6q |
| 6s ✔ | **Revue de `DEVICES`** (livré : `KALINDA_LOT_6S.md`, `_MODULE`, `_BANC` et `.patch`) : corps récrit, fiches rendues remises à neuf, refus sans exception, routine absente non appelée, `FIRST_PERIPHERAL`, `DEVICE_ERROR` de `INPUT` et `OUTPUT`, `OPEN_ALL_DRIVERS` ; `DIALOGS.SET_DIALOG_ICON` et les sept dialogues à icône ; `STANDARD_FILE` relu ; banc `scripts/essai_pilotes.sh` | 6r |
| 6t ✔ | **Revue de `NOYAU`** (livré : `KALINDA_LOT_6T.md`, `_MODULE`, `_BANC` et `.patch`) : le micro-noyau retiré, six routines, `GO( CODE, GLOBS )`, plus de type `PROG` ni de `SET_GADR`, `NO_TSK_GIVEN` pour une tâche rendue ; `ASM_CODE` sans commutation ; l'IDE retiré du dépôt ; banc `scripts/essai_noyau.sh` | 6s |
| R ✔ | **Revue module par module** : ~~`MEMORY`~~ (lot 6a), ~~`DRAW`~~ (lots 6b à 6f), ~~`TEXT_EDIT`~~ (lot 6g), ~~`FILES`~~ (lot 6h) : terminée | 5h |
| 6 | **Avertissements à risque** (§6) | — |
| 7 | **Préparation TLALOC** : regrouper les traces `TEXT_IO` derrière un paquetage de trace dépendant de la cible ; vérifier que TLALOC accepte `pragma INTERFACE (ADA, …)` avec `use at` sur sous-programme ; recenser les lectures de paramètres `out` (interdites en Ada 83, non signalées par GNAT : par exemple `RETIRE_OU_DISPO_APPLICATION`) ; clarifier `IO_EXCEPTIONS` (GNAT emploie le sien, et `src/api/io_exceptions.ads` n'est pas compilé) | 1 |

## 8. Piste pour le tasking (direction retenue le 2 décembre 2026, mise en œuvre aux lots 5a et 5b)

Ada 83 n'offre pas d'identification de la tâche appelante (c'est `Task_Identification` en Ada 95). Or tout le Toolbox s'appuie sur `GADR(CUR_TSK)` pour les globales par tâche (`THE_PORT`, `CUR_ZONE`, …).

Une piste fidèle à MultiFinder et en Ada 83 pur :
- chaque programme est une tâche Ada ;
- un seul programme à la fois détient le **jeton Toolbox** ;
- le jeton se cède dans `GET_NEXT_EVENT`, ou dans un futur `WAIT_NEXT_EVENT` ;
- `CUR_TSK` désigne alors le détenteur du jeton, et les globales par tâche restent valides ;
- les tâches pilotes (`LISTEN`, disquette) ne touchent au Toolbox que par `POST_EVENT`, sous moniteur ;
- l'attente d'un événement devient une attente bloquante sur une entrée gardée, ce qui règle aussi S3 ;
- le micro-noyau (files READY, `SWITCH`, RVB) peut alors être retiré, ou réduit à la tenue des PCB et TCB.

**Lot 5e.** L'analyse du noyau comme exécutif de tâches pour TLALOC est dans `KALINDA_NOYAU_TLALOC.md`.

**Lots 5a et 5b.** Les quatre premiers points sont en service : tâche `PROGRAMME` par programme, jeton `JETON` (tâche `GARDIEN`), cession dans `GET_NEXT_EVENT` et dans `WAIT_NEXT_EVENT` (lot 5b), `CUR_TSK` posé par `JETON.PRENDRE`. La barre des menus est, elle aussi, une globale de tâche (lot 5b). Le micro-noyau ne sert plus qu'aux PCB et TCB (`NEW_PROG`, `DECLARE_TSK`, `GADR`).

**Lot 6t.** Le dernier point est fait : le micro-noyau est retiré, `NOYAU` est réduit à la tenue des fiches de tâche (`DECLARE_TSK`, `DISPOSE_TSK`, `CUR_TSK`, `SET_CUR_TSK`, `GADR`) ; les blocs programme disparaissent aussi.
