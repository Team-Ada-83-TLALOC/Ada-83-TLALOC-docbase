# KALINDA — Lot 6l : le banc, les mutations, l'avant et l'après, la régression, les points à valider

Suite de `KALINDA_LOT_6L.md`.

## 6l.5 Le banc

`scripts/essai_polices.sh [NB_GRAINES] [OPERATIONS] [PREMIERE]` (par défaut 10, 400, 1) construit le banc (`src/essais/essai_polices.adb`), passe les polices de la « ROM » au vérificateur, puis joue une exécution par graine, **chacune sur une copie neuve du volume** `FA.xz` ; après chaque graine, l'image du volume passe par `scripts/verifie_volume.py` et `scripts/verifie_ressources.py`. Le banc n'a pas de Bureau : il dessine dans un plan de bits à lui (40 lignes de 96 points), qu'il relit point par point. Les six premières scènes sont les mêmes à chaque graine, la septième est tirée au hasard.

**Le vérificateur** (`scripts/verifie_polices.py SOURCE [POLICE:CODE …]`) lit les trois polices dans `kalinda-resources-impl.adb` (en-tête, image en `O` et `N`, tables) et contrôle : hauteur = ascendante + descendante, table des emplacements croissante et dans l'image, décalages et avances, `WID_MAX`, `F_RECT_WIDTH`, dessin de chaque caractère dans son avance (une colonne de plus pour le crénage), encre hors de tout caractère, genre (`LARGEURFIXE` si toutes les avances sont égales). Avec `POLICE:CODE`, il montre le dessin d'un caractère. Il sort en erreur s'il trouve un défaut.

| | Scène | Ce qui est contrôlé |
|---|---|---|
| 1 | Les noms | `GET_FONT_NAME` de −1 à 9 dans des tampons de 40, 3 caractères et de la longueur exacte ; `GET_F_NUM` des noms, sans la casse, avec blancs de fin, d'un nom inconnu, de la chaîne vide |
| 2 | `REAL_FONT` | familles −1 à 9, tailles −1 à 40, contre les trois polices de la « ROM » |
| 3 | Le choix dans la « ROM » | `FM_SWAP_FONT` des familles −2 à 14 et des tailles −2 à 40, deux tours (le second passe par le cache), contre la règle : l'ID rendu, la police chargée |
| 4 | Le style et les mesures | les 256 styles sur les trois polices : `BOLD`, `ITALIC`, `SHADOW`, `EXTRA`, `WID_MAX`, mesures de la police |
| 5 | L'encre | chaque caractère 0 à 255 des trois polices, tracé seul : son encre tient entre la plume moins un et la plume plus son avance ; `$` et `ü` ne se ressemblent pas |
| 6 | Les polices d'un fichier | deux fichiers de polices, `PA` et `PB`, créés par le banc ; le choix avant et après l'ouverture, les noms d'une famille de fichier (« Essai », famille 7), la purge, `SET_RES_LOAD( FALSE )`, le verrou, le fichier courant changé, une police changée d'ID, détachée, libérée, le fichier fermé (et ses poignées reprises), six polices mal formées |
| 7 | Au hasard | ouvrir, fermer, choisir le fichier courant, purger, libérer, `SET_RES_LOAD`, choisir et tracer, contre un modèle de ce que le programme voit |

`PA` : Geneva 10 et 12, la famille 7 « Essai » en 12, New York 14. `PB` : Geneva 12 (une copie de Chicago), Monaco 10, la famille 8 « Autre » en 9, et six Geneva mal formées : 11 trop courte (64 octets), 13 à la table des emplacements fausse, 14 à l'en-tête absurde (`16#FF#`), 15 au symbole manquant hors de l'image, 16 coupée de deux octets (le dernier couple de la table des avances reste en mémoire, hors du bloc), 17 sans symbole manquant.

### Avant et après

« Lot 6k » : le même banc joué sur le lot 6k, suite comprise (`/tmp/base6k`), graine 1, 400 opérations. Le banc n'affiche que les dix premiers échecs d'une scène et leur compte.

