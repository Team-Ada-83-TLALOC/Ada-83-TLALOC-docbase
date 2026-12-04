# KALINDA — Lot 2d : B-arbre, destruction, croissance des fichiers, cache

Base : lot 2c appliqué. Patch : `KALINDA_LOT_2D.patch`, 8 fichiers (+932 / −339 lignes, dont 316 pour le nouveau programme d'essai).

Les numéros de ligne se rapportent à l'état après le lot 2c. `kalinda-files-impl.adb` a des fins de ligne CRLF, que le patch conserve. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture.

## Objet

Le lot devait réviser le B-arbre : suppression avec fusion, chaînage `PREC` des feuilles, recyclage des nœuds, et corriger `SYNC_DELETE`.

Pour l'éprouver, j'ai écrit un programme d'essai qui travaille directement sur `FILES`, sans Finder. Il crée 150 dossiers, en détruit 130 dans le désordre, les recrée, détruit tout, puis manipule des fichiers fragmentés, le tout sur deux sessions. Dès que le catalogue dépassait ses 22 premiers blocs, il se corrompait. Le B-arbre n'était pas seul en cause : **un fichier arbre ne savait pas grandir au-delà de ses 22 premiers blocs**, et **le cache confondait les blocs de deux fichiers**. Ces deux couches sont donc corrigées dans ce lot. Sans elles, la revue du B-arbre ne pouvait pas être éprouvée.

| Domaine | Avant | Après |
|---|---|---|
| Catalogue au-delà de ses 22 premiers blocs (quelques dizaines de dossiers) | catalogue corrompu, `LEAFNOTFOUND` | 150 dossiers, relus après relance |
| Suppression dans le B-arbre | sans rééquilibrage (lot 2b) | nœuds vides libérés, fusion des nœuds à moins d'à moitié pleins, clés de tiges recalées, racine abaissée |
| Nœuds libérés | jamais réutilisés | recyclés : 130 dossiers recréés sans un bloc de plus |
| Chaînage arrière des feuilles (`PREC`) | faux après une scission | tenu, et réparé au montage |
| Détruire un dossier ou un fichier | lien remontant du parent supprimé, boucle sans fin, blocs jamais rendus | comme `HDelete` : dossier vide, fichier fermé, blocs et triplets d'extensions rendus, valence et compteurs tenus |
| Fichier de plus de trois extensions | triplets mal lus et mal écrits | lus et écrits |
| `GET_CAT_INFO` d'un nom absent | exception interne du B-arbre | `NAME_ERROR` |
| Chemin complet `"Vol:..."` avec un dossier de départ | `NAME_ERROR` | le dossier de départ est ignoré, comme dans Inside Macintosh |

## Diagnostic

### Le B-arbre

1. **Scission d'une tige.** La clé remontée était la clé insérée, et non la première clé du nouveau nœud. Elle était fausse quand la feuille avait été scindée en tête (cas ouvert au lot 2b).
2. **Insertion d'une clé plus petite que toutes.** Elle descendait dans le premier fils sans abaisser la clé de tige, et la clé insérée restait donc introuvable.
3. **Scission d'une feuille.** Le suivant gardait l'ancien nœud pour précédent : le chaînage arrière était faux.
4. **`BTMODIFY`** bouclait sans fin sur une clé plus petite que toutes, comme le faisait `BTFIND` avant le lot 2b.
5. **Ordre des clés d'extensions.** Ce n'était pas un ordre : `K1 <= K2` exigeait chaque composante plus petite ou égale, si bien que deux clés pouvaient n'être comparables dans aucun sens.

### La croissance des fichiers (`SYNC_ALLOCATE`)

6. **Unités.** Le nombre de blocs demandés était `octets / taille du groupe` : une demande de 512 octets réservait 24 blocs, et une de 2 048 octets en réservait 512.
7. **Une extension `(1, …)` passait pour absente**, alors que l'absence se marque par une taille nulle. Le catalogue commence au bloc 1 : à la première croissance, sa première extension était *remplacée*, et ses 22 premiers blocs étaient lus ailleurs.
8. **Le premier bloc d'une nouvelle extension n'était pas marqué occupé.** Il était donc donné de nouveau au fichier suivant, qui écrivait sur les données du premier.
9. **Emplacements libres du triplet ignorés.** Une deuxième extension ouvrait directement un triplet dans l'arbre, au lieu de prendre l'emplacement libre du triplet du FCB.
10. **Les deux fichiers arbres partageaient l'identificateur 1**, si bien que leurs extensions se confondaient. **Le triplet d'un arbre agrandi n'était pas reporté** dans les informations du volume, et il était perdu à la relance.
11. **Lecture au-delà du premier triplet.** Le cumul de départ ignorait la position du triplet trouvé dans l'arbre : c'était faux dès le troisième triplet.

### Le cache des blocs

12. **`OUTPUT` reconnaissait une page au seul numéro de bloc**, sans le fichier. Écrire le bloc 1 de l'arbre des extensions écrasait la page du bloc 1 du catalogue (ou l'inverse), sans l'écrire sur le disque. C'est ce qui faisait « disparaître » des triplets.
13. **`GETPAGE` n'était pas réentrant.** Il peut revenir sur lui-même : traduire un numéro de bloc, ou écrire la page chassée, peut lire l'arbre des extensions. Deux pages pouvaient alors porter le même bloc.
14. **Pages de fichiers fermés.** Une page est repérée par l'index du FCB : le fichier suivant ouvert sur ce FCB lisait les pages du précédent. Les pages étaient en outre réécrites à chaque `FLUSH`, et `MODIFIED` n'était pas initialisé.

### La destruction (`SYNC_DELETE`)

15. **La destruction d'un dossier supprimait le lien remontant du *parent*.** Rien ne vérifiait qu'il était vide, et la valence n'était pas tenue.
16. **La destruction d'un fichier ouvert** reprenait le verrou du volume, ce qui bloquait le système. Elle relisait le FCB après sa libération, et sa boucle sur les extensions ne supprimait rien et ne sortait pas. Les blocs n'étaient jamais rendus.

## Deux choix à valider

- **Le recyclage des nœuds se fait sans changer le format du volume.** Un nœud libéré porte le genre `FREE` ; `GET_BT_NODE` parcourt les blocs utilisés de l'arbre pour en trouver un avant d'agrandir le fichier. HFS tient un bitmap des nœuds dans un nœud d'en-tête, mais KALINDA n'en a pas, et en ajouter un changerait le format des volumes existants. Le parcours ne lit que quelques dizaines de blocs, et seulement lors d'une scission.
- **La fusion se fait toujours avec le voisin de droite, à défaut celui de gauche, et seulement si les deux tiennent dans un nœud.** Il n'y a pas d'emprunt d'éléments au voisin. Chaque entrée de tige portant sa propre clé, fusionner deux tiges revient à les concaténer. Les clés de tiges sont recalées sur la première clé de leur fils le long du chemin de suppression. La recherche « plus grande clé inférieure ou égale » de l'arbre des extensions reste ainsi juste.

---

## 2d.1 B-arbre (`kalinda-files-impl-btrees.adb`)

**`REPARE_PREC`** (nouveau, appelé par `BTOPEN`). Il refait le chaînage arrière des feuilles d'après le chaînage avant, en n'écrivant que les feuilles fausses. La suppression peut ainsi s'appuyer sur `PREC`, même sur un volume écrit avant ce lot.

`src/impl_sys/kalinda-files-impl-btrees.adb`, ligne 11 après le lot 2c. **Ancre :** `procedure NODE_OUTPUT is new CACHES.OUTPUT( NODE );`

Bloc à remplacer :
```ada
  procedure NODE_OUTPUT       is new CACHES.OUTPUT( NODE );
```
Bloc à insérer :
```ada
  procedure NODE_OUTPUT       is new CACHES.OUTPUT( NODE );


          procedure                     REPARE_PREC                   ( T       :TREE )
  is                                                         --| RETABLIR LE CHAINAGE ARRIERE (PREC) DES FEUILLES D'APRES LE
    NN              : NODEPTR := T.BTROOT;                   --| CHAINAGE AVANT (NEXT) : AVANT LE LOT 2D, UNE SCISSION NE
    N               : NODE              := NODE_INPUT( T.FIL, FLOB( T.BTROOT ) );  --| METTAIT PAS A JOUR LE PREC DU SUIVANT. N'ECRIT QUE LES
    PREC  : NODEPTR := NONODE;                               --| FEUILLES A CORRIGER
    COMPTE          : FLOB_SIZ          := 0;                --| GARDE CONTRE UN CHAINAGE QUI BOUCLERAIT
  begin
    while N.KIND = STEM and then N.NUMELT > 0 loop           --| DESCENDRE A LA FEUILLE LA PLUS A GAUCHE
      NN := N.PTR( 1 ).DAT;
      N  := NODE_INPUT( T.FIL, FLOB( NN ) );
    end loop;
    while N.KIND = LEAF loop                                 --| PUIS SUIVRE LES FEUILLES
      if N.PREC /= PREC then
        N.PREC := PREC;
        NODE_OUTPUT( T.FIL, FLOB( NN ), N );
      end if;
      COMPTE := COMPTE + 1;
      exit when N.NEXT = NONODE or COMPTE > T.NBUSEDBLOCS;
      PREC := NN;
      NN   := N.NEXT;
      N    := NODE_INPUT( T.FIL, FLOB( NN ) );
    end loop;

  end     REPARE_PREC;
```

**`BTOPEN`** : identificateur du fichier arbre, puis réparation du chaînage.

`src/impl_sys/kalinda-files-impl-btrees.adb`, ligne 30 après le lot 2c. **Ancre :** `BTOPEN … IFIL => 1,`

Bloc à remplacer :
```ada
          IFIL                => 1,                          --| ID DE FICHIER
```
Bloc à insérer :
```ada
                    IFIL                => ID_FICHIER,       --| ID DU FICHIER ARBRE (3 EXTENSIONS, 4 CATALOGUE)
```

