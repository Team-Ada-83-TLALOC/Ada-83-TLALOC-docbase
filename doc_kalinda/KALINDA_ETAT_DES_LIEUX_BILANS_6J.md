# KALINDA — État des lieux : bilans des lots 6j à 6t

Suite de `KALINDA_ETAT_DES_LIEUX.md` (les bilans des lots 1 à 5h sont dans `KALINDA_ETAT_DES_LIEUX_BILANS.md`, ceux des lots 6a à 6i dans `KALINDA_ETAT_DES_LIEUX_BILANS_6.md`).

## 5 tricies sexies. Bilan du lot 6j

**Revue de `RESOURCES`**, sur la méthode des lots 6a à 6h. Le module n'avait jamais été revu ; presque chaque routine avait un défaut, et la partie du corps qui les porte (1 130 lignes) est récrite d'un seul tenant (`KALINDA_LOT_6J.md`, `KALINDA_LOT_6J_MODULE_1.md` à `_3.md`, `KALINDA_LOT_6J_BANC.md`). Le lot a été refait le jour même, avant d'être appliqué, sur deux décisions de Vincent (`KALINDA_LOT_6K_PREPARATION.md`) : **des exceptions** plutôt qu'un code `RES_ERROR`, et **les noms de ressources**, tenus comme dans la version Pascal de 2009. Le format du fichier change, sans compatibilité (un bloc des noms suit la carte).

Les défauts les plus graves :
- **une ressource purgeable modifiée pouvait être perdue** (la question laissée par le lot 6a) : purgée avant sa mise à jour, elle était écrite avec une taille nulle. `CHANGED_RESOURCE` rend maintenant la poignée non purgeable jusqu'à l'écriture ;
- **un volume plein détruisait le fichier** : une donnée ajoutée était écrite à la place de la carte, récrite plus loin à la mise à jour seulement. Les données vont maintenant à la fin, la carte du fichier reste valide jusqu'à ce que la nouvelle soit écrite, et `UPDATE_RES_FILE` réserve sa place avant de rien toucher ; il tasse le fichier (`COMPACT_RES_FILE` était vide) ;
- une poignée ou un fichier qui n'est pas une ressource, la dernière ressource d'un fichier retirée, un fichier ouvert deux fois, un fichier qui n'a pas la forme d'un fichier de ressources, une ressource de taille nulle : des `CONSTRAINT_ERROR`, deux cartes pour un fichier, un chemin d'accès perdu à chaque essai ;
- une ressource purgée n'était pas rechargée dans sa poignée ; la carte, relogeable, était passée par référence à des routines qui allouent ; les poignées de la « ROM », commune, étaient prises dans la zone du programme demandeur.

**Les exceptions** : `RES_NOT_FOUND`, `RES_F_NOT_FOUND`, `ADD_RES_FAILED`, `RMV_RES_FAILED`, `RES_ATTR_ERR` ; une opération refusée ne change rien. Seules les recherches (`GET_RESOURCE`, `GET_IND_RESOURCE`, `GET_NAMED_RESOURCE`) rendent `null` pour une ressource qui n'existe pas : le système s'en sert. Aucun appelant du système n'a eu à changer. Sur l'hôte GNAT, une application ne rattrape ces exceptions que par `when others` (elle a sa copie de `kalinda.ads`) : accepté pour l'instant.

**Les noms** : un bloc de chaînes de style Pascal attaché à la carte (`E.NAMES`), écrit à sa suite dans le fichier ; `OFS_IN_NAME` y désigne le nom d'une référence, −1 sans nom. Un nom est rangé sans ses blancs de fin, 255 caractères au plus (`CONSTRAINT_ERROR` au-delà) ; vide, c'est « pas de nom » ; les noms se comparent sans la casse, et `GET_NAMED_RESOURCE` rend la première ressource qui porte le nom. Un nom retiré est ôté du bloc.

Une entrée d'interface : `FILES.SAME_FILE`. Les applications sont à reconstruire.

