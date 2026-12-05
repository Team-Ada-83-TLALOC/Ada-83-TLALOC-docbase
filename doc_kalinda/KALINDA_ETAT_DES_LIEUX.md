# KALINDA — État des lieux et plan de remise en état

Relevé du 2 décembre 2026, sur le dépôt `Team-Ada-83-TLALOC/Ada-83-KALINDA` (commit « drvr X11 » du jour).
Construction et essais faits avec GNAT 13.3 (`-gnat83`) sous Ubuntu, affichage virtuel Xvfb.
Mis à jour après les lots 0 à 6b et les décisions de Vincent (§ 0).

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

## 1. Ce qui marche

- **Les deux cibles x86_64 compilent sans erreur** : `make_x86_64_linux_X11.sh` et `make_x86_64_linux_fb.sh` (seulement des avertissements).
- **Au lancement X11** : bureau tramé, barre de menus (« Bureau », plume, Fichier, Edition, Rangement, depuis le lot 3f), Corbeille.
- **Les menus se déroulent**, et leurs articles sont activés ou grisés.
- **Disquette** : la commande `I FA` dans le terminal monte le volume, qui apparaît en icône « DISQUE_1 ». La trace affiche `MOUNT amap size 2880`.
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

## 3. Concurrence : deux modèles cohabitent

**Modèle A : le micro-noyau maison** (`kalinda-noyau-impl.adb`, `ASM_CODE.SWITCH`)
- Il gère des PCB, TCB, RVB et NTB, des files READY par priorité, une liste DELAY, des tâches VBL et la commutation de pile en assembleur.
- **Il est encore compilé, mais il ne sert presque plus.** En dehors de NOYAU, seuls `GO`, `CUR_TSK`, `SET_CUR_TSK`, `SET_GADR`, `GADR`, `NEW_PROG`, `DECLARE_TSK` et les `DISPOSE_` ont des appelants.
- `NEW_TSK`, `NEW_SUB_TSK`, `CALL_RDV`, `ACCEPT_RDV`, `END_RDV`, `IT_CALL`, `NEW_NTRY` et `END_TSK` n'ont **aucun appelant**.
- `NOYAU.GO` appelle le code du Finder directement, sur la pile courante (`EXE`), sans aucune commutation.
- `CURRENT_TSK` est une variable globale unique. Depuis le lot 5a, elle désigne le détenteur du **jeton Toolbox** (`src/hide/jeton`) : `JETON.PRENDRE` la positionne et rétablit la zone de la tâche.
- Analyse du 4 décembre 2026 (lot 5e) : ce noyau comme base d'un exécutif de tâches pour TLALOC, dans `KALINDA_NOYAU_TLALOC.md`. `SWITCH` ne sauve pas r12–r15 et dépend du cadre de pile (RBP).
- Point de vigilance : `ASM_CODE.SWITCH` change RSP sous le runtime GNAT, qui garde des données par thread (pile secondaire, exceptions). Ce n'est pas exercé aujourd'hui, mais deviendrait dangereux si on le réactivait à côté de vraies tâches Ada.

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
- `FRAME_RGN` et `STD_RGN` pendant `OPEN_RGN` ; les lignes obliques dans une région, pas encore au banc (lot 6c).
- `EQUAL_RECT` manque dans l'interface (il changerait la table).
- `TRANSFERT_RGN_MASQUE_NON_PROTEGE` (lot 6e) et la police (lot 6f) renomment encore un bloc au travers d'une allocation.
- La tâche `X11_INPUT.LISTEN` ne s'arrête pas sans une première entrée.
- Prochaine étape : le lot 6c, le tracé (`GET_PIXEL` d'abord, pour pouvoir le tester).

## 6. Avertissements GNAT à examiner

| Emplacement | Avertissement | Appréciation |
|-------------|---------------|--------------|
| `memory-impl.adb:84` | la superposition `RAM use at RAM_BASE` est initialisée par défaut, car les champs accès valent `null` | sans danger sous Linux, où la RAM vient d'un `new` ; à surveiller sur machine nue. ~~`memory-impl.adb:776` : code inaccessible~~ (lot 6a) |
| `kalinda-dialogs-impl.adb:1067` | `STD_FILTER_PROC` peut être lu avant son initialisation | ordre d'élaboration |
| `types.adb:49,69,70` et `files-impl-sync.adb:227` | `UNCHECKED_CONVERSION` entre types de tailles différentes | |
| `files-impl.adb:175–194` | taille de `KTLEAF` non multiple de l'alignement | |
| ~~`finder_code-edit_cmds.adb` (`TAILLE`)~~ | variable lue sans avoir été affectée | un vrai défaut, corrigé au lot 5h (presse-papiers) ; celle de `finder_code-lists.adb` (`CI`, `TREEINFO`) a disparu au lot 3c |
| `finder_code.adb:1961` (`NOMS`) | peut être lue avant d'avoir une valeur | faux positif (lot 5h) : seuls les éléments `1 .. NB`, écrits, sont lus |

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
| 6c–6f | **Revue de `DRAW`, suite** : le tracé et `GET_PIXEL` (6c) ; polygones et `MAP_*` (6d) ; transferts de bits (6e) ; texte, curseur, ports (6f) | 6b |
| R | **Revue module par module** : ~~`MEMORY`~~ (lot 6a), `DRAW` (lots 6b à 6f), puis `TEXT_EDIT` et `FILES` | 5h |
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