| | Scène | Lot 6k | Premier échec |
|---|---|---|---|
| 1 | Les noms | **37 échecs** | GET\_FONT\_NAME(0) DANS UN TAMPON DE 40 : EXCEPTION |
| 2 | `REAL_FONT` | **442 échecs** | REAL\_FONT(-1,-1) = TRUE |
| 3 | Le choix dans la « ROM » | **1118 échecs** | FM\_SWAP\_FONT(-2,-2) REND L'ID 12 AU LIEU DE 393 |
| 4 | Le style et les mesures | bien |  |
| 5 | L'encre | **439 échecs** | POLICE 0 12, CARACTERE 0 : ENCRE DE 1 A 15, AVANCE 8 |
| 6 | Les polices d'un fichier | **23 échecs** | AVANT L'OUVERTURE : FM\_SWAP\_FONT(7,12) REND L'ID 12 AU LIEU DE 393 |
| 7 | Au hasard | **333 échecs** | OPERATION 2 : FM\_SWAP\_FONT(5,1) REND L'ID 12 AU LIEU DE 393 |
| V | Le vérificateur des polices | **7 défauts** | le dessin du dernier caractère (252) déborde de son avance dans les trois polices ; `F_RECT_WIDTH` ; Monaco proportionnelle |

Soit 6 scènes sur 7 en échec (2392 échecs comptés) et le vérificateur en défaut ; les autres graines donnent les mêmes six premières scènes et un compte voisin pour la septième.

Depuis le lot 6l : **0 échec sur 10 graines de 400 opérations**, et le vérificateur ne trouve rien (il remarque le crénage du `j` de Chicago).

### La scène 18 du banc du chargeur

Le banc du lot 6k (`scripts/essai_chargeur.sh`, qui tient la place du Bureau et lance les éprouvettes) gagne une scène : la police du fichier de ressources d'un programme, vue des autres. L'éprouvette reçoit la commande `POLI P1` : elle crée le fichier de ressources `P1`, y met une Geneva 10 (copie de la Geneva 9 de la « ROM »), la choisit (`FM_SWAP_FONT( 3, 10 )`) et la verrouille ; si elle n'a pas la police de son fichier, elle crée le fichier `POLI_RATE`. Elle reste en cours. Le banc, qui est le Bureau :
- pendant le programme : doit avoir Geneva 9 de la « ROM » pour (3, 10), et `REAL_FONT( 3, 10 )` faux ;
- après la fin du programme (son fichier fermé par le Segment Loader) : encore Geneva 9, et un tracé en Geneva 10 sans exception ;
- après avoir ouvert `P1` lui-même : la Geneva 10 du fichier, `REAL_FONT` vrai ; après l'avoir fermé : Geneva 9.

Sur le lot 6k :
```
  ECHEC PENDANT LE PROGRAMME, LE BUREAU A L'ID-1 POUR GENEVA 10 AU LIEU DE 393 (GENEVA 9 DE LA ROM)
  ECHEC PENDANT LE PROGRAMME, REAL_FONT( 3, 10 ) EST VRAI POUR LE BUREAU
  ECHEC APRES LE PROGRAMME, LE BUREAU A L'ID-2 POUR GENEVA 10
  ECHEC EXCEPTION DANS LA SCENE
```
L'ID −1 : la police rendue au Bureau est une ressource du fichier de l'éprouvette, que `GET_RES_INFO` ne trouve pas dans la chaîne du Bureau ; −2 : `FM_SWAP_FONT` lève une exception (la poignée gardée dans le cache a été détruite à la fermeture du fichier) ; puis le tracé lève à son tour.

Les dix-huit scènes passent sur le lot 6l.

### Les bancs voisins

Joués sur le lot 6l : `essai_ressources.sh` (10 graines de 600 opérations), `essai_texte.sh` (5 graines de 600), `essai_trace.sh` (10 graines de 1000), `essai_chargeur.sh` (les 18 scènes) : **aucun échec**.