`src/impl_sys/kalinda-files-impl-btrees.adb`, ligne 43 après le lot 2c. **Ancre :** `BTOPEN … VH.OPENFILES := IDX;`

Bloc à remplacer :
```ada
    VH.OPENFILES := IDX;
```
Bloc à insérer :
```ada
    VH.OPENFILES := IDX;
    REPARE_PREC( T );                                        --| CHAINAGE ARRIERE DES FEUILLES FIABLE POUR LA SUPPRESSION
```

**`GET_BT_NODE`** reprend d'abord un nœud libre. Sinon il agrandit le fichier d'un groupe et reporte le triplet dans les informations du volume.

`src/impl_sys/kalinda-files-impl-btrees.adb`, lignes 76–79 après le lot 2c. **Ancre :** `GET_BT_NODE … is`

Bloc à remplacer :
```ada
   is                                                        --| DONNE LE No D'UN NOEUD NEUF, PRIS APRES LA FIN LOGIQUE DU FICHIER ARBRE
    FC              : FCB               renames VCB( F.VOL ).HVOL.all.all.T( F.IDX );

  begin                                                      --| LES NOEUDS LIBERES NE SONT PAS RECYCLES (VOIR DEL_BT_NODE)
```
Bloc à insérer :
```ada
   is                                                        --| DONNE LE No D'UN NOEUD : UN NOEUD LIBERE S'IL Y EN A, SINON
    FC              : FCB               renames VCB( F.VOL ).HVOL.all.all.T( F.IDX );  --| UN NOEUD NEUF PRIS APRES LA FIN LOGIQUE DU FICHIER ARBRE

  begin
    for I in 1 .. TR.NBUSEDBLOCS loop                        --| RECYCLER : LES NOEUDS LIBERES PORTENT LE GENRE FREE.
      declare                                                --| LA RECHERCHE PARCOURT LES BLOCS UTILISES (UN ARBRE
        N : NODE              := NODE_INPUT( F, FLOB( I ) );  --| DE CATALOGUE EN COMPTE QUELQUES DIZAINES) ; NI LISTE
      begin                                                  --| A TENIR NI CHAMP A AJOUTER AU FORMAT DU VOLUME
        if N.KIND = FREE then
          NN := NODENUM( I );
          return;
        end if;
      end;
    end loop;
```

`src/impl_sys/kalinda-files-impl-btrees.adb`, lignes 80–87 après le lot 2c. **Ancre :** `GET_BT_NODE … if TR.NBUSEDBLOCS >= TR.NBBLOCS then`

Bloc à remplacer :
```ada
    if TR.NBUSEDBLOCS >= TR.NBBLOCS then                     --| IL NE RESTE PLUS DE BLOCS LIBRE
      declare
        SIZE        : LONG    := TYPES.DISK_BLOC'SIZE / STORAGE_UNIT;  --| TAILLE D'UN NOUVEAU BLOC
      begin
        SYNC_ALLOCATE( F, POSITIVE( SIZE ) );                --| DEMANDE UN NOUVEAU BLOC
        TR.NBBLOCS:= FLOB_OFS( FC.PEOF / SIZE );             --| CHANGEMENT DU NOMBRE TOTAL DE BLOCS
      end;
    end if;
```
Bloc à insérer :
```ada
    if TR.NBUSEDBLOCS >= TR.NBBLOCS then                     --| IL NE RESTE PLUS DE BLOCS LIBRE
      declare
        BLOC                  : constant LONG     := TYPES.DISK_BLOC'SIZE / STORAGE_UNIT;  --| TAILLE D'UN NOEUD
        DEMANDE     : POSITIVE          := POSITIVE( BLOC );  --| EN SORTIE : OCTETS ALLOUES (UN GROUPE ENTIER)
      begin
        SYNC_ALLOCATE( F, DEMANDE );                         --| DEMANDE UN NOUVEAU BLOC
        TR.NBBLOCS := FLOB_OFS( FC.PEOF / BLOC );            --| CHANGEMENT DU NOMBRE TOTAL DE BLOCS
        TR.XTT     := FC.EXT;                                --| L'EMPLACEMENT DU FICHIER ARBRE EST GARDE AVEC LE VOLUME
      end;                                                   --| (IL N'ETAIT PAS REPORTE : PERDU A LA RELANCE)
    end if;
```

**`LIBERE_NOEUD`** remplace `DEL_BT_NODE`, qui désenchaînait par un `PREC` faux et n'avait plus d'appelant.

`src/impl_sys/kalinda-files-impl-btrees.adb`, lignes 98–139 après le lot 2c. **Ancre :** `procedure DEL_BT_NODE`

Bloc à remplacer :
```ada
          procedure                     DEL_BT_NODE                   ( TR :in out TREE;
                                                                        NN :NODENUM )
  is
    F               : FILE_TYPE         := TR.FIL;
    FC              : FCB               renames VCB( F.VOL ).HVOL.all.all.T( F.IDX );
    N               : NODE              := NODE_INPUT( F, FLOB ( NN ) );  --| AMENER LE BLOC A LIBERER (IL PEUT Y AVOIR DES OPERATIONS A FAIRE AVEC)
  begin
    case N.KIND is
    when STEM =>                                             --| POUR UN NOEUD TIGE, RIEN A FAIRE
      null;
    when LEAF =>                                             --| POUR UN NOEUD FEUILLE, IL FAUT DESENCHAINER LE BLOC DE SES PRECEDENT ET SUIVANT

      if N.PREC /= 0 then
        declare
          NP        : NODE              := NODE_INPUT( F, FLOB ( N.PREC ) );
        begin
          NP.NEXT := N.NEXT;
          NODE_OUTPUT( F, FLOB( N.PREC ), NP );
        end;
      end if;

      if N.NEXT /= 0 then
        declare
          NS        : NODE              := NODE_INPUT( F, FLOB( N.NEXT ) );
        begin
          NS.PREC := N.PREC;
          NODE_OUTPUT ( F, FLOB( N.NEXT ), NS );
        end;
      end if;

    when others =>
      null;--    RAISE INTERNALEXCEPTION;
    end case;

    declare
      FN                      : NODE( FREE );                --| UN NOEUD LIBRE PROPREMENT INITIALISE
    begin
      FN.NEXT := 0;
      NODE_OUTPUT( F, FLOB( NN ), FN );                      --| LE BLOC EST MARQUE LIBRE MAIS N'EST PAS RECYCLE : LES NUMEROS
    end;                                                     --| DE NOEUDS NEUFS SUIVENT NBUSEDBLOCS (VOIR GET_BT_NODE)

  end     DEL_BT_NODE;
```
Bloc à insérer :
```ada
          procedure                     LIBERE_NOEUD                  ( TR      :in out TREE;
                                                                        NN      :NODENUM )
  is                                                         --| MARQUER LE NOEUD LIBRE : GET_BT_NODE LE RECYCLERA ; C'EST
    FN              : NODE( FREE );                          --| A L'APPELANT DE L'AVOIR SORTI DE L'ARBRE ET DU CHAINAGE
  begin                                                      --| (DEL_BT_NODE DESENCHAINAIT PAR LE PREC, QUI N'ETAIT PAS TENU)
    FN.NEXT := NONODE;
    NODE_OUTPUT( TR.FIL, FLOB( NN ), FN );

  end     LIBERE_NOEUD;
```

**`DESCENTE_INSERTION`**, cas d'une tige : la clé de tige est abaissée pour une clé plus petite que toutes, et la clé remontée d'une scission est corrigée.

`src/impl_sys/kalinda-files-impl-btrees.adb`, lignes 159–195 après le lot 2c. **Ancre :** `DESCENTE_INSERTION … when STEM =>`

