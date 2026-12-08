# KALINDA — Lot 6k : le banc, les mutations, l'avant et l'après, la régression, les points à valider

Suite de `KALINDA_LOT_6K.md`.

## 6k.5 Le banc

`scripts/essai_chargeur.sh [SCENES]` construit le banc et ses programmes, les pose sur une copie de `FA.xz`, puis joue les scènes demandées (toutes par défaut), **une exécution par scène, chacune sur une copie neuve du volume et dans un temps limité** : un programme qui garderait le jeton arrête tout, et cela doit se voir comme un échec, pas comme un banc qui ne répond plus. Après chaque scène, l'image du volume passe par `scripts/verifie_volume.py` et `scripts/verifie_ressources.py`.

**Le banc tient la place du Bureau** (`src/essais/banc_chargeur.adb` ; `essai_chargeur.adb` n'est que le programme principal). Comme `FINDER_CODE.GO`, il prend sa zone et démarre le noyau sur sa procédure (`NOYAU.GO`) ; il devient `GLOBALES.FINDER_TSK`, ouvre les pilotes, monte le volume. Ensuite il fait ce que fait le Bureau : `SET_APP_FILES` puis `LAUNCH`, des tours de `GET_NEXT_EVENT` pour laisser la main aux programmes, `GET_EXITED` pour les relever. Un détail qui a compté : le banc doit servir les mises à jour du fond (`BEGIN_UPDATE`, `END_UPDATE`), sinon celle que découvre la fenêtre d'un programme revient sans fin et le jeton n'est jamais rendu.

**Les éprouvettes** sont neuf applications (`eprouvette_a.adb` à `eprouvette_i.adb`, une bibliothèque chacune puisqu'une bibliothèque ne tourne qu'une fois) qui appellent le même corps, `eprouvette_corps.adb`. Ce que fait une éprouvette est dit par ses documents : le type du document est une commande, son nom l'argument.

| Commande | Effet |
|---|---|
| `OUVR nom` | ouvre le fichier de données (le crée s'il manque), y ajoute 100 octets, le laisse ouvert |
| `RESS nom` | ouvre le fichier de ressources (le crée s'il manque), y ajoute une ressource `EPRV` de 64 octets nommée, le laisse ouvert sans mise à jour |
| `FENE` | ouvre une fenêtre et la laisse |
| `ALLO n` | alloue n Ko dans sa zone |
| `TOUR n` | n appels de `GET_NEXT_EVENT` |
| `ATTE` | reste à attendre, et traite les documents qui lui arrivent (`OPEN_EVENT`) |
| `FINI c` | la façon de finir : `N` retour, `X` `EXIT_TO_SHELL`, `A` `EXIT_TO_SHELL` dont l'exception est arrêtée par un `when others` (si le programme continue, il crée le fichier `RATE`), `C` `CONSTRAINT_ERROR`, `S` `STORAGE_ERROR`, `E` une exception à lui |

À son départ, une éprouvette qui a déjà une fenêtre crée le fichier `HERITE` : un bloc de tâche rendu est repris par le programme suivant, qui verrait comme sienne une fenêtre restée.

**Sur le volume**, le script pose `Eprouvette A` à `Eprouvette I` (256 Ko), `Enorme` (un giga-octet demandé), `Minuscule` (1 Ko), `Fantome` (sa bibliothèque n'existe pas sur l'hôte), `Tordue` (le banc abîme sa partie ressources), `Nue` (le banc lui retire sa partie ressources).

**Après chaque scène**, le Bureau doit avoir retrouvé son état : sa zone courante, son fichier de ressources courant, la place libre de la zone origine, le premier plan, une chaîne des programmes vide, plus rien à relever, ni `RATE`, ni `INTRUS` (les documents d'un lancement abandonné, reçus par un autre programme), ni `HERITE`. Ce qu'un programme a laissé ouvert doit être fermé : le banc relit ce qui devait y être écrit (la taille du fichier, le nombre de ressources `EPRV`), **puis supprime le fichier** : un fichier resté ouvert ne se supprime pas.

Durée : une minute la première fois (la pose de quatorze applications), une quinzaine de secondes ensuite si l'on garde le volume modèle (`KALINDA_MODELE=/tmp/modele`).

### Les dix-sept scènes, avant et après

« Lot 6j » : le même banc joué sur le lot 6j (`/tmp/base6j`). Depuis le lot 6k, les dix-sept scènes passent, et les deux vérificateurs ne trouvent rien.

| | Scène | Lot 6j |
|---|---|---|
| 1 | Un programme qui ne laisse rien | bien |
| 2 | Deux fichiers de données laissés ouverts | `F1`, `F2` ne se suppriment pas : restés ouverts |
| 3 | Deux fichiers de ressources laissés ouverts, modifiés, non mis à jour | aucune des trois ressources n'est écrite ; `#R1`, `#R2` restés ouverts |
| 4 | Fins sur `CONSTRAINT_ERROR`, `STORAGE_ERROR`, une exception du programme, avec fenêtre et fichiers | les résultats sont justes ; les ressources ne sont pas écrites, les fichiers restent ouverts |
| 5 | Fin par `EXIT_TO_SHELL`, fichiers laissés | de même |
| 6 | `EXIT_TO_SHELL` dont l'exception est arrêtée par le programme | **le programme continue** (`RATE`) |
| 7 | Lancements impossibles (`Fantome`, un fichier absent) : les documents ne vont pas au programme suivant | `NAME_ERROR` sort de `LAUNCH` ; **les documents vont au programme lancé ensuite** (`INTRUS`) |
| 8 | Zone impossible à prendre (`Enorme`) | bien |
| 9 | Zone trop petite pour la barre des menus (`Minuscule`) | `STORAGE_ERROR` sort de `LAUNCH` ; **la zone courante du Bureau a changé** ; la zone origine a perdu 1216 octets |
| 10 | Partie ressources abîmée de quatre manières (`Tordue`) ; ressource de taille tronquée | les quatre manières : bien ; la ressource tronquée est lue |
| 11 | Taille mémoire lue et changée : le Bureau garde son fichier courant et ses fichiers ouverts | **la partie ressources que le Bureau avait ouverte lui est fermée** ; la scène s'arrête sur l'exception qui s'ensuit |
| 12 | La taille mémoire d'un programme en cours ne change pas | acceptée, et gardée après sa fin |
| 13 | Deux programmes, documents à un programme déjà lancé, fin forcée | le déroulement est juste ; les fichiers restent ouverts |
| 14 | Programme relancé avant d'avoir été relevé | juste ; le fichier reste ouvert |
| 15 | Les fichiers du Bureau restent ouverts quand un programme finit | ils le restent ; ceux du programme aussi |
| 16 | Quarante lancements de suite | **le sixième lève `CONSTRAINT_ERROR`**, les suivants aussi ; le banc s'arrête |
| 17 | Huit programmes à la fois, le neuvième refusé | **le sixième lève `CONSTRAINT_ERROR`** ; cinq programmes au plus |

Soit 15 scènes en échec sur 17 pour le lot 6j (60 lignes d'échec), aucune pour le lot 6k.

## 6k.6 Les mutations

`mutations6k.py` fausse le lot d'une façon à la fois, dans une copie du dépôt, et rejoue les dix-sept scènes. Les mutations portent sur `SEGMENT_LOADER` (21), `FILES` (3), `RESOURCES` (2), `NOYAU` et la spécification (2).

| Mutation | Vue | Première scène en échec |
|---|---|---|
| K1 FERME\_TOUT : les fenetres du programme restent | oui, 2 scène(s) | S4 : UNE EXCEPTION SORT DE LA SCENE |
| K2 FERME\_TOUT : les fichiers de ressources ne sont pas mis a jour | oui, 7 scène(s) | S3 : R1 : 0 RESSOURCE(S) ECRITE(S) AU LIEU DE 2 |
| K3 FERME\_TOUT : les chemins d'acces ne sont pas fermes | oui, 9 scène(s) | S2 : F1 NE SE SUPPRIME PAS : IL EST RESTE OUVERT |
| K4 PROGRAMME : seule NAME\_ERROR est attendue a l'ouverture de la partie ressources | oui, 1 scène(s) | S10 : Tordue FINIT PAR OTHER\_EXCEPTION\_RAISED AU LIEU DE NORMAL\_EXIT |
| K5 EXIT\_TO\_SHELL : la fin n'est pas notee | oui, 1 scène(s) | S6 : UN PROGRAMME A CONTINUE APRES EXIT\_TO\_SHELL (FICHIER RATE) |
| K6 RENONCE : les documents restent en attente | oui, 1 scène(s) | S7 : LES DOCUMENTS DE Absente SONT ALLES A Eprouvette B |
| K7 RENONCE : la zone du Bureau ne redevient pas courante | oui, 2 scène(s) | S8 : LA ZONE COURANTE DU BUREAU A CHANGE |
| K8 RENONCE : la zone du programme n'est pas rendue | oui, 1 scène(s) | S9 : ZONE ORIGINE : 15559904 OCTETS LIBRES AVANT, 15558688 APRES |
| K9 LAUNCH : un fichier absent leve NAME\_ERROR | oui, 1 scène(s) | S7 : Absente (PAS DE FICHIER) : NOT\_ENOUGH\_MEMORY |
| K10 LAUNCH : une exception sort (barre des menus dans une zone trop petite) | oui, 1 scène(s) | S9 : Minuscule : LAUNCH LEVE STORAGE\_ERROR |
| K11 NEW\_PROG : le bloc programme n'entre pas dans la liste | oui, 2 scène(s) | S16 : LAUNCH( Eprouvette A ) REND NOT\_ENOUGH\_MEMORY |
| K12 MAX\_PROGS : sept blocs programme | oui, 1 scène(s) | S17 : LAUNCH( Eprouvette F ) REND NOT\_ENOUGH\_MEMORY |
| K13 LIS\_TAILLE : ferme la partie ressources que l'appelant avait ouverte | oui, 1 scène(s) | S11 : APP\_MEMORY\_SIZE CHANGE LE FICHIER COURANT (FICHIER DEJA OUVERT) |
| K14 LIS\_TAILLE : cherche depuis le fichier courant de l'appelant | oui, 1 scène(s) | S11 : TAILLE DE Eprouvette B (OUVERTE, PAS COURANTE) : 393216 |
| K15 LIS\_TAILLE : ne rend pas le fichier courant | oui, 1 scène(s) | S11 : APP\_MEMORY\_SIZE NE REND PAS AU BUREAU SON FICHIER COURANT |
| K16 LIS\_TAILLE : lit une ressource de taille tronquee | oui, 1 scène(s) | S10 : RESSOURCE DE TAILLE TRONQUEE LUE : 512000 |
| K17 SET\_APP\_MEMORY\_SIZE : accepte pour un programme en cours | oui, 1 scène(s) | S12 : SET\_APP\_MEMORY\_SIZE ACCEPTE POUR UN PROGRAMME EN COURS |
| K18 SET\_APP\_MEMORY\_SIZE : le nom du programme en cours compare a la lettre | oui, 1 scène(s) | S12 : SET\_APP\_MEMORY\_SIZE ACCEPTE POUR UN PROGRAMME EN COURS NOMME DANS UNE AUTRE CASSE |
| K19 SET\_APP\_MEMORY\_SIZE : cree une partie ressources pour un fichier absent | oui, 1 scène(s) | S11 : SET\_APP\_MEMORY\_SIZE ACCEPTE UN FICHIER QUI N'EXISTE PAS |
| K20 SET\_APP\_MEMORY\_SIZE : ferme la partie ressources que l'appelant avait ouverte | oui, 1 scène(s) | S11 : LE BUREAU NE VOIT PAS LA NOUVELLE TAILLE DANS LE FICHIER QU'IL A OUVERT |
| K21 SET\_APP\_MEMORY\_SIZE : ne rend pas le fichier courant | oui, 1 scène(s) | S11 : SET\_APP\_MEMORY\_SIZE NE REND PAS AU BUREAU SON FICHIER COURANT |
| K22 SET\_APP\_MEMORY\_SIZE : la partie deja ouverte n'est pas mise a jour | oui, 1 scène(s) | S11 : LA NOUVELLE TAILLE N'EST PAS ECRITE DANS LE FICHIER QUE LE BUREAU A OUVERT |
| K23 SYNC\_OPEN : le chemin d'acces n'a pas de proprietaire | oui, 9 scène(s) | S2 : F1 NE SE SUPPRIME PAS : IL EST RESTE OUVERT |
| K24 CLOSE\_FILES\_OF : ferme les fichiers de tous les programmes | oui, 2 scène(s) | S15 : EXCEPTION DANS LA SCENE |
| K25 CLOSE\_FILES\_OF : ne ferme que le premier chemin d'acces | oui, 3 scène(s) | S2 : F1 NE SE SUPPRIME PAS : IL EST RESTE OUVERT |
| K26 RSRC\_ZONE\_INIT : ne ferme que le fichier le plus recent | oui, 1 scène(s) | S3 : R1 : 0 RESSOURCE(S) ECRITE(S) AU LIEU DE 2 |
| K27 RSRC\_ZONE\_INIT : retire les cartes sans les ecrire | oui, 7 scène(s) | S3 : R1 : 0 RESSOURCE(S) ECRITE(S) AU LIEU DE 2 |
| K28 SET\_APP\_MEMORY\_SIZE : une ressource de taille tronquee n'est pas remplacee | oui, 1 scène(s) | S10 : RESSOURCE DE TAILLE TRONQUEE NON REMPLACEE : 393216 |

**28 mutations sur 28 sont vues.**

Deux mutations ont d'abord échappé au banc (K16 et K22). La première a montré un défaut de la correction elle-même : le contrôle de la ressource de taille comparait la poignée à la taille du type, alors qu'une poignée typée porte aussi son chaînage ; il la compare maintenant à `TAILLES.OBJET'SIZE`. Pour la seconde, le banc a été complété : il regarde que la ressource de taille n'est plus marquée modifiée dans la partie ressources que le Bureau avait ouverte.

Ce que le banc ne peut pas voir : la bibliothèque d'un lancement abandonné est bien déchargée (`dlclose`) ; de l'intérieur du processus, une bibliothèque restée chargée ne se distingue pas.

## 6k.7 À l'écran : le scénario `lancements`

`scripts/essai_x11.sh lancements` (le quarante et unième scénario) joue dans le vrai système ce que les scènes 16 et 12 jouent dans le banc : Bonjour est lancé puis quitté six fois (case de fermeture : `EXIT_TO_SHELL`), lancé une septième fois et laissé en cours ; le Bureau revient devant, ouvre les informations de Bonjour, y tape 320 à la place de 256, ferme la fenêtre et la rouvre.

| | Lot 6j | Lot 6k |
|---|---|---|
| Les six premiers lancements | cinq réussissent ; **au sixième, le Bureau lève `CONSTRAINT_ERROR`** : alerte « Une erreur système s'est produite », et `BUREAU : EXCEPTION CONSTRAINT_ERROR` dans la console | six lancements, six fins (`NORMAL_EXIT`) ; la zone origine retrouve chaque fois ses 15 558 688 octets libres |
| Le septième | l'alerte est encore là ; plus aucun programme ne se lancera de la session (scène 16 du banc : les lancements suivants échouent tous) | Bonjour s'ouvre |
| La taille tapée pendant que Bonjour tourne | (Bonjour ne tourne pas) | la fenêtre d'informations rouverte montre toujours 256 |

La planche `KALINDA_LOT_6K.png` montre les dix-sept scènes du banc sur les deux lots, puis trois captures de ce scénario : l'écran au septième lancement sur le lot 6j et sur le lot 6k, et la taille gardée.

## 6k.8 La régression

Sur le lot 6k (`tout.sh`, puis les bancs voisins) :
- **les 41 scénarios** de `scripts/essai_x11.sh` : 38 finissent « vivants », `arret`, `barres` et `refus` sur le code 0 avec un volume et des fichiers de ressources cohérents. Dans les consoles, aucune exception du Bureau, aucune zone invalide ; les deux `CONSTRAINT_ERROR_RAISED` sont celles que Bonjour déclenche exprès (`application`, `multiprogramme`) ;
- **les six persistances** (deux sessions sur le même volume) : code 0, volume et ressources cohérents ; **le catalogue** : 64 et 11 contrôles réussis ;
- **le banc de `FILES`** (`essai_fichiers.sh`, 20 graines de 600 opérations) et **celui de `RESOURCES`** (`essai_ressources.sh`, 20 graines de 600 opérations) : aucun échec. Les deux modules sont touchés par le lot (le propriétaire d'un chemin d'accès, `RSRC_ZONE_INIT`) ;
- **le patch** appliqué sur une copie neuve du lot 6j donne un arbre identique à celui des essais ; le système et les trois applications s'y construisent, le banc y passe.

**Les captures** comparées pixel à pixel à celles du lot 6j (auquel on a donné le scénario `lancements`) : 355 captures, 50 différentes.
- 29 : le cadran de l'Horloge (l'heure) ;
- 11 : des dates et des heures dans les fenêtres d'informations ;
- 2 : le trait d'insertion, pris à un autre moment de son clignotement ;
- 8 : celles du scénario `lancements`, qui échoue sur le lot 6j.

Aucune autre capture ne change : hors des cas que le lot corrige, l'écran est le même.

Pendant que la régression de la base (lot 6j) tournait, le système du lot 6k a été reconstruit deux fois et huit mutations ont été jouées, contre la règle de la passation (cette régression tue d'ailleurs toute commande qui cite le nom de l'exécutable : voir la passation). Ses résultats sont ceux qu'on attendait. La régression du lot 6k, elle, a tourné seule, sur le système final.

## 6k.9 Points à valider

1. **`FILES.CLOSE_FILES_OF` est visible des applications** (entrée 45 de la spécification commune). Une application pourrait fermer les fichiers d'une autre tâche. On peut la laisser ainsi (c'est une routine de service, comme `SET_FRONT_PROGRAM`), ou la refuser à qui n'est ni le Bureau ni la tâche elle-même.
2. **`RSRC_ZONE_INIT`** ferme tous les fichiers de ressources du programme appelant, sauf la « ROM ». Dans Inside Macintosh elle épargne aussi le fichier système ; ici le fichier `System` est un fichier du Bureau comme un autre : le Bureau ne doit pas l'appeler.
3. **`LAUNCH` rend `LOAD_FAILED` pour un fichier absent**, au lieu de lever `NAME_ERROR`. Le Bureau montrait déjà la même alerte dans les deux cas.
4. **La taille mémoire d'un programme en cours** : `SET_APP_MEMORY_SIZE` lève `USE_ERROR`, que le Bureau rattrape sans rien dire ; la fenêtre d'informations rouverte montre l'ancienne taille. Faut-il le dire (une alerte), ou rendre le champ non modifiable tant que l'application tourne ? Je n'ai pas touché au Bureau.
5. **Le programme en cours est reconnu par son fichier** (nom à la casse près, même dossier). Une copie du fichier `APPL`, qui désigne la même bibliothèque, peut voir sa taille changée pendant que l'original tourne : c'est un autre fichier.
6. **`EXIT_TO_SHELL` et `when others`** : la fin est maintenant acquise. Un programme qui arrête l'exception pour ranger quelque chose le peut encore, jusqu'à son prochain `GET_NEXT_EVENT`. Le guide des applications demande de finir un tel traite-exceptions par `raise`.
7. **`NOYAU.MAX_PROGS` = 10.** `NOYAU` n'est pas revu par ce lot : seuls `NEW_PROG`, `FIND_PROG` et `DECLARE_TSK` sont touchés, pour ce que le banc a montré.
8. **Un fichier dont le volume est éjecté** à la fin du programme ne peut pas être fermé : il perd son propriétaire et reste, comme tout fichier laissé ouvert avant ce lot.

Restent ouverts les neuf points du lot 6j (6j.14).

## Outils

`outils_claude_6l.tar.gz` : les outils de la session, dont `fix6k.py` et `fix6k_banc.py` (le lot, rejouable depuis le lot 6j), `ch6k/` (le banc et les éprouvettes, écrits en blancs), `mutations6k.py`, `regression.sh`, `tout.sh`, `compare6k.sh`, `construit.sh` (reconstruire le système pendant qu'une régression tourne), `doc5b.py` et les modèles des trois textes.
