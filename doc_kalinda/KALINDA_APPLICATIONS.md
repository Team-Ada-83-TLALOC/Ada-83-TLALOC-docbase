# Écrire une application pour KALINDA, la poser, lui donner des documents

Mode d'emploi pour la cible X11 sous Linux, état du lot 5f.

## Ce qu'est une application

Une application est une **procédure principale Ada 83 sans paramètre**, compilée hors de KALINDA en bibliothèque partagée de l'hôte (`libnom.so`). Sur un volume KALINDA, elle est représentée par un fichier de type `APPL` à deux parties :

- sa **partie données** contient le chemin absolu de la bibliothèque sur l'hôte ;
- sa **partie ressources** (`#Nom`) contient la ressource `'SIZE'` −1, qui donne la taille de sa zone mémoire, et, si on lui en donne, ses icônes (`'ICON'`) et sa liasse (`'BNDL'` 128), qui dit quelle icône montrer pour chaque type de fichier.

Un double-clic sur le fichier la lance (Segment Loader). Elle a alors sa tâche Ada, sa zone, ses globales et son fichier de ressources courant (`#Nom`). Le Bureau ne l'attend pas : il reprend la main dès qu'elle demande un événement, et l'on peut lancer d'autres applications (paragraphe 6). La bibliothèque est chargée à chaque lancement et déchargée à la fin. **Rien ne survit d'un lancement à l'autre** : les variables de ses paquetages repartent de leur valeur initiale.

## 1. Écrire

Le source se place dans `src/appli/nom.adb`, avec ses éventuels paquetages dans le même répertoire. Bonjour (`src/appli/bonjour.adb`) sert de modèle.