Le banc du tracé (`essai_trace`, lot 6f) a son propre modèle du choix de police : il remplaçait une famille absente par Chicago 12. Joué tel quel sur le lot 6l, il échouait sur les cinq graines (première différence : New York 15 tracé en Geneva 9, plume 8 points plus courte qu'attendu) ; son modèle suit maintenant la règle du lot (Geneva de la taille la plus proche, puis Chicago 12 ; une taille négative est 12).

## 6l.6 Les mutations

`mutations6l.py` fausse le lot d'une façon à la fois, dans une copie du dépôt, et rejoue le banc des polices (deux graines de 300 opérations). Les mutations portent sur `FONTS` (21), le compteur de `RESOURCES` (7) et les données de la « ROM » (2).

| Mutation | Vue | Premier échec |
|---|---|---|
| L1 TROUVE : famille absente -> Chicago 12 (plus de Geneva) | oui | S3 : FM\_SWAP\_FONT(-2,-2) REND L'ID 12 AU LIEU DE 393 |
| L2 PROCHE : seulement les tailles plus grandes | oui | S3 : FM\_SWAP\_FONT(-2,-2) REND L'ID 12 AU LIEU DE 393 |
| L3 PRETE : une police purgee n'est pas relue | oui | S6 : PA OUVERT, SET\_RES\_LOAD( FALSE ) : FM\_SWAP\_FONT(3,12) REND L'ID 394 AU LIEU DE 396 |
| L4 VALIDE : toute police chargee est bonne | oui | S6 : PB OUVERT (GENEVA 11 TROP COURTE) : FM\_SWAP\_FONT(3,11) REND L'ID 395 AU LIEU DE 396 |
| L5 VALIDE : la table des emplacements n'est pas controlee | oui | S6 : PB OUVERT (GENEVA 14 ABSURDE) : FM\_SWAP\_FONT(3,14) REND L'ID 399 AU LIEU DE 396 |
| L6 VALIDE : la taille du bloc n'est pas controlee | oui | S6 : PB OUVERT (GENEVA 15 AU SYMBOLE MANQUANT HORS DE L'IMAGE) : FM\_SWAP\_FONT(3,15) REND L'ID 400 AU LIEU DE 396 |
| L7 VALIDE : le symbole manquant peut manquer | oui | S6 : PB OUVERT (GENEVA 15 AU SYMBOLE MANQUANT HORS DE L'IMAGE) : FM\_SWAP\_FONT(3,15) REND L'ID 401 AU LIEU DE 396 |
| L8 CACHE : commun a tous les programmes | oui (chargeur, scène 18) | S18 : PENDANT LE PROGRAMME, LE BUREAU A L'ID-1 POUR GENEVA 10 AU LIEU DE 393 (GENEVA 9 DE LA ROM) |
| L9 CACHE : jamais invalide | oui | S6 : PA OUVERT : FM\_SWAP\_FONT(3,10) REND L'ID 393 AU LIEU DE 394 |
| L10 CHANGEMENT : le compteur ne bouge pas | oui | S6 : PA OUVERT : FM\_SWAP\_FONT(3,10) REND L'ID 393 AU LIEU DE 394 |
| L11 USE\_RES\_FILE : sans CHANGEMENT | oui | S6 : ROM COURANTE : FM\_SWAP\_FONT(3,10) REND L'ID 394 AU LIEU DE 393 |
| L12 OPEN\_RES\_FILE : sans CHANGEMENT | oui | S6 : PA OUVERT : FM\_SWAP\_FONT(3,10) REND L'ID 393 AU LIEU DE 394 |
| L13 FERME\_CARTE : sans CHANGEMENT | oui | S6 : PA FERME : FM\_SWAP\_FONT(3,10) REND L'ID -9999 AU LIEU DE 393 |
| L14 RELEASE\_RESOURCE : sans CHANGEMENT | oui | S6 : GENEVA 10 LIBEREE : FM\_SWAP\_FONT(3,10) REND L'ID -9999 AU LIEU DE 394 |
| L14b DETACH\_RESOURCE : sans CHANGEMENT | oui | S6 : GENEVA 10 DETACHEE : FM\_SWAP\_FONT(3,10) REND L'ID -9999 AU LIEU DE 394 |
| L14c SET\_RES\_INFO : sans CHANGEMENT | oui | S6 : GENEVA 10 DEVENUE 20 : FM\_SWAP\_FONT(3,10) REND L'ID 404 AU LIEU DE 393 |
| L28 SET\_FONT\_LOCK : la poignee n'est pas controlee | **non** |  |
| L15 MEMES : sensible a la casse | oui | S1 : GET\_F\_NUM( "geneva" ) REND-1 AU LIEU DE 3 |
| L16 GET\_F\_NUM : les ressources de taille 0 ignorees | oui | S6 : PA OUVERT : GET\_F\_NUM( "essai" ) =-1 |
| L17 GET\_FONT\_NAME : le nom de la ressource ignore | oui | S6 : PA OUVERT : GET\_FONT\_NAME( 7 ) = "                    " |
| L18 REMPLIT : pas de blancs | oui | S1 : GET\_FONT\_NAME(0) REND "Chicago\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_\_" AU LIEU DE "Chi |
| L19 REAL\_FONT : vrai pour une taille voisine | oui | S2 : REAL\_FONT(0,1) = TRUE |
| L20 SET\_FONT\_LOCK : TRUE ne fait rien | oui | S6 : SET\_FONT\_LOCK( TRUE ) : LA POLICE RESTE PURGEABLE |
| L21 SET\_FONT\_LOCK : FALSE purgeable sans condition | oui | S6 : SET\_FONT\_LOCK( FALSE ) A RENDU PURGEABLE UNE POLICE DONT LA RESSOURCE NE L'EST PAS |
| L22 FM\_SWAP\_FONT : la police du cache rendue sans etre relue | oui | S6 : PA OUVERT, GENEVA 10 PURGEE : FM\_SWAP\_FONT(3,10) OU LE TRACE : EXCEPTION |
| L23 FM\_SWAP\_FONT : la derniere police n'est pas notee | oui | S6 : SET\_FONT\_LOCK( TRUE ) : LA POLICE RESTE PURGEABLE |
| L24 TROUVE : la taille 0 n'est pas celle du systeme | oui | S7 : OPERATION 63 : FM\_SWAP\_FONT(5,0) REND L'ID 393 AU LIEU DE 396 |
| L25 TROUVE : la famille 1 n'est pas Geneva | **non** |  |
| L26 ROM : Monaco proportionnelle | oui | V : DEFAUT toutes les avances valent 6 mais FNT\_TYPE = PROPORTIONNELLE |
| L27 ROM : le symbole manquant de Geneva colle au u trema | oui | V : DEFAUT caractere 253 absent mais 7 colonnes de dessin |

**28 mutations sur 30 sont vues.**

La mutation L8 (le cache commun à tous les programmes) ne peut se voir qu'avec deux programmes : le banc des polices n'en a qu'un. Elle est vue par la scène 18 du banc du chargeur (`essai_chargeur.sh 18`), qui échoue : pendant le programme, le Bureau reçoit la police du fichier de l'éprouvette.

Plusieurs mutations ont d'abord échappé au banc, qui a été complété :
- L6, L7 (la taille du bloc, le symbole manquant) : trois polices mal formées de plus dans `PB` (15, 16, 17). Pour L6, une police tronquée de cent octets restait refusée par les autres contrôles (la fin du bloc libérée était réécrite par `MEMORY`) ; coupée de deux octets, ses tables restent lisibles hors du bloc, et seul le contrôle de taille la refuse ;
- L13, L14 (le compteur oublié à la fermeture, à la libération) : la poignée détruite n'était pas rendue grâce à `PRETE` (une poignée vide est relue, et `LOAD_RESOURCE` d'une poignée qui n'est plus une ressource échoue). Le banc reprend maintenant les poignées libérées (des copies de polices allouées aussitôt) : l'ancienne entrée du cache désigne alors une police qui n'est pas une ressource ;
- L14b, L14c (détachement, changement d'ID) : la scène 6 change l'ID de Geneva 10, puis le rend, puis la détache ;
- L20, L21 (le verrou) : `SET_RES_ATTRS` ne change pas la poignée, seulement le prochain chargement ; le banc rend la poignée purgeable lui-même avant `SET_FONT_LOCK( TRUE )`, et contrôle qu'une police dont la ressource n'est pas purgeable le reste après `SET_FONT_LOCK( FALSE )`.

Restent non vues : **L25** (la famille 1 non convertie en Geneva), qui ne change rien tant qu'aucun fichier n'a de police de famille 1 : sans police à elle, la famille 1 est remplacée par Geneva de la taille la plus proche, ce qui est exactement la conversion (point à valider 2) ; **L28** (la poignée du verrou non contrôlée), une défense contre une poignée reprise entre le choix et le verrou, que le banc ne sait pas provoquer (point à valider 4).

En chemin, le banc a aussi montré deux erreurs du banc lui-même : son générateur au hasard débordait sur 32 bits (`GERME * 16807`, remplacé par la méthode de Schrage) et une variable partagée entre deux contrôles de la scène 6.

## 6l.7 La régression

Sur le lot 6l : les **41 scénarios** à l'écran (`tout.sh`) restent vivants ou finissent sur le code 0 (`arret`, `barres`, `refus`), leurs volumes et fichiers de ressources sont cohérents ; les six persistances et le catalogue (64 puis 11 contrôles) passent. Aucune exception dans les consoles, hors celle que Bonjour déclenche exprès sur la touche E (`application`, `multiprogramme`).

**Les captures** : les 356 captures des 41 scénarios, comparées point à point à celles du lot 6k suite (`/tmp/base6k`, sa propre régression ; `compare6l.sh`). 43 diffèrent, aucune par le texte :
- 29 par le cadran de l'Horloge (`accessoires`, `barres`, `multiprogramme`) ;
- 13 par les fenêtres d'informations (`infos`, `application`, `liasse`, `lancements`) : les dates et heures, et la taille du fichier d'une application, qui contient le chemin de sa bibliothèque sur l'hôte (35 caractères de plus dans le clone que dans `/tmp/base6k`) ;
- 1 par le trait d'insertion (`clignotement`).

Aucun écran du Bureau ne trace de caractère absent de sa police, ni une famille absente : les changements visibles du lot (le symbole manquant seul, Geneva au lieu de Chicago) ne s'y voient pas. La planche `KALINDA_LOT_6L.png` les montre sur les données : une même ligne, avec deux caractères absents, tracée par le modèle de `GLYPHE` dans les trois polices de la « ROM », avant et après.

Les bancs : celui des polices, 10 graines de 400 opérations sans échec ; les voisins comme dit en 6l.5.

## 6l.8 Points à valider

1. **Le symbole manquant est le dernier caractère de la police** (`LAST_CHAR`), comme `DRAW` le voulait déjà. Dans le format `'FONT'` du Macintosh, il est rangé *après* `lastChar`, en `lastChar + 1`. Une police venue d'un Macintosh devra être convertie en conséquence (son `LAST_CHAR` augmenté d'un) ; aucune ne l'est encore.
2. **La famille 1 est toujours Geneva.** Une ressource `'FONT'` d'ID 128 + taille, dans un fichier, n'est jamais prise : c'est la règle du Macintosh (`applFont` désigne la police d'application). Une mutation qui retire la conversion de 1 en 3 n'est pas vue, faute de différence (6l.6).
3. **Le cache est invalidé pour tous les programmes** à chaque changement de ressources de l'un d'eux (`GLOBALES.VERSION_RESSOURCES` est unique). C'est simple et sûr ; le coût est un nouveau choix, quelques `GET_IND_RESOURCE`, au premier tracé qui suit. Comme chaque programme a sa propre chaîne de cartes, un compteur par programme (dans ses globales) éviterait ces choix inutiles, au prix d'une variable de plus à tenir dans `RESOURCES`. Je l'ai laissé unique ; à toi de dire si cela vaut la peine.
4. **`SET_FONT_LOCK`** porte sur la dernière police choisie par la tâche qui l'appelle (le Macintosh dit : la police courante, celle du dernier `FMSwapFont`). Il n'agit pas sur la « ROM », et `FALSE` ne rend purgeable qu'une police dont la ressource a l'attribut `RES_PURGEABLE` et n'est pas marquée modifiée. Le contrôle que la poignée est encore une ressource `'FONT'` (elle a pu être reprise après la fermeture de son fichier) n'est pas vu par le banc : on ne sait pas provoquer cette reprise sur commande (mutation L28).
5. **Les limites de `VALIDE`** : hauteur de 1 à 127, ascendante, descendante, interligne de 0 à 127, `WID_MAX` de 0 à 120, `COL` jusqu'à 8192 colonnes. Elles viennent des champs de `FM_OUTPUT` (octets signés, auxquels s'ajoute le style). Une police plus grande serait ignorée.
6. **New York, Times et Courier** ont un nom et un numéro, mais aucune police dans la « ROM » : un texte dans ces familles est tracé en Geneva de la taille la plus proche (Geneva 9), tant qu'un fichier ne les apporte pas. Faut-il ajouter des polices à la « ROM » (au moins Geneva 12, Monaco 12) ? Ce serait un lot de données, pas de code.
7. **Les écrans du Bureau ne changent pas** (6l.7) : il n'y trace ni caractère absent ni famille absente. Ceux d'une application changent si elle le fait : le rectangle seul au lieu de « ü□ », avec l'avance juste, et Geneva au lieu de Chicago 12 pour une famille qu'elle n'a pas.

Restent ouverts : les points 2 et 5 à 8 du lot 6k (6k.9), les neuf du lot 6j (6j.14).

## Outils

`outils_claude_6m.tar.gz` : les outils de la session, dont `fix6l.py` et `fix6l_banc.py` (le lot, rejouable depuis le lot 6k suite ; `rejoue6l.sh` remet le clone à la base et applique les deux), `fo6l/` (le module et le banc écrits en blancs, `verifie_polices.py`, `essai_polices.sh`), `mutations6l.py`, `regression_base6l.sh`, `compare6l.sh`, `enchaine6l.sh`, `construit.sh`, `doc6l.sh` et les modèles des trois textes.