Bloc à remplacer :
```ada
    when STEM =>                                             --| ON EST DESCENDU DANS UN NOEUD INTERMEDIAIRE
      declare
        INSERTTIGE  : STEMELT;                               --| EVENTUELLE TIGE POUR UN BLOC AJOUTE (SUITE A UNE INSERTION DEBORDANTE CAUSE D'UNE PARTITION)
      begin
        if ELTBEFORE = 0 then ELTBEFORE := 1; end if;        --| CLE INFERIEURE A TOUTES LES TIGES : PREMIER FILS
        DESCENTE_INSERTION( N.PTR( ELTBEFORE ).DAT, TR, FEUIL, INDIC, INSERTTIGE );  --| DESCENDRE DANS LA TIGE DE CE NIVEAU AU NIVEAU INFERIEUR

--|------------ REMONTEE
        if INDIC = INSERT then                               --| A LA REMONTEE ON A UNE INSERTION A FAIRE

          if N.NUMELT < STEMELTCOUNT'LAST                    --| IL RESTE UNE PLACE
          then
            N.PTR( ELTBEFORE+2 .. N.NUMELT+1 ) := N.PTR( ELTBEFORE+1 .. N.NUMELT );  --| RECOPIER LES RECS PLUS LOIN
            N.PTR( ELTBEFORE+1 ) := INSERTTIGE;
            N.NUMELT := N.NUMELT + 1;
            NODE_OUTPUT( TR.FIL, FLOB( NN ), N );
            INDIC := NEANT;                                  --| RIEN A FAIRE AU DESSUS
          else                                               --| PAS DE PLACE POUR INSERER
            declare
              NNEWN           : NODENUM;
              NEWN            : NODE( STEM );                --| NOEUD A PREPARER
              NCOPY           : ELTCOUNT          := N.NUMELT - ELTBEFORE;  --| NOMBRE DE RECS A DEPLACER
            begin
              GET_BT_NODE( TR.FIL, TR, NNEWN );              --| OBTENIR UN No DE BLOC FICHIER
              NEWN.NUMELT   := NCOPY + 1;                    --| NOMBRE D'ELEMENTS DANS LE NOUVEAU NOEUD
              NEWN.PTR( 1 ) := INSERTTIGE;                   --| METTRE LA FEUILLE DANS LE NOUVEAU NOEUD
              NEWN.PTR( 2 .. NCOPY+1 ) := N.PTR( ELTBEFORE+1 .. N.NUMELT );  --| RECOPIER LES RECS POST INSERTION DANS LE NOEUD SUIVANT

              N.NUMELT := N.NUMELT - NCOPY;                  --| NOMBRE D'ELEMENTS DANS L'ANCIEN NOEUD
              NODE_OUTPUT( TR.FIL, FLOB( NN ), N );          --| REECRIRE LE NOEUD TIGE SCINDE
              INSERTUP := ( FEUIL.KEY, NNEWN );              --| TIGE A INSERER EN REMONTANT
              NODE_OUTPUT( TR.FIL, FLOB( NNEWN ), NEWN );    --| ECRIRE LE NOEUD
            end;
          end if;

        end if;
      end;
```
Bloc à insérer :
```ada
    when STEM =>                                             --| ON EST DESCENDU DANS UN NOEUD INTERMEDIAIRE
      declare
        INSERTTIGE  : STEMELT;                               --| EVENTUELLE TIGE POUR UN BLOC AJOUTE (SUITE A UNE INSERTION DEBORDANTE)
        MODIFIE     : BOOLEAN := FALSE;                      --| CLE DE LA PREMIERE TIGE ABAISSEE
      begin
        if ELTBEFORE = 0 then                                --| CLE INFERIEURE A TOUTES LES TIGES : PREMIER FILS, DONT
          ELTBEFORE := 1;                                    --| LA CLE DE TIGE DEVIENT CETTE CLE (SANS QUOI LA CLE
          N.PTR( 1 ).KEY := FEUIL.KEY;                       --| INSEREE RESTAIT INTROUVABLE)
          MODIFIE := TRUE;
        end if;
        DESCENTE_INSERTION( N.PTR( ELTBEFORE ).DAT, TR, FEUIL, INDIC, INSERTTIGE );  --| DESCENDRE DANS LA TIGE DE CE NIVEAU AU NIVEAU INFERIEUR

--|------------ REMONTEE
        if INDIC = INSERT then                               --| A LA REMONTEE ON A UNE INSERTION A FAIRE

          if N.NUMELT < STEMELTCOUNT'LAST                    --| IL RESTE UNE PLACE
          then
            N.PTR( ELTBEFORE+2 .. N.NUMELT+1 ) := N.PTR( ELTBEFORE+1 .. N.NUMELT );  --| RECOPIER LES RECS PLUS LOIN
            N.PTR( ELTBEFORE+1 ) := INSERTTIGE;
            N.NUMELT := N.NUMELT + 1;
            NODE_OUTPUT( TR.FIL, FLOB( NN ), N );
            INDIC := NEANT;                                  --| RIEN A FAIRE AU DESSUS
          else                                               --| PAS DE PLACE POUR INSERER
            declare
              NNEWN           : NODENUM;
              NEWN            : NODE( STEM );                --| NOEUD A PREPARER
              NCOPY           : ELTCOUNT          := N.NUMELT - ELTBEFORE;  --| NOMBRE DE RECS A DEPLACER
            begin
              GET_BT_NODE( TR.FIL, TR, NNEWN );              --| OBTENIR UN No DE BLOC FICHIER
              NEWN.NUMELT   := NCOPY + 1;                    --| NOMBRE D'ELEMENTS DANS LE NOUVEAU NOEUD
              NEWN.PTR( 1 ) := INSERTTIGE;                   --| METTRE LA TIGE REMONTEE EN TETE DU NOUVEAU NOEUD
              NEWN.PTR( 2 .. NCOPY+1 ) := N.PTR( ELTBEFORE+1 .. N.NUMELT );  --| RECOPIER LES RECS POST INSERTION DANS LE NOEUD SUIVANT

              N.NUMELT := N.NUMELT - NCOPY;                  --| NOMBRE D'ELEMENTS DANS L'ANCIEN NOEUD
              NODE_OUTPUT( TR.FIL, FLOB( NN ), N );          --| REECRIRE LE NOEUD TIGE SCINDE
              INSERTUP := ( INSERTTIGE.KEY, NNEWN );         --| CLE DU NOUVEAU NOEUD : SA PREMIERE CLE (C'ETAIT LA CLE
              NODE_OUTPUT( TR.FIL, FLOB( NNEWN ), NEWN );    --| INSEREE, FAUSSE QUAND LA FEUILLE AVAIT ETE SCINDEE EN TETE)
            end;
          end if;

        elsif MODIFIE then                                   --| PREMIERE CLE ABAISSEE, SANS INSERTION A CE NIVEAU
          NODE_OUTPUT( TR.FIL, FLOB( NN ), N );
        end if;
      end;
```

**Scission d'une feuille** : le suivant prend le nouveau nœud pour précédent.

`src/impl_sys/kalinda-files-impl-btrees.adb`, ligne 228 après le lot 2c. **Ancre :** `DESCENTE_INSERTION … NODE_OUTPUT( TR.FIL, FLOB( NNEWN ), NEWN );`

Bloc à remplacer :
```ada
          NODE_OUTPUT( TR.FIL, FLOB( NNEWN ), NEWN );        --| ECRIRE LE NOUVEAU NOEUD
```
Bloc à insérer :
```ada
          NODE_OUTPUT( TR.FIL, FLOB( NNEWN ), NEWN );        --| ECRIRE LE NOUVEAU NOEUD
          if NEWN.NEXT /= NONODE then                        --| LE SUIVANT PREND LE NOUVEAU NOEUD POUR PRECEDENT
            declare                                          --| (IL GARDAIT L'ANCIEN : LE CHAINAGE ARRIERE ETAIT FAUX)
              S     : NODE              := NODE_INPUT( TR.FIL, FLOB( NEWN.NEXT ) );
            begin
              S.PREC := NNEWN;
              NODE_OUTPUT( TR.FIL, FLOB( NEWN.NEXT ), S );
            end;
          end if;
```

**`BTMODIFY`** ne boucle plus sur une clé plus petite que toutes.

`src/impl_sys/kalinda-files-impl-btrees.adb`, lignes 372–382 après le lot 2c. **Ancre :** `BTMODIFY … STEM_DESCENT:`

Bloc à remplacer :
```ada
STEM_DESCENT:
    while N.KIND = STEM loop                                 --| POUR TOUS LES NOEUDS TIGES (FAIRE LA DESCENTE)
SEARCH_INFEQ:
      for NT in reverse 1..N.NUMELT loop                     --| PARCOURIR LES ENREGISTREMENTS TIGES EN DESCENDANT LES CLES
        if N.PTR( NT ).KEY <= KEY then                       --| A LA PREMIERE CLE DE TIGE <= A LA CLE DE RECHERCHE, DESCENDRE
          NN := N.PTR( NT ).DAT;                             --| CONSERVER LE NUMERO DE NOEUD (POUR LA REECRITURE DE FEUILLE)
          N  := NODE_INPUT( T.FIL, FLOB( NN ) );             --| POURSUIVRE LA RECHERCHE DANS CE NOEUD
          exit SEARCH_INFEQ;
        end if;
      end loop SEARCH_INFEQ;
    end loop STEM_DESCENT;
```
Bloc à insérer :
```ada
STEM_DESCENT:
    while N.KIND = STEM loop                                 --| POUR TOUS LES NOEUDS TIGES (FAIRE LA DESCENTE)
      declare
        NT          : ELTCOUNT          := NUMBERBEFOREEQUAL( N, KEY );  --| PREMIERE CLE DE TIGE <= A LA CLE DE RECHERCHE
      begin
        if NT = 0 then                                       --| CLE INFERIEURE A TOUTES : ABSENTE
          raise LEAFNOTFOUND;                                --| (LA DESCENTE BOUCLAIT SANS FIN)
        end if;
        NN := N.PTR( NT ).DAT;                               --| CONSERVER LE NUMERO DE NOEUD (POUR LA REECRITURE DE FEUILLE)
        N  := NODE_INPUT( T.FIL, FLOB( NN ) );               --| POURSUIVRE LA RECHERCHE DANS CE NOEUD
      end;
    end loop STEM_DESCENT;
```

**`BTDELETE`** est remplacé avec ses auxiliaires :

| Auxiliaire | Rôle |
|---|---|
| `PREMIERE_CLE` | première clé d'un nœud non vide |
| `MOITIE` | seuil en dessous duquel un nœud est à fusionner si possible |
| `RETIRE` | retirer une entrée d'une tige |
| `DECHAINE` | sortir une feuille du chaînage |
| `FUSIONNE` | verser le fils de droite dans celui de gauche s'ils tiennent dans un nœud |
| `SUPPRIME_DANS` | descente récursive ; à la remontée, un fils vide est libéré et retiré, un fils à moins d'à moitié plein est fusionné, et la clé du fils est recalée |

`BTDELETE` abaisse ensuite la racine tant qu'elle n'a qu'un fils. Si l'arbre est vidé, la racine redevient une feuille vide.

`src/impl_sys/kalinda-files-impl-btrees.adb`, lignes 425–459 (35 lignes, voir le patch). **Ancre :** `procedure BTDELETE`

