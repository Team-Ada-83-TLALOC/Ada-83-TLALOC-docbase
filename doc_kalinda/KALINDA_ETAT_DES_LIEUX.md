# KALINDA — État des lieux et plan de remise en état

Relevé du 2 décembre 2026, sur le dépôt `Team-Ada-83-TLALOC/Ada-83-KALINDA` (commit « drvr X11 » du jour).
Construction et essais faits avec GNAT 13.3 (`-gnat83`) sous Ubuntu, affichage virtuel Xvfb.
Mis à jour après les lots 0 à 5b et les décisions de Vincent (§ 0).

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

## 1. Ce qui marche

- **Les deux cibles x86_64 compilent sans erreur** : `make_x86_64_linux_X11.sh` et `make_x86_64_linux_fb.sh` (seulement des avertissements).
- **Au lancement X11** : bureau tramé, barre de menus (« Bureau », plume, Fichier, Edition, Rangement, depuis le lot 3f), Corbeille.
- **Les menus se déroulent**, et leurs articles sont activés ou grisés.
- **Disquette** : la commande `I FA` dans le terminal monte le volume, qui apparaît en icône « SANS TITRE ». La trace affiche `MOUNT amap size 2880`.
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
- Blocs plus petits dans `draw-impl-std_procs`, `draw-impl`, `windows-impl`, `memory.adb` (801–834), `files-impl-sync`, `fonts-impl` et `text_edit-impl` : à revoir un par un.

Outil de recensement : `scripts/inventaire_commentaires.py` (lot 0).

## 5. Hygiène de l'arborescence

Tous les points ci-dessous sont **traités au lot 0**, sauf `impl_appl`, qu'on garde comme emplacement réservé. L'historique n'est pas réécrit : le pack ne fait que 12,7 Mio, et FA se compresse à 16 Ko.

- **`video_drvr.adb` en double** dans `hide/` et `x86_64_X11/`. C'est celui de `hide/` qui est compilé (`OP_OK_REFRESH`), parce qu'il passe en premier dans le chemin `-aI`. Celui de `x86_64_X11/` (`PRESENT`) a divergé et ne sert pas.
- **Répertoires absents ou non créés** : les scripts citent `src/impl_appl`, qui n'existe pas, et les répertoires `build_*` ne sont pas créés par les scripts.
- **Fichiers lourds versionnés** : binaires (`systeme_x86_64_*`, `go`, `ide_x86_64_linux`), le volume `FA` (100 Mo) et des objets dans `build_rpi1Bplus_nu/`.
- **Documentation obsolète** : le README pointe vers l'ancienne arborescence framagit, et `KALINDA_TREE.md` ne reflète plus `x86_64_linux_fb/` ni `x86_64_X11/`.

## 5 bis. Défauts corrigés au lot 1 dans la file d'événements

- `FREE_NOT_OLDEST` ne mettait pas à jour `RECENT` en retirant la fin de file, ce qui laissait un chaînage sur un élément libéré.
- `FLUSH_EVENTS` (sans appelant) lisait `EVB( NO_EVT )`, ne relisait pas la tête de file, et lisait `OLDEST` hors verrou.

## 5 ter. Bilan du lot 2

**Corrigé dans FILES.**
- `ACCESS_FOLDER` (c'était un bouchon).
- L'accès indexé de `GET_CAT_INFO` (`INDEX` était ignoré), avec un nouveau champ `CATINFO.NAME` : extension de l'interface, acceptée.
- `BTNEXT`.
- Le chaînage des volumes dans `MOUNT`, qui bouclait sur lui-même.
- L'allocation des nœuds du B-arbre (liste libre rangée dans le `PREC` d'une racine tige) et la scission de tige non réécrite.
- `CREATE`, qui acceptait un nom déjà pris.
- La libération du verrou de volume sur exception.

**Corrigé dans le Finder.**
- `BUILD_DIR_LIST` et l'en-tête des listes.
- La liste rattachée à la fenêtre et l'indice d'origine.
- `MAJ_WINDOW`, qui dessinait dans le mauvais port.
- New Folder, avec son chemin et la numérotation des noms.
- `FIN_EDITION_NOM` et l'activation des barres.
- L'icône par défaut.
- L'écriture des volumes à l'arrêt.
- L'icône de la Corbeille à la fermeture.

## 5 quater. Bilan du lot 2b

**FILES.**
- `RENAME` implanté (`SYNC_RENAME`) : contrôle du nom (1 à 31 caractères, sans `:`), refus d'un doublon (`USE_ERROR`, comme `dupFNErr`), mise à jour du lien remontant d'un dossier, et du nom du volume pour la racine.
- Le chemin `"Vol:"` désigne le dossier racine.
- Valence du dossier parent tenue à la création (`MAJ_VALENCE`).
- `FORMAT` : rectangles de fenêtre de la racine et de la Corbeille écrits en `(H, V)`.
- B-arbre : `BTDELETE` remplacé par une suppression **sans rééquilibrage** (clé exacte retirée de sa feuille, tiges inchangées) ; `NUMBERBEFOREEQUAL` peut rendre 0, scission devant la première clé, `BTFIND` ne boucle plus, `BTMODIFY` part de la racine.