- **Unités visibles** : seulement l'interface de KALINDA, `src/api` (`TYPES`, `MEMORY`, `KALINDA` et ses paquetages `DRAW`, `WINDOWS`, `EVENTS`, `FILES`, `RESOURCES`, `DIALOGS`, `SEGMENT_LOADER`…). Les appels passent par les tables du système déjà chargé. Évite `TEXT_IO`, qui écrit sur la console de l'hôte : ce n'est utile que pour une trace de mise au point.
- **Structure** : créer une fenêtre (`NEW_WINDOW`, `SET_PORT( PORT_OF( W ) )`), puis boucler sur `GET_NEXT_EVENT`. Il faut traiter `UPDATE_EVENT` de ses propres fenêtres (`BEGIN_UPDATE`, dessin, `END_UPDATE`) et les clics (`FIND_WINDOW`). `IN_SYS_WIN` désigne une fenêtre d'un autre programme : le système a déjà fait le changement de premier plan, il n'y a rien à faire. Un clic dans la barre des menus (`IN_MENU`) se passe à `MENU_SELECT`, qui traite seul le menu des programmes et la plume ; une touche tapée avec Commande (`E.MODIF( ALT )`) se passe à `MENU_KEY`. Après la commande, `HILITE_MENU( 0 )` éteint le titre.
- **Barre des menus** : chaque application a la sienne, montrée quand elle est devant. Au lancement, elle ne contient que le menu des programmes et la plume (positions 1 et 2). L'application y ajoute ses menus : `NEW_MENU( 3, "Fichier" )`, `APPEND_MENU( M, "Quitter/Q" )` (`/Q` : Commande-Q), `INSERT_MENU( M, THE_END )`, puis `DRAW_MENU_BAR`. `MENU_SELECT` et `MENU_KEY` rendent la position du menu dans la barre et le numéro de la ligne. Toute application devrait avoir un Fichier, Quitter. La plume est l'affaire du système (section 7).
- **Partager le temps** : `GET_NEXT_EVENT` est le seul moment où les autres programmes et le Bureau tournent. Une application doit donc l'appeler souvent, même quand elle n'a rien à faire : il rend un événement nul (`NULL_EVENT`) après une attente d'un top au plus (1/60 s). Une boucle de calcul longue, ou un `delay`, bloque tout le monde, le Bureau compris. Pour une action périodique, comme l'aiguille de l'Horloge, on la fait sur l'événement nul quand l'heure voulue est passée.
- **`WAIT_NEXT_EVENT( MASK, E, SLEEP )`** fait la même chose, mais ne rend l'événement nul qu'au bout de `SLEEP` (une `DURATION`) : pendant ce temps, les autres programmes ont toute la place. C'est l'appel à préférer. Avec `MOUSE_RGN`, il rend `MOUSE_MOVE` dès que la souris sort de la région. L'Horloge attend ainsi un quart de seconde.
- **Fin** : par retour de la procédure (Fichier, Quitter), ou par `SEGMENT_LOADER.EXIT_TO_SHELL` de n'importe où. `STOP_EVENT` est la **demande de fin** du Bureau (Éteindre) : l'application range ce qu'elle doit et se termine. Elle peut aussi **refuser** : si l'utilisateur annule sa question (« Enregistrer les modifications ? »), elle appelle `SEGMENT_LOADER.CANCEL_SHUTDOWN` et continue ; le Bureau renonce alors à éteindre. Une exception non traitée termine aussi l'application, et le Bureau affiche une alerte. À la fin d'une application, quelle qu'elle soit (retour, `EXIT_TO_SHELL`, exception, fin imposée par Éteindre), le Segment Loader rend ce qu'elle a laissé (lot 6k) : ses fenêtres sont retirées, ses fichiers de ressources mis à jour et fermés (ce qu'elle y a ajouté ou changé est écrit, comme par `CLOSE_RES_FILE`), ses autres fichiers restés ouverts sont fermés. Fermer soi-même reste la règle : un fichier ouvert n'est reporté au catalogue qu'à sa fermeture. `EXIT_TO_SHELL` déroule l'application par une exception du système : un `when others` qui l'arrête ne l'empêche pas de finir, elle est relevée à son prochain `GET_NEXT_EVENT` ; un traite-exceptions `when others` de l'application doit donc se terminer par `raise` s'il entoure un appel à `EXIT_TO_SHELL`.
- **Documents reçus** : au démarrage, appeler `COUNT_APP_FILES( MESSAGE, N )`, puis pour I de 1 à N `GET_APP_FILES( I, DOC )`. Le document s'ouvre avec `FILES.OPEN( F, IN_FILE, ":" & nom, "", DOC.F_FOLDER )`. Une fois traité, appeler `CLR_APP_FILES( I )`. Des documents ouverts pendant que l'application tourne lui arrivent par `OPEN_EVENT` : elle les lit de la même façon.
- **Ouvrir ou imprimer** : `MESSAGE` vaut `APP_OPEN` (double-clic, ou documents lâchés sur l'application) ou `APP_PRINT` (Imprimer du Bureau). Pour `APP_PRINT`, l'application imprime ses documents et se termine sans attendre l'utilisateur, comme sur le Macintosh. Il n'y a pas encore de gestionnaire d'impression : Bonjour montre deux secondes ce qu'il imprimerait.
- **Mémoire** (`MEMORY`) : les poignées d'une application sont dans **sa** zone ; on préfère les poignées typées (`MEMORY.TABLES`, `MEMORY.HANDLES`). Une allocation ou une retaille impossible lève **`STORAGE_ERROR`**, et le bloc visé reste intact ; un mauvais usage (poignée nulle ou détruite, bloc verrouillé qu'on vide…) lève `CONSTRAINT_ERROR`. Les données d'une poignée bougent quand la mémoire est compactée : verrouiller (`HLOCK`, puis `HUNLOCK`) une poignée dont on garde l'adresse des données à travers un appel qui peut allouer. `GET_HANDLE_SIZE` d'une poignée vide (purgée) rend 0. `MEMORY.ERR` est, dans une application, une copie qui ne change pas. Une procédure de gain de place (`SET_GROW_ZONE`) est appelée par son adresse : elle doit être de niveau bibliothèque, comme un filtre de dialogue (lot 6a).
- **Hasard** (`DRAW`) : `RANDOM` rend un entier de −32 767 à 32 767. Chaque application a sa graine, qui vaut 1 au lancement : la suite est donc la même à chaque fois. Pour la varier, poser une graine par `SET_RAND_SEED( G )`, par exemple tirée de l'horloge ; `GET_RAND_SEED` rend la graine courante, que l'on peut reposer pour rejouer la même suite. `EQUAL_RECT( A, B )` compare deux rectangles côté par côté.
- **Ressources** (`RESOURCES`, lot 6j) : `GET_RESOURCE( TYPE, ID )` et `GET_NAMED_RESOURCE( TYPE, NOM )` cherchent du fichier courant (`USE_RES_FILE` ; au lancement, la partie ressources de l'application) vers les fichiers ouverts avant lui, puis la « ROM » ; les comptes et les rangs (`COUNT_RESOURCES`, `GET_IND_RESOURCE`, `COUNT_TYPES`, `GET_IND_TYPE`) portent sur tous les fichiers ouverts. **Une recherche qui ne trouve rien rend `null`.** Tout autre refus est une **exception** de `RESOURCES`, et la routine n'a rien changé : `RES_NOT_FOUND` (la poignée donnée n'est pas une ressource), `RES_F_NOT_FOUND` (le fichier donné n'est pas un fichier de ressources ouvert par le programme), `ADD_RES_FAILED`, `RMV_RES_FAILED`, `RES_ATTR_ERR` (la « ROM », un fichier en lecture seule `MAP_READ_ONLY` ou une ressource protégée `RES_PROTECTED` ne se modifient pas). **Sur l'hôte GNAT, une application ne peut pas rattraper ces exceptions par leur nom**, seulement par `when others` : elle a sa propre copie de `kalinda.ads`, donc ses propres exceptions (il en va de même de `FILES.VOLOFFLINE` ; les exceptions de `IO_EXCEPTIONS` et les exceptions prédéfinies, elles, se rattrapent par leur nom). **Les noms** : `ADD_RESOURCE` et `SET_RES_INFO` prennent un nom de 255 caractères au plus (`CONSTRAINT_ERROR` au-delà), rangé sans ses blancs de fin ; un nom vide ou à blanc veut dire « pas de nom » ; `GET_NAMED_RESOURCE` ne distingue pas la casse et rend la première ressource qui porte le nom ; `GET_RES_INFO` rend le nom complété à blanc, coupé s'il ne tient pas ; les ressources de la « ROM » n'ont pas de nom. Pour modifier une ressource : changer le contenu de sa poignée, puis **`CHANGED_RESOURCE`** ; elle sera écrite par `UPDATE_RES_FILE`, `WRITE_RESOURCE` ou la fermeture, et d'ici là elle ne peut pas être purgée. Ce qui n'a pas été déclaré ainsi est perdu à `RELEASE_RESOURCE` ou à la fermeture. Une ressource purgée (attribut `RES_PURGEABLE`) garde sa poignée, vide : `LOAD_RESOURCE` ou un nouveau `GET_RESOURCE` la regarnit. `ADD_RESOURCE` écrit la donnée tout de suite (un volume plein lève `USE_ERROR`, et rien n'est changé) ; `UPDATE_RES_FILE` écrit la carte et les noms, et tasse le fichier. `OPEN_RES_FILE` d'un fichier déjà ouvert rend le même `FILE_TYPE` ; d'un fichier qui n'est pas un fichier de ressources, il lève `USE_ERROR` ou `END_ERROR`. `FILES.SAME_FILE( F1, F2 )` dit si deux fichiers ouverts sont le même.
- **Accents** : les sources restent en ASCII. Les lettres accentuées s'écrivent avec les constantes de `TYPES` (`E_AIGU`, `E_GRAVE`, `E_CIRC`, `O_CIRC`…).

## 2. Construire

```
./make_appli_x86_64_X11.sh nom          # produit appli_x86_64_X11/libnom.so
```

Le script compile l'application avec `src/api`, `src/api_bdy` et la version application de l'implantation (`src/impl_appl`), jamais avec le système. Il n'a pas besoin que le système soit construit.

## 3. Poser l'application sur un volume

La pose écrit dans un volume **brut** (le fichier `FA`, pas `FA.xz`), et **KALINDA ne doit pas tourner sur ce volume** pendant ce temps.

```
xz -dc FA.xz > FA                       # une copie de travail, si besoin
scripts/pose_appli.sh FA Nom appli_x86_64_X11/libnom.so CRE8 256 \
        src/appli/nom.pbm TEXT src/appli/nom_texte.pbm
```

Les arguments sont dans l'ordre :
- le volume ;
- le nom dans KALINDA (30 caractères au plus, la partie ressources ajoutant `#`) ;
- la bibliothèque ;
- le **créateur**, 4 caractères propres à l'application ;
- la **taille de zone en Ko**, 384 par défaut ;
- facultatif : l'**icône de l'application**, puis un couple **type icône** par type de document.

Les icônes sont des PBM 32 × 32, en texte (P1, ce que sort GIMP en « ASCII ») ou en binaire (P4). Le masque est calculé : c'est la silhouette pleine de l'icône, tout ce qui n'est pas atteint depuis le bord en passant par du blanc. Le contour doit donc être fermé. `scripts/icone_pbm.py icone.pbm` montre ce que la pose en tire. Pour un masque dessiné à part, `icone_pbm.py icone.pbm masque.pbm` le prend tel quel ; `pose_appli.sh` ne le propose pas encore.

La pose a besoin d'un écran X : elle prend Xvfb s'il est installé, sinon l'écran de la session.

**Dans un dossier.** Avec `KALINDA_DOSSIER=Nom`, le fichier est posé dans le dossier `Nom` de la racine du volume, créé s'il manque (il en va de même pour un document). C'est ainsi qu'on pose un accessoire de bureau (section 7) :

```
KALINDA_DOSSIER=Accessoires scripts/pose_appli.sh FA Horloge appli_x86_64_X11/libhorloge.so HORL 128 \
        src/appli/horloge.pbm
```

- **Reposer sous le même nom** remplace l'application : le fichier et sa partie ressources sont recréés.
- **Après une reconstruction de la bibliothèque**, il n'y a rien à reposer, car le fichier ne contient que son chemin. Le lancement suivant prend la nouvelle version, même sans quitter KALINDA.
- La taille est prise telle quelle comme taille souhaitée et taille minimale. S'il ne reste pas assez de mémoire, le lancement est refusé.

## 4. Poser des documents

```
scripts/pose_document.sh FA Lettre TEXT CRE8 "Une ligne de texte."
```

Les arguments sont : le volume, le nom, le **type** (4 caractères), le **créateur** et le texte. Le document contient cette ligne.

- Son créateur désigne l'application qui l'ouvrira. Un double-clic sur le document cherche, sur les volumes montés, une application `APPL` de même créateur, la lance et lui transmet le document. Plusieurs documents sélectionnés de même créateur partent ensemble.
- Si aucune application ne porte ce créateur, une alerte le signale.
- Lire les informations affiche « Document *application* » pour un document. Pour une application, elle affiche la taille mémoire dans un champ **modifiable** : la nouvelle taille, en Ko, est écrite dans `'SIZE'` à la fermeture de la fenêtre.
- **Imprimer** (menu Fichier) envoie les documents sélectionnés à leur application avec `APP_PRINT`.
- Des documents **lâchés sur l'icône d'une application** la lancent avec eux, quel que soit leur créateur.

## 5. Les icônes : le fichier Desktop

Quand le Bureau voit pour la première fois une application qui a une liasse, il en copie les icônes et la liasse dans le fichier `Desktop` de son volume, puis la marque. C'est le cas à l'ouverture de son dossier, ou quand il la cherche pour ouvrir un document. Ses icônes et celles de ses documents viennent ensuite du `Desktop`, même si l'application est rangée ailleurs.

Une application reposée, ou copiée sur un autre volume, est enregistrée de nouveau, et sa liasse remplace l'ancienne. Un document dont l'application n'a jamais été vue sur son volume garde l'icône générique. Le Macintosh faisait de même.

## 6. Plusieurs applications à la fois

Le modèle est celui de MultiFinder : **coopératif**. Une seule tâche tient le jeton du système à un instant donné ; elle le rend en demandant un événement quand elle n'en a pas, et le reprend avant de retourner.

- **Premier plan.** Le programme au premier plan reçoit le clavier et les clics. Les autres sont **en arrière-plan** : ils ne reçoivent que les événements nuls et les mises à jour de leurs fenêtres, et continuent donc à dessiner (l'Horloge avance).
- **Changer de premier plan** : cliquer dans une fenêtre d'un autre programme, ou sur le fond du Bureau pour revenir au Bureau, ou choisir dans le **menu des programmes**, le premier titre de la barre. Ce titre est le nom, entre guillemets, du programme au premier plan ; ses lignes sont les autres, du plus récemment quitté au plus ancien. Les fenêtres du programme choisi passent devant, dans leur ordre.
- **Événements de passage.** Un programme qui passe derrière reçoit `EN_ARRIERE_PLAN`, celui qui passe devant reçoit `EN_AVANT_PLAN`. Une application peut les ignorer.
- **Un seul exemplaire.** Une application ne tourne qu'une fois. La relancer (double-clic, Ouvrir), ou lancer une copie qui désigne la même bibliothèque, ramène celle qui tourne au premier plan. Les documents ouverts alors lui sont donnés par `OPEN_EVENT` (avec `APP_OPEN` ou `APP_PRINT`) : une application à plusieurs documents, comme un traitement de texte, les ouvre tous dans le même exemplaire.
- **Fin.** Quand une application se termine, au premier plan ou derrière, ses fenêtres disparaissent, ses fichiers sont fermés et le programme le plus récemment quitté revient devant. Le Bureau signale ensuite une fin sur exception par une alerte.
- **Éteindre** demande leur fin aux programmes ouverts **un par un** (`STOP_EVENT`), comme le Finder de MultiFinder : chacun passe d'abord au premier plan, pour pouvoir poser sa question. Quand ils ont tous fini, KALINDA s'arrête. Un programme qui refuse (`CANCEL_SHUTDOWN`) fait renoncer à éteindre. Si un programme ne s'est pas terminé au bout de cinq secondes, une alerte du Bureau le nomme : OK impose sa fin (à son prochain `GET_NEXT_EVENT`, comme un `EXIT_TO_SHELL`), Annuler renonce à éteindre. Le temps passé dans un dialogue modal ne compte pas : le programme parle à l'utilisateur. La demande n'est d'ailleurs rendue qu'en dehors d'un dialogue modal, où elle serait perdue. Bonjour pose une question (OK : quitter, Annuler : ne pas éteindre) ; avec la touche I, il ignore la demande, pour montrer la fin imposée. Pendant la question, son filtre retrace sa fenêtre (touche F : hors service).
- **Barre des menus.** Chacun a la sienne : l'écran montre celle du programme au premier plan.

## 7. Les accessoires de bureau : le menu plume

Sur le Macintosh, le menu pomme portait les accessoires de bureau : de petits programmes (Calculette, Réveil, Clavier…) que l'on ouvrait depuis n'importe quelle application. Dans KALINDA, le menu plume, deuxième titre de toutes les barres, joue ce rôle. Un accessoire n'y est pas un genre de programme à part : c'est une **application ordinaire**, rangée dans le dossier **`Accessoires`** à la racine du volume de démarrage.

- **Le menu.** Sa première ligne est « Au sujet de KALINDA... ». Viennent ensuite un trait et les applications du dossier `Accessoires`, par ordre alphabétique (douze au plus). Le Bureau relit le dossier après chaque clic ou touche, et quand il repasse devant. Ranger une application dans `Accessoires` ou l'en sortir met donc à jour le menu de toutes les barres.
- **Choisir un accessoire**, dans n'importe quel programme, le fait lancer par le Bureau (qui tourne derrière). Comme pour toute application, s'il tourne déjà, il passe devant.
- **« Au sujet de KALINDA... »** montre une note dans le programme qui l'a choisi : le nombre d'applications ouvertes et la mémoire libre.
- **Pour l'application, rien ne change.** `MENU_SELECT` traite la plume lui-même, comme le menu des programmes, et rend alors `(0, 0)`. Une application n'a pas à toucher à la plume. Un nom d'accessoire qui contient un caractère de commande des menus (`;` `/` `(` `#` `^` `!` `<`) apparaît comme une ligne « ? » inactive.
- **Une application qui tourne ne se déplace pas** : sa partie ressources est ouverte. Le Bureau laisse son icône en place. Il faut la quitter avant de la ranger dans `Accessoires`.

## 8. Copier, ranger, renommer dans KALINDA

Les opérations du Bureau traitent les deux parties d'un fichier, la partie données et la partie ressources `#Nom` :
- copier (tirer vers un autre volume, Dupliquer) ;
- ranger dans un dossier, jeter à la Corbeille, poser sur le bureau ;
- renommer ;
- vider la Corbeille.

Le type, le créateur et la taille mémoire suivent. Une copie d'application désigne **la même bibliothèque** de l'hôte. Une copie de document s'ouvre avec la même application. Dupliquer pose la copie en léger décalage de l'original (16 points en bas à droite).

**Un dossier ouvert se range aussi**, comme dans le Finder. Rangé dans un dossier que le Bureau montre (une fenêtre ouverte, ou le bureau lui-même), il garde sa fenêtre. Rangé dans un dossier fermé ou jeté à la Corbeille, ses fenêtres se ferment, les filles d'abord. Il en va de même quand c'est un programme qui le déplace (`CAT_MOVE`) : le Bureau le voit au changement du catalogue.

## 9. Ouvrir et enregistrer : Standard File

Le paquetage `STANDARD_FILE` donne les deux dialogues du Macintosh, « Ouvrir » (`SF_GET_FILE`) et « Enregistrer » (`SF_PUT_FILE`). L'application n'a rien à dessiner ni à parcourir. Elle reçoit un dossier et un nom, puis ouvre ou crée le fichier avec `FILES`.

- **Le dialogue.** En haut, le **chemin** : le nom du dossier montré. Un clic déroule les dossiers qui le contiennent, jusqu'au **Bureau**, et le relâchement sur l'un d'eux y remonte. Au-dessous, **deux listes** : à gauche les dossiers (un double-clic y entre), à droite les fichiers (un double-clic ouvre). Le bouton **Bureau** montre les volumes en ligne et ce qui est posé sur le bureau. Le bouton **Éjecter** éjecte le volume du dossier montré ou, au niveau Bureau, le volume choisi. Le Bureau ferme d'abord les fenêtres et le `Desktop` du volume, comme avec la commande Éjecter du menu. Le volume de démarrage et celui d'une application qui tourne, quelle qu'elle soit, ne s'éjectent pas. Un disque inséré pendant le dialogue y apparaît aussitôt, et les listes sont relues quand le catalogue change (un document enregistré par un autre programme, un dossier créé au Bureau…), en gardant le défilement et l'élément choisi. Les touches Retour et Entrée valent le bouton par défaut.
- **Le dossier de départ** est le dossier courant du programme : au lancement, celui de son fichier d'application. Chaque réponse acceptée le remplace : le dialogue suivant rouvre là où l'utilisateur s'est arrêté.
- **La réponse**, `SF_REPLY` :

| Champ | Contenu |
|---|---|
| `GOOD` | faux si l'utilisateur a annulé |
| `F_FOLDER` | le dossier du fichier (il tient lieu de volume et de répertoire, comme dans `APP_FILE`) |
| `F_NAME` | le nom, sans « : » |
| `F_TYPE` | Ouvrir : le type du fichier. Enregistrer : le type du fichier remplacé, sinon des blancs |
| `REPLACING` | Enregistrer : le nom désigne un fichier existant, et l'utilisateur a accepté de le remplacer |

- **Ouvrir.** `NUM_TYPES` et `TYPE_LIST` filtrent par type : jusqu'à quatre types, ou tous si `NUM_TYPES` est négatif. `FILE_FILTER`, facultatif, est une fonction appelée ensuite pour chaque fichier. **Elle rend vrai pour montrer le fichier**, à l'inverse du Macintosh, qui demandait vrai pour le cacher.

```ada
REPONSE : STANDARD_FILE.SF_REPLY;
...
STANDARD_FILE.SF_GET_FILE( ( 0, 0 ), "", SYSTEM.NULL_ADDRESS, 1, ( others => "TEXT" ), SYSTEM.NULL_ADDRESS, REPONSE );
if REPONSE.GOOD then
  LIS_FICHIER( REPONSE.F_NAME, REPONSE.F_FOLDER );
end if;
```

- **Enregistrer.** `PROMPT` est l'invite au-dessus du nom, `ORIG_NAME` le nom proposé (sélectionné). La liste des fichiers est grisée, et un clic sur un dossier fait de « Enregistrer » un « Ouvrir ». « Enregistrer » reste inactif tant que le nom est vide, et au niveau du Bureau, qui ne peut rien contenir. Le dialogue refuse un nom qui commence par `#` (réservé aux parties ressources), un nom qui contient `:` et le nom d'un dossier. Pour un fichier existant, il demande « Le remplacer ? ». Le dialogue **ne crée ni ne détruit rien** : c'est l'application qui le fait.

```ada
STANDARD_FILE.SF_PUT_FILE( ( 0, 0 ), "Enregistrer le texte sous :", "Salutation", SYSTEM.NULL_ADDRESS, REPONSE );
if REPONSE.GOOD then
  declare
    NOM : constant STRING := ":" & REPONSE.F_NAME.S( 1 .. NATURAL( REPONSE.F_NAME.LEN ) );
  begin
    if REPONSE.REPLACING then FILES.CAT_DELETE( NOM, REPONSE.F_FOLDER ); end if;
    FILES.CREATE( NOM, REPONSE.F_FOLDER );
    ...                                      -- OPEN, ECRIRE, CLOSE, SET_F_INFO (TYPE ET CREATEUR)
    FILES.FLUSH_VOL( FILES.PARVOL( REPONSE.F_FOLDER ) );
  end;
end if;
```

- **Les variantes `SFP_`** prennent en plus le numéro d'un dialogue propre (`DLG_ID`, 0 pour le standard) et un filtre d'événements (`FILTER_PROC`, même profil que celui de `MODAL_DIALOG`, appelé avant celui du dialogue, événements nuls compris). Un dialogue propre garde les items 1 à 9 aux mêmes numéros (`OPEN_ITEM` … `DESKTOP_ITEM`, `EJECT_ITEM`, `PROMPT_ITEM`, `NAME_ITEM`) et peut en ajouter après. `DLG_HOOK`, facultatif, est appelé pour chaque item rendu ; il rend l'item à traiter.
- **`WHERE`** place le coin haut gauche du dialogue. `(0, 0)` le laisse à la place de son modèle, au milieu de l'écran.

Bonjour s'en sert : « Ouvrir... » (Commande-O) lit un document TEXT, « Enregistrer sous... » (Commande-S) écrit sa ligne dans un document de Bonjour.

**Le Bureau suit les enregistrements.** Quand un programme crée, détruit, renomme ou déplace un élément, ou en change les informations, le Bureau relit ses fenêtres ouvertes. Un document enregistré y apparaît, avec son icône, sans qu'il faille refermer la fenêtre. La fenêtre d'un dossier détruit, ou déplacé ailleurs, se ferme ; celle d'un dossier renommé prend son nouveau nom.

**Le volume d'une application qui tourne** ne s'éjecte pas, ne se jette pas à la Corbeille et ne s'initialise pas : sa partie ressources y est ouverte. Le Bureau le dit par une alerte.

**Dialogues et alertes dans une application.** `MODAL_DIALOG` et les alertes s'appellent sans filtre (`SYSTEM.NULL_ADDRESS`, ou la valeur par défaut) : le filtre standard est pris, comme avec un `filterProc` nul sur le Macintosh. Pendant le dialogue, les mises à jour des autres fenêtres du programme sont différées : elles reviennent à sa fin. Pour les retracer tout de suite, le programme donne son propre filtre, une procédure **de niveau bibliothèque** (elle est appelée par son adresse, sans lien statique : une procédure imbriquée ne verrait pas les variables de son englobant). Sur la mise à jour d'une de ses fenêtres, le filtre la trace (`BEGIN_UPDATE` … `END_UPDATE`) et rend faux : le dialogue continue, et rien n'est retracé une seconde fois à la fin. Un filtre remplace le filtre standard : il traite aussi la touche Retour (OK). C'est ce que fait Bonjour pour sa question d'arrêt (paquetage `BONJOUR_FENETRE`, procédure `FILTRE`) ; la touche F le met hors service, pour comparer.

## Limites actuelles

- Huit programmes au plus en même temps, dans la limite de la mémoire (avant le lot 6k, cinq, et cinq lancements par session : les blocs programme n'étaient pas rendus).
- La taille mémoire d'une application (fenêtre d'informations) ne change pas tant qu'elle tourne : le Bureau garde l'ancienne et le dit par une alerte.
- Le fichier d'une application ne contient qu'un chemin de l'hôte : un volume emporté sur une autre machine ne lance rien si la bibliothèque n'y est pas au même endroit.
- Le `Desktop` n'est écrit sur le disque qu'à l'éjection du volume ou à l'arrêt par le menu. Si KALINDA est interrompu autrement, les liasses enregistrées pendant la session sont perdues, mais les applications restent marquées comme enregistrées. Il faut alors les reposer.
- Le Bureau cherche une application en parcourant les catalogues des volumes : le `Desktop` ne note pas encore où elles sont.