Bloc à insérer à la place :
```ada
          function                      PREMIERE_CLE                  ( N       :NODE )
                                                                      return KEY_TYPE
  is                                                         --| PREMIERE CLE D'UN NOEUD NON VIDE
  begin
    if N.KIND = STEM then return N.PTR( 1 ).KEY; else return N.REC( 1 ).KEY; end if;

  end     PREMIERE_CLE;


          function                      MOITIE                        ( N       :NODE )
                                                                      return ELTCOUNT
  is                                                         --| EN DESSOUS, LE NOEUD EST A FUSIONNER SI POSSIBLE
  begin
    if N.KIND = STEM then return ( STEMELTCOUNT'LAST + 1 ) / 2; else return ( LEAFELTCOUNT'LAST + 1 ) / 2; end if;

  end     MOITIE;


          procedure                     RETIRE                        ( N       :in out NODE;
                                                                        I       :ELTCOUNT )
  is                                                         --| RETIRER L'ENTREE I D'UNE TIGE
  begin
    N.PTR( I .. N.NUMELT-1 ) := N.PTR( I+1 .. N.NUMELT );
    N.NUMELT := N.NUMELT - 1;

  end     RETIRE;


          procedure                     DECHAINE                      ( TR      :TREE;
                                                                        F       :NODE )
  is                                                         --| SORTIR LA FEUILLE F DU CHAINAGE DES FEUILLES
  begin
    if F.PREC /= NONODE then
      declare
        P : NODE              := NODE_INPUT( TR.FIL, FLOB( F.PREC ) );
      begin
        P.NEXT := F.NEXT;
        NODE_OUTPUT( TR.FIL, FLOB( F.PREC ), P );
      end;
    end if;
    if F.NEXT /= NONODE then
      declare
        S : NODE              := NODE_INPUT( TR.FIL, FLOB( F.NEXT ) );
      begin
        S.PREC := F.PREC;
        NODE_OUTPUT( TR.FIL, FLOB( F.NEXT ), S );
      end;
    end if;

  end     DECHAINE;


          procedure                     FUSIONNE                      ( TR      :in out TREE;
                                                                        N       :in out NODE;
                                                                        G       :ELTCOUNT )
  is                                                         --| VERSER LE FILS G+1 DE LA TIGE N DANS LE FILS G S'ILS TIENNENT
    NG              : NODENUM := N.PTR( G ).DAT;             --| DANS UN NOEUD ; LE FILS G+1 EST LIBERE ET RETIRE DE N
    ND              : NODENUM := N.PTR( G+1 ).DAT;
    FG              : NODE              := NODE_INPUT( TR.FIL, FLOB( NG ) );
    FD              : NODE              := NODE_INPUT( TR.FIL, FLOB( ND ) );
  begin
    if FG.KIND /= FD.KIND then return; end if;
    if FG.KIND = LEAF then
      if FG.NUMELT + FD.NUMELT > LEAFELTCOUNT'LAST then return; end if;
      FG.REC( FG.NUMELT+1 .. FG.NUMELT+FD.NUMELT ) := FD.REC( 1 .. FD.NUMELT );
      FG.NUMELT := FG.NUMELT + FD.NUMELT;
      FG.NEXT   := FD.NEXT;                                  --| FD QUITTE LE CHAINAGE : SON SUIVANT SUIT DESORMAIS FG
      if FD.NEXT /= NONODE then
        declare
          S         : NODE              := NODE_INPUT( TR.FIL, FLOB( FD.NEXT ) );
        begin
          S.PREC := NG;
          NODE_OUTPUT( TR.FIL, FLOB( FD.NEXT ), S );
        end;
      end if;
    else
      if FG.NUMELT + FD.NUMELT > STEMELTCOUNT'LAST then return; end if;
      FG.PTR( FG.NUMELT+1 .. FG.NUMELT+FD.NUMELT ) := FD.PTR( 1 .. FD.NUMELT );  --| CHAQUE ENTREE PORTE SA CLE : LA CONCATENATION SUFFIT
      FG.NUMELT := FG.NUMELT + FD.NUMELT;
    end if;
    NODE_OUTPUT ( TR.FIL, FLOB( NG ), FG );
    LIBERE_NOEUD( TR, ND );
    RETIRE      ( N, G+1 );
    if FG.NUMELT > 0 then
      N.PTR( G ).KEY := PREMIERE_CLE( FG );
    end if;

  end     FUSIONNE;


          procedure                     SUPPRIME_DANS                 ( NN      :NODENUM;
                                                                        TR      :in out TREE;
                                                                        KEY     :KEY_TYPE;
                                                                        N       :in out NODE )
  is                                                         --| RETIRER KEY DU SOUS-ARBRE DE RACINE NN ; N EST CE NOEUD,
  begin                                                      --| LU PAR L'APPELANT, RENDU MODIFIE ET DEJA ECRIT
    case N.KIND is

    when LEAF =>
      for I in 1 .. N.NUMELT loop
        if N.REC( I ).KEY = KEY then                         --| LA CLE EXACTE
          N.REC( I .. N.NUMELT-1 ) := N.REC( I+1 .. N.NUMELT );  --| TASSER LES SUIVANTES
          N.NUMELT := N.NUMELT - 1;
          NODE_OUTPUT( TR.FIL, FLOB( NN ), N );
          return;
        end if;
      end loop;
      raise LEAFNOTFOUND;                                    --| CLE ABSENTE

    when STEM =>
      declare
        I           : ELTCOUNT          := NUMBERBEFOREEQUAL( N, KEY );  --| LE FILS QUI PEUT CONTENIR LA CLE
        NF                    : NODENUM;
        F           : NODE;
      begin
        if I = 0 then raise LEAFNOTFOUND; end if;            --| CLE INFERIEURE A TOUTES : ABSENTE
        NF := N.PTR( I ).DAT;
        F  := NODE_INPUT( TR.FIL, FLOB( NF ) );
        SUPPRIME_DANS( NF, TR, KEY, F );
        if F.NUMELT = 0 then                                 --| FILS VIDE : LE SORTIR DU CHAINAGE, LE LIBERER ET LE
          if F.KIND = LEAF then DECHAINE( TR, F ); end if;   --| RETIRER DE LA TIGE (QUI PEUT DEVENIR VIDE A SON TOUR)
          LIBERE_NOEUD( TR, NF );
          RETIRE( N, I );
        else
          N.PTR( I ).KEY := PREMIERE_CLE( F );               --| CLE DE TIGE = PREMIERE CLE DU FILS (EXACTE, CE QUE DEMANDE
          if F.NUMELT < MOITIE( F ) and N.NUMELT > 1 then    --| LA RECHERCHE PAR CLE INFERIEURE OU EGALE DES EXTENSIONS)
            if I < N.NUMELT then                             --| FILS A MOINS D'A MOITIE PLEIN : FUSIONNER AVEC LE VOISIN
              FUSIONNE( TR, N, I );                          --| DE DROITE, A DEFAUT CELUI DE GAUCHE
            else
              FUSIONNE( TR, N, I-1 );
            end if;
          end if;
        end if;
        NODE_OUTPUT( TR.FIL, FLOB( NN ), N );
      end;

    when FREE =>
      raise LEAFNOTFOUND;                                    --| NOEUD LIBRE DANS L'ARBRE : ARBRE ABIME

    end case;

  end     SUPPRIME_DANS;


          procedure                     BTDELETE                      ( T       :in out TREE;
                                                                        KEY     :KEY_TYPE )
  is                                                         --| SUPPRESSION AVEC REEQUILIBRAGE : NOEUDS VIDES LIBERES, NOEUDS
    R               : NODE              := NODE_INPUT( T.FIL, FLOB( T.BTROOT ) );  --| A MOINS D'A MOITIE PLEINS FUSIONNES, CLES DE TIGES RECALEES,
  begin                                                      --| PUIS RACINE ABAISSEE TANT QU'ELLE N'A QU'UN FILS
    SUPPRIME_DANS( T.BTROOT, T, KEY, R );
    loop
      exit when R.KIND /= STEM or else R.NUMELT > 1;
      if R.NUMELT = 1 then
        declare
          ANCIENNE  : constant NODENUM  := T.BTROOT;
        begin
          T.BTROOT := R.PTR( 1 ).DAT;                        --| LE FILS UNIQUE DEVIENT LA RACINE
          LIBERE_NOEUD( T, ANCIENNE );
          R := NODE_INPUT( T.FIL, FLOB( T.BTROOT ) );
        end;
      else                                                   --| PLUS AUCUN ELEMENT : LA RACINE REDEVIENT UNE FEUILLE VIDE
        declare
          V         : NODE( LEAF );
        begin
          V.NEXT   := NONODE;
          V.PREC   := NONODE;
          V.NUMELT := 0;
          NODE_OUTPUT( T.FIL, FLOB( T.BTROOT ), V );
        end;
        exit;
      end if;
    end loop;

  end     BTDELETE;
```


## 2d.2 `FILES.IMPL` : identificateurs, ordre des clés, cache, chemin complet

**Spécification du cache** : `OUBLIE` est une procédure nouvelle.

`src/impl_sys/kalinda-files-impl.adb`, ligne 244 après le lot 2c. **Ancre :** `package CACHES … procedure FLUSH`

Bloc à remplacer :
```ada
    procedure FLUSH                     ( CACHE :BLOC_CACHE; FIL :FILE_TYPE := (0,1) );  --| ECRITURE DE TOUTES LES PAGES MODIFIEES
```
Bloc à insérer :
```ada
    procedure FLUSH                     ( CACHE :BLOC_CACHE; FIL :FILE_TYPE := (0,1) );  --| ECRITURE DE TOUTES LES PAGES MODIFIEES
    procedure OUBLIE                    ( CACHE :BLOC_CACHE; FIL :FILE_TYPE );  --| INVALIDATION DES PAGES D'UN FICHIER FERME
```

**Identificateurs des fichiers arbres**, comme dans HFS : 3 pour les extensions, 4 pour le catalogue. Ceux des fichiers créés commencent à 17.

`src/impl_sys/kalinda-files-impl.adb`, ligne 359 après le lot 2c. **Ancre :** `type ELTCOUNT`

Bloc à remplacer :
```ada
  type ELTCOUNT                         is range 0 .. 255;                      for ELTCOUNT'SIZE use 1*STORAGE_UNIT;
```
Bloc à insérer :
```ada
  type ELTCOUNT                         is range 0 .. 255;                      for ELTCOUNT'SIZE use 1*STORAGE_UNIT;

  ID_ARBRE_EXTENSIONS                   : constant FIL_ID   := 3;  --| IDENTIFICATEURS DES DEUX FICHIERS ARBRES, COMME HFS (ILS
  ID_ARBRE_CATALOGUE                    : constant FIL_ID   := 4;  --| PARTAGEAIENT L'ID 1 : LEURS EXTENSIONS SE CONFONDAIENT)
```

`src/impl_sys/kalinda-files-impl.adb`, ligne 412 après le lot 2c. **Ancre :** `generic … EXACTFIND : BOOLEAN;`