**Le banc** `scripts/essai_ressources.sh` exerce `RESOURCES` au hasard contre un modèle (18 sortes d'opérations, trois fichiers, des noms de toutes longueurs et de casse variée, une graine sur quatre dans une petite zone, une sur cinq sur un volume presque plein), et **`scripts/verifie_ressources.py`** relit du dehors chaque fichier de ressources et le compare à ce que le banc dit y avoir laissé. Campagne : 140 graines, 180 000 opérations, sans échec ; 418 fichiers et 5 753 ressources relus du dehors, noms compris. Quarante-quatre mutations (treize sur les noms, cinq sur les exceptions) : quarante-trois vues, une équivalente ; quatre demandent plus de graines, et deux ont montré un défaut du tirage du banc, corrigé. Régression complète sans défaut (40 scénarios, persistances 2 à 7, `essai_catalogue.sh`) : aucune exception de `RESOURCES` dans le système ; les 347 captures ne diffèrent de celles du lot 6i que par les heures, les dates, la taille de Bonjour, un kilo-octet de mémoire libre dans « À propos » et un trait d'insertion.

**Reste.**
- Une application ne rattrape pas une exception de `RESOURCES` par son nom : à régler avec le chargeur de TLALOC.
- Le format du fichier de ressources dépend des dispositions de GNAT, comme celui du volume.
- Deux programmes sur un même fichier de ressources ; les fichiers de ressources qu'une application laisse ouverts à sa fin ; `ROM_MAP_HDL` alloué par chaque application à son lancement.
- Neuf points à valider (`KALINDA_LOT_6J_BANC.md`, 6j.14) : `SET_RES_ATTRS` qui marque la carte, le tassement à chaque mise à jour, `RELEASE_RESOURCE` d'une ressource de la « ROM », `SET_RES_LOAD`, le nom coupé par `GET_RES_INFO`, l'ordre des refus, `SET_RES_ATTRS` d'une ressource protégée, `WRITE_RESOURCE` en lecture seule, `OFS_IN_NAME` en `LONG`.
- ~~Prochaine étape : à convenir~~ : la revue de `SEGMENT_LOADER` (lot 6k).

## 5 tricies septies. Bilan du lot 6k

**Revue de `SEGMENT_LOADER`** (`KALINDA_LOT_6K.md`, `KALINDA_LOT_6K_MODULE.md`, `KALINDA_LOT_6K_BANC.md`). Le module ne se joue pas au hasard : son banc, `scripts/essai_chargeur.sh`, **tient la place du Bureau** et lance de vraies applications d'essai, les éprouvettes, dont le comportement est dicté par leurs documents. Dix-sept scènes, une exécution chacune, sur un volume neuf. Le même banc joué sur le lot 6j y trouve 15 scènes en échec sur 17.

Les défauts les plus graves :
- **cinq lancements par session** : `NOYAU.NEW_PROG` ne mettait pas le bloc programme dans la liste où `DISPOSE_PROG` le cherche ; les blocs n'étaient jamais rendus, et le sixième lancement levait `CONSTRAINT_ERROR` dans le Bureau. Il n'y avait d'ailleurs que cinq blocs pour les huit programmes annoncés (`MAX_PROGS` passe de 7 à 10) ;
- **un fichier laissé ouvert par un programme le restait jusqu'à l'arrêt**, et ce qu'il avait ajouté à un fichier de ressources autre que sa partie ressources était perdu. À la fin d'un programme, sa tâche retire ses fenêtres, met à jour et ferme ses fichiers de ressources (`RESOURCES.RSRC_ZONE_INIT`, qui était vide), puis ferme ses autres chemins d'accès (`FILES.CLOSE_FILES_OF`, entrée 45 : chaque chemin d'accès connaît la tâche qui l'a ouvert) ;
- `EXIT_TO_SHELL` était arrêté par un `when others` du programme ; `LAUNCH` laissait sortir une exception en gardant la zone du programme comme zone courante du Bureau, ou en laissant les documents de `SET_APP_FILES` au programme lancé ensuite ; depuis le lot 6j, lire ou changer la taille mémoire fermait la partie ressources que l'appelant avait ouverte.

**Décisions de Vincent** : les fichiers laissés ouverts sont fermés et les fichiers de ressources modifiés écrits ; la taille mémoire d'un programme en cours ne change pas (`SET_APP_MEMORY_SIZE` lève `USE_ERROR`) ; `EXIT_TO_SHELL` pose `FIN_FORCEE`.

`LAUNCH` ne lève plus d'exception. Les applications sont à reconstruire (une entrée dans `FILES`, `MAX_PROGS`).

**Essais** : les 17 scènes passent ; les 28 mutations du lot sont vues par le banc ; les 41 scénarios à l'écran (un de plus, `lancements` : sept lancements de suite, puis la taille mémoire d'un programme en cours), les six persistances et le catalogue passent, sans exception dans les consoles ; les bancs de `FILES` et de `RESOURCES` repassent ; 355 captures comparées à celles du lot 6j : 50 diffèrent, 29 par le cadran de l'Horloge, 11 par des dates, 2 par le trait d'insertion, 8 sont celles de `lancements`, qui échoue sur le lot 6j.

