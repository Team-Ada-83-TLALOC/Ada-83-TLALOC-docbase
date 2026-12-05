# KALINDA — État des lieux : bilans des lots 1 à 5h

Ce document reprend, sans changement, les bilans des lots 1 à 5h qui figuraient au § 5 de `KALINDA_ETAT_DES_LIEUX.md` (§ 5 bis à 5 vicies sexies). Ils en ont été séparés après le lot 6b, parce que l'état des lieux devenait trop long pour être relu et réécrit d'un seul tenant. Les bilans de la revue des modules (à partir du lot 6a) restent dans l'état des lieux.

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

**Limites connues après le lot 2f.** Pas de copie entre volumes ; ~~un dossier ouvert ne se déplace pas~~ (lot 5g) ; rien ne se pose sur le bureau depuis une fenêtre ; la fenêtre Corbeille ne montre qu'un volume ; pas de confirmation pour vider ; ~~icône de Corbeille pleine absente~~ (lot 5h).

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
- ~~La Corbeille pleine (une icône de plus dans la ROM, à dessiner pour KALINDA)~~ (lot 5h).
- La fenêtre Corbeille sur tous les volumes (il faudrait le dossier de chaque élément d'une liste).
- ~~La commande « Ranger » (Put Away)~~ (lot 5h : « Remettre en place »).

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

**Défaut trouvé dans `FA.xz`.** Le bloc 45, premier bloc de la partie ressources de `Desktop`, est marqué libre : le volume est antérieur à la correction du lot 2d. La première écriture d'un fichier de données le reprenait et détruisait la carte de `Desktop`. `pose_appli` retire `Desktop`, que le Bureau recrée. ~~Reste à régénérer `FA.xz`~~ (lot 5g : volume vierge fait par KALINDA).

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
- ~~Icônes provisoires de Bonjour à redessiner~~ (lot 5g).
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

**Reste** : traité au lot 5b, sauf les icônes de Bonjour et de l'Horloge, à redessiner (lot 5g).

## 5 vicies. Bilan du lot 5b

**Une barre des menus par programme.** La barre est une globale de tâche (`BARRE`), comme la liste des menus que MultiFinder échangeait avec chaque application. `MENU_LIST` devient la fonction qui rend la barre de la tâche courante ; elle crée une barre minimale à la première demande. Une barre forcée sert le temps d'en construire ou d'en tracer une autre. `DRAW_MENU_BAR` trace la barre du programme au premier plan, quel que soit l'appelant (l'ancien corps devient `TRACE_BARRE`). Le menu des programmes est remplacé dans chaque barre à son prochain tracé (`PROG_MENU_VERSION`). Le Segment Loader donne au programme une barre minimale dans sa zone ; le Bureau range la sienne dans ses globales au démarrage.

**Un seul exemplaire.** La fiche note le chemin de la bibliothèque sur l'hôte. Relancer une application, ou lancer une copie qui désigne la même bibliothèque, ramène devant celle qui tourne. Les documents lui arrivent par `OPEN_EVENT` ; elle les lit par `COUNT_APP_FILES` et `GET_APP_FILES`.

**Éteindre avec des programmes ouverts.** Le Bureau demande leur fin (`STOP_EVENT`, globale `ARRET_DEMANDE`), puis attend (`VERIFIE_ARRET`). Au bout de cinq secondes, une alerte nomme un programme qui reste. OK impose la fin de ceux qui restent : elle se fait au prochain `GET_NEXT_EVENT` par `EXIT_TO_SHELL`, avec le jeton. Annuler renonce à éteindre.