Bloc à remplacer :
```ada
    EXACTFIND                 : BOOLEAN;
```
Bloc à insérer :
```ada
    EXACTFIND                 : BOOLEAN;
    ID_FICHIER                : FIL_ID;                      --| IDENTIFICATEUR DU FICHIER QUI PORTE L'ARBRE
```

`src/impl_sys/kalinda-files-impl.adb`, ligne 681 après le lot 2c. **Ancre :** `package XTTREES is new BTREES … EXACTFIND => FALSE`

Bloc à remplacer :
```ada
                                                                                EXACTFIND => FALSE
```
Bloc à insérer :
```ada
                                                                                EXACTFIND => FALSE,
                                                                                ID_FICHIER          => ID_ARBRE_EXTENSIONS
```

`src/impl_sys/kalinda-files-impl.adb`, ligne 687 après le lot 2c. **Ancre :** `package CATTREES is new BTREES … EXACTFIND => TRUE`

Bloc à remplacer :
```ada
                                                                                EXACTFIND => TRUE
```
Bloc à insérer :
```ada
                                                                                EXACTFIND => TRUE,
                                                                                ID_FICHIER          => ID_ARBRE_CATALOGUE
```

**Ordre des clés d'extensions**, lexicographique : partie, fichier, puis bloc de départ.

`src/impl_sys/kalinda-files-impl.adb`, lignes 652–659 après le lot 2c. **Ancre :** `function "<=" ( K1, K2 :XTKEY )`

Bloc à remplacer :
```ada
  if (K1.DATAFORK and not K2.DATAFORK)
  or else K1.IFIL > K2.IFIL
  or else K1.XT0_STARTALBF > K2.XT0_STARTALBF
  then
    return FALSE;
  else
    return TRUE;
  end if;
```
Bloc à insérer :
```ada
  if K1.DATAFORK /= K2.DATAFORK then                         --| ORDRE LEXICOGRAPHIQUE : PARTIE (RESSOURCE AVANT DONNEES),
    return K2.DATAFORK;                                      --| PUIS FICHIER, PUIS BLOC DE DEPART. C'ETAIT L'ORDRE PRODUIT
  elsif K1.IFIL /= K2.IFIL then                              --| (CHAQUE COMPOSANTE <=), QUI N'EST PAS TOTAL : DEUX CLES
    return K1.IFIL < K2.IFIL;                                --| POUVAIENT N'ETRE NI <= NI >= L'UNE A L'AUTRE
  else
    return K1.XT0_STARTALBF <= K2.XT0_STARTALBF;
  end if;
```

**`TRANSLATE`** : un chemin complet ignore le dossier de départ.

`src/impl_sys/kalinda-files-impl.adb`, ligne 1235 après le lot 2c. **Ancre :** `TRANSLATE … when VOLPART =>`

Bloc à remplacer :
```ada
    when VOLPART =>                                          --| SECTION MACHIN: QUI DESIGNE UN VOLUME
```
Bloc à insérer :
```ada
    when VOLPART =>                                          --| SECTION MACHIN: QUI DESIGNE UN VOLUME
      FOLLOW := NO_FOLDER;                                   --| CHEMIN COMPLET : LE DOSSIER DE DEPART EST IGNORE, COMME DANS
                                                             --| INSIDE MACINTOSH (IL FAISAIT REFUSER LE CHEMIN : NAME_ERROR)
```


## 2d.3 Croissance des fichiers (`kalinda-files-impl-sync.adb`)

**`SYNC_ALLOCATE`** est réécrit :
- **unités** : la demande, en octets, est convertie en blocs d'allocation, puis arrondie au groupe (`clump`) du fichier ;
- **prolongement** : la dernière extension est prolongée tant que le bloc qui la suit est libre ;
- **nouvelle extension** : sinon une extension s'ouvre au premier bloc libre, son premier bloc étant marqué occupé. Elle prend l'emplacement suivant du triplet courant, ou à défaut un nouveau triplet dans l'arbre des extensions, dont la clé est le premier bloc qu'il décrit ;
- **arbre des extensions** : il ne peut pas dépasser son propre triplet ;
- **volume plein** : `USE_ERROR` ;
- **sortie** : le nombre de blocs libres du volume est tenu, et `SIZE` rend les octets alloués, comme `Allocate`.

La trace de mise au point `SYNC_ALLOCATE ialb = …` disparaît avec l'ancien corps.

`src/impl_sys/kalinda-files-impl-sync.adb`, lignes 12–169 (158 lignes, voir le patch). **Ancre :** `procedure SYNC_ALLOCATE`

Bloc à insérer à la place :
```ada
                                        -------------
          procedure                     SYNC_ALLOCATE                           ( FILE     :FILE_TYPE;
                                                                                  SIZE     :in out POSITIVE;
                                                                                  CONTIGUS :BOOLEAN := TRUE )
is                                                           --| AJOUTER SIZE OCTETS AU FICHIER, PAR GROUPES DE FC.ALLOC BLOCS
  VO                          : VOLS.OBJET                  renames VCB( FILE.VOL ).HVOL.all.all;  --| D'ALLOCATION ("CLUMPS") ; EN SORTIE SIZE DONNE LES OCTETS
  FC                          : FCB                         renames VO.T( FILE.IDX );  --| ALLOUES (COMME Allocate). LA DERNIERE EXTENSION EST PROLONGEE
  DVI                         : DSK_VOL_INFO                renames VCB( FILE.VOL ).DSK_INFO;  --| TANT QUE LE BLOC SUIVANT EST LIBRE ; SINON UNE EXTENSION EST
  subtype BMAP                is BLOKMAP( 1 .. DVI.INFO.NBOFALB );  --| OUVERTE AU PREMIER BLOC LIBRE, DANS LE TRIPLET COURANT OU UN
  ABM                         : BMAP;                       for ABM use at VO.E.AMAP;  --| NOUVEAU TRIPLET DE L'ARBRE DES EXTENSIONS. CONTIGUS N'EST
  OCTETS_ALB                  : constant LONG               := LONG( DVI.INFO.LOB_IN_ALB ) * LONG( TYPES.DISK_BLOC'LENGTH );  --| PAS EXPLOITE
  REQUIS            : LONG                        := ( LONG( SIZE ) + OCTETS_ALB - 1 ) / OCTETS_ALB;  --| BLOCS D'ALLOCATION DEMANDES (C'ETAIT OCTETS / CLUMP)
  ALLOUES           : LONG                        := 0;
  NB_FALB           : constant FALB_SIZ := FALB_SIZ( FC.PEOF / OCTETS_ALB );  --| BLOCS D'ALLOCATION DEJA AU FICHIER
  TRIPLET           : XTTRIPLE                    := FC.EXT;  --| LE TRIPLET QUI PORTE LA DERNIERE EXTENSION :
  DANS_FCB                    : BOOLEAN           := TRUE;   --| CELUI DU FCB, OU UN TRIPLET DE L'ARBRE DE CLE CLE,
  CLE                         : XTKEY;                       --| A CREER SI NOUVEAU
  NOUVEAU           : BOOLEAN           := FALSE;
  IX                          : IXT                         := IXT'FIRST;  --| DERNIERE EXTENSION NON VIDE DU TRIPLET (OU LA PREMIERE)

  procedure RANGE_TRIPLET is                                 --| REPORTER LE TRIPLET COURANT A SA PLACE
  begin
    if DANS_FCB then
      FC.EXT := TRIPLET;
    elsif NOUVEAU then
      XTTREES.BTADD   ( DVI.XTTREE, CLE, TRIPLET );
      NOUVEAU := FALSE;
    else
      XTTREES.BTMODIFY( DVI.XTTREE, CLE, TRIPLET );
    end if;
  end RANGE_TRIPLET;

begin
  if FILE.VOL = 0 then raise IO_EXCEPTIONS.STATUS_ERROR;
  end if;
  if FC.ALLOC > 1 then                                       --| ARRONDIR AU GROUPE
    REQUIS := ( REQUIS + LONG( FC.ALLOC ) - 1 ) / LONG( FC.ALLOC ) * LONG( FC.ALLOC );
  end if;

  declare                                                    --| OU EST LA FIN DU FICHIER ?
    CUMUL           : FALB_SIZ                    := 0;
  begin
    for I in IXT loop
      CUMUL := CUMUL + TRIPLET( I ).SIZE;
    end loop;
    if CUMUL < NB_FALB then                                  --| AU-DELA DU TRIPLET DU FCB : LE DERNIER TRIPLET DU FICHIER
      DANS_FCB := FALSE;
      XTTREES.BTFIND( DVI.XTTREE, ( FC.DATAFORK, FC.IFIL, FALB'LAST ), CLE, TRIPLET );
      if CLE.DATAFORK /= FC.DATAFORK or CLE.IFIL /= FC.IFIL then
        raise IO_EXCEPTIONS.DEVICE_ERROR;                    --| ARBRE DES EXTENSIONS INCOHERENT
      end if;
    end if;
  end;
  for I in IXT loop
    if TRIPLET( I ).SIZE > 0 then IX := I; end if;
  end loop;

  while ALLOUES < REQUIS loop
    declare
      B             : ALB_OFS           := TRIPLET( IX ).STARTALB + ALB_SIZ( TRIPLET( IX ).SIZE );  --| BLOC QUI SUIT LA DERNIERE EXTENSION
    begin
      if TRIPLET( IX ).SIZE > 0 and then B <= ABM'LAST and then not ABM( B ) then  --| LIBRE : PROLONGER
        ABM( B ) := TRUE;
        TRIPLET( IX ).SIZE := TRIPLET( IX ).SIZE + 1;
      else                                                   --| SINON NOUVELLE EXTENSION AU PREMIER BLOC LIBRE
        B := ABM'FIRST;
        while B <= ABM'LAST and then ABM( B ) loop
          B := B + 1;
        end loop;
        if B > ABM'LAST then
          RANGE_TRIPLET;
          FC.PEOF := FC.PEOF + ALLOUES * OCTETS_ALB;
          raise IO_EXCEPTIONS.USE_ERROR;                     --| VOLUME PLEIN (dskFulErr)
        end if;
        if TRIPLET( IX ).SIZE > 0 then                       --| EMPLACEMENT SUIVANT, LA PREMIERE EXTENSION RESTANT EN PLACE
          if IX < IXT'LAST then                              --| ("STARTALB = 1" PASSAIT POUR UNE ABSENCE : LE CATALOGUE,
            IX := IX + 1;                                    --| QUI COMMENCE AU BLOC 1, PERDAIT SA PREMIERE EXTENSION)
          else                                               --| TRIPLET PLEIN : LE RANGER, EN OUVRIR UN DANS L'ARBRE
            RANGE_TRIPLET;
            if FC.IFIL = ID_ARBRE_EXTENSIONS then            --| L'ARBRE DES EXTENSIONS NE PEUT DEPASSER SON TRIPLET :
              FC.PEOF := FC.PEOF + ALLOUES * OCTETS_ALB;     --| SES BLOCS SUIVANTS SERAIENT DECRITS DANS LUI-MEME
              raise IO_EXCEPTIONS.USE_ERROR;
            end if;
            CLE      := ( FC.DATAFORK, FC.IFIL, FALB( NB_FALB + FALB_SIZ( ALLOUES ) + 1 ) );
            TRIPLET  := ( others=> ( 1, 0 ) );
            IX       := IXT'FIRST;
            DANS_FCB := FALSE;
            NOUVEAU  := TRUE;
          end if;
        end if;
        ABM( B ) := TRUE;                                    --| LE PREMIER BLOC DE L'EXTENSION EST MARQUE OCCUPE
        TRIPLET( IX ) := ( B, 1 );                           --| (IL NE L'ETAIT PAS : DONNE A PLUSIEURS FICHIERS)
      end if;
    end;
    ALLOUES := ALLOUES + 1;
  end loop;

  RANGE_TRIPLET;
  FC.PEOF := FC.PEOF + ALLOUES * OCTETS_ALB;                 --| NOUVELLE FIN PHYSIQUE
  DVI.INFO.NBOFFREEALB := DVI.INFO.NBOFFREEALB - ALB_SIZ( ALLOUES );  --| BLOCS LIBRES DU VOLUME (N'ETAIT PAS TENU)
  SIZE := POSITIVE( ALLOUES * OCTETS_ALB );

end       SYNC_ALLOCATE;
          -------------
```

