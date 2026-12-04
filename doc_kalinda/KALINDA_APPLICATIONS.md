# Écrire une application pour KALINDA, la poser, lui donner des documents

Mode d'emploi pour la cible X11 sous Linux, état du lot 5b.

## Ce qu'est une application

Une application est une **procédure principale Ada 83 sans paramètre**, compilée hors de KALINDA en bibliothèque partagée de l'hôte (`libnom.so`). Sur un volume KALINDA, elle est représentée par un fichier de type `APPL` à deux parties :

- sa **partie données** contient le chemin absolu de la bibliothèque sur l'hôte ;
- sa **partie ressources** (`#Nom`) contient la ressource `'SIZE'` −1, qui donne la taille de sa zone mémoire, et, si on lui en donne, ses icônes (`'ICON'`) et sa liasse (`'BNDL'` 128), qui dit quelle icône montrer pour chaque type de fichier.

Un double-clic sur le fichier la lance (Segment Loader). Elle a alors sa tâche Ada, sa zone, ses globales et son fichier de ressources courant (`#Nom`). Le Bureau ne l'attend pas : il reprend la main dès qu'elle demande un événement, et l'on peut lancer d'autres applications (paragraphe 6). La bibliothèque est chargée à chaque lancement et déchargée à la fin. **Rien ne survit d'un lancement à l'autre** : les variables de ses paquetages repartent de leur valeur initiale.

## 1. Écrire

Le source se place dans `src/appli/nom.adb`, avec ses éventuels paquetages dans le même répertoire. Bonjour (`src/appli/bonjour.adb`) sert de modèle.