**Reste.**
- `NOYAU` n'est pas revu : seuls `NEW_PROG`, `FIND_PROG` et `DECLARE_TSK` sont touchés.
- ~~Le Bureau ne dit rien quand la taille mémoire d'une application qui tourne est refusée~~ : il le dit par une alerte (suite du lot 6k, `KALINDA_LOT_6K_SUITE.md`, décision de Vincent du 8 décembre 2026). Son traite-exceptions autour de `LAUNCH` ne sert plus.
- Un fichier dont le volume est éjecté à la fin du programme reste ouvert, sans propriétaire.
- Des huit points à valider (`KALINDA_LOT_6K_BANC.md`, 6k.9), Vincent a répondu aux points 1 (`CLOSE_FILES_OF` reste visible des applications), 3 (`LOAD_FAILED` pour un fichier absent) et 4 (l'alerte) ; restent les points 2 et 5 à 8, et toujours les neuf du lot 6j.
- ~~Prochaine étape : la revue de `FONTS`~~ (lot 6l), puis `EVENTS`, `WINDOWS`, `CONTROLS`, `MENUS`, `DIALOGS` (l'ordre d'Inside Macintosh, donné par Vincent ; `TEXT_EDIT` est fait).

## 5 tricies octies. Bilan du lot 6l

**Revue de `FONTS`** (`KALINDA_LOT_6L.md`, `KALINDA_LOT_6L_MODULE.md`, `KALINDA_LOT_6L_BANC.md`). Le module est récrit (le calcul du style du lot 6f est gardé). Banc `scripts/essai_polices.sh` en sept scènes, la dernière au hasard contre un modèle, avec deux fichiers de polices faits par le banc ; vérificateur des polices de la « ROM » lues dans le source, `scripts/verifie_polices.py` ; une scène de plus au banc du chargeur (la police du fichier d'un programme, vue des autres). Joué sur le lot 6k, le banc échoue dans six scènes sur sept, et le vérificateur trouve sept défauts.

Les défauts les plus graves :
- **le cache des polices était commun à tous les programmes et jamais invalidé** : la police choisie par un programme dans son fichier servait aux autres, et restait dans le cache après la fermeture du fichier, poignée détruite ; le Bureau levait une exception au tracé suivant. Le choix est maintenant gardé par programme, et tant que les ressources n'ont pas changé (`GLOBALES.VERSION_RESSOURCES`, augmenté par `RESOURCES`) ;
- une police purgée était rendue vide, et une police d'un fichier prise sans contrôle : `DRAW` lisait hors du bloc. La police rendue est chargée et bien formée ;
- **le symbole manquant était collé au ü** dans les trois polices de la « ROM » : un caractère absent était tracé « ü□ », hors de son avance. Le symbole est passé en 253 (seules les données changent) ; Monaco est déclarée à largeur fixe ;
- `GET_FONT_NAME` levait `CONSTRAINT_ERROR` dans presque tout tampon ; `REAL_FONT` répondait toujours oui ; `SET_FONT_LOCK` ne faisait rien.

**Décisions de Vincent** : le symbole manquant dans sa propre case ; les vrais noms, sans la casse, et ceux des familles apportées par un fichier ; Times et Courier gardent 5 et 6 ; −1 pour un nom inconnu ; une famille absente donne Geneva de la taille la plus proche, puis Chicago 12 ; les polices des fichiers prises en charge proprement.

Les applications n'ont pas à être reconstruites (seuls des commentaires de `kalinda.ads` changent).

**Essais** : le banc des polices passe ; 28 des 30 mutations du lot sont vues (l'une par la scène 18 du chargeur), les deux autres sont sans effet observable (6l.6) ; les 18 scènes du chargeur, les bancs de `RESOURCES`, de `TEXT_EDIT` et du tracé passent (le modèle du banc du tracé suit la nouvelle règle de substitution) ; les 41 scénarios à l'écran, les six persistances et le catalogue passent, sans exception dans les consoles ; 356 captures comparées à celles du lot 6k suite : 43 diffèrent, 29 par le cadran de l'Horloge, 13 par les fenêtres d'informations (dates, et la taille du fichier d'une application, qui porte le chemin de sa bibliothèque), 1 par le trait d'insertion ; aucune par le texte.

**Reste.**
- Sept points à valider (`KALINDA_LOT_6L_BANC.md`, 6l.8), dont le format des polices venues d'un Macintosh (le symbole manquant y est après `lastChar`) et l'ajout de polices à la « ROM » (New York, Times et Courier n'ont rien à tracer).
- Les points 2 et 5 à 8 du lot 6k, les neuf du lot 6j.
- ~~Prochaine étape : la revue de `EVENTS`~~ (lot 6m), puis `WINDOWS`, `CONTROLS`, `MENUS`, `DIALOGS`.

## 5 tricies novies. Bilan du lot 6m

**Revue de `EVENTS`** (`KALINDA_LOT_6M.md`, `KALINDA_LOT_6M_BANC.md`). Le module n'est pas récrit : la file, le verrou et la priorité des événements d'un programme sont justes. Banc `scripts/essai_evenements.sh` en neuf scènes : sept postent elles-mêmes (la septième au hasard contre un modèle de la file), la huitième agit au clavier et à la souris de l'écran Xvfb par `xdotool`, à travers le vrai pilote X11, la neuvième interroge `MENU_KEY`. Une scène de plus au banc du chargeur (le masque propre à chaque programme, 19 en tout) ; un scénario de plus à la régression, `commandes` (42 en tout). Joué sur le lot 6l, le banc échoue dans huit scènes sur neuf, la scène 19 échoue, et les touches Commande du Bureau restent sans effet.

Les défauts les plus graves :
- **les touches de modification n'arrivaient jamais dans les événements** (`GLOBALES.CUR_MODIFIERS` n'était écrite par personne, alors que le pilote X11 tenait l'état) : aucun équivalent clavier des menus ne marchait, ni Commande-glisser, ni Majuscule-flèche. Le pilote clavier donne l'état (`KEYBOARD_DRVR.KEYBOARD_MODIFIERS`), `POST_EVENT` le met dans l'événement ;
- **`MENU_KEY`** comparait avec la casse et comptait les lignes depuis le premier menu de la barre (corrigé hors de `EVENTS`, la revue de `MENUS` viendra) ;
- **`BUTTON` rendait toujours faux** ; **`STILL_DOWN` et `WAIT_MOUSE_UP` ne regardaient que la file** : un `MOUSE_UP` perdu ou masqué laissait toute boucle de glissement tourner. Le bouton est suivi par `POST_EVENT` ; les deux suivent Inside Macintosh ;
- file pleine, le nouvel événement était perdu ; le masque était commun à tous les programmes ; `POST_EVENT` acceptait tous les genres ; le bit `ACTIVATION` restait collé ; `GET_KEYS` rendait un clavier vide.

**Décisions de Vincent** : file pleine, recycler un `MOUSE_MOVE` ou un `AUTO_KEY`, sinon le plus ancien ; le masque propre à chaque programme (`GLOBALES.PROG_TASK_GLOBS.MASQUE_EVENEMENTS`) ; `POST_EVENT` ignore les genres réservés ; `GET_KEYS` rend les codes X11, documentés.

Les applications n'ont pas à être reconstruites (seuls des commentaires de `kalinda.ads` changent).

**Essais** : le banc des événements passe ; 26 mutations sur 27 sont vues ; les 19 scènes du chargeur, les bancs de `TEXT_EDIT`, du tracé, des polices, de `RESOURCES`, de `FILES` et des régions passent (le banc de `TEXT_EDIT` enfonce maintenant le bouton avant de suivre un clic) ; la régression complète (42 scénarios, six persistances, catalogue) passe ; 47 captures sur 361 diffèrent de celles du lot 6l, dont 4 par le lot (le scénario `commandes`) et 43 par l'heure, les dates, la taille d'une application et le trait d'insertion

**Reste.**
- Sept points à valider (`KALINDA_LOT_6M_BANC.md`, 6m.8), dont `GET_MOUSE` en coordonnées globales, les codes X11 de `GET_KEYS`, et ce que `MENU_KEY` laisse à la revue de `MENUS` (articles désactivés, place dans la barre au lieu de l'ID).
- Les points du lot 6l, les points 2 et 5 à 8 du lot 6k, les neuf du lot 6j.
- ~~Prochaine étape : la revue de `WINDOWS`~~ (lot 6n), puis `CONTROLS`, `MENUS`, `DIALOGS`.

## 5 quadragies. Bilan du lot 6n

**Revue de `WINDOWS`** (`KALINDA_LOT_6N.md`, `KALINDA_LOT_6N_BLOCS_1.md` à `_3.md`, `KALINDA_LOT_6N_BANC.md`). Le module n'est pas récrit : la liste, les procédures de définition, le calcul des régions visibles et le repeint restent ; une trentaine de routines sont récrites entières. Banc `scripts/essai_fenetres.sh` en sept scènes, qui tient un modèle des fenêtres et contrôle après chaque opération les activations reçues, l'allumage, `FRONT_WINDOW`, l'ordre de la liste, chaque région visible, `FIND_WINDOW` et l'écran (`GET_PIXEL`) ; la sixième agit à la souris de l'écran Xvfb, la septième fait 300 opérations au hasard contre le modèle. Une scène de plus au banc du chargeur (les fenêtres cachées rendues à la fin d'un programme, 20 en tout) ; un scénario de plus à la régression, `fenetres` (43 en tout). Joué sur le lot 6m, le banc échoue dans les sept scènes (50 échecs pour une graine).

Les défauts les plus graves :
- **`HIDE_WINDOW` sortait de la liste une fenêtre qui n'était pas devant**, et `SEND_BEHIND` de la première en perdait ; les fenêtres cachées étaient rendues par `FRONT_WINDOW`, touchées par `FIND_WINDOW`, et retiraient leur place des régions visibles ;
- **les activations manquaient ou étaient en trop** (cacher la fenêtre active, choisir derrière des fenêtres cachées, reculer l'active, fermer l'active, créer une fenêtre cachée) : une seule règle, `CHANGE_D_ACTIVE`, après chaque opération ;
- **`CLOSE_WINDOW` ne faisait rien** ; `DISPOSE_WINDOW` perdait le titre (4256 octets pour 20 fenêtres) et laissait un port détruit courant ;
- la retaille laissait le stylo en `SRC_XOR` et ne suivait plus la souris après la borne ; `FIND_WINDOW`, `SET_W_TITLE`, `SIZE_WINDOW` touchaient le port courant ; `F_UPDATE` était ignoré ; `GET_W_TITLE` et `HILITE_WINDOW( NO_WINDOW )` levaient une exception ; `PIN_RECT` rendait un point dehors ; les cadres simple et ombré étaient décalés ; `ROUND_CORNER` n'existait pas.

**Les blocs relogeables** : une allocation peut déplacer la fiche d'une fenêtre. Un `renames` de la fiche tenu à travers une allocation, ou un champ de fiche passé en `in out`, écrit à l'ancienne place (une erreur de segmentation dans `LOCALIZE` l'a montré). Règle : copier la poignée dans une variable locale avant l'appel.

**Décisions de Vincent** : `SEND_BEHIND( W, NO_WINDOW )` au fond ; `BRING_TO_FRONT` comme Inside Macintosh (l'ordre seul), le Bureau en `SELECT_WINDOW` ; les fenêtres cachées ignorées partout ; `CLOSE_WINDOW` et `ROUND_CORNER` faits, pas `GET_NEW_WINDOW` ni `WINDOW_PIC`.

Le chargeur rend les fenêtres d'un programme par une entrée interne de `WINDOWS` (43, `DISPOSE_TASK_WINDOWS`), cachées comprises. Les applications n'ont pas à être reconstruites (seuls des commentaires de `kalinda.ads` changent). Le guide des applications gagne un paragraphe « Fenêtres ».

**Essais** : le banc des fenêtres passe (10 graines de 300 opérations) ; 34 mutations sur 35 sont vues ; les 20 scènes du chargeur, les bancs des événements, de `TEXT_EDIT`, du tracé, des polices, de `RESOURCES`, de `FILES`, des régions et le catalogue passent ; la régression complète passe (43 scénarios, persistances, catalogue ; des 364 captures, seule la dernière du scénario fenetres change, en plus des heures et du cadran de l'Horloge).

**Reste.**
- ~~Neuf points à valider~~ (validés tels quels par Vincent le 8 décembre au soir, comme ceux des lots 6l, 6k et 6j ; le lot est poussé, `3980ae5`) (`KALINDA_LOT_6N_BANC.md`, 6n.8), dont la place d'une fenêtre qu'un programme en arrière-plan met devant, `GROW_WINDOW` qui rend la taille inchangée, les `renames` de fiche qui restent, le cadre d'alerte.
- ~~Les points du lot 6m, du lot 6l, les points 2 et 5 à 8 du lot 6k, les neuf du lot 6j~~ (tous validés tels quels).
- ~~Prochaine étape : la revue de `CONTROLS`~~ (lot 6o), puis `MENUS`, `DIALOGS`.

## 5 quadragies semel. Bilan du lot 6o

**Revue de `CONTROLS`** (`KALINDA_LOT_6O.md`, `KALINDA_LOT_6O_MODULE_1.md` et `_2.md`, `KALINDA_LOT_6O_BANC.md`). Les déclarations, la table, les dessins des flèches et les appels de la définition restent ; tout le reste de `kalinda-controls-impl.adb` est récrit (le fichier passe de 1383 à 1150 lignes), sans changer aucun profil. Banc `scripts/essai_controles.sh` en sept scènes, qui tient un modèle de chaque contrôle et, après chaque opération, compare au modèle les listes, les champs, les ports (port courant, stylo, police, découpe) et **l'écran** : quatre images du contenu de la fenêtre (après l'opération, après la mise à jour, après un tracé complet, après un tracé complet au stylo ordinaire) doivent être égales, et la dernière est sondée case par case. Sur le lot 6n, le banc échoue dans les sept scènes.

Les défauts les plus graves :
- **`DISPOSE_CONTROL` retirait un autre contrôle de la liste** (test inversé) et ne rendait ni la fiche ni le titre ; `KILL_CONTROLS` en laissait un ;
- **un titre vide levait `CONSTRAINT_ERROR`** (`GET_C_TITLE`, le tracé d'un bouton sans titre) ;
- **la fiche était renommée à travers une allocation** dans presque toutes les routines : en zone serrée, `HIDE_CONTROL` levait une exception ou laissait le contrôle visible, `MOVE_CONTROL` et `SIZE_CONTROL` écrivaient le cadre à l'ancienne place ;
- **le tracé** prenait la découpe du port courant et la rendait au port de la fenêtre, ignorait la découpe du port pour un bouton, traçait avec le stylo de l'application et le déplaçait, mesurait le titre dans la police du port et le traçait dans celle du système, qu'il laissait au port ;
- les cases et les ronds : titre à 32 pixels, croix qui dépasse, marque absente quand le contrôle est inactif ;
- `TRACK_CONTROL` d'un contrôle inactif rendait `INACTIVE`, que `DIALOGS` prenait pour un clic ; **un bouton d'un dialogue enfoncé puis relâché à côté rendait l'élément 0 à l'application** (Bonjour s'arrêtait sur `CONSTRAINT_ERROR` dans son dialogue d'ouverture) ;
- `HILITE_CONTROL` retraçait toujours : c'est ce qui retraçait les barres du Bureau après chaque mise à jour, qui appelle maintenant `DRAW_CONTROLS`.

**La zone serrée** (scène 6 du banc) : avant chaque opération, la zone ne garde de libre que deux blocs d'un en-tête, de part et d'autre de la fiche du contrôle ; la première allocation de l'opération compacte la zone et déplace la fiche. C'est la façon de montrer le défaut des blocs relogeables (lot 6n) sans attendre le hasard.

**Décisions de Vincent** : un contrôle inactif rend `INACTIVE` à `TEST_CONTROL` et `FIND_CONTROL`, `NOTHING` à `TRACK_CONTROL` ; `DISPOSE_CONTROL` remet son argument à nul ; le dessin des cases et des ronds corrigé ; `GET_NEW_CONTROL` pas fait (nul). Les quatre points du lot 6e et les deux du lot 6i sont validés (8 décembre 2026) : le commentaire de `COPY_MASK` dans `kalinda.ads` est corrigé.

Les applications n'ont pas à être reconstruites (`kalinda.ads` : des commentaires et la constante `NO_CONTROL`). Le guide des applications gagne un paragraphe « Contrôles ». Un scénario de plus à la régression, `controles` (44 en tout).

**Essais** : le banc des contrôles passe (10 graines de 300 opérations) ; 63 mutations sur 66 sont vues ; les bancs des fenêtres, du chargeur, des événements et de `TEXT_EDIT` passent ; régression complète sans défaut (44 scénarios, six persistances, catalogue) ; des 372 captures comparées à celles du lot 6n, 63 diffèrent : les heures et les dates (43), la mémoire que Bonjour annonce après un dialogue (15 : elle n'est plus perdue), les barres d'une fenêtre du Bureau qui n'est pas devant, retracées après une mise à jour (3), et le scénario `controles` (2).

**Reste.**
- Douze points à valider (`KALINDA_LOT_6O_BANC.md`, 6o.8), dont le contrôle nul accepté partout, `NO_CONTROL`, la valeur par défaut de `HILITE_CONTROL`, le bouton à coins droits, la croix d'une case inactive.
- Relevé pour les revues suivantes : `DIALOG_SELECT` pose une découpe sans la rendre (`DIALOGS`) ; `SET_STRING` écrit avec les bornes de la chaîne reçue (`TOOL_UTILS`) ; `CLOSE_WINDOW` appelle `KILL_CONTROLS` avant de retirer la fenêtre de l'écran (`WINDOWS`).
- ~~Prochaine étape : la revue de `MENUS`~~ (lot 6p), puis `DIALOGS`.

## 5 quadragies bis. Bilan du lot 6p

**Revue de `MENUS`** (`KALINDA_LOT_6P.md`, `KALINDA_LOT_6P_MODULE_1.md` à `_3.md`, `KALINDA_LOT_6P_BANC.md`). `kalinda-menus-impl.adb` est récrit en entier (de 1450 à 1184 lignes), sans changer aucun profil ni la table des 31 entrées. Les fonctions de table (`NOMBRE`, `DEBUT`, `TEXTE`, `INDICATEUR`) sont seules à connaître le format d'un menu, qui ne change pas.

Les défauts les plus graves :
- **le numéro donné à `NEW_MENU` était ignoré** : un menu était désigné par sa place dans la barre (les appelants donnent tous des numéros égaux aux places, d'où l'absence de symptôme) ;
- **`GET_M_HDL`, `SET_ITEM`, `GET_ITEM` et `CALC_MENU_SIZE` étaient vides** ;
- **`MENU_SELECT` ne revenait pas** après un clic dans la barre hors des titres, ou le bouton relâché là : le programme ne répondait plus jusqu'à ce que le pointeur repasse sur un titre ; **le pointeur à côté du menu déroulé choisissait la ligne de sa hauteur** ; un menu large sortait de l'écran ;
- `APPEND_MENU` levait une exception pour une tranche de chaîne, un caractère de commande en fin de chaîne, un texte de plus de 255 caractères, une trente-troisième ligne ; une ligne vide finissait le menu ;
- `DISABLE_ITEM( MENU, 0 )` levait une exception ; `DISPOSE_MENU` laissait le menu dans la barre ; `INSERT_MENU` ne protégeait pas les menus du système ;
- `MENU_KEY` répondait pour une ligne inactive et pour le caractère nul ; **`HILITE_MENU` ne finissait pas** quand le menu allumé avait quitté la barre ; le menu allumé était une variable commune à tous les programmes ;
- la barre d'un programme qui n'était pas devant gardait la poignée d'un menu du système refait, donc rendu.

**Décisions de Vincent** : le numéro du menu comme dans Inside Macintosh ; la ligne 0 est le menu entier (31 lignes au plus) ; les ressources ne sont pas faites (`GET_MENU` rend `NO_MENU`, `ADD_RES_NAMES` rien, `GET_NEW_M_BAR` une barre neuve) ; une séparation est un texte qui commence par `#`.

**Les applications sont à reconstruire** : la partie privée de `kalinda.ads` change (`MAX_LINES` à 31, `ENABLINGS` de 0 à 31, le champ `ID` de `MENU_INFO`, le champ `HILITED` de `MBAR_HEAD`). Le guide des applications gagne un paragraphe « Menus ». Un scénario de plus à la régression, `choix` (45 en tout).

**Essais** : le banc des menus passe (10 graines de 300 opérations) ; 79 mutations sur 79 sont vues ; les bancs des événements, des fenêtres, des contrôles, du chargeur et de `TEXT_EDIT` passent ; régression complète sans défaut (45 scénarios, six persistances, catalogue) ; des 377 captures comparées à celles du lot 6o, 48 diffèrent : les heures et les dates (43), le point d'insertion (1) et le scénario `choix` (4) ; aucun menu déroulé ne change d'un point.

**Reste.**
- Quatorze points à valider (`KALINDA_LOT_6P_BANC.md`, 6p.8), dont `INSERT_MENU` avant un menu du système, la ligne vide ignorée, `GET_M_HDL` nul pour les menus du système, `GET_MENU_BAR` qui rend la barre elle-même, l'icône d'une ligne gardée mais pas tracée.
- L'IDE (`src/ide`, cible `linux_fb`) n'a pas été reconstruit ; ses menus portent les numéros 3, 4 et 5 dans l'ordre.
- ~~Prochaine étape : la revue de `DIALOGS`~~ (lot 6q).

## 5 quadragies ter. Bilan du lot 6q

Revue de `DIALOGS` (9 décembre 2026), sur `48c8ae9` (le lot 6p poussé par Vincent). Vincent a d'abord **validé tels quels les douze points 6o.8 et les quatorze points 6p.8** (« le but premier est d'avoir des modules corrigés et complétés »), puis pris quatre décisions pour ce lot : les paramètres remplacés au tracé ; Tab, Entrée, Échap et Commande-point ; le contour des alertes seulement ; la frappe dans un champ actif rendue à chaque touche.

- **Le module est récrit** (`kalinda-dialogs-impl.adb`, donné entier dans `KALINDA_LOT_6Q_MODULE_1.md` à `_3.md`). Les `^0` à `^3` de `PARAM_TEXT` sont remplacés **au tracé** ; le filtre standard traite Retour, Entrée (le bouton par défaut), Échap et Commande-point (l'item 2) si c'est un bouton actif, Tab passe au champ suivant ; la frappe dans un champ actif fait revenir `MODAL_DIALOG` ; les alertes entourent leur bouton par défaut et gardent leur icône. Un dialogue nul ou une ressource absente ne lèvent plus d'exception (`NO_DIALOG`, `MODAL_DIALOG` rend un `ITEM_ID`) ; l'état des dialogues (paramètres, stade des alertes, son, police) est celui du programme (champ `DIALOGUES` de ses globales).
- **Dix-huit défauts** relevés (6q.1), dont : `CONSTRAINT_ERROR` pour un dialogue nul, une ressource absente, un item hors table ; `NEW_DIALOG` qui renommait le modèle et le dialogue à travers ses allocations ; l'éditeur unique qui changeait de texte à chaque tracé ; `DIALOG_SELECT` qui ramenait le clic au port courant ; un clic sur un texte actif qui rendait l'item 0 ; l'icône d'une alerte tracée une seule fois ; `HIDE_D_ITEM` qui ne cachait pas le contrôle ; une poignée de texte perdue par dialogue.
- **Règles** : aucune routine ne garde un renommage de la fiche ou de la table d'un dialogue à travers une allocation ; le port courant et la découpe sont rendus (sauf `NEW_DIALOG`, qui laisse courant le port du dialogue) ; l'éditeur `TEXT_H` ne sert qu'au champ de saisie courant, les textes fixes sont tracés par `TEXT_BOX` ; un item caché a sa boîte décalée de 16384 et son contrôle caché.
- **Standard File** écrit son invite dans l'item (`SET_I_TEXT`) : avec le remplacement au tracé, une alerte ouverte par-dessus un dialogue change le texte de ses `^0`.
- **Banc** `scripts/essai_dialogues.sh` (huit scènes ; la 5 joue `MODAL_DIALOG` à la souris et au clavier de `xdotool`, la 6 regarde les alertes depuis leur filtre) ; il compare le contenu de la fenêtre à l'écran à l'image que son modèle trace. 125 mutations sur 125 sont vues. Régression : 46 scénarios sans défaut, six persistances et le catalogue ; 74 captures sur 386 diffèrent de celles du lot 6p, dont 17 voulues (le contour des alertes, le scénario `dialogues`), 14 par conséquence (un kilo-octet d'état par programme) et 43 par l'heure.
- **Constaté en passant** : `MOVE_HHI` ne fait rien dans `MEMORY` ; `SELECT_WINDOW` change le port courant ; `TOOL_UTILS.GET_IND_STRING` déréférence une liste absente et lit au-delà de la liste, `SET_STRING` écrit aux indices de la chaîne reçue, `NEW_STRING` rend nul pour une chaîne vide (`DIALOGS` ne s'en sert plus) : pour la revue de `TOOL_UTILS`.
- ~~**Points à valider**~~ **validés par Vincent le 9 décembre 2026, tels quels** (le lot est poussé : `2a032e6`) : les dix-huit de 6q.8 (`MODAL_DIALOG` rend un `ITEM_ID`, le filtre et l'item 0, les touches avalées, la touche avec Commande, le champ `DIALOGUES` des globales, `ICONE` et `CONTOUR` dans la fiche…).
- ~~Prochaine étape : `TOOL_UTILS`~~ (lot 6r) ; `STANDARD_FILE`, `DEVICES`, `NOYAU` restent à revoir.

## 5 quadragies quater. Bilan du lot 6r

Revue de `TOOL_UTILS` (9 décembre 2026), sur `2a032e6` (le lot 6q poussé par Vincent, qui en a validé les dix-huit points tels quels). Quatre décisions de Vincent avant le lot : toutes les routines vides sont à écrire selon Inside Macintosh ; les bits sont numérotés comme dans TAHX, pas comme sur le 68000 ; `NEW_STRING` d'une chaîne vide rend une poignée nulle ; `MUNGER` garde la convention de KALINDA (positions à partir de 1, 0 si la cible manque, profil inchangé).

- **Le module est récrit** (`kalinda-tool_utils-impl.adb`, donné entier dans `KALINDA_LOT_6R_MODULE_1.md` et `_2.md`) ; les cent lignes du Pascal de 2009 qui restaient en commentaire sont retirées. `TOOL_UTILS` revu, son corps récrit : les dix-sept routines vides sont écrites (les bits, les opérations logiques, `BIT_SHIFT`, `HI_WORD`, `LO_WORD`, `LONG_MUL`, `PACK_BITS`, `UNPACK_BITS`, `SHIELD_CURSOR`, `DELTA_POINT`, les angles). Les bits sont numérotés comme dans TAHX (le bit N mod 8, poids faible en 0, de l'octet N / 8) ; la virgule fixe passe par 64 bits, arrondit au plus près et est bornée ; `MUNGER` compte à partir de 1, rend 0 s'il ne trouve pas, et une chaîne vide y tient lieu du pointeur nul ; une chaîne donnée en argument est copiée avant toute allocation ; `NEW_STRING` d'une chaîne vide rend une poignée nulle ; une poignée nulle, une ressource absente, un indice hors d'une liste ne lèvent plus d'exception. `DRAW` reçoit l'entrée `HIDE_CURSOR_IN` (119), le moteur de `SHIELD_CURSOR`.
- **Treize défauts** relevés (6r.1), dont : `FIX_RATIO` et `FIX_MUL` qui levaient `CONSTRAINT_ERROR` (−32768, les produits partiels sur 32 bits) et tronquaient ; `FIX_ROUND` qui arrondissait 0,5 à 0 ; `SET_STRING` qui écrivait aux indices de la chaîne reçue ; `GET_IND_STRING` et `GET_IND_PATTERN` sur une liste absente ou un indice hors de la liste ; `MUNGER` (aucune borne contrôlée, la simple recherche impossible à demander) ; `PACK_BITS` qui échangeait ses pointeurs ; `BIT_TST` toujours vrai ; `PLOT_ICON` d'une icône nulle. **Trouvé par le banc** : une chaîne donnée en argument, si elle est dans un bloc relogeable, était relue après l'allocation qui déplace ce bloc (`NEW_STRING`, `SET_STRING`, `MUNGER`). **Ne se reproduit pas** : `PLOT_ICON` et le bloc relogeable de l'icône (le moteur de `COPY_MASK` copie d'abord la source et le masque).
- **Règles** : la virgule fixe arrondit au plus près (la demie s'éloigne de zéro, comme le 68000) et est bornée à 16#7FFFFFFF# et −2³¹, `FIX_ROUND` arrondit la demie vers le haut ; `BIT_SHIFT` prend le compte modulo 32 ; `LONG_MUL` rend `HI_LONG` (poids fort, signé) et `LO_LONG` ; `DELTA_POINT` met V en poids fort ; `UNPACK_BITS` reçoit la taille décompactée (`DST_BYTES`) ; `SLOPE_FROM_ANGLE` rend `DH / DV` (45 donne −1, 90 le plus petit fixe), `ANGLE_FROM_SLOPE` de 1 à 180 au degré le plus proche ; `SHIELD_CURSOR` descend toujours le curseur d'un niveau et ne l'efface tout de suite que s'il touche le rectangle.
- **Interface** : les profils de `TOOL_UTILS` ne changent pas (sauf le nom `DST_BYTES`) ; `DRAW` a 120 entrées.
- **Banc** `scripts/essai_outils.sh` (neuf scènes) : chaque routine contre un modèle écrit à part ; en zone serrée, l'ancienne place du bloc déplacé est écrasée ; le script déplace le pointeur pour `SHIELD_CURSOR`. 122 mutations sur 124 sont vues ; régression : 46 scénarios sans défaut, six persistances et le catalogue ; 44 captures sur 386 diffèrent de celles du lot 6q, toutes par l'heure ou la recompilation de Bonjour.
- **Points à valider** : les dix-sept de 6r.8 (l'arrondi, le dénominateur nul, le compte de `BIT_SHIFT`, l'ordre des champs de `INT_64_BIT`, la chaîne vide comme pointeur nul de `MUNGER`, l'entrée `HIDE_CURSOR_IN`, les routines du volume IV…).
- ~~Prochaine étape : `STANDARD_FILE`, `DEVICES`~~ (lot 6s) ; `NOYAU` reste à revoir. Vincent a appliqué le lot 6r (« C'est patché », 9 décembre 2026) ; les dix-sept points 6r.8 n'ont pas été validés expressément.

## 5 quadragies quinquies. Bilan du lot 6s

Vérification de `STANDARD_FILE` et revue de `DEVICES` (9 décembre 2026), sur le lot 6r que Vincent a appliqué. La lecture et les huit décisions de Vincent sont dans `KALINDA_LOT_6S_PREPARATION.md` : des résultats nuls plutôt que des exceptions ; une routine absente d'un pilote n'est pas appelée ; `DEVICE_ERROR` pour une lecture ou une écriture impossible ; les fiches rendues remises à neuf ; `DEVICES` seul, sans les pilotes de l'hôte ; une routine d'ouverture de tous les pilotes ; `IN_RAM` et `ACTIF` gardés ; l'icône de « Remplacer ? » corrigée.

- **`STANDARD_FILE` n'a rien à reprendre** : ses appels aux modules revus depuis le lot 5d suivent leurs règles d'aujourd'hui, ses deux renommages d'un bloc relogeable ne traversent aucune allocation.
- **Le module `DEVICES` est récrit** (`kalinda-devices-impl.adb`, donné entier dans `KALINDA_LOT_6S_MODULE.md`). `DEVICES` revu, son corps récrit. Une fiche de pilote ou de périphérique rendue est remise à neuf et les listes libres sont justes (`CLOSE_DRIVER` rendait la liste des pilotes circulaire) ; aucune routine ne lève plus d'exception pour un pilote ou un périphérique nul ou rendu, une table pleine, une ressource absente (`NO_DRIVER`, `NO_PERIPHERAL`) ; une routine qu'un pilote n'a pas n'est plus appelée (c'était un appel à l'adresse nulle), ni celle d'un pilote fermé ; `FIRST_PERIPHERAL` rend les périphériques du pilote ; `INPUT` et `OUTPUT` lèvent `IO_EXCEPTIONS.DEVICE_ERROR` sans pilote ouvert ou sans routine. `DEVICES.OPEN_ALL_DRIVERS` (16) ouvre tous les pilotes, le Bureau l'appelle ; `DIALOGS.SET_DIALOG_ICON` (33) donne son icône à un dialogue, et les sept dialogues du Bureau, de `DISK_INIT` et de Standard File qui la traçaient eux-mêmes s'en servent.
- **Treize défauts** relevés (6s.1), dont : aucun refus signalé (quatre « exceptions » qui étaient des variables, tous les `raise` en commentaire) ; `CLOSE_DRIVER` qui rendait la liste des pilotes circulaire quand le pilote fermé n'était pas le dernier ouvert ; `FIRST_PERIPHERAL` toujours nul ; une routine absente d'un pilote appelée à l'adresse nulle (`CONTROL_DRIVER` sur la souris) ; `CONSTRAINT_ERROR` pour tout argument nul. Aucun n'avait de symptôme : personne n'appelle `CLOSE_DRIVER` ni les parcours.
- **Règles** : une fiche de pilote est en service quand `CHARGE` est vrai (`SET_FLAGS` ne le change pas), une fiche de périphérique quand elle a un pilote ; tous les contrôles passent par `EN_SERVICE` et `PILOTE_OUVERT` ; seul `RETIRE` sort un pilote de la liste et rend des fiches ; c'est la routine d'ouverture du pilote qui pose `OPEN` ; `POS` de `INPUT` et `OUTPUT` est un numéro de bloc à partir de 1.
- **L'ouverture des pilotes ne peut pas se faire à l'élaboration de `DEVICES`** (il est élaboré avant `RESOURCES` et `DRAW`, et il faut une tâche courante) : `OPEN_ALL_DRIVERS` est appelée par le Bureau, là où il avait sa boucle.
- **Interface** : `DEVICES` a 17 entrées, `DIALOGS` 34 ; les applications sont à reconstruire.
- **Banc** `scripts/essai_pilotes.sh` (six scènes) : vingt pilotes d'essai posés dans un fichier de ressources, un modèle des deux tables comparé au système après chaque opération. Sur le lot 6r les six scènes échouent et quatre ne finissent pas. 57 mutations sur 58 sont vues ; régression : 46 scénarios sans défaut, six persistances et le catalogue ; 43 captures sur 386 diffèrent de celles du lot 6r, toutes par l'heure, les dates ou la recompilation de Bonjour.
- **Points à valider** : les quatorze de 6s.8 (`OPEN_ALL_DRIVERS` appelée par le Bureau, `SET_DIALOG_ICON`, les quatre codes que personne ne rend, les exceptions d'un pilote avalées, `CHARGE` protégé, les pilotes de l'hôte…).
- ~~Prochaine étape : `NOYAU`~~ (lot 6t). Vincent a validé le 10 décembre 2026 les quatorze points 6s.8 et les dix-sept points 6r.8 (« on garde comme cela ») : `OPEN_ALL_DRIVERS` reste appelée par le Bureau.

## 5 quadragies sexies. Bilan du lot 6t

Revue de `NOYAU` (10 décembre 2026), sur le lot 6s. Vincent : « à l'origine `NOYAU` gérait les tâches parallèles de Kalinda, maintenant ce sont des tâches Ada 83 et il ne devrait plus y avoir de routines de gestion du parallélisme » ; puis, sur les propositions de `KALINDA_LOT_6T_PREPARATION.md` : « on simplifie au maximum en gardant les fonctionnalités ». **Le lot a été livré deux fois le même jour** : Vincent n'a pas appliqué la première livraison et a demandé qu'une tâche sans globales ne tombe pas sur celles du système (« mieux vaut encore le signaler »), en rappelant son concept de programme (des globales partagées par les sous-tâches, un groupe de fenêtres) ; pas d'archive ; l'IDE hors du dépôt. La seconde livraison remplace la première.

- `NOYAU` revu et réduit : le micro-noyau d'origine (tâches à priorités, entrées, rendez-vous, délais, tâches VBL, blocs programme, commutation de `ASM_CODE`) est retiré. Il reste six routines (`GO( CODE, GLOBS )`, `DECLARE_TSK( GLOBS )`, `DISPOSE_TSK`, `CUR_TSK`, `SET_CUR_TSK`, `GADR`), l'exception `NO_TSK_GIVEN`, une table de 31 tâches, la tâche courante et les globales du système. Une « tâche » (`TSK`) est un programme : ses globales, qu'il a dès sa déclaration (une déclaration sans globales est refusée, `SET_GADR` n'existe plus), et ses fenêtres, partagées par ses tâches Ada. Se servir d'une tâche rendue lève `NO_TSK_GIVEN` (`GADR`, `SET_CUR_TSK`, et `DISPOSE_TSK` de la tâche courante) ; les globales du système ne servent qu'à `NO_TSK`, avant `GO` ; `DISPOSE_TSK` deux fois ne rend plus la liste libre circulaire. Il n'y a plus de type `PROG` au-dessus de `TSK` : `SEGMENT_LOADER` tient seul ses fiches. Le champ `INFOAPPLITACHE` des globales est retiré. L'IDE est retiré du dépôt (projet séparé).
- **Quinze routines sur vingt-quatre n'avaient plus d'appelant** (vérifié par le compilateur avant d'écrire le lot). Le corps passe de 1075 à 165 lignes, le corps de saut de 321 à 103 ; les deux sont donnés entiers dans `KALINDA_LOT_6T_MODULE.md`.
- **Dix défauts** dans ce qui servait encore (6t.1), dont : `DISPOSE_TSK` deux fois rendait la liste libre circulaire (deux programmes auraient partagé un bloc) ; `DISPOSE_TSK` de la tâche courante la rendait ; `GADR` d'une tâche rendue donnait l'adresse de globales libérées ; `GADR` du Bureau était nulle avant son `SET_GADR` ; le bloc programme n'avait aucun lecteur. Aucun n'avait de symptôme.
- **Interface** : la table de sauts de `NOYAU` a 6 entrées renumérotées, `GO` et `DECLARE_TSK` changent de profil : les applications sont à reconstruire (celles du dépôt n'appellent pas `NOYAU`). `SEGMENT_LOADER` perd le champ `P` de ses fiches ; le Bureau et huit bancs appellent `GO( CODE, GLOBS )` et ne font plus `SET_GADR`. `ASM_CODE` perd `INIT_TSK_STATE`, `SWITCH`, `PROC_STATE` ; `SEMA` et `REMA` restent ; le `pragma ADA_95` passe dans `SEMA`.
- **Banc** `scripts/essai_noyau.sh` (six scènes) : un modèle des tâches en service, de leurs globales, de la tâche courante et des numéros rendus, comparé à `NOYAU` après chaque opération ; un adaptateur de quatre routines pour se construire sur le lot 6s comme sur le lot 6t. Sur le lot 6s les six scènes échouent. 34 mutations sur 37 sont vues ; régression : 46 scénarios, six persistances et catalogue bien, sans aucun `NO_TSK_GIVEN` ; 386 captures comparées à celles du lot 6s, 43 différentes, aucune par le lot (29 par le cadran de l'Horloge, 14 par les dates et la taille de Bonjour).
- **Points à valider** : les quatorze de 6t.8.
- **Tous les modules de `kalinda.ads` ont été revus.** À venir, à convenir avec Vincent : le renommage de `TSK` en `PROG` (un lot à part), la table des tâches à réduire, les pilotes de l'hôte, les avertissements à risque du § 6, la préparation TLALOC du lot 7.
