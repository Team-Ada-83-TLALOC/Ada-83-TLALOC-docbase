# KALINDA — Lot 6h, le banc : le vérificateur de volume, `essai_fichiers`, la régression, les points à valider

Suite de `KALINDA_LOT_6H.md` (6h.1 à 6h.9) et des quatre documents de blocs.

## 6h.10 Le vérificateur de volume

`scripts/verifie_volume.py IMAGE [-v] [-l] [-c]` lit l'image d'un volume (le fichier Linux d'une disquette) **sans passer par `FILES`**, et contrôle sa cohérence. C'est le contrôle des structures que le banc de `MEMORY` faisait de l'intérieur ; ici il se fait du dehors, sur ce qui est vraiment écrit.

Il vérifie :
- l'enregistrement de volume (bloc 3) et la carte des blocs d'allocation (bloc 4) ;
- les deux B-arbres : le genre et le remplissage de chaque nœud, les clés strictement croissantes, la clé de chaque tige (au plus la première clé de son fils, au-dessus du fils précédent), les feuilles toutes à la même profondeur, leur chaînage avant et arrière, les nœuds libres, le compte des nœuds ;
- le catalogue : pour chaque enregistrement bureau, le lien remontant d'un dossier ou l'enregistrement fichier d'un fichier ; les valences ; les nombres de dossiers et de fichiers du volume ; les identificateurs (uniques, sous le prochain libre) ; les noms ;
- les extensions : chaque partie de fichier a autant de blocs que sa fin physique ; sa fin logique ne la dépasse pas ; les triplets de l'arbre des extensions se suivent sans trou, aucun n'est vide ni sans fichier ; aucun bloc n'est donné deux fois ;
- la carte : exactement les blocs des fichiers et des deux arbres, ni bloc perdu (marqué occupé, à personne) ni bloc tenu par un fichier et marqué libre ; le compte des blocs libres.

`-v` décrit les arbres, `-l` liste le catalogue. Deux noms d'un dossier égaux à la casse près sont une remarque, et une erreur avec `-c` (le banc). Le code de sortie est 0 pour un volume cohérent.

La disposition des enregistrements y est écrite en dur : c'est celle que GNAT 13 donne aux types de `kalinda-files-impl.adb` sur x86_64 (`gcc -c -gnatR2`). Elle est à revoir si ces types changent (voir 6h.13, le format du volume).

**Sur `FA.xz`**, le volume vierge du dépôt, il trouve le défaut de la Corbeille (6h.9) :

```
DEFAUT    1:CORBEILLE : valence 1 pour 0 element(s)
```

Un volume ancien monté une fois par le système du lot 6h n'a plus ce défaut.

## 6h.11 Le banc `essai_fichiers`

Sur la méthode des lots 6a à 6g : `FILES` seul, hors du Bureau, au hasard, contre un modèle écrit à part. `scripts/essai_fichiers.sh [GRAINES] [OPERATIONS] [PREMIERE] [TRACE]` construit `src/essais/essai_fichiers.adb` avec les sources de la cible X11 et le joue sous Xvfb (écran `:79`), **une exécution par graine**, chacune sur une copie neuve de `FA.xz`. Après chaque graine, l'image du volume passe par `verifie_volume.py -c`. Une graine échoue si le banc compte un écart, s'il ne rend pas son bilan, ou si le volume n'est pas cohérent.

**Les opérations** (18 sortes) :
- `CREATE` de fichiers et de dossiers ; `CAT_DELETE` ; `RENAME` (noms pris, vides, trop longs, avec le séparateur, le même nom dans une autre casse, avec ou sans « # ») ; `CAT_MOVE` (dans le même dossier, dans sa descendance, vers un nom pris, la Corbeille) ;
- `OPEN` dans les trois modes, jusqu'à huit chemins d'accès, souvent plusieurs sur le même fichier ; `CLOSE` ; `DELETE` d'un fichier ouvert ;
- écritures et lectures de 1 à 6 000 octets à la marque ; `SET_INDEX` (0, la fin, au-delà) ; `SET_SIZE` (plus long, plus court, 0) ; `ALLOCATE` ;
- `GET_F_INFO` et `SET_F_INFO`, avec une valence et un identificateur faussés exprès ; `GET_CAT_INFO`, `ACCESS_FOLDER`, `SET_CAT_INFO` ;
- `FLUSH_FILE`, `FLUSH_VOL` ; tout fermer, `UNMOUNT`, `MOUNT` ;
- ce qui doit être refusé : les opérations sur un fichier jamais ouvert, sur la copie d'un fichier fermé, `CREATE( "" )`, `CREATE` et `CAT_MOVE` vers un dossier détruit.

**Le prologue.** Chaque graine ouvre et ferme d'abord 300 fois « #Desktop » : plus que le volume n'a de blocs de contrôle.

**Les noms** sont tirés d'un petit jeu fait pour se heurter (« a », « A », « Lettre », « LETTRE », « lettre », « été », « ÉTÉ »…), ou fabriqués, jusqu'à 30 caractères quelconques. Un élément est désigné de plusieurs façons : « :NOM » depuis son dossier, un chemin depuis la racine, un chemin complet « VOLUME:… », « ::NOM » depuis un sous-dossier voisin, et le nom ou le chemin dans une autre casse.

**Le volume plein.** Une graine sur cinq remplit d'abord le volume d'un lest qui ne laisse que 4 à 160 blocs libres ; une sur dix crée avant lui 56 dossiers, pour que l'arbre du catalogue ait à grandir sur un volume plein. Un appel refusé faute de place ne doit rien changer, ni prendre un bloc.

**L'arrêt.** Deux graines sur trois finissent par tout fermer et démonter. La troisième finit sur un `FLUSH_VOL`, fichiers ouverts et volume monté, comme une coupure : l'image doit être cohérente quand même.

**Le modèle** : un arbre d'éléments ; pour un fichier sa longueur et son contenu octet par octet (un octet jamais écrit est indéfini) ; pour un chemin d'accès son fichier, son mode et sa marque. Il prévoit l'issue de chaque appel : réussite, `NAME_ERROR`, `USE_ERROR`, `MODE_ERROR`, `END_ERROR` ou `STATUS_ERROR`. Les règles sont celles de 6h.1 à 6h.9, écrites une seconde fois.

**Le contrôle.** Après chaque opération : chaque chemin d'accès est ouvert, dans son mode, à sa longueur et à sa marque. Après un `SET_SIZE` plus court, une fois sur deux : la fin physique au catalogue et le nombre de blocs rendus au volume. De temps en temps, après chaque remontage et à la fin, tout le volume : chaque dossier énuméré par indice (ordre croissant, ni absent ni en trop, noms exacts, valence), chaque fichier relu en entier par un chemin à part, les longueurs du catalogue (fichiers ouverts compris, après `FLUSH_VOL`), les nombres de fichiers et de dossiers.

**Les résultats.**

| | Lot 6h |
|---|---|
| Graines | 120 : 80 de 800 opérations (graines 1 à 80), 40 de 2 500 (graines 101 à 140) ; aucun échec |
| Opérations | 164 000, plus 36 000 ouvertures et fermetures de prologue |
| Appels refusés comme prévu | 46 113, dont 3 576 faute de place sur le volume |
| Octets écrits, octets relus | 9,6 millions écrits, 96,5 millions relus et comparés au modèle |
| Volumes vérifiés | 120 sur 120 cohérents ; catalogue de hauteur 3 (89 volumes) ou 4 (31) |

Les volumes laissés par le banc ont un catalogue de hauteur 3 ou 4, de 50 à 120 nœuds, dont le fichier a souvent plus de trois extensions ; l'arbre des extensions porte de 0 à 8 triplets.

**Le banc sur le lot 6g** échoue dès le début de chaque graine, et le vérificateur sur chaque volume (la Corbeille) :

```
GRAINE 1 OPERATION 0 : 300 OUVERTURES ET FERMETURES DE :#Desktop
  CONSTRAINT_ERROR
DEFAUT    1:CORBEILLE : valence 1 pour 0 element(s)
BILAN 20 ECHEC(S) SUR 20 GRAINE(S) DE 800 OPERATIONS
```

Le prologue s'arrête à la 251e ouverture : les blocs de contrôle ne sont pas rendus. Sans le prologue (essai fait avant de l'ajouter), les vingt graines échouaient entre la première et la quatrième opération :

```
GRAINE 17 OPERATION 2 : OPEN IN_FILE [DISQUE_1:#Desktop] ATTENDU BIEN
  CHEMIN 1 : INDEX LEVE CONSTRAINT_ERROR (MARQUE ATTENDUE 0)
GRAINE 18 OPERATION 1 : OPEN IN_FILE [:#dESKToP] ATTENDU BIEN
  ISSUE NOM_E, ATTENDUE BIEN
GRAINE 16 OPERATION 1 : GET_CAT_INFO [:CORBEILLE] ATTENDU BIEN
  GET_CAT_INFO : VALENCE 1, ATTENDUE 0
```

**Deux défauts trouvés par le banc en cours de lot**, que la lecture n'avait pas montrés :
- **le montage** (6h.5) : sur 60 graines de 800 opérations, 6 échouaient à un remontage, par `CONSTRAINT_ERROR`. Le catalogue avait grandi au-delà de trois extensions, et `MOUNT` l'ouvrait avant l'arbre des extensions. Le défaut est ancien ; il se montrait par un indice hors bornes depuis que la traduction d'un bloc est contrôlée ;
- **le « # » de tête** (6h.8) : `RENAME` d'un fichier « #Desktop » en « b » le faisait paraître vide, et le vérificateur trouvait ses blocs dans les deux parties du fichier.

**La sensibilité.** `FILES` corrigé a été faussé d'une façon à la fois (`mutations6h.py`, quarante mutations, dont plusieurs remettent un défaut du lot 6g), et le banc rejoué sur six graines de 600 opérations (dix de 1 200 pour celles qui n'y étaient pas vues) :