- **Unités visibles** : seulement l'interface de KALINDA, `src/api` (`TYPES`, `MEMORY`, `KALINDA` et ses paquetages `DRAW`, `WINDOWS`, `EVENTS`, `FILES`, `RESOURCES`, `DIALOGS`, `SEGMENT_LOADER`…). Les appels passent par les tables du système déjà chargé. Évite `TEXT_IO`, qui écrit sur la console de l'hôte : ce n'est utile que pour une trace de mise au point.
- **Structure** : créer une fenêtre (`NEW_WINDOW`, `SET_PORT( PORT_OF( W ) )`), puis boucler sur `GET_NEXT_EVENT`. Il faut traiter `UPDATE_EVENT` de ses propres fenêtres (`BEGIN_UPDATE`, dessin, `END_UPDATE`) et les clics (`FIND_WINDOW`). `IN_SYS_WIN` désigne une fenêtre d'un autre programme : le système a déjà fait le changement de premier plan, il n'y a rien à faire. Un clic dans la barre des menus (`IN_MENU`) se passe à `MENU_SELECT`, qui traite seul le menu des programmes ; une touche tapée avec Commande (`E.MODIF( ALT )`) se passe à `MENU_KEY`. Après la commande, `HILITE_MENU( 0 )` éteint le titre.
- **Barre des menus** : chaque application a la sienne, montrée quand elle est devant. Au lancement, elle ne contient que le menu des programmes et la plume (positions 1 et 2). L'application y ajoute ses menus : `NEW_MENU( 3, "Fichier" )`, `APPEND_MENU( M, "Quitter/Q" )` (`/Q` : Commande-Q), `INSERT_MENU( M, THE_END )`, puis `DRAW_MENU_BAR`. `MENU_SELECT` et `MENU_KEY` rendent la position du menu dans la barre et le numéro de la ligne. Toute application devrait avoir un Fichier, Quitter.
- **Partager le temps** : `GET_NEXT_EVENT` est le seul moment où les autres programmes et le Bureau tournent. Une application doit donc l'appeler souvent, même quand elle n'a rien à faire : il rend un événement nul (`NULL_EVENT`) après une attente d'un top au plus (1/60 s). Une boucle de calcul longue, ou un `delay`, bloque tout le monde, le Bureau compris. Pour une action périodique, comme l'aiguille de l'Horloge, on la fait sur l'événement nul quand l'heure voulue est passée.
- **`WAIT_NEXT_EVENT( MASK, E, SLEEP )`** fait la même chose, mais ne rend l'événement nul qu'au bout de `SLEEP` (une `DURATION`) : pendant ce temps, les autres programmes ont toute la place. C'est l'appel à préférer. Avec `MOUSE_RGN`, il rend `MOUSE_MOVE` dès que la souris sort de la région. L'Horloge attend ainsi un quart de seconde.
- **Fin** : par retour de la procédure (Fichier, Quitter), ou par `SEGMENT_LOADER.EXIT_TO_SHELL` de n'importe où. `STOP_EVENT` est la **demande de fin** du Bureau (Éteindre) : l'application range ce qu'elle doit et se termine. Une exception non traitée termine aussi l'application, et le Bureau affiche une alerte. Les fenêtres oubliées sont retirées par le Segment Loader.
- **Documents reçus** : au démarrage, appeler `COUNT_APP_FILES( MESSAGE, N )`, puis pour I de 1 à N `GET_APP_FILES( I, DOC )`. Le document s'ouvre avec `FILES.OPEN( F, IN_FILE, ":" & nom, "", DOC.F_FOLDER )`. Une fois traité, appeler `CLR_APP_FILES( I )`. Des documents ouverts pendant que l'application tourne lui arrivent par `OPEN_EVENT` : elle les lit de la même façon.
- **Ouvrir ou imprimer** : `MESSAGE` vaut `APP_OPEN` (double-clic, ou documents lâchés sur l'application) ou `APP_PRINT` (Imprimer du Bureau). Pour `APP_PRINT`, l'application imprime ses documents et se termine sans attendre l'utilisateur, comme sur le Macintosh. Il n'y a pas encore de gestionnaire d'impression : Bonjour montre deux secondes ce qu'il imprimerait.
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
- **Fin.** Quand une application se termine, au premier plan ou derrière, ses fenêtres disparaissent et le programme le plus récemment quitté revient devant. Le Bureau signale ensuite une fin sur exception par une alerte.
- **Éteindre** demande leur fin aux programmes ouverts (`STOP_EVENT`), puis attend. Quand ils ont tous fini, KALINDA s'arrête. Si l'un d'eux tourne encore au bout de cinq secondes, une alerte le nomme : OK impose sa fin (à son prochain `GET_NEXT_EVENT`, comme un `EXIT_TO_SHELL`), Annuler renonce à éteindre. Bonjour ignore exprès la demande, pour montrer ce cas.
- **Barre des menus.** Chacun a la sienne : l'écran montre celle du programme au premier plan.

## 7. Copier, ranger, renommer dans KALINDA

Les opérations du Bureau traitent les deux parties d'un fichier, la partie données et la partie ressources `#Nom` :
- copier (tirer vers un autre volume, Dupliquer) ;
- ranger dans un dossier, jeter à la Corbeille, poser sur le bureau ;
- renommer ;
- vider la Corbeille.

Le type, le créateur et la taille mémoire suivent. Une copie d'application désigne **la même bibliothèque** de l'hôte. Une copie de document s'ouvre avec la même application.

## Limites actuelles

- Huit programmes au plus en même temps, dans la limite de la mémoire.
- Le fichier d'une application ne contient qu'un chemin de l'hôte : un volume emporté sur une autre machine ne lance rien si la bibliothèque n'y est pas au même endroit.
- Le `Desktop` n'est écrit sur le disque qu'à l'éjection du volume ou à l'arrêt par le menu. Si KALINDA est interrompu autrement, les liasses enregistrées pendant la session sont perdues, mais les applications restent marquées comme enregistrées. Il faut alors les reposer.
- Le Bureau cherche une application en parcourant les catalogues des volumes : le `Desktop` ne note pas encore où elles sont.