**`WAIT_NEXT_EVENT`** (entrée 16 d'`EVENTS`) : l'événement nul n'est rendu qu'au bout de `SLEEP` (une `DURATION`), sans tenir le jeton ; `MOUSE_MOVE` quand la souris sort de `MOUSE_RGN`.

**Applications.** L'Horloge et Bonjour ont une barre Fichier/Quitter (Commande-Q). L'Horloge attend par `WAIT_NEXT_EVENT` et se termine sur `STOP_EVENT`. Bonjour reçoit les documents par `OPEN_EVENT` ; il ignore exprès `STOP_EVENT`, pour montrer la fin imposée. Scénario `barres` (30 au total) ; l'étape « Éteindre refusé » de `multiprogramme` est retirée.

**Reste.**
- ~~Une application ne peut pas encore refuser l'arrêt (le « Annuler » d'un dialogue « Enregistrer ? »)~~ (lot 5f).
- ~~La plume ne fait rien depuis une application : pas d'accessoires de bureau~~ (lot 5c).
- ~~Dupliquer a posé la copie à la place d'une autre icône, par-dessus elle~~ (lot 5c).
- ~~Icônes de Bonjour et de l'Horloge à redessiner~~ (lot 5g).

## 5 vicies semel. Bilan du lot 5c

**Accessoires de bureau.** Le menu plume, partagé par toutes les barres, est refait comme le menu des programmes (`RECONSTRUIT_MENU_PLUME`, en zone système, pris par chaque barre à son prochain tracé). Il montre « Au sujet de KALINDA... », puis un trait et les applications du dossier `Accessoires` à la racine du volume de démarrage, par ordre alphabétique (douze au plus). Le Bureau relit le dossier après le montage, chaque clic, chaque touche et chaque retour au premier plan (`MAJ_ACCESSOIRES`, globales `ACCESSOIRES`, `NB_ACCESSOIRES`, `VERSION_ACCESSOIRES`). `MENU_SELECT` traite la plume lui-même : « Au sujet » est une note tracée dans le programme appelant (applications ouvertes, mémoire libre) ; un accessoire est noté dans `ACCESSOIRE_DEMANDE`, et le Bureau le lance à son prochain événement. Un accessoire qui tourne déjà passe devant (un seul exemplaire).

**Fignolages.**
- Une séparation `#` en fin de libellé (`APPEND_MENU( M, "#" )`) n'avait pas ses quatre octets d'indicateurs : la table du menu était mal formée.
- Le WDEF trace le titre dans l'intersection de sa zone et de la découpe en vigueur : le titre d'une fenêtre de derrière ne passe plus par-dessus celles de devant.
- Dupliquer part du lieu montré, et non du (0,0) du catalogue des icônes jamais déplacées : la copie est à 16 points de l'original.
- Ranger une application qui tourne : sa partie ressources, ouverte, est refusée par `FILES` ; elle est maintenant déplacée en premier, pour que rien ne bouge en cas de refus (avant, la partie données partait seule).
- Horloge et Bonjour : fenêtres sans case de retaille (`DOCUMENT_NO_GROW`).
- `pose_appli.sh` : `KALINDA_DOSSIER=Accessoires` pose dans un dossier de la racine, créé s'il manque.

Scénario `accessoires` (31 au total). `doc/KALINDA_APPLICATIONS.md` a une section 7, « Les accessoires de bureau ».

**Reste.**
- ~~Standard File (`SF_GET_FILE`, `SF_PUT_FILE`), d'après les sources Pascal que Vincent recherche~~ (lot 5d).
- Une application qui tourne ne peut pas être rangée (il faudrait que `FILES` déplace un fichier ouvert).
- ~~Une application ne peut pas encore refuser l'arrêt~~ (lot 5f).
- ~~Icônes de Bonjour et de l'Horloge à redessiner~~ (lot 5g).

## 5 vicies bis. Bilan du lot 5d