| Mutation | Vue | Premier écart |
|---|---|---|
| M1 LIBERE\_FCB : le bloc de controle ne rejoint pas les libres (255 ouvertures par montage) | oui, 6 graines sur 6 | EXCEPTION D'ENTREE-SORTIE INATTENDUE |
| M2 LIBERE\_FCB : le bloc rendu reste "ouvert" | oui, 3 graines sur 6 | ISSUE BIEN, ATTENDUE ETAT\_E (0 BLOCS LIBRES) |
| M3 CACHES.OUTPUT : la page ecrite pas marquee modifiee | oui, 6 graines sur 6 | DOSSIER  : ELEMENT EN TROP (#Desktop) |
| M4 CACHES.GETPAGE : la page lue garde son ancien bloc | oui, 6 graines sur 6 | CONSTRAINT\_ERROR |
| M5 SYNC\_FLUSH : les fichiers ouverts pas reportes au catalogue | oui, 6 graines sur 6 | :CORBEILLE:\~47 : LONGUEUR AU CATALOGUE 0, ATTENDUE 801 |
| M6 SYNC\_FLUSH : la carte pas ecrite | oui, 6 graines sur 6 | :CORBEILLE:a:\~60 : OCTET 2048 RELU 217, ATTENDU 27 |
| M7 SYNC\_FLUSH : les pages pas ecrites | oui, 2 graines sur 6 | DEFAUT    17 dossier(s) annonce(s), 15 au catalogue (racine et Corbeille a part) |
| M8 PARTAGE : les autres chemins d acces ne suivent pas | oui, 6 graines sur 6 | CHEMIN 1 SUR :CORBEILLE:\~47 : LONGUEUR 176, ATTENDUE 749 |
| M9 SYNC\_OPEN : l etat du chemin deja ouvert ignore | oui, 4 graines sur 6 | CHEMIN 2 SUR :CORBEILLE:\~47 : LONGUEUR 0, ATTENDUE 176 |
| M10 SYNC\_CLOSE : le volume pas ecrit a la fermeture d un fichier modifie | oui, 6 graines sur 6 | :CORBEILLE:\~47 : LONGUEUR AU CATALOGUE 0, ATTENDUE 801 |
| M11 SYNC\_ALLOCATE : pas de controle des blocs libres avant d allouer | oui, 1 graines sur 6 | VOLUME PLEIN : L'APPEL REFUSE A PRIS OU RENDU DES BLOCS (2 LIBRES AVANT, 0 APRES) |
| M12 SYNC\_ALLOCATE : le compte des blocs libres pas tenu | oui, 6 graines sur 6 | ALLOCATE REND 4096 OCTET(S), LE VOLUME A PERDU 0 BLOC(S) |
| M13 SYNC\_ALLOCATE : le bloc pas marque dans la carte | oui, 6 graines sur 6 | :CORBEILLE:#Abu82\~\~ : OCTET 0 RELU 229, ATTENDU 73 |
| M14 RACCOURCIT : un bloc de trop garde dans l extension coupee | oui, 6 graines sur 6 | DEFAUT    3 bloc(s) marque(s) occupe(s) sans proprietaire : (51, 52, 112) |
| M15 RACCOURCIT : pas d arrondi au groupe | oui, 6 graines sur 6 | RACCOURCI A 81 : FIN PHYSIQUE 512 (AVANT 2048), ATTENDUE 2048 |
| M16 RACCOURCIT : le triplet entierement rendu reste dans l arbre | oui, 2 graines sur 6 | DEFAUT    28:e37 (donnees) : triplet vide dans l'arbre des extensions |
| M17 RACCOURCIT : la fin physique pas ramenee | oui, 6 graines sur 6 | EXCEPTION D'ENTREE-SORTIE INATTENDUE |
| M18 SYNC\_SET\_SIZE : les marques pas ramenees a la fin | oui, 6 graines sur 6 | CHEMIN 3 SUR :CORBEILLE:a:\~60 : MARQUE 1731, ATTENDUE 0 |
| M19 SYNC\_SET\_SIZE : on ne raccourcit pas (comme avant le lot) | oui, 6 graines sur 6 | RACCOURCI A 958 : FIN PHYSIQUE 6144 (AVANT 6144), ATTENDUE 2048 |
| M20 CHERCHE\_NOM : la casse distinguee (comme avant le lot) | oui, 6 graines sur 6 | EXCEPTION D'ENTREE-SORTIE INATTENDUE |
| M21 MAJUSCULE : sans les lettres accentuees | oui, 6 graines sur 6 | ISSUE NOM\_E, ATTENDUE BIEN (0 BLOCS LIBRES) |
| M22 SYNC\_RENAME : le nom d un autre element accepte | oui, 5 graines sur 6 | ISSUE BIEN, ATTENDUE USAGE\_E (2774 BLOCS LIBRES) |
| M23 SYNC\_RENAME : le fichier ouvert garde son ancien nom | oui, 4 graines sur 6 | EXCEPTION D'ENTREE-SORTIE INATTENDUE |
| M24 SYNC\_RENAME : le "#" de tete pose ou ote | oui, 6 graines sur 6 | ISSUE BIEN, ATTENDUE NOM\_E (2828 BLOCS LIBRES) |
| M25 SYNC\_CAT\_MOVE : le nom pris a la casse pres accepte | oui, 3 graines sur 6 | ISSUE BIEN, ATTENDUE USAGE\_E (2782 BLOCS LIBRES) |
| M26 SYNC\_CAT\_MOVE : la destination detruite acceptee | oui, 4 graines sur 6 | AUTRE EXCEPTION (CELLES DE FILES OU DU B-ARBRE) |
| M27 SYNC\_CREATE : le dossier parent detruit accepte | oui, 3 graines sur 6 | AUTRE EXCEPTION (CELLES DE FILES OU DU B-ARBRE) |
| M28 SYNC\_CREATE : les noeuds pas reserves (volume plein en cours d insertion) | oui, 1 graines sur 6 | EXCEPTION D'ENTREE-SORTIE INATTENDUE |
| M29 SET\_F\_INFO : la valence de l appelant ecrite (comme avant le lot) | oui, 6 graines sur 6 | SET\_F\_INFO A CHANGE LA VALENCE |
| M30 SET\_F\_INFO : l identificateur de l appelant ecrit (comme avant le lot) | oui, 6 graines sur 6 | SET\_F\_INFO A CHANGE L'IDENTIFICATEUR DU FICHIER |
| M31 FILE\_OUTPUT : ecriture par un chemin IN\_FILE acceptee | oui, 6 graines sur 6 | ISSUE BIEN, ATTENDUE MODE\_E (2820 BLOCS LIBRES) |
| M32 SYNC\_DELETE : le fichier ferme avant le refus (un autre chemin l ouvre) | oui, 3 graines sur 6 | EXCEPTION D'ENTREE-SORTIE INATTENDUE |
| M33 RECOMPTE\_CORBEILLE : la valence de la Corbeille pas corrigee | oui, 6 graines sur 6 | DOSSIER :CORBEILLE : VALENCE 3, ATTENDUE 2 |
| M34 BTREES : la table des tiges dimensionnee par STEMELT SIZE (comme avant le lot) | oui, 6 graines sur 6 | PAS DE BILAN (ARRET OU EXCEPTION NON RATTRAPEE) |
| M35 MOUNT : le catalogue ouvert avant l arbre des extensions (comme avant le lot) | oui, 6 graines sur 6 | CONSTRAINT\_ERROR |
| M36 SYNC\_SET\_INDEX : la marque decalee de 1 | oui, 6 graines sur 6 | CHEMIN 2 SUR :CORBEILLE:\~47 : MARQUE 129, ATTENDUE 128 |
| M37 SYNC\_UNMOUNT : le volume pas ecrit au demontage | **non** |  |
| M38 BTRESERVE : un seul noeud par insertion | oui, 1 graines sur 10 | VOLUME PLEIN : L'APPEL REFUSE A PRIS OU RENDU DES BLOCS (1 LIBRES AVANT, 0 APRES) |
| M39 FABLK\_TO\_PABLK : au-dela de la fin physique, un bloc sans valeur (comme avant le lot) | **non** |  |
| M40 SYNC\_ALLOCATE : le triplet vide ajoute a l arbre | **non** |  |

**37 mutations sur 40 sont vues.** Les trois autres :
- **M37** (le démontage n'écrit plus le volume) : dans le banc, chaque opération qui change le volume l'a déjà écrit quand le démontage arrive (fermeture d'un fichier modifié, opérations du catalogue) ; le démontage n'a plus rien à écrire. Le banc ne peut pas la voir.
- **M39** (un bloc demandé au-delà de la fin physique) et **M40** (le triplet vide) sont des gardes : depuis que l'allocation contrôle la place d'avance et que la marque est bornée, le banc n'y arrive plus. Elles restent en place.

M1 (les blocs de contrôle pas rendus) n'était vue par aucune graine, même de 2 500 opérations : le banc remonte le volume trop souvent pour atteindre 255 ouvertures. Le prologue de 300 ouvertures a été ajouté pour elle. M38 (un seul nœud réservé) n'est vue que par une graine à lest, à la 1 193e opération.

## 6h.12 La régression

`tout.sh` complet après la dernière correction : les 40 scénarios (37 « VIVANT », `arret`, `barres` et `refus` sortis par le code 0), les persistances 2 à 7 (deux sessions, code 0), `essai_catalogue.sh` (64 puis 11 contrôles). La seule exception aux consoles est le `CONSTRAINT_ERROR` voulu de Bonjour. Les bancs `essai_memory`, `essai_regions`, `essai_texte` et `essai_trace` passent.

**Les volumes des scénarios.** `essai_x11.sh` passe maintenant le volume d'un scénario sorti proprement par `verifie_volume.py`, et les persistances aussi : les trois scénarios et les six persistances laissent un volume cohérent.

**Les captures** comparées une à une à celles du lot 6g (même régression jouée sur une copie de la base) : 347 captures, 302 identiques. Les 45 autres :
- 34 ne diffèrent que par l'heure de l'Horloge (`multiprogramme`, `barres`, `accessoires`) ou les dates d'une fenêtre d'informations (`infos`, `application`, `liasse`) ;
- 6 fenêtres d'informations d'une application (`application/07`, `liasse/03`, `04`, `07`, `17`, `24`) affichent aussi « 4 Ko » au lieu de « 6 Ko » : la partie ressources de 1 177 octets occupait 4 096 octets sur le lot 6g, un groupe de trop, et 2 048 maintenant (vérifié par `verifie_volume.py -l` sur les deux volumes). Le nombre d'octets diffère de 21 : c'est la longueur du chemin de la bibliothèque sur l'hôte, pas le même dans les deux copies ;
- 5 captures de `fichiers` (15 à 19) : Bonjour affiche « Ma zone : 246 Ko libres » au lieu de 245. Les chaînes d'un fichier ouvert (nom, forme) ne sont plus prises dans la zone de l'application, mais dans celle du système, et rendues à la fermeture.

## 6h.13 Ce qui reste

**Le format du volume dépend du compilateur.** `DSK_VOL_INFO`, `VOL_INFO`, `TREE`, `NODE` et `FINFO` n'ont pas de clause de représentation complète : leur disposition sur le disque est celle que GNAT choisit (alignements, champs tassés du nœud). TLALOC devra donner la même, ou ces types recevoir des clauses. `verifie_volume.py` écrit cette disposition noir sur blanc ; c'est un point de départ.

**Les performances**, sans gravité sur une disquette :
- le cache traduit le bloc à chaque accès, et sort ses pages dans l'ordre d'entrée, pas selon l'usage ;
- `CHERCHE_NOM` parcourt le dossier quand la clé exacte manque (à chaque création) ; l'énumération par indice (`GET_CAT_INFO( …, I )`) repart du début à chaque appel ;
- `GET_BT_NODE` relit tous les nœuds utilisés pour en trouver un libre ;
- une feuille du catalogue porte 5 enregistrements, et un élément en demande 2 ; les fichiers des arbres ne rétrécissent jamais ; les scissions ne sont pas équilibrées.

**Les limites.**
- La copie d'un `FILE_TYPE` fermé est refusée tant que son bloc de contrôle est libre ; s'il a été repris par un autre fichier, elle désigne celui-ci. Il faudrait un numéro de série dans `FILE_TYPE`, mais ce type est dans l'enregistrement de volume écrit sur le disque.
- `UNMOUNT` ne refuse pas un volume qui a des fichiers ouverts (`VOLUMEVERROUILLEPARFICHIERSOUVERTS` n'est jamais levée) : leurs `FILE_TYPE` lèvent ensuite `STATUS_ERROR`.
- `EJECT` d'un volume déjà hors ligne renvoie la commande d'éjection au lecteur, qui porte peut-être un autre disque.
- Un nom de plus de 31 caractères est coupé sans erreur (`TYPES.COPY`) ; la partie ressources « #NOM » d'un nom de 31 caractères est donc coupée.
- Les identificateurs ne sont jamais repris : au-delà de 32 767 créations, `CONSTRAINT_ERROR`.
- Les octets d'un fichier allongé sans écriture sont indéfinis, pas nuls.
- `TRANSLATE`, `GET_F_INFO`, `SET_F_INFO` et `ACCESS_FOLDER` lisent ou écrivent le catalogue sans le verrou du volume. C'est sans effet tant que le système est coopératif.
- `SET_VOL_INFO` écrit tout ce qu'on lui donne, compte des blocs libres compris ; personne ne l'appelle.

**Ce qui n'est pas fait** : `SET_EXTERNAL_DATA`, `GET_EXTERNAL_DATA` et `PRINTTREES` sont vides ; `CONTIGUS` n'est pas exploité ; `WRITECOUNT` et `BACKUP_DATE` ne sont pas tenus ; la date de modification d'un dossier non plus ; la plupart des exceptions de la spécification (`NOPARTITION`, `VOLNOTFOUND`, `DISKFULL`…) ne sont jamais levées, `FILES` levant celles de `IO_EXCEPTIONS`.

**Dans le Bureau** : rien n'a été changé. Un nom tapé qui ne diffère d'un autre que par la casse est maintenant refusé par `FILES` ; le Bureau et Standard File le présentent comme tout nom déjà pris.

## 6h.14 Points à valider

1. **La marque part de 0** : `INDEX` rend un `NATURAL`, `SET_INDEX` en prend un. La spécification change ; les applications sont à reconstruire. Le sens ne change pas : la marque était déjà un nombre d'octets depuis le début, mais le type `POSITIVE` interdisait le début lui-même (`INDEX` d'un fichier qu'on vient d'ouvrir levait `CONSTRAINT_ERROR`).
2. **La casse** : les lettres accentuées Latin-1 sont pliées comme les autres (« été » et « ÉTÉ » sont le même nom), mais un accent distingue (« ete » est un autre nom). L'élément garde le nom écrit à sa création ; `RENAME` vers le même nom dans une autre casse est accepté et change l'écriture.
3. **Plusieurs chemins d'accès sur un fichier** partagent sa longueur et son contenu ; chacun garde sa marque et son mode. `DELETE` par un chemin est refusé (`USE_ERROR`) tant qu'un autre chemin tient le fichier.
4. **`MODE_ERROR`** pour une écriture, `SET_SIZE` ou `ALLOCATE` par un chemin `IN_FILE`. La lecture par un chemin `OUT_FILE` reste acceptée, comme avant.
5. **Le volume hors ligne** : `VOLOFFLINE` pour toute opération sur un volume éjecté, `NAME_ERROR` s'il est démonté ; `GET_VOL_INFO` d'un volume démonté le dit hors ligne au lieu de lever une exception (le Bureau l'appelle ainsi).
6. **`CLOSE` d'un fichier modifié écrit tout le volume** (catalogue, pages, enregistrement de volume, carte), comme `FLUSH_VOL`. C'est plus d'écritures qu'avant, mais l'image du disque est cohérente après chaque fermeture.
7. **`SET_SIZE` plus court rend les blocs** au-delà de la nouvelle fin arrondie au groupe ; `SET_F_INFO` et `SET_CAT_INFO` n'écrivent que ce qui appartient à l'appelant (ni la sorte, ni la valence, ni l'identificateur).
8. **Le « # » de tête** : `RENAME` qui le poserait ou l'ôterait à un fichier lève `NAME_ERROR`. Créer un fichier dont le nom commence par « # » reste permis (c'est ainsi que naissent les parties ressources).