**`SYNC_CREATE`** compte les dossiers, puisque `SYNC_DELETE` les décompte.

`src/impl_sys/kalinda-files-impl-sync.adb`, ligne 368 après le lot 2c. **Ancre :** `SYNC_CREATE … (fin de l'ajout du lien remontant)`

Bloc à remplacer :
```ada
                              );
```
Bloc à insérer :
```ada
                              );
          VI.NBOFFOLDERS := VI.NBOFFOLDERS + 1;              --| INCREMENTER LE NOMBRE DE DOSSIERS (POUR SYNC_DELETE)
```

**`SYNC_CLOSE`** oublie les pages du fichier fermé, après les avoir écrites.

`src/impl_sys/kalinda-files-impl-sync.adb`, ligne 577 après le lot 2c. **Ancre :** `SYNC_CLOSE … SYNC_FLUSH( FILE );`

Bloc à remplacer :
```ada
    SYNC_FLUSH( FILE );
```
Bloc à insérer :
```ada
    SYNC_FLUSH( FILE );
    CACHES.OUBLIE( VCB( FILE.VOL ).HVOL.all.all.E.CACHE, FILE );  --| SES PAGES NE DOIVENT PAS SERVIR AU PROCHAIN FICHIER DE CE FCB
```

**`GET_CAT_INFO`** : un élément ou un dossier absent rend `NAME_ERROR`.

`src/impl_sys/kalinda-files-impl-sync.adb`, ligne 923 après le lot 2c. **Ancre :** `end SYNC_GET_CAT_INFO;`

Bloc à remplacer :
```ada
end       SYNC_GET_CAT_INFO;
```
Bloc à insérer :
```ada
exception
  when CATTREES.LEAFNOTFOUND =>                              --| ELEMENT OU DOSSIER ABSENT : NAME_ERROR (fnfErr) ;
    raise IO_EXCEPTIONS.NAME_ERROR;                          --| L'EXCEPTION INTERNE DU B-ARBRE SORTAIT DE FILES

end       SYNC_GET_CAT_INFO;
```


## 2d.4 Destruction (`kalinda-files-impl-sync.adb`)

Les deux `SYNC_DELETE` sont remplacés, et deux procédures nouvelles les précèdent.

| Sous-programme | Rôle |
|---|---|
| `LIBERE_EXTENSION` | rend au volume les blocs d'une extension, en comptant les blocs libres |
| `SUPPRIME_FICHIER` | refuse un fichier ouvert (`USE_ERROR`), rend les extensions du triplet de chaque partie, puis celles des triplets de l'arbre, qu'il supprime, et enfin les enregistrements bureau et fichier |
| `SYNC_DELETE` par nom | comme `HDelete` : la racine (1) et la Corbeille (2) sont refusées (`USE_ERROR`), un dossier doit être vide (`USE_ERROR`), un élément absent rend `NAME_ERROR` ; la valence du parent diminue d'un |
| `SYNC_DELETE` d'un fichier ouvert | relève dossier et nom, enlève le `#` d'une partie ressource, ferme par `SYNC_CLOSE`, qui ne reprend pas le verrou, puis détruit par nom |

`src/impl_sys/kalinda-files-impl-sync.adb`, lignes 629–706 (78 lignes, voir le patch). **Ancre :** `procedure SYNC_DELETE (les deux)`