**Standard File** (`src/impl_sys/kalinda-standard_file-impl.adb`, module entier). Il suit l'organisation du Pascal de 2009 : un contexte par appel, retrouvé par la constante de référence de la fenêtre ; des items utilisateur pour l'en-tête et les listes ; un filtre de `MODAL_DIALOG` pour la souris, le clavier et les mises à jour des autres fenêtres.
- **En-tête** : le dossier courant ; il déroule le chemin jusqu'au Bureau (`MENU_CHEMIN`).
- **Deux listes**, dossiers et fichiers, chacune avec sa barre ; double-clic.
- **Bouton Bureau** : volumes en ligne et éléments posés.
- **Enregistrer** : nom filtré (ni `#` en tête, ni `:`, 31 caractères), dossier homonyme refusé, « Remplacer ? ».
- **Filtres** : `FILE_FILTER` rend vrai pour **montrer**.
- **Dossier de départ** : le `CUR_FOLDER` du programme, que remplace une réponse acceptée.
- **Interface** : `SF_REPLY` = `GOOD`, `REPLACING`, `F_FOLDER`, `F_TYPE`, `F_NAME` ; numéros d'items publics (`OPEN_ITEM` … `NAME_ITEM`). Ressources : DLOG −4 (6 items) et −5 (8 items), STR# −2.

**MEMORY.** Trois défauts, découverts par les allocations des dialogues :
- **Recherche d'un trou** : `TROU_DE_BLOCS_LIBRES` abandonnait dès le premier trou trop petit, et envoyait l'allocation à la compaction même quand un trou de 250 Ko restait plus loin. Elle continue maintenant jusqu'au premier trou assez grand.
- **Gain de la compaction** : `MAX_CHAMBER` n'était pas initialisé, et le gain rendu était aléatoire. Avec les bits bas d'une adresse comme gain, `DECOUPEBLK` sortait de la zone (`CONSTRAINT_ERROR`).
- **Chambre** : après la descente des blocs, `UPDATE_GND` n'écrivait que la taille de la chambre. Son en-tête restait celle d'un bloc relogeable, et la compaction suivante la déplaçait en réécrivant un pointeur maître. L'en-tête libre est maintenant écrite en entier.

Ces défauts dormaient : rien n'avait encore compacté une zone. Ils ont été vérifiés par une application d'essai non livrée : deux compactions, l'une avec un bloc verrouillé ; 59 blocs déplacés, puis 150 alloués, sans valeur perdue.

**FILES.** `"::"` (dossier parent) appelait `GET_CAT_INFO("::")`, qui rappelait `TRANSLATE` sans fin (`STORAGE_ERROR`). Le parent est lu par le lien remontant, et `NAME_ERROR` est levée à la racine. Le `":"` final repartait de la base.

**DIALOGS.** `DRAW_DIALOG` renommait l'édition de texte, nulle dans un dialogue sans texte (Ouvrir) : remplacé par l'accès direct.

**Bonjour** : Ouvrir... (⌘O) et Enregistrer sous... (⌘S). Scénario `fichiers` (32 au total). `doc/KALINDA_APPLICATIONS.md` a une section 9, « Ouvrir et enregistrer : Standard File ».

**Reste.**
- ~~Pas de bouton « Éjecter » dans Standard File~~ (lot 5e).
- ~~Une fenêtre du Bureau ouverte ne montre pas un fichier qu'une application vient d'y enregistrer~~ (lot 5e).
- ~~`SHOW_WINDOW` d'un dialogue créé invisible ne le trace qu'en partie~~ (lot 5e).
- ~~L'alerte « Remplacer ? » est placée d'après son modèle, et non au-dessus du dialogue~~ (lot 5e).
- Une application qui tourne ne peut pas être rangée ; ~~une application ne peut pas encore refuser l'arrêt~~ (lot 5f).
- ~~Icônes de Bonjour et de l'Horloge à redessiner~~ (lot 5g).

## 5 vicies ter. Bilan du lot 5e