**Finder.**
- Fin d'édition du nom : longueur logique du texte, appel de `FILES.RENAME`, ancien nom retracé en cas de refus, liste de l'élément édité au lieu de `CUR_LIST`.
- Fenêtres par défaut en escalier (`DECALAGE_DEFAUT`).
- Rectangle et défilement mémorisés à la fermeture (`frRect` et `frScroll` d'Inside Macintosh).

**Toolbox.**
- TextEdit : `LINE_START` (S5).
- Control Manager : `CURSRGN` masquée dans `STD_DRAW_PROC` ; `SET_C_REF_CON` et `GET_C_REF_CON` sur `REF_CON` (S6).
- QuickDraw : `OFFSET_RGN` teste la région nulle avant de la déréférencer.

**Banc d'essai.** Primitives `taper` et `tirer` ; scénarios `renommer`, `volume`, `position`, `retaille`.

**Limites connues après le lot 2b.**
- Défilement (S7).
- Suppression sans rééquilibrage : feuilles peu remplies possibles ; l'arbre des extensions, à recherche « plus grande clé inférieure ou égale », n'est pas couvert.
- `SYNC_DELETE` (non appelé) : clé du lien remontant fausse (`IOWNER => FOLD.ID`), pas de mise à jour de la valence, boucle sans sortie dans la variante par fichier.
- Le `FA` actuel garde l'écart de valence d'origine à la racine (`Desktop` créé avant la correction).
- Inside Macintosh limite le nom d'un volume à 27 caractères ; `RENAME` en accepte 31.
- La Corbeille s'ouvre vide.

## 5 quinquies. Bilan du lot 2c

**Control Manager.**
- CDEF standard complet pour la barre de défilement : géométrie commune (le curseur suit `MIN .. MAX`), `calcCRgns`, `thumbCntl`, `posCntl` ; plus de division par zéro ni de copie de découpe perdue.
- `TRACK_CONTROL` réécrit : action donnée à l'appel, cadence de 30 actions par seconde, tirage du curseur par `thumbCntl`, `DRAG_GRAY_RGN` puis `posCntl`.
- `TEST_CONTROL`, `MOVE_CONTROL` (position absolue, paramètre `NEW_TOP_LEFT`), `DRAG_CONTROL`, `SET_CTL_VALUE` (bornée) ; un contrôle invisible n'est plus dessiné.

**Window Manager.** Test de clic sur `CONT_RGN` et case de retaille d'abord ; `MOVE_WINDOW` garde l'origine ; `DRAG_GRAY_RGN` rend le décalage contraint ; case de retaille sur les traits des barres.

**QuickDraw et pilote vidéo.** Transfert écran → écran implanté (`SERV_TRANSFER_LINES`) ; hauteur et largeur remises dans l'ordre pour `SCROLL_RECT`.

**Finder.** Barres à l'emplacement standard (`CADRE_BARRE`, `ZONE_ICONES`), tracées sous une découpe étendue au port ; module `SCROLLERS` réécrit ; englobant calculé à l'ouverture ; position de défilement conservée au montage.

**Limites connues après le lot 2c.**
- Région de mise à jour en coordonnées locales (globales sur le Macintosh) : compensé dans le Finder, à corriger dans le Window Manager.
- `SCROLL_RECT` sur une région non rectangulaire (fenêtre recouverte) : tout est redessiné, faute de `UNPROTECTED_MOVE_RGN_HDL`.
- Défilement horizontal non exercé par le banc ; ~~barres d'une fenêtre passée à l'arrière-plan non vidées~~ (réglé au lot 2e).
- `GET_MOUSE` rend des coordonnées globales (locales dans Inside Macintosh).
- ~~Sélection des noms (S8)~~ (réglé au lot 2e).

## 5 sexies. Bilan du lot 2d

**B-arbre.** Suppression avec libération des nœuds vides, fusion des nœuds à moins d'à moitié pleins, clés de tiges recalées, racine abaissée ; nœuds libérés recyclés (genre `FREE`, sans changement de format) ; chaînage `PREC` tenu et réparé au montage ; clé remontée d'une scission de tige et clé inférieure à toutes corrigées ; `BTMODIFY` ne boucle plus ; ordre des clés d'extensions rendu total.

**Croissance des fichiers.** `SYNC_ALLOCATE` réécrit : unités (octets puis groupes), premier bloc d'extension marqué, triplet du FCB utilisé avant l'arbre, extension `(1, …)` du catalogue respectée ; fichiers arbres d'identificateurs 3 et 4, leur triplet reporté dans les informations du volume ; lecture au-delà du premier triplet corrigée ; blocs libres du volume comptés.

**Cache.** Pages reconnues par fichier et bloc (l'écriture du bloc 1 d'un arbre écrasait celui de l'autre) ; `GETPAGE` sûr en cas d'appel imbriqué ; pages d'un fichier fermé oubliées.

**Destruction.** `SYNC_DELETE` comme `HDelete` (dossier vide, fichier fermé, racine et Corbeille refusées), blocs et triplets rendus, valence et compteurs tenus ; destruction d'un fichier ouvert sans blocage. `GET_CAT_INFO` d'un absent rend `NAME_ERROR` ; un chemin complet ignore le dossier de départ.

**Limites connues après le lot 2d.** Le fichier catalogue ne rétrécit pas ; l'arbre des extensions ne dépasse pas son triplet ; `NBOFFREEALB` part de la valeur du volume (non vérifiée sur le `FA` actuel) ; `CONTIGUS` non exploité ; cache linéaire sans ordre d'usage.

## 5 septies. Bilan du lot 2e

**Tirage des icônes.** `TRACK_LIST_OVER_ELT` ne touche plus à `DROP_LIST` (nul) ; `DRAG` rend `DRAGOK`, part d'un point global et ne perd plus sa région ; le dépôt sur le bureau passe par le port du gestionnaire de fenêtres ; `DEPLACE_ELEMENTS` déplace les icônes sélectionnées dans leur liste, invalide les places quittées et occupées, enregistre le lieu (`SET_F_INFO`) et recalcule englobant et barres.

**Édition des noms.** TextEdit : `TE_REC` verrouillé pendant les modifications (`H_GET_STATE` / `H_SET_STATE`), `TE_LENGTH` tenu, tranches de `CUT`, `DELETE`, `PASTE` corrigées, flèches 28 à 31, `COMMANDE_FLECHE` réécrite, recherche de mot bornée, ligne touchée juste. Finder : destination de 1 024 pixels (pas de passage à la ligne), recentrage sur la vue, longueur logique, sélection depuis 0. `STD_TEXT` : glyphe absent.

**Sélection (S8).** Noms mesurés et tracés en Geneva 9 (`POLICE_DES_NOMS`).

**Gestionnaire de fenêtres.** Région de mise à jour en global (`INVAL_RGN`, `VALID_RGN`, `BEGIN_UPDATE`, `MOVE_WINDOW`, `SIZE_WINDOW`, `DRAW_NEW`, `PAINT_ONE`, `PAINT_BEHIND`) ; compensation de `CREE_FENETRE` retirée. Événements d'activation émis (tâche propriétaire mentionnée) : `ACTIVER` et `DESACTIVER` du Finder tournent enfin.

**Limites connues après le lot 2e.** Dépôt dans une autre liste sans effet ; lieu d'un volume du bureau enregistré mais pas relu au montage ; icône éditée par clic sur son nom affichée non sélectionnée ; dialogues et IDE non éprouvés avec les événements d'activation.

## 5 octies. Bilan du lot 2f

**FILES.** `CAT_MOVE` implanté (`SYNC_CAT_MOVE`, comme `CatMove`) : même volume, nom libre dans la destination, ni racine ni Corbeille, pas dans sa propre descendance, fichier fermé ; clés bureau et fichier changées, lien remontant tenu, valences tenues. Banc du catalogue : phase 6B (13 contrôles) et Corbeille relue puis vidée à la seconde session.

**Finder.** `TRACK_LIST_OVER_ELT` traduit (cible survolée inversée, découpe hors fenêtres sur le bureau) ; `CIBLE_DEPOT`, `CORBEILLE_DE`, `LISTE_OUVERTE` ; `DEPLACE_ELEMENTS` traite les dépôts sur un dossier, un volume, la Corbeille, ou dans une autre fenêtre, et tient les fenêtres ouvertes (un élément parti reste invisible dans sa liste) ; liste de la Corbeille construite depuis le dossier Corbeille du volume (`REMPLIT_LISTE` partagé avec `BUILD_DIR_LIST`), fenêtre agrandie ; Vider la Corbeille (destruction en profondeur), article activé au montage et au dépôt.

**Limites connues après le lot 2f.** Pas de copie entre volumes ; un dossier ouvert ne se déplace pas ; rien ne se pose sur le bureau depuis une fenêtre ; la fenêtre Corbeille ne montre qu'un volume ; pas de confirmation pour vider ; icône de Corbeille pleine absente.

**Notées par Vincent.** Édition des noms : la touche Suppr insérait un caractère ; le curseur masquait le trait d'insertion. Traitées au lot 3a.

## 5 nonies. Bilan du lot 3a

**Copie.** Module `COPIE_FICHIERS` (le `COPIE_FICHIERS_` de la version Pascal, paquetage de bibliothèque) : fichier par blocs puis octets, partie ressources `#NOM` (élément à part dans KALINDA), FINFO reporté sans les identificateurs, dossier en profondeur ; copie de fichier interrompue retirée. Finder : Dupliquer (« Copie de NOM », décalée, sélectionnée) ; `FIND_ELEMENT` prend l'élément du dessus.

**FILES.** `SYNC_INPUT` fait avancer la marque ; `SYNC_OPEN` rend le FCB sur un élément absent ; cache des blocs : double chaînage tenu dans `GETNEWPAGE` (`CONSTRAINT_ERROR` après 126 pages neuves).

**Édition.** Suppr (127) dans `TE_KEY` ; curseur obscurci à la frappe et au clignotement si la souris est immobile ; `OBSCURE_CURSOR` tient jusqu'au mouvement suivant (`CURSOR_OBSCURED`) ; tabulation et échappement ignorés dans un nom.

**Limites connues après le lot 3a.** Copie entre volumes non éprouvée faute de second lecteur ; copie interrompue d'un dossier laissée partielle ; place du point d'insertion sensible au pixel cliqué.

## 5 decies. Bilan du lot 3b

**Pilote.** Deux lecteurs (`FLOPPY_A`, `FLOPPY_B`), numéro du lecteur dans l'événement disque, éjection (`CMD_EJECT`, code 7), invite sans blocage par `poll` (l'arrêt avec un lecteur libre se termine).

**FILES.** `EJECT` passe au pilote ; mise hors ligne unique ; `UNMOUNT` retire aussi un volume hors ligne ; `MOUNT` remet en ligne un volume éjecté (périphérique, cache neuf, cartographie, arbres). **RESOURCES** : la cartographie ouverte désigne son fichier.

**Finder.** Montage sur le lecteur de l'événement ; remontage retrouvé par le nom parmi les icônes grisées ; fichier `Desktop` noté par volume et fermé avant éjection ; `EJECT_THROW_VOLUME` ; Eject du menu ; volume jeté à la Corbeille ; copie par tirage entre volumes.

**Limites connues après le lot 3b.** Volumes distingués par leur nom ; volume entier tiré ailleurs sans effet ; pas de dialogue « Remplacer ? » ; fenêtres d'un volume éjecté fermées.

**Suites proposées :** rangement des fenêtres (Clean window), poser sur le bureau, fenêtres d'information ; plus tard, distinguer les volumes par leur référence plutôt que par leur nom.

## 5 undecies. Bilan du lot 3c

**Get Info.**
- `DO_LIRE_INFOS` traduit : une fenêtre par élément sélectionné ; sans sélection, l'élément dont la fenêtre est la vue ; `INFO_OPEN` réarmé à la fermeture.
- `DRAW_INFO_CONTENT` réécrit : icône, nom, puis type, taille, lieu et dates.
- `TREEINFO` récursif : le Finder ne compte que les éléments visibles (ni invisibles ni `#NOM`), les tailles comprennent tout.
- Volume : place libre lue dans `GET_VOL_INFO`. Corbeille du bureau : celles de tous les volumes.
- Article Informations autorisé au montage et par Select All.
- La taille mémoire d'une application et le nom du créateur viendront avec le lancement : `HEAP_SIZE_TEXT` est nul, ses utilisations sont gardées.

**Clean window** : `RANGE_FENETRE`. Les icônes sont posées sur la grille, dans l'ordre de la liste, depuis le coin du contenu, et leurs lieux enregistrés.

**`NEW_LOC_IN_LIST`** : `H := H0` au lieu de `NH := H0`. Les fenêtres se remplissent par rangées, et non plus en une seule colonne.

**Listes.**
- `UPDATE_VOL_LIST` reporte au catalogue les lieux et les icônes modifiés.
- `DISPOSE` libère la liste, après en avoir détaché les fenêtres Informations et les globales.

**Retiré** : le paquetage `COPY` et `finder_code-copy.adb`, `DESOFFLINE_VOLUME`, le Pascal de `moves` (555 lignes) et celui de `DISPOSE`.

**Banc** : scénarios `infos` et `ranger` (20 au total) ; `depots` et `defilement` mis aux rangées.

**Limites connues après le lot 3c.**
- La grille de 64 points est plus étroite qu'un nom comme « Sans titre 2 », d'où des places sautées.
- Find, Page Setup et Print sont vides ; Initialize attend les dialogues.
- Défaut à confirmer : l'icône grisée d'un dossier peut être tracée par-dessus sa fenêtre quand celle-ci recouvre exactement la fenêtre parente.

## 5 duodecies. Bilan du lot 3d

**Défauts signalés.**
- Icône de disque brouillée. Il y avait deux causes :
  - `DI_BADMOUNT` détruisait la ressource `ICON` partagée que rend `GET_ICON` ;
  - une copie de disque en ligne dans l'autre lecteur était prise pour l'original par `MOUNT`, et le Finder désignait les volumes par leur nom.

  Les éléments du bureau désignent maintenant leur volume par sa référence (`VOLUMES_DU_BUREAU`).
- TextEdit, ligne 580 : lecture bornée en fin de texte.
- Clignotement : `CARET_DERN_MAJ` initialisé.
- Marges noires autour d'un nom en édition : effacées.

**Dialogues et alertes.**
- `MODAL_DIALOG` : la réponse du filtre est prise en compte (retour = OK), et le point d'insertion clignote.
- `FLASH_OK_BUTTON` ne bloque plus après un retour au clavier.
- Alerte -1 : dessinée dès le stade 0.
- Coupure des mots corrigée (minuscules).

**Finder.**
- Initialize : confirmation, nom, démontage, `DI_ZERO`, remontage ; le volume de démarrage est le premier monté.
- Alerte « nom déjà pris ».
- Erreur système : alerte avec reprise (OK) ou arrêt (Annuler).

**Banc** : 24 scénarios, dont `copie_fb`, `clignotement`, `initialiser` et `illisible`.

**Limites connues après le lot 3d.**
- ~~Un texte statique renvoyé à la ligne commence par un blanc~~ (réglé au lot 3e).
- ~~L'icône grisée d'un dossier peut être tracée par-dessus sa fenêtre~~ (réglé au lot 3e : `STD_RGN`).
- `DLG_CUT`, `DLG_COPY` et `DLG_PASTE` ne sont pas éprouvés ; aucun dialogue non modal n'est employé.

## 5 terdecies. Bilan du lot 3e

**Petits défauts.**
- Curseur : il est caché une seule fois au repos après un clic, revient au mouvement et reste visible.
- Titre des fenêtres : découpe à la largeur exacte du texte.
- QuickDraw : `STD_RGN` intersecte enfin la région de visibilité quand elle est rectangulaire. Une fenêtre recouverte peignait ses régions par-dessus celles de devant.
- TextEdit : une ligne renvoyée commence au mot, et non au blanc qui le précède.

**Bureau.** Un élément tiré d'une fenêtre sur le bureau est rangé dans la racine de son volume, marqué `ON_DESK`, et son dossier d'origine est noté dans `AWAY_FROM`. Il est relu au montage, grisé à l'éjection et retiré au démontage. `EST_VOLUME` et `DOSSIER_DE` remplacent le test « bureau, donc volume ».

**Remplacer ?** La question est posée une fois par dépôt. Avec OK, l'élément de même nom est détruit en profondeur, sauf un dossier ouvert ou un dossier qui contient l'élément déplacé. `DEPLACE_ELEMENTS` a été réécrit.

**Banc** : 26 scénarios, dont `bureau_pose` et `remplacer`, et un sixième essai de persistance.

**Reporté.**
- La Corbeille pleine (une icône de plus dans la ROM, à dessiner pour KALINDA).
- La fenêtre Corbeille sur tous les volumes (il faudrait le dossier de chaque élément d'une liste).
- La commande « Ranger » (Put Away).

## 5 quattuordecies. Bilan du lot 3f

**Identité.** Menu programme « Bureau » ; une plume dessinée pour KALINDA au caractère 20 de Chicago 12, à la place de la pomme ; « Au sujet de KALINDA... ».

**Français.** Menus Fichier, Edition, Rangement, articles traduits dans le même ordre. Textes accentués grâce aux constantes de `TYPES` (`E_AIGU`…), les sources restant en ASCII. Les polices n'ont pas de majuscules accentuées. TextEdit ne coupe plus un mot sur une lettre accentuée.

**README.** Présentation (inspiré du Macintosh Plus et d'*Inside Macintosh*), mention des marques, origine des images.

**Inventaire des images de la ROM** (lot 3f) :
- à redessiner : la montre, la disquette, la corbeille et le dossier (en premier), l'application, les trois icônes d'alerte, et les trois polices ;
- formes élémentaires, sans urgence : flèche, I, croix, plus, page cornée ;
- rien à faire pour les trames.

**Reporté.** Le dessin des images et des polices, avec les majuscules accentuées ; le renommage des noms internes (`FINDER_CODE`, noms des polices).

## 5 quindecies. Démonstrateur 4 (branche `demo4`)

**Montré.** Une application Ada 83 compilée à part est chargée par `dlopen` :
- elle est construite par `make_appli_x86_64_X11.sh` et se compose de l'interface, des corps vides de `src/impl_appl` et de son propre code ;
- elle tourne dans sa tâche (`LANCEUR`) et appelle le Toolbox par les tables du système ;
- elle rend la main au Bureau, normalement ou sur exception rattrapée.

Le Bureau la lance par un double-clic sur un fichier APPL, dont la partie données donne le chemin sur l'hôte (`scripts/pose_appli.sh`).

**Appris.**
- L'application partage les globales et la zone du Bureau (`CUR_TSK` unique) : c'est sans danger tant que le Bureau l'attend.
- La bibliothèque reste chargée, et son état survit d'un lancement à l'autre.
- `NOMfinal` de GNAT finaliserait le runtime commun.
- 220 Ko sans mise au point, dont l'essentiel est `api_bdy`.

**Défaut trouvé dans `FA.xz`.** Le bloc 45, premier bloc de la partie ressources de `Desktop`, est marqué libre : le volume est antérieur à la correction du lot 2d. La première écriture d'un fichier de données le reprenait et détruisait la carte de `Desktop`. `pose_appli` retire `Desktop`, que le Bureau recrée. Reste à régénérer `FA.xz` ou à écrire une vérification de volume.

**Scripts.** `impl_appl` est retiré des chemins du système, et le système est lié au runtime GNAT partagé (`-bargs -shared`, `-ldl`).

## 5 sedecies. Bilan du lot 4a

**Segment Loader** (unité 18) : `LAUNCH` et `EXIT_TO_SHELL`. Un programme a :
- son bloc programme et son bloc de tâche (`DECLARE_TSK`, une tâche Ada sans pile du micro-noyau) ;
- sa zone (384 Ko dans la zone origine, rendue à la fin) ;
- ses globales (port du WMgr, dossier du fichier APPL, ressources de la ROM).

Le jeton Toolbox se réduit à `SET_CUR_TSK` et `INTERACTIVE_TSK`, puisque le Bureau attend. `LAUNCH` revient à la fin du programme : c'est un écart à Inside Macintosh, le Bureau restant résident. La bibliothèque est finalisée et déchargée, et un nouveau lancement la relit : on peut reconstruire une application sans quitter KALINDA.

**Corrigé au passage.**
- `DISPOSE_TSK` rend l'entrée des événements.
- `CHECK_UPDATE` ne rend que les fenêtres de la tâche courante, et le fond du bureau au Bureau seul.
- Le montage recompte les blocs libres sur la carte.
- `FA.xz` est réparé (bloc 45) par `scripts/repare_volume_lot0.py`, à passer aussi sur les copies de travail.

**Reste** :
- les documents et leur créateur ;
- la taille mémoire (ressource de taille) ;
- la partie ressources du programme ;
- le menu des programmes et la concurrence (jeton dans `GET_NEXT_EVENT`) ;
- la pose demande un écran, puisque le pilote vidéo s'ouvre à l'élaboration.

## 5 septendecies. Bilan du lot 4b

**Documents.** Un double-clic sur un document cherche l'application de même créateur (`TROUVE_CREATEUR`). La recherche commence par le volume du document, puis passe aux autres volumes montés, en parcourant les catalogues sans les corbeilles ni les `#NOM`. Les documents d'une sélection de même créateur partent ensemble (seize au plus). Si le créateur est introuvable, une alerte s'affiche. Le Bureau transmet les documents par `SET_APP_FILES`, et le programme les lit par `COUNT_APP_FILES`, `GET_APP_FILES` et `CLR_APP_FILES`. Le dossier du document tient lieu de numéro de volume.

**Taille et ressources du programme.** Ressource `'SIZE'` −1 de `#NOM` : taille souhaitée, puis minimale, sinon `NOT_ENOUGH_MEMORY` ; 384 Ko sans ressource. La partie ressources est ouverte au lancement, dans les globales du programme, et fermée à sa fin. Lire les informations affiche la mémoire d'une application et « Document *application* » pour un document.

**Resource Manager.** `ADD_RESOURCE`, `ADD_REF`, `WRITE_RES_BODY` et `UPDATE_RES_FILE` écrivent. L'en-tête à l'octet 0 ne peut pas être réécrit, parce que la marque de `FILES` compte depuis 0 et que `SET_INDEX` prend un `POSITIVE`. Un pointeur `"RMAP"` à l'octet 257 donne donc la place de la carte. Les fichiers sans pointeur gardent leur carte à 257. Les corps de ressources sont lus et écrits à l'adresse du bloc : GNAT range une composante de taille dynamique après `NEXT` dans `HANDLES.OBJET`, ce qui décalait les données de 8 octets.

**Corrigé au passage.**
- Placement des icônes : `PLACELESNONPLACES` gardait un `renames` à travers une allocation.
- Les parties `#NOM` ne sont plus montrées comme éléments.

**Pose.** `pose_appli.sh` prend la taille en Ko. `pose_document.sh` pose un document texte avec son type et son créateur.

**Reste.**
- Base du Bureau (`BNDL`, `FREF`) : icônes propres des applications et des documents.
- `APP_PRINT` et le dépôt d'un document sur une application.
- Taille modifiable dans les informations.
- `COMPACT_RES_FILE`.
- Menu des programmes et concurrence (lot 5).
- Pose sans écran.

## 5 duodevicies. Bilan du lot 4c

**Liasses et Desktop.**
- La pose écrit les icônes PBM d'une application (`'ICON'` 128..) et sa liasse (`'BNDL'` 128 : signature et type → icône ; `BNDL` et `FREF` d'Inside Macintosh réunis) dans sa partie ressources, et la marque `BUNDLE`.
- Le Bureau copie liasse et icônes dans le `Desktop` du volume (`ENREGISTRE_LIASSE`, indicateur `INITED` à la place de `RIEN8`). Cela se fait à l'ouverture du dossier de l'application ou quand il la cherche comme créateur. Une copie est enregistrée de nouveau sur son volume.
- Les icônes des fichiers viennent d'une table par volume, remplie depuis le `Desktop`. `SET_ICON` reçoit le volume ; le test de clic passe par `SET_ICON`.
- Le `Desktop` est fermé à l'arrêt : seul `CLOSE` reporte la longueur d'un fichier dans le catalogue.

**Resource Manager.** `UNIQUE_ID` est écrit. `RMVE_RESOURCE` est réécrit (carte reconstruite). `CHANGED_RESOURCE` marque la carte, sans quoi rien n'était écrit.

**Bureau.**
- Imprimer envoie les documents à leur application avec `APP_PRINT`.
- Des documents lâchés sur une application la lancent avec eux.
- La taille mémoire se modifie dans Lire les informations (`SEGMENT_LOADER.SET_APP_MEMORY_SIZE`).
- La partie ressources `#NOM` suit le rangement et le renommage.

**Rangement.** Création de `archives/` (`test_kalinda`, `make_test.sh`, `repare_volume_lot0.py`), de `scripts/menage_essais.sh` et de `doc/KALINDA_APPLICATIONS.md` (mode d'emploi). Nouveau scénario `liasse` (28 au total) et septième essai de persistance.

**Reste.**
- Place des applications dans le `Desktop` (`'APPL'`).
- `Desktop` écrit seulement à l'éjection ou à l'arrêt (reconstruction du Desktop).
- `COMPACT_RES_FILE`.
- Masque dessiné à part dans la pose.
- Icônes provisoires de Bonjour à redessiner.
- ~~Menu des programmes et concurrence (lot 5)~~ (lot 5a).
- Les cibles gelées restent en place. `src_pdf/` sera supprimé par Vincent.

## 5 undevicies. Bilan du lot 5a

**Modèle.** Coopératif, celui de MultiFinder. Le jeton Toolbox (`src/hide/jeton`, tâche `GARDIEN`) laisse un seul programme à la fois dans le Toolbox. `JETON.PRENDRE( T )` fait de `T` la tâche courante (`SET_CUR_TSK`) et rétablit sa zone, `JETON.RENDRE` range la zone courante dans ses globales. `GET_NEXT_EVENT` rend le jeton quand il n'a rien pour le programme, attend un top au plus, puis le reprend.

**Segment Loader** (réécrit). Une fiche par programme (8 au plus) et une tâche Ada `PROGRAMME` chacun :
- `LAUNCH` revient aussitôt, le programme au premier plan ; un programme déjà lancé repasse devant ;
- à sa fin, la tâche ferme ses fenêtres et sa partie ressources, passe le premier plan au programme le plus récemment quitté (`QUITTE`) et rend le jeton ;
- le Bureau relève les programmes finis après chaque événement (`GET_EXITED`) : zone, globales, tâches et bibliothèque libérées, alerte en cas d'exception ;
- `SET_FRONT_PROGRAM` (entrée 8) tient la chaîne de l'arrière-plan (`INTERACTABLES`), note les passages dans les globales des tâches, met les fenêtres du programme devant et fait refaire le menu des programmes.

**Événements.** `EN_ARRIERE_PLAN` et `EN_AVANT_PLAN` (suspend et resume de MultiFinder) viennent des globales de la tâche, et non plus de la file. Un programme en arrière-plan ne reçoit que les événements non interactifs ; les disques sont pour le Bureau seul ; les activations vont à la tâche de la fenêtre. Un clic dans la fenêtre d'un autre programme, ou dans le bureau pour un programme, fait passer ce programme devant, et il est consommé. `EVENT_AVAIL` n'explore plus qu'en lecture : il retirait l'événement.

**Fenêtres.** `FIND_WINDOW` rend `IN_SYS_WIN` pour la fenêtre d'un autre programme, sans commuter. `INTERACTIVE_TSK_WINS_IN_FRONT` est traduit du Pascal. Son relais appelait l'entrée 41 (`CHECK_UPDATE`) au lieu de 42.

**Menus.** Le menu des programmes est refait depuis la table (`RECONSTRUIT_MENU_PROGS`), en zone système : titre, le programme devant ; lignes, les autres. `CHOISIT_AU_MENU_PROGS` remplace le Pascal. `INSERT_MENU` décalait les menus à l'envers et écrasait celui de la place visée. Les largeurs se mesurent dans la police des menus, et non dans celle du port de l'appelant.

**Bureau.** Éteindre est refusé tant qu'un programme est ouvert (levé au lot 5b). La chaîne de l'arrière-plan ne contient plus le Bureau au départ : il y était en même temps que devant, ce qui la bouclait.

**Applications.** Horloge (`src/appli/horloge.adb`, créateur `HORL`, 128 Ko), qui avance en arrière-plan ; Bonjour passe le clic de la barre à `MENU_SELECT` et n'attend plus par `delay`. Scénario `multiprogramme` (29 au total). `doc/KALINDA_APPLICATIONS.md` a un paragraphe « Plusieurs applications à la fois ».

**Reste** : traité au lot 5b, sauf les icônes de Bonjour et de l'Horloge, à redessiner.

## 5 vicies. Bilan du lot 5b

**Une barre des menus par programme.** La barre est une globale de tâche (`BARRE`), comme la liste des menus que MultiFinder échangeait avec chaque application. `MENU_LIST` devient la fonction qui rend la barre de la tâche courante ; elle crée une barre minimale à la première demande. Une barre forcée sert le temps d'en construire ou d'en tracer une autre. `DRAW_MENU_BAR` trace la barre du programme au premier plan, quel que soit l'appelant (l'ancien corps devient `TRACE_BARRE`). Le menu des programmes est remplacé dans chaque barre à son prochain tracé (`PROG_MENU_VERSION`). Le Segment Loader donne au programme une barre minimale dans sa zone ; le Bureau range la sienne dans ses globales au démarrage.

**Un seul exemplaire.** La fiche note le chemin de la bibliothèque sur l'hôte. Relancer une application, ou lancer une copie qui désigne la même bibliothèque, ramène devant celle qui tourne. Les documents lui arrivent par `OPEN_EVENT` ; elle les lit par `COUNT_APP_FILES` et `GET_APP_FILES`.

**Éteindre avec des programmes ouverts.** Le Bureau demande leur fin (`STOP_EVENT`, globale `ARRET_DEMANDE`), puis attend (`VERIFIE_ARRET`). Au bout de cinq secondes, une alerte nomme un programme qui reste. OK impose la fin de ceux qui restent : elle se fait au prochain `GET_NEXT_EVENT` par `EXIT_TO_SHELL`, avec le jeton. Annuler renonce à éteindre.

**`WAIT_NEXT_EVENT`** (entrée 16 d'`EVENTS`) : l'événement nul n'est rendu qu'au bout de `SLEEP` (une `DURATION`), sans tenir le jeton ; `MOUSE_MOVE` quand la souris sort de `MOUSE_RGN`.

**Applications.** L'Horloge et Bonjour ont une barre Fichier/Quitter (Commande-Q). L'Horloge attend par `WAIT_NEXT_EVENT` et se termine sur `STOP_EVENT`. Bonjour reçoit les documents par `OPEN_EVENT` ; il ignore exprès `STOP_EVENT`, pour montrer la fin imposée. Scénario `barres` (30 au total) ; l'étape « Éteindre refusé » de `multiprogramme` est retirée.

**Reste.**
- Une application ne peut pas encore refuser l'arrêt (le « Annuler » d'un dialogue « Enregistrer ? »).
- La plume ne fait rien depuis une application : pas d'accessoires de bureau.
- Dupliquer a posé la copie à la place d'une autre icône, par-dessus elle : placement à revoir.
- Icônes de Bonjour et de l'Horloge à redessiner.

## 6. Avertissements GNAT à examiner

| Emplacement | Avertissement | Appréciation |
|-------------|---------------|--------------|
| `memory-impl.adb:83` | la superposition `RAM use at RAM_BASE` est initialisée par défaut, car les champs accès valent `null` | sans danger sous Linux, où la RAM vient d'un `new` ; à surveiller sur machine nue |
| `kalinda-dialogs-impl.adb:1110` | `STD_FILTER_PROC` peut être lu avant son initialisation | ordre d'élaboration |
| `types.adb:49,69,70` et `files-impl-sync.adb:227` | `UNCHECKED_CONVERSION` entre types de tailles différentes | |
| `files-impl.adb:175–194` | taille de `KTLEAF` non multiple de l'alignement | |
| `finder_code-edit_cmds.adb` (`TAILLE`) | variable lue sans avoir été affectée | celle de `finder_code-lists.adb` (`CI`, `TREEINFO`) a disparu au lot 3c |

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

**Lots 5a et 5b.** Les quatre premiers points sont en service : tâche `PROGRAMME` par programme, jeton `JETON` (tâche `GARDIEN`), cession dans `GET_NEXT_EVENT` et dans `WAIT_NEXT_EVENT` (lot 5b), `CUR_TSK` posé par `JETON.PRENDRE`. La barre des menus est, elle aussi, une globale de tâche (lot 5b). Le micro-noyau ne sert plus qu'aux PCB et TCB (`NEW_PROG`, `DECLARE_TSK`, `GADR`).