Bloc à insérer à la place :
```ada
                                        ----------------
          procedure                     LIBERE_EXTENSION                        ( VOL :VOLUME;
                                                                                  X   :XTREC )
is                                                           --| RENDRE AU VOLUME LES BLOCS D'ALLOCATION D'UNE EXTENSION
  subtype BMAP                is BLOKMAP( 1 .. VCB( VOL ).DSK_INFO.INFO.NBOFALB );
  ABM                         : BMAP;                       for ABM use at VCB( VOL ).HVOL.all.all.E.AMAP;
begin
  if X.SIZE > 0 then                                         --| EXTENSION NON VIDE ( (1,0) MARQUE L'ABSENCE )
    for B in X.STARTALB .. X.STARTALB + ALB_SIZ( X.SIZE ) - 1 loop
      if B in ABM'RANGE then
        if ABM( B ) then
          ABM( B ) := FALSE;
          VCB( VOL ).DSK_INFO.INFO.NBOFFREEALB := VCB( VOL ).DSK_INFO.INFO.NBOFFREEALB + 1;  --| BLOCS LIBRES DU VOLUME
        end if;
      end if;
    end loop;
  end if;

end       LIBERE_EXTENSION;
          ----------------


                                        ----------------
          procedure                     SUPPRIME_FICHIER                        ( FOLD   :FOLDER;
                                                                                  NAM    :FILNAM;
                                                                                  BUREAU :KTLEAF )
is                                                           --| RETIRER UN FICHIER FERME : SES EXTENSIONS SONT RENDUES AU
  DVI                         : DSK_VOL_INFO                renames VCB( FOLD.VOL ).DSK_INFO;  --| VOLUME, SES TRIPLETS D'EXTENSIONS SUPPRIMES, PUIS SES
  IFIL                        : constant FIL_ID   := BUREAU.DINFO.IFIL;  --| ENREGISTREMENTS BUREAU ET FICHIER
  CLE_FICHIER                 : constant KTKEY    := ( KEY_TYPE=> FILE_REC, IOWNER=> FOLD.ID, IFIL=> IFIL );
  FICHIER           : KTLEAF;
  CLETROUVEE                  : KTKEY;
begin
  declare                                                    --| UN FICHIER OUVERT NE SE DETRUIT PAS (COMME fBsyErr)
    VT                        : VOLS.TABLE_ELEMENTS         renames VCB( FOLD.VOL ).HVOL.all.all.T;
    F                         : OFILE_NUMBER                := VCB( FOLD.VOL ).HVOL.all.all.E.OPENFILES;
  begin
    while F /= 0 loop
      if VT( F ).IFIL = IFIL then
        raise IO_EXCEPTIONS.USE_ERROR;
      end if;
      F := VT( F ).NEXT;
    end loop;
  end;

  CATTREES.BTFIND( DVI.CATTREE, CLE_FICHIER, CLETROUVEE, FICHIER );  --| LES TROIS PREMIERES EXTENSIONS DE CHAQUE PARTIE
  for I in IXT loop
    LIBERE_EXTENSION( FOLD.VOL, FICHIER.DAT_XTT( I ) );
    LIBERE_EXTENSION( FOLD.VOL, FICHIER.RES_XTT( I ) );
  end loop;

  for DONNEES in BOOLEAN loop                                --| LES SUIVANTES, PAR TRIPLETS DANS L'ARBRE DES EXTENSIONS :
    loop                                                     --| LE DERNIER TRIPLET DE LA PARTIE, JUSQU'A EPUISEMENT
      declare
        TROUVEE               : XTKEY;
        XTT                   : XTTRIPLE;
      begin
        XTTREES.BTFIND( DVI.XTTREE, ( DONNEES, IFIL, FALB'LAST ), TROUVEE, XTT );
        exit when TROUVEE.DATAFORK /= DONNEES or TROUVEE.IFIL /= IFIL;
        for I in IXT loop
          LIBERE_EXTENSION( FOLD.VOL, XTT( I ) );
        end loop;
        XTTREES.BTDELETE( DVI.XTTREE, TROUVEE );
      exception
        when XTTREES.LEAFNOTFOUND => exit;                   --| (LA BOUCLE NE SUPPRIMAIT RIEN ET NE SORTAIT PAS)
      end;
    end loop;
  end loop;

  CATTREES.BTDELETE( DVI.CATTREE, ( KEY_TYPE=> DESK_REC, IOWNER=> FOLD.ID, NAM=> NAM ) );
  CATTREES.BTDELETE( DVI.CATTREE, CLE_FICHIER );
  DVI.INFO.NBOFFILES := DVI.INFO.NBOFFILES - 1;              --| DECREMENTER LE NOMBRE DE FICHIERS

end       SUPPRIME_FICHIER;
          ----------------


                                        -----------
          procedure                     SYNC_DELETE                             ( FOLD     :FOLDER;
                                                                                  NAM      :FILNAM;
                                                                                  ELT_TYPE :CAT_ELTTYPE )
is                                                           --| COMME HDelete : UN DOSSIER DOIT ETRE VIDE ET UN FICHIER
  DVI                         : DSK_VOL_INFO                renames VCB( FOLD.VOL ).DSK_INFO;  --| FERME ; LA RACINE ET LA CORBEILLE NE SE DETRUISENT PAS.
  VI                          : VOL_INFO                    renames DVI.INFO;  --| USE_ERROR DANS CES CAS (fBsyErr), NAME_ERROR SI L'ELEMENT
  CLE                         : constant KTKEY    := ( KEY_TYPE=> DESK_REC, IOWNER=> FOLD.ID, NAM=> NAM );  --| N'EXISTE PAS. LE TYPE EST CELUI DU CATALOGUE
  BUREAU            : KTLEAF;
  TROUVEE           : KTKEY;
begin
  begin
    CATTREES.BTFIND( DVI.CATTREE, CLE, TROUVEE, BUREAU );
  exception
    when CATTREES.LEAFNOTFOUND | CATTREES.KEYNOTFOUND => raise IO_EXCEPTIONS.NAME_ERROR;
  end;

  if BUREAU.DINFO.ELTYP = FOLDER_ELT then                    --| DOSSIER
    declare
      IFOL                    : constant FOL_ID   := BUREAU.DINFO.IFOL;
      SUIVANTE                : KTKEY;
      CONTENU                 : KTLEAF;
      VIDE                    : BOOLEAN           := TRUE;
    begin
      if IFOL <= 2 then                                      --| RACINE (1) ET CORBEILLE (2)
        raise IO_EXCEPTIONS.USE_ERROR;
      end if;
      begin                                                  --| PREMIER ENREGISTREMENT BUREAU DU DOSSIER, S'IL Y EN A UN
        CATTREES.BTNEXT( DVI.CATTREE, ( KEY_TYPE=> DESK_REC, IOWNER=> IFOL, NAM=> ( 0, ( others=> ' ' ) ) ),
                         SUIVANTE, CONTENU );
        VIDE := SUIVANTE.KEY_TYPE /= DESK_REC or else SUIVANTE.IOWNER /= IFOL;
      exception
        when CATTREES.LEAFNOTFOUND => null;
      end;
      if not VIDE then                                       --| DOSSIER NON VIDE
        raise IO_EXCEPTIONS.USE_ERROR;
      end if;
      CATTREES.BTDELETE( DVI.CATTREE, CLE );
      CATTREES.BTDELETE( DVI.CATTREE, ( KEY_TYPE=> UP_LNK, IOWNER=> IFOL ) );  --| LE LIEN REMONTANT DU DOSSIER SUPPRIME (C'ETAIT CELUI
      VI.NBOFFOLDERS := VI.NBOFFOLDERS - 1;                  --| DU PARENT, FOLD.ID)
    end;
  else                                                       --| FICHIER
    SUPPRIME_FICHIER( FOLD, NAM, BUREAU );
  end if;

  MAJ_VALENCE( FOLD, -1 );                                   --| UN ELEMENT DE MOINS DANS LE DOSSIER PARENT
  VI.MODIF_DATE := CALENDAR.CLOCK;                           --| MAJ DE LA DATE DE MODIFICATION DU VOLUME
  SYNC_FLUSH( FOLD.VOL );                                    --| MAJ DU VOLUME

end       SYNC_DELETE;
          -----------


                                        -----------
          procedure                     SYNC_DELETE                             ( FILE :in out FILE_TYPE )
is                                                           --| DETRUIRE UN FICHIER OUVERT : LE FERMER PUIS LE DETRUIRE
begin
  if FILE.VOL = 0 then raise IO_EXCEPTIONS.STATUS_ERROR;
  end if;
  declare
    FC                        : FCB                         renames VCB( FILE.VOL ).HVOL.all.all.T( FILE.IDX );
    FOLD            : constant FOLDER   := ( FILE.VOL, FC.IOWNER );  --| RELEVES AVANT LA FERMETURE, QUI REND LE FCB
    NAM                       : FILNAM            := FC.NAM;
  begin
    if NAM.LEN > 0 and then NAM.S( 1 ) = '#' then            --| PARTIE RESSOURCE OUVERTE SOUS "#NOM" : LE FICHIER EST NOM
      NAM.S( 1 .. 30 ) := NAM.S( 2 .. 31 );
      NAM.S( 31 )      := ' ';
      NAM.LEN          := NAM.LEN - 1;
    end if;
    SYNC_CLOSE ( FILE );                                     --| SANS REPRENDRE LE VERROU DU VOLUME (CLOSE LE REPRENAIT :
    SYNC_DELETE( FOLD, NAM, FILE_ELT );                      --| BLOCAGE ; LE FCB ETAIT LU APRES SA LIBERATION)
  end;

end       SYNC_DELETE;
          -----------
```


## 2d.5 Cache des blocs (`kalinda-files-impl-caches.adb`)

**`NEWCACHE`** : les pages commencent non modifiées.

`src/impl_sys/kalinda-files-impl-caches.adb`, ligne 26 après le lot 2c. **Ancre :** `NEWCACHE … CD.PAG( B ).INVALID := TRUE;`

Bloc à remplacer :
```ada
      CD.PAG( B ).INVALID := TRUE;                           --| TOUTES PAGES INVALIDES
```
Bloc à insérer :
```ada
      CD.PAG( B ).INVALID := TRUE;                           --| TOUTES PAGES INVALIDES
      CD.PAG( B ).MODIFIED := FALSE;                         --| ET NON MODIFIEES (INDETERMINE : FLUSH POUVAIT ECRIRE UNE PAGE VIDE)
```

**`FABLK_TO_PABLK`** : le cumul de départ est celui du triplet trouvé dans l'arbre.

`src/impl_sys/kalinda-files-impl-caches.adb`, ligne 130 après le lot 2c. **Ancre :** `FABLK_TO_PABLK … FABLK_TO_PABLK_BYTRIPLE( XTT, …`

Bloc à remplacer :
```ada
      FABLK_TO_PABLK_BYTRIPLE( XTT, TAILLECUMULEE, NFABLK, NDABLK, CONTINUER, SITUE );  --| TROUVER LE DABLOC
```
Bloc à insérer :
```ada
      TAILLECUMULEE := FALB_SIZ( TROUVEE.XT0_STARTALBF ) - 1;  --| LE TRIPLET TROUVE COMMENCE AU BLOC XT0_STARTALBF DU FICHIER
                                                             --| (LE CUMUL ETAIT CELUI DU SEUL PREMIER TRIPLET : FAUX DES LE
                                                             --| TROISIEME TRIPLET)
      FABLK_TO_PABLK_BYTRIPLE( XTT, TAILLECUMULEE, NFABLK, NDABLK, CONTINUER, SITUE );  --| TROUVER LE DABLOC
```

**`CHERCHE`**, une fonction nouvelle, trouve une page *valide* d'après le fichier *et* le bloc. **`GETPAGE`** traduit le numéro de bloc avant de prendre une page. Il reprend une page chargée entre-temps par un appel imbriqué.

`src/impl_sys/kalinda-files-impl-caches.adb`, lignes 209–241 après le lot 2c. **Ancre :** `function GETPAGE`

Bloc à remplacer :
```ada
          function                      GETPAGE                                 ( C   :BLOC_CACHE;
                                                                                  FIL :FILE_TYPE;
                                                                                  B   :FLOB )
                                                                                return CACHE_PAGE
  is
    CD              : CACHE_DESC                  renames C.all.O;
  begin
    for N in CD.PAG'range loop
      if CD.PAG(N).FIL = FIL and then CD.PAG(N).FLB = B then
        return N;
      end if;
    end loop;

          READPAGE:
    declare
      N   : CACHE_PAGE        := GETNEWPAGE (C);
    begin
      CD.PAG(N).FIL     := FIL;
      CD.PAG(N).FLB     := B;
      CD.PAG(N).INVALID := FALSE;

      declare
        function DISK_BLOC_INPUT is new DEVICES.INPUT ( TYPES.DISK_BLOC );
        BLK_NUM     : LOB     := FLOB_TO_LOB ( CD.PAG (N).FIL, CD.PAG (N).FLB );
      begin
        CD.PAG(N).BLK := DISK_BLOC_INPUT ( VCB( CD.VOL ).HVOL.all.all.E.PERIPH, POSITIVE(BLK_NUM) );
      end;

      return CACHE_PAGE(N);

    end READPAGE;

  end     GETPAGE;
```
Bloc à insérer :
```ada
          function                      CHERCHE                                 ( C   :BLOC_CACHE;
                                                                                  FIL :FILE_TYPE;
                                                                                  B   :FLOB )
                                                                                return PAGE_INDEX
  is                                                         --| PAGE VALIDE QUI PORTE LE BLOC B DU FICHIER FIL, 0 SINON
    CD              : CACHE_DESC                  renames C.all.O;
  begin
    for N in CD.PAG'range loop
      if not CD.PAG( N ).INVALID and then CD.PAG( N ).FIL = FIL and then CD.PAG( N ).FLB = B then
        return PAGE_INDEX( N );
      end if;
    end loop;
    return 0;

  end     CHERCHE;




          function                      GETPAGE                                 ( C   :BLOC_CACHE;
                                                                                  FIL :FILE_TYPE;
                                                                                  B   :FLOB )
                                                                                return CACHE_PAGE
  is                                                         --| LA TRADUCTION DU NUMERO DE BLOC ET LE RECYCLAGE D'UNE PAGE
    CD              : CACHE_DESC                  renames C.all.O;  --| (QUI PEUT ECRIRE LA PAGE CHASSEE) PEUVENT LIRE L'ARBRE DES
    P               : PAGE_INDEX                  := CHERCHE( C, FIL, B );  --| EXTENSIONS, DONC REVENIR DANS GETPAGE : LE BLOC DEMANDE
  begin                                                      --| PEUT AVOIR ETE CHARGE ENTRE-TEMPS, IL EST ALORS REPRIS
    if P /= 0 then                                           --| (SINON DEUX PAGES PORTAIENT LE MEME BLOC)
      return CACHE_PAGE( P );
    end if;

          READPAGE:
    declare
      function DISK_BLOC_INPUT is new DEVICES.INPUT ( TYPES.DISK_BLOC );
      BLK_NUM       : constant LOB                := FLOB_TO_LOB( FIL, B );  --| TRADUIRE D'ABORD
      N             : constant CACHE_PAGE         := GETNEWPAGE( C );  --| PUIS PRENDRE UNE PAGE
    begin
      P := CHERCHE( C, FIL, B );
      if P /= 0 then                                         --| CHARGE PAR UN APPEL IMBRIQUE : RENDRE LA PAGE PRISE
        CD.PAG( N ).INVALID := TRUE;
        return CACHE_PAGE( P );
      end if;
      CD.PAG( N ).FIL      := FIL;
      CD.PAG( N ).FLB      := B;
      CD.PAG( N ).MODIFIED := FALSE;
      CD.PAG( N ).BLK      := DISK_BLOC_INPUT( VCB( CD.VOL ).HVOL.all.all.E.PERIPH, POSITIVE( BLK_NUM ) );
      CD.PAG( N ).INVALID  := FALSE;
      return N;

    end READPAGE;

  end     GETPAGE;
```