**Éjecter dans Standard File.**
- Le bouton (item 7 ; invite et nom en 8 et 9) dépose une demande, `GLOBALES.EJECTION_DEMANDEE`. Le Bureau la traite à son prochain événement par `EJECT_THROW_VOLUME` : fenêtres et `Desktop` fermés, puis éjection.
- Ni le volume de démarrage (`VOLUME_DE_DEMARRAGE`), ni celui du fichier de l'application (`VOL_PROGRAMME`, nouvelle globale de programme) : sa partie ressources est ouverte.
- Le dialogue suit les volumes en ligne sur les événements nuls ; `MODAL_DIALOG` passe maintenant ces événements au filtre, comme `ModalDialog`. Un disque inséré pendant le dialogue y apparaît.
- `EJECT_THROW_VOLUME` cherche les fenêtres du volume par les listes du Bureau (`FENETRE_DU_VOLUME`, les filles d'abord), et non plus par la liste des fenêtres. `TYPE_OF` y lisait la constante de référence des fenêtres des programmes comme une information du Bureau.

**Le Bureau suit les enregistrements.** `FILES` compte les changements du catalogue faits par un programme autre que le Bureau : création, destruction, renommage, déplacement, `SET_F_INFO` (`CATALOGUE_CHANGE`, `GLOBALES.VERSION_CATALOGUE`). Après chaque événement, le Bureau compare la version et relit ses fenêtres ouvertes (`RELIT_FENETRES`) :
- un élément disparu devient invisible ;
- un nouveau est ajouté et placé ;
- un type ou un créateur changé est repris.

**`SHOW_WINDOW`.** `SHOW_HIDE` calculait la région exposée avec une découpe posée dans le port courant et lue dans celui des fenêtres, périmée. Les modèles de Standard File redeviennent invisibles et sont montrés une fois placés.

**Alertes −1, −2, −3** centrées au tiers haut de l'écran.

**Trouvés en chemin.**
- `GET_VOL_INFO` ne rendait pas l'état hors ligne : un volume éjecté paraissait en ligne.
- Sous X11, une touche sans caractère (Majuscule…) envoyait un `KEY_DOWN` de caractère nul.
- Bonjour traçait sans effacer.

Scénario `ejecter` (33 au total). Analyse du micro-noyau comme base d'un exécutif de tâches pour TLALOC : `KALINDA_NOYAU_TLALOC.md`.

**Reste.**
- ~~Un dossier ouvert détruit par un programme garde sa fenêtre~~ (lot 5f).
- ~~Standard File ne relit pas la liste des fichiers changée par un programme en arrière-plan~~ (lot 5f).
- ~~Depuis le Bureau, rien n'empêche encore d'éjecter le volume d'une application qui tourne~~ (lot 5f).
- ~~Une application ne peut pas encore refuser l'arrêt~~ (lot 5f) ; ~~icônes de Bonjour et de l'Horloge à redessiner~~ (lot 5g).

## 5 vicies quater. Bilan du lot 5f

**Refuser l'arrêt.** `SEGMENT_LOADER.CANCEL_SHUTDOWN` (entrée 10). Éteindre interroge les programmes un par un, comme le Finder de MultiFinder : chacun passe devant, reçoit `STOP_EVENT`, et peut poser sa question. Un refus fait renoncer (globale `ARRET_REFUSE`). Le Bureau ne propose de forcer qu'au bout de cinq secondes passées **hors** d'un dialogue modal (`EN_DIALOGUE`, compté par `MODAL_DIALOG`). La demande n'est rendue qu'en dehors d'un dialogue, où elle aurait été perdue. Bonjour pose la question ; la touche I lui fait ignorer la demande.

**Le Bureau suit les dossiers.** `RELIT_FENETRES` ferme d'abord les fenêtres perdues (`FENETRE_PERDUE`) : un dossier détruit, ou sorti du dossier où il est montré ; les filles partent les premières. Un dossier ouvert renommé prend son nom, dans la liste et le titre (`SUIT_NOM`).

**Standard File** relit le dossier montré quand le catalogue change, Bureau compris (`VERSION_CATALOGUE_TOUS`), en gardant le défilement et le choix. Il n'éjecte le volume d'aucun programme qui tourne (`PROGRAMME_SUR`).

**Le volume d'une application qui tourne** : Éjecter, la Corbeille et Initialiser sont refusés par une alerte (`EJECTION_PERMISE`). L'article Éjecter reste actif après un refus.

**Trouvés en chemin.**
- `FILES` : `GET_F_INFO`, `SET_F_INFO` et `TRANSLATE` laissaient échapper `LEAFNOTFOUND` (B-arbre) pour un élément ou un dossier absent ; c'est maintenant `NAME_ERROR`.
- `MODAL_DIALOG` sans filtre, dans une application : la valeur par défaut, la copie de l'application de `STD_FILTER_PROC`, valait zéro. Un filtre nul est maintenant le filtre standard, comme sur le Macintosh.
- `DIALOG_SELECT` retraçait le dialogue pour la mise à jour d'une autre fenêtre : l'événement revenait sans fin, jusqu'à épuiser la zone. `MODAL_DIALOG` diffère ces mises à jour à la fin du dialogue.
- `MEMORY` : `DECOUPEBLK` écrivait un bloc libre de taille nulle quand le trou avait la taille exacte (`CONSTRAINT_ERROR`).
- TextEdit coupait une ligne après une apostrophe.

Application d'essai `Dossiers` (`src/appli/dossiers.adb`). Scénarios `dossiers`, `liste`, `occupe`, `refus` (37 au total).

**Reste.**
- La casse des noms : `FILES` distingue `accessoires` de `Accessoires`, ce que HFS ne faisait pas (revue de `FILES`).
- ~~Pendant un dialogue modal, les autres fenêtres d'une application ne sont retracées qu'à la fin, sauf par son filtre~~ (lot 5g : le filtre de Bonjour).
- ~~Un dossier déplacé par un programme perd sa fenêtre~~ (lot 5g).
- ~~Icônes de Bonjour et de l'Horloge à redessiner~~ (lot 5g).
- Prochaine étape proposée par Vincent : une **revue module par module** (`FILES`, `DRAW` d'abord), quand le Bureau sera raisonnablement fini.

## 5 vicies quinquies. Bilan du lot 5g

**Les dossiers ouverts se déplacent.** `LISTS.REATTACHE` fait passer l'élément ouvert d'une liste à une autre, avec sa fenêtre, son rectangle et son défilement. La liste de la fenêtre désigne alors sa nouvelle origine (`NEXT`, `E.ORIG_ELT_IDX`) ; l'élément de départ devient invisible. Deux cas en profitent :
- **par un programme** : `RELIT_FENETRES` rattache la fenêtre perdue à la fenêtre ouverte sur le nouveau dossier parent (`RATTACHEE`, `LISTE_DU_DOSSIER`). Elle ne se ferme plus que si le dossier est détruit ou rangé dans un dossier fermé ; les filles se ferment alors d'abord (`FENETRE_FEUILLE`) ;
- **dans le Bureau**, qui refusait de tirer un dossier ouvert (`TRANSFERE_UN`). Vers une fenêtre ou vers le bureau, le dossier garde sa fenêtre ; vers un dossier fermé ou vers la Corbeille, ses fenêtres se ferment.

**Filtre de dialogue dans une application.** Bonjour retrace sa fenêtre pendant sa question d'arrêt. Son filtre est de niveau bibliothèque, dans le paquetage `BONJOUR_FENETRE` : `MODAL_DIALOG` l'appelle par son adresse, sans lien statique. La touche F le met hors service. `MODAL_DIALOG` ne note plus pour la fin une mise à jour qui n'a rien de visible à tracer, ce qui évite un second tracé.

**Icônes** redessinées : Bonjour (une bulle et un visage qui sourit), ses documents, et l'Horloge (un réveil).

**`FA.xz`**, qui manquait au dépôt, est refait par KALINDA : un volume vierge de 1,44 Mo, `DISQUE_1`, de 964 octets compressé, sans le défaut du bloc 45.

Scénario `ouverts` (38 au total) ; `refus` montre la question avec et sans le filtre.

**Reste.**
- Un dossier ouvert rangé dans un dossier fermé perd sa fenêtre, alors que le Finder la gardait : les listes du Bureau forment un arbre depuis le bureau, et une fenêtre dont le parent n'est pas montré n'y a pas de place. ~~Son rectangle n'est pas noté~~ (lot 5h).
- Un dossier posé sur le bureau et déplacé par un programme n'est pas suivi : `FENETRE_PERDUE` ne regarde pas le niveau du bureau.
- La casse des noms dans `FILES` (revue de `FILES`).
- Prochaine étape convenue : la **revue module par module**, `MEMORY` d'abord, puis `DRAW`, `TEXT_EDIT` et `FILES`.

## 5 vicies sexies. Bilan du lot 5h

**La Corbeille pleine.** Une icône de plus dans la ROM, `'ICON'` −8 (`TRASH_FULL_ICON_ID`). Elle est tirée de la Corbeille : le couvercle est soulevé par une boule de papiers froissés. Ses données sont en fin de `ROM_DATA`, et sa référence est rangée avec les autres icônes ; les références suivantes prennent le numéro suivant (`ROM_MAP_HDL` : 36). `MOVES.SUIT_CORBEILLE` tient la globale `CORBEILLE_PLEINE` et « Vider la Corbeille ». `SET_ICON` donne l'icône pleine, mais garde l'identificateur −3, qui désigne la Corbeille partout.

**Remettre en place** (⌘Y, menu Fichier), le « Put Away » du Finder. Un élément posé sur le bureau ou jeté à la Corbeille revient dans son dossier d'origine (`AWAY_FROM`), ou à la racine si ce dossier n'existe plus. L'origine est maintenant notée aussi à la Corbeille. `DEPLACE_ELEMENTS( …, A_L_ORIGINE )` confie chaque élément à `TRANSFERE_UN`, comme un dépôt. `DOSSIER_D_ID` cherche le dossier par son identificateur dans l'arbre du volume. `LISTE_DU_DOSSIER` devient publique.

**Le presse-papiers.** Les avertissements « `TAILLE` lue sans valeur » de `finder_code-edit_cmds.adb` étaient de vrais défauts. « Coller » s'activait au hasard, et la fenêtre Presse-papiers recevait une longueur quelconque, puis levait `CONSTRAINT_ERROR`. Le TEScrap tient lieu de presse-papiers. La fenêtre a son titre (elle portait « Corbeille ») et montre le texte copié. `NOMS` (`MAJ_ACCESSOIRES`) est un faux positif.

**Un dossier ouvert rangé dans un dossier fermé** garde sa position. `EXEC_FERMETURE` cherche le dossier par lui-même quand son origine a bougé.

**TextEdit, en chemin.**
- `TE_INSERT` d'une chaîne vide levait `CONSTRAINT_ERROR` : corrigé.
- `TE_INSERT` sur un éditeur neuf échoue dans `RECALCUL_TEXTE_CONTRAINT` (`RECAL_BACK - DELTAL` négatif) : contourné dans le presse-papiers, à reprendre à la revue de `TEXT_EDIT`.

Scénarios `remettre` et `ferme` (40 au total).

**Reste.**
- « Remettre en place » n'est jamais grisé une fois activé, comme Lire les informations et Dupliquer : les articles du menu Fichier ne suivent pas la sélection.
- La fenêtre Corbeille ne montre que la corbeille d'un volume.
- `TE_INSERT` sur un éditeur neuf (revue de `TEXT_EDIT`).
- ~~Prochaine étape : la **revue module par module**, `MEMORY` d'abord~~ (lot 6a).