**`FLUSH`** marque les pages écrites. **`OUBLIE`**, une procédure nouvelle, invalide les pages d'un fichier fermé.

`src/impl_sys/kalinda-files-impl-caches.adb`, lignes 251–261 après le lot 2c. **Ancre :** `FLUSH … if FIL = (0,1) then`

Bloc à remplacer :
```ada
    if FIL = (0,1) then
      for N in CD.PAG'range loop
        if CD.PAG( N ).MODIFIED then WRITEBACK( CACHE, N ); end if;
      end loop;
    else
      for N in CD.PAG'range loop
        if CD.PAG(N).FIL = FIL and CD.PAG(N).MODIFIED then WRITEBACK( CACHE, N ); end if;
      end loop;
    end if;

  end     FLUSH;
```
Bloc à insérer :
```ada
    for N in CD.PAG'range loop
      if CD.PAG( N ).MODIFIED and then ( FIL = (0,1) or else CD.PAG( N ).FIL = FIL ) then  --| TOUTES LES PAGES MODIFIEES, OU CELLES DU FICHIER FIL
        WRITEBACK( CACHE, N );
        CD.PAG( N ).MODIFIED := FALSE;                       --| ECRITE : PLUS A ECRIRE (ELLE ETAIT RE-ECRITE A CHAQUE FLUSH)
      end if;
    end loop;

  end     FLUSH;




          procedure                     OUBLIE                                  ( CACHE :BLOC_CACHE;
                                                                                  FIL   :FILE_TYPE )
  is                                                         --| INVALIDER LES PAGES D'UN FICHIER FERME (APRES FLUSH) : LES
    CD              : CACHE_DESC                  renames CACHE.all.O;  --| PAGES SONT REPEREES PAR LE FCB, QU'UN AUTRE FICHIER
  begin                                                      --| REPRENDRA ; IL LIRAIT ALORS LES BLOCS DU PREMIER
    for N in CD.PAG'range loop
      if CD.PAG( N ).FIL = FIL then
        CD.PAG( N ).INVALID  := TRUE;
        CD.PAG( N ).MODIFIED := FALSE;
      end if;
    end loop;

  end     OUBLIE;
```

**`OUTPUT`** reconnaît une page par fichier et par bloc. La ligne `begin` descend après la nouvelle déclaration `P`.

`src/impl_sys/kalinda-files-impl-caches.adb`, ligne 290 après le lot 2c. **Ancre :** `OUTPUT … begin`

Bloc à remplacer :
```ada
  begin
```
Bloc à insérer :
```ada

```

`src/impl_sys/kalinda-files-impl-caches.adb`, lignes 291–306 après le lot 2c. **Ancre :** `OUTPUT … FIND_BLOC:`

Bloc à remplacer :
```ada
                    FIND_BLOC:
    for N in CD.PAG'range loop
      if CD.PAG( N ).FLB = POS then
        CD.PAG( N ).BLK      := TO_DISK_BLOC( B );
        CD.PAG( N ).FIL      := FIL;
        CD.PAG( N ).FLB      := POS;
        CD.PAG( N ).MODIFIED := TRUE;
        return;
      end if;
    end loop FIND_BLOC;

    CP                    := GETNEWPAGE( CACHE );
    CD.PAG( CP ).BLK      := TO_DISK_BLOC( B );
    CD.PAG( CP ).FIL      := FIL;
    CD.PAG( CP ).FLB      := POS;
    CD.PAG( CP ).MODIFIED := TRUE;
```
Bloc à insérer :
```ada
    P                         : PAGE_INDEX                  := CHERCHE( CACHE, FIL, POS );  --| LE BLOC DE CE FICHIER (LA RECHERCHE NE COMPARAIT QUE LE
  begin                                                      --| NUMERO DE BLOC : ECRIRE LE BLOC 1 D'UN ARBRE ECRASAIT LA
    if P = 0 then                                            --| PAGE DU BLOC 1 DE L'AUTRE, SANS L'ECRIRE)
      CP := GETNEWPAGE( CACHE );                             --| PAGE NEUVE ; UN APPEL IMBRIQUE A PU CHARGER LE BLOC
      P  := CHERCHE( CACHE, FIL, POS );
      if P = 0 then
        P := PAGE_INDEX( CP );
      else
        CD.PAG( CP ).INVALID := TRUE;
      end if;
    end if;
    CD.PAG( CACHE_PAGE( P ) ).BLK      := TO_DISK_BLOC( B );
    CD.PAG( CACHE_PAGE( P ) ).FIL      := FIL;
    CD.PAG( CACHE_PAGE( P ) ).FLB      := POS;
    CD.PAG( CACHE_PAGE( P ) ).INVALID  := FALSE;
    CD.PAG( CACHE_PAGE( P ) ).MODIFIED := TRUE;
```


## 2d.6 Banc d'essai du système de fichiers

**Deux fichiers nouveaux** (voir le patch) :
- `src/essais/essai_catalogue.adb`, un programme principal sans Finder. Il ouvre les pilotes, attend l'insertion du volume, le monte, puis joue la session demandée sur l'entrée standard ;
- `scripts/essai_catalogue.sh`, qui le construit avec les sources de la cible X11 et le joue en deux sessions sur une même copie de `FA`.

Le `README.md` le mentionne, et le `.gitignore` ignore l'exécutable.

**Session 1 :**

| Phase | Ce qu'elle fait |
|---|---|
| 1 | crée 150 dossiers |
| 2 | en détruit 130 dans le désordre (permutation de pas 67), avec cinq vérifications en cours |
| 3 | les recrée ; le nombre de blocs libres doit être inchangé |
| 4 | détruit tout |
| 5 | deux fichiers grandis en alternance, en 12 extensions chacun, soit 9 au-delà du triplet. L'un est détruit par nom, l'autre ouvert ; les 96 blocs doivent revenir au volume et être repris |
| 6 | refus (fichier ouvert, dossier non vide, racine, absent) et valence |
| 7 | laisse 20 dossiers et un fichier |

**Session 2**, après arrêt et relance : relit ce que la session 1 a laissé, puis nettoie tout.

Chaque vérification énumère la racine par indice (ordre croissant, ni absent ni en trop) et cherche chaque nom.

---

## Validation

| Essai | Résultat |
|---|---|
| `scripts/essai_catalogue.sh` | session 1 : 35 contrôles réussis ; session 2 : 8 ; aucun échec ; codes 0 |
| les 13 scénarios du Finder | vivants, sans exception ; `arret` code 0 ; CPU au repos 1 % |
| persistance du lot 2b (renommage, fenêtre déplacée) | codes 0 |
| persistance du lot 2c (défilement) | codes 0 |
| construction des deux cibles | sans erreur |
| clone neuf de `main`, lots 0 à 2d appliqués | sources identiques à ma branche |

Quelques mesures relevées pendant l'essai :
- 2 744 blocs libres après la création des 150 dossiers, et toujours 2 744 après leur destruction partielle puis leur recréation ;
- les fichiers F1 et F3 commencent au même bloc (197) : les blocs de F1 ont bien été rendus puis repris.

## Limites connues

- **Le fichier catalogue ne rétrécit pas.** Les nœuds libérés restent dans le fichier et servent aux insertions suivantes.
- **L'arbre des extensions** ne peut pas dépasser son triplet : 3 extensions, soit au moins 66 blocs. Au-delà, ses blocs seraient décrits dans lui-même.
- **Compteur de blocs libres.** `NBOFFREEALB` est désormais tenu, mais il part de la valeur portée par le volume. Sur le `FA` actuel, cette valeur n'a pas été vérifiée contre le bitmap.
- **`CONTIGUS`** n'est pas exploité par `SYNC_ALLOCATE`.
- **Le cache** reste un parcours linéaire de 126 pages, sans ordre d'usage à la lecture (premier entré, premier sorti).
- **`LOB_IN_ALB`** : la traduction des numéros de blocs suppose un bloc logique par bloc d'allocation, ce que donnent tous les volumes formatés par KALINDA.
- **La Corbeille du Finder** n'utilise pas encore la destruction : c'est l'objet du lot suivant.
