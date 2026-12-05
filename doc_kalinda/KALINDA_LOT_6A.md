# KALINDA — Lot 6a : revue de `MEMORY`

Base : lot 5h. Patch : `KALINDA_LOT_6A.patch` (`git diff -M lot5h lot6a`), 11 fichiers (+1004 / −213 lignes), dont six fichiers nouveaux : le banc `scripts/essai_memory.sh` et ses sources dans `src/essais`.

Les numéros de ligne se rapportent à l'état après le lot 5h. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture. `SET_SIZE` et `DEGAGE_LES_MOBILES` sont donnés en entier : elles sont réécrites, et leur diff se morcelle. Sont seulement dans le patch : `.gitignore` (l'exécutable `essai_memory`), le source du pilote du banc, `src/essais/essai_memory.adb` (décrit en 6a.9), et le paragraphe « Mémoire » de `doc/KALINDA_APPLICATIONS.md` (section 1).

Le patch s'applique **depuis la racine du dépôt** : `git apply KALINDA_LOT_6A.patch`. `memory-impl.adb` et `memory.adb` sont en CRLF ; `memory.ads` et les fichiers nouveaux sont en LF.

**Les applications sont à reconstruire** : la table de `MEMORY` passe à 30 entrées (`GZ_SAVE_HND`), et les codes d'erreur de la spécification deviennent des constantes (`make_appli_x86_64_X11.sh bonjour`, de même pour `horloge` et `dossiers` ; le banc d'essai le fait lui-même). Une application non reconstruite marche encore, mais avec l'ancien `GZ_SAVE_HND`.

## Objet

La revue de `MEMORY` commence par un **banc de torture** (6a.9) : une zone, des opérations tirées au hasard, un modèle témoin du contenu de chaque bloc, et après chaque opération un contrôle complet de la zone. Avec le `MEMORY` du lot 5h, les dix premières graines échouent toutes dès la création de la zone ; sans ce premier contrôle, avant la 34e opération. Avec ce lot, 660 graines et 4,2 millions d'opérations passent, et le banc couvre tous les chemins de l'allocation, de la retaille, de la purge et de la compaction.

| | Lot 5h | Lot 6a |
|---|---|---|
| Une erreur (`ERR := MEMORY_FULL`…) | n'affectait qu'une variable `SHORT`, et `MEMORY_FULL` n'avait pas de valeur : le traitement continuait | **notée puis levée** : `STORAGE_ERROR` s'il n'y a plus de place, `CONSTRAINT_ERROR` pour un mauvais usage ; codes d'Inside Macintosh |
| `SET_HANDLE_SIZE`, `SET_PTR_SIZE` impossibles | échec muet : l'appelant écrivait au-delà de son bloc | `STORAGE_ERROR`, bloc intact |
| `NEW_HANDLE` impossible | `null`, jamais testé par les appelants | `STORAGE_ERROR` |
| `NEW_PTR`, `REALLOC_HANDLE`, `NEW_ZONE` impossibles | `CONSTRAINT_ERROR` par hasard (`CZ( 0 )`) ; la poignée réallouée désignait un bloc libéré | `STORAGE_ERROR` ; la poignée reste vide |
| `GET_HANDLE_SIZE` d'une poignée vide | lecture à l'adresse −32 : violation d'accès | 0, comme `GetHandleSize` ; la longueur d'une ressource de la ROM |
| `GET_HANDLE_SIZE` après une retaille ou un déplacement | l'ancienne taille, ou arrondie à 32 octets | la taille demandée (`ESPACE_VIDE` tenu) |
| `IALLOC`, le point de départ des allocations | pouvait tomber dans les données d'un bloc agrandi : **blocs superposés** | recadré à chaque fusion ou agrandissement |
| `DEGAGE_LES_MOBILES` en échec | laissait un bloc fixe perdu | la place dégagée redevient libre |
| Un bloc purgeable déplacé | ne l'était plus | garde ses attributs et sa taille en octets |
| `FREE_MEM` | faux dès la création (une en-tête de moins), puis dérivait | exact : la somme des blocs libres |
| Purge pendant une allocation | le trou fait par la purge n'était pas pris ; pas de compaction après | pris, puis compaction, puis la procédure de gain de place |

![Le banc sur le lot 5h et sur le lot 6a ; Bonjour, Standard File et « Au sujet de KALINDA » pendant la régression](KALINDA_LOT_6A.png)

## 6a.1 Les erreurs

**Le défaut.** Les erreurs s'écrivaient `ERR := MEMORY_FULL`. Or `ERR` et `MEMORY_FULL` étaient des variables d'un type entier (`EXCEPTION_CODE`), et `MEMORY_FULL` n'avait même pas de valeur : l'affectation ne faisait rien d'utile, et la routine continuait. Selon le cas, cela donnait un échec muet (retaille), un `CONSTRAINT_ERROR` par hasard (indice 0), une violation d'accès, ou la corruption de la zone.

**La règle du lot.** `ERREUR( CODE )` note le code dans `ERR`, puis lève :
- `STORAGE_ERROR` pour `MEMORY_FULL`. La zone et le bloc visé sont laissés intacts. C'est l'exception prédéfinie d'Ada pour ce cas, et elle est commune au système et aux applications (le runtime GNAT est partagé). Le Segment Loader la rattrape déjà autour de `NEW_ZONE` (`when others`) ;
- `CONSTRAINT_ERROR` pour un mauvais usage : poignée nulle ou déjà détruite, bloc libre, pointeur qui ne désigne pas un bloc fixe, bloc qui n'est pas celui de sa poignée, zone abîmée, bloc verrouillé qu'on veut vider ou réallouer.

Les cas bénins suivent le Macintosh : `GET_HANDLE_SIZE` d'une poignée nulle ou vide rend 0, et `DISPOS_HANDLE`, `DISPOS_PTR` et `EMPTY_HANDLE` sur une poignée nulle ne font rien. Un bloc verrouillé peut grandir sur place (`SET_HANDLE_SIZE`) ; il ne déclenche une erreur que s'il faudrait le déplacer.

**Les codes** sont des constantes, avec les valeurs d'Inside Macintosh II-44 : `MEMORY_FULL` −108 (`memFullErr`), `HDL_IS_NIL` −109, `NO_FIX_BLK` −110, `BLK_IS_FREE` −111, `BAD_ZONE` −113, `NOT_IN_ZONE` −114, `NO_REL_BLK` −115, `BLK_IS_LOCKED` −117 (`memLockedErr`) ; et `NO_ERR`. `ERR` garde la dernière erreur du système. Dans une application, c'est une copie qui ne change pas, comme `STD_FILTER_PROC` (lot 5f).

`src/api/memory.ads`, lignes 201–204 après le lot 5h. **Ancre :** `MEMORY_FULL, HDL_IS_NIL, BAD_ZONE, BLK_IS_FREE, BLK_IS_LOCKED, NO_REL_BLK, NO_FIX_BLK,`

Bloc à remplacer :
```ada
   MEMORY_FULL, HDL_IS_NIL, BAD_ZONE, BLK_IS_FREE, BLK_IS_LOCKED, NO_REL_BLK, NO_FIX_BLK,
   NOT_IN_ZONE                          : EXCEPTION_CODE;

   ERR                                  : EXCEPTION_CODE;
```
Bloc à insérer :
```ada
  NO_ERR                        : constant EXCEPTION_CODE := 0;  --| LOT 6A : LES CODES SONT DES CONSTANTES (C'ETAIENT DES VARIABLES SANS VALEUR) ;
  MEMORY_FULL                   : constant EXCEPTION_CODE := -108;  --| memFullErr : PLUS DE PLACE (STORAGE_ERROR EST LEVE)
  HDL_IS_NIL                    : constant EXCEPTION_CODE := -109;  --| nilHandleErr : POIGNEE NULLE OU DEJA DETRUITE
  NO_FIX_BLK                    : constant EXCEPTION_CODE := -110;  --| memAdrErr : POINTEUR NUL, OU QUI NE DESIGNE PAS UN BLOC FIXE
  BLK_IS_FREE                   : constant EXCEPTION_CODE := -111;  --| memWZErr : OPERATION SUR UN BLOC LIBRE
  BAD_ZONE                      : constant EXCEPTION_CODE := -113;  --| memAZErr : ZONE ABIMEE (SON BLOC DE FIN NE LA DESIGNE PLUS)
  NOT_IN_ZONE                   : constant EXCEPTION_CODE := -114;  --| memPCErr : LE BLOC N'EST PAS CELUI DE SA POIGNEE
  NO_REL_BLK                    : constant EXCEPTION_CODE := -115;  --| memBCErr : POIGNEE QUI NE DESIGNE PAS UN BLOC RELOGEABLE
  BLK_IS_LOCKED                 : constant EXCEPTION_CODE := -117;  --| memLockedErr : BLOC VERROUILLE (OU DE LA ROM)
                                                             --| LES AUTRES ERREURS LEVENT CONSTRAINT_ERROR. CES VALEURS SONT
  ERR                           : EXCEPTION_CODE          := NO_ERR;  --| CELLES DE INSIDE MACINTOSH II-44. ERR GARDE LA DERNIERE ERREUR
                                                             --| DU SYSTEME (DANS UNE APPLICATION, C'EST UNE COPIE QUI NE CHANGE PAS)
```

`src/impl_sys/memory-impl.adb`, ligne 189 après le lot 5h. **Ancre :** `la ligne de tirets qui suit pragma INLINE ( UPD_FREE_BYTES );`

Bloc à remplacer :
```ada
--|-------------------------------------------------------------------------------------------------
```
Bloc à insérer :
```ada
--|-------------------------------------------------------------------------------------------------
--|                 PROCEDURE ERREUR                        --| LOT 6A : L'ERREUR EST NOTEE DANS ERR PUIS LEVEE (ERR := ... NE FAISAIT RIEN, LE TRAITEMENT CONTINUAIT)
procedure ERREUR ( CODE :EXCEPTION_CODE ) is
begin
  ERR := CODE;
  if CODE = MEMORY_FULL then
    raise STORAGE_ERROR;                                     --| PLUS DE PLACE : LA ZONE ET LE BLOC SONT LAISSES INTACTS
  end if;
  raise CONSTRAINT_ERROR;                                    --| MAUVAIS USAGE : POIGNEE NULLE, BLOC LIBRE, ZONE ABIMEE...
end ERREUR;
--|-------------------------------------------------------------------------------------------------
--|                 PROCEDURE RECADRE_IALLOC                --| LOT 6A : IALLOC NE DOIT PAS TOMBER DANS UN BLOC REFAIT SUR [DEBUT, FIN[ (FUSION, AGRANDISSEMENT)
procedure RECADRE_IALLOC ( Z :ZONE; DEBUT, FIN :IHDR ) is
begin
  if Z.all.EZ.IALLOC > DEBUT and Z.all.EZ.IALLOC < FIN then  --| SINON LA RECHERCHE SUIVANTE PARTAIT D'UNE FAUSSE EN-TETE, AU
    Z.all.EZ.IALLOC := DEBUT;                                --| MILIEU DES DONNEES D'UN BLOC (ET POUVAIT Y ECRIRE)
  end if;
end RECADRE_IALLOC;
--|-------------------------------------------------------------------------------------------------
```


**Les contrôles.** `VERIF_BLK_Z` vérifie maintenant qu'un pointeur désigne un bloc fixe, et qu'une poignée désigne un bloc relogeable dont l'en-tête la désigne en retour. `PROLOGUE_HDL` refuse une poignée détruite, dont le maître est libre.

`src/impl_sys/memory-impl.adb`, lignes 676–677 après le lot 5h. **Ancre :** `VERIF_Z : if Z /= Z.all.CZ( Z.all.EZ.ILIMIT ).Z then`

Bloc à remplacer :
```ada
  if Z /= Z.all.CZ( Z.all.EZ.ILIMIT ).Z then                 --| ASSURER QUE LE BLOC DE FIN DE ZONE CONTIENT BIEN UNE REFERENCE A LA MEME ZONE
    ERR := BAD_ZONE;                                         --| SINON, Z N'ET PAS UNE ZONE OU EST DEVENUE ANORMALE (BLOC DE FIN RATISSE)
```
Bloc à insérer :
```ada
  if Z = null or else Z /= Z.all.CZ( Z.all.EZ.ILIMIT ).Z then  --| ASSURER QUE LE BLOC DE FIN DE ZONE CONTIENT BIEN UNE REFERENCE A LA MEME ZONE
    ERREUR( BAD_ZONE );                                      --| SINON, Z N'ET PAS UNE ZONE OU EST DEVENUE ANORMALE (BLOC DE FIN RATISSE)
```

`src/impl_sys/memory-impl.adb`, lignes 686–688 après le lot 5h. **Ancre :** `VERIF_BLK_Z : if G = FREE_BLK then ERR := BLK_IS_FREE;`

Bloc à remplacer :
```ada
  if G = FREE_BLK then ERR := BLK_IS_FREE;                   --| LE BLOC NE DOIT PAS ETRE LIBRE
  elsif G = FIX_BLK then Z := AB.all.Z;                      --| RETIRER LE POINTEUR DE ZONE DU BLOC FIXE
  else Z := H.all.Z;                                         --| RETIRER LE POINTEUR DE ZONE DU POINTEUR MAITRE
```
Bloc à insérer :
```ada
  if G = FREE_BLK then ERREUR( BLK_IS_FREE );                --| LE BLOC NE DOIT PAS ETRE LIBRE
  elsif H = null then                                        --| LOT 6A : UN POINTEUR DESIGNE UN BLOC FIXE
    if G /= FIX_BLK then ERREUR( NO_FIX_BLK ); end if;
    Z := AB.all.Z;                                           --| RETIRER LE POINTEUR DE ZONE DU BLOC FIXE
  else                                                       --| LOT 6A : ET UNE POIGNEE, LE BLOC RELOGEABLE QUI EST LE SIEN
    if G /= REL_BLK then ERREUR( NO_REL_BLK ); end if;
    if AB.all.H_NEXT_FREE /= H then ERREUR( NOT_IN_ZONE ); end if;
    Z := H.all.Z;                                            --| RETIRER LE POINTEUR DE ZONE DU POINTEUR MAITRE
```

`src/impl_sys/memory-impl.adb`, ligne 820 après le lot 5h. **Ancre :** `PROLOGUE_HDL : begin`

Bloc à remplacer :
```ada
begin
```
Bloc à insérer :
```ada
begin
  if H.all.TYP /= MAST then ERREUR( HDL_IS_NIL ); end if;    --| LOT 6A : POIGNEE DEJA DETRUITE (SON MAITRE EST LIBRE)
```

`src/impl_sys/memory-impl.adb`, ligne 865 après le lot 5h. **Ancre :** `EMPTY_HANDLE : if ABP.all.ATTRS( LOCKED ) then ERR := BLK_IS_LOCKED; end if;`

Bloc à remplacer :
```ada
  if ABP.all.ATTRS( LOCKED ) then ERR := BLK_IS_LOCKED; end if;  --| ENSUITE : SI LA POIGNEE EST.LOCKED, ON NE PEUT LA VIDER
```
Bloc à insérer :
```ada
  if ABP.all.ATTRS( LOCKED ) then ERREUR( BLK_IS_LOCKED ); end if;  --| ENSUITE : SI LA POIGNEE EST.LOCKED, ON NE PEUT LA VIDER
```

`src/impl_sys/memory-impl.adb`, ligne 1188 après le lot 5h. **Ancre :** `HANDLE_ZONE : if ABP = null then ERR := NO_REL_BLK; end if;`

Bloc à remplacer :
```ada
  if ABP = null then ERR := NO_REL_BLK; end if;              --| SI LA POIGNEE EST NIL, UNE ERREUR SE PRODUIT
```
Bloc à insérer :
```ada
  if ABP = null then ERREUR( HDL_IS_NIL ); end if;           --| SI LA POIGNEE EST NIL, UNE ERREUR SE PRODUIT
```

`src/impl_sys/memory-impl.adb`, ligne 1256 après le lot 5h. **Ancre :** `GET_PTR_SIZE : if P = NULL_ADDRESS then ERR := NO_FIX_BLK; end if;`

Bloc à remplacer :
```ada
  if P = NULL_ADDRESS then ERR := NO_FIX_BLK; end if;        --| EXCEPTION SI POINTEUR NIL
```
Bloc à insérer :
```ada
  if P = NULL_ADDRESS then ERREUR( NO_FIX_BLK ); end if;     --| EXCEPTION SI POINTEUR NIL
```

`src/impl_sys/memory-impl.adb`, ligne 1265 après le lot 5h. **Ancre :** `SET_PTR_SIZE : if P = NULL_ADDRESS then ERR := NO_FIX_BLK; end if;`

Bloc à remplacer :
```ada
  if P = NULL_ADDRESS then ERR := NO_FIX_BLK; end if;        --| EXCEPTION SI POINTEUR NIL
```
Bloc à insérer :
```ada
  if P = NULL_ADDRESS then ERREUR( NO_FIX_BLK ); end if;     --| EXCEPTION SI POINTEUR NIL
```

`src/impl_sys/memory-impl.adb`, ligne 1274 après le lot 5h. **Ancre :** `PTR_ZONE : if P = NULL_ADDRESS then ERR := NO_FIX_BLK; end if;`

Bloc à remplacer :
```ada
  if P = NULL_ADDRESS then ERR := NO_FIX_BLK; end if;        --| EXCEPTION SI POINTEUR NIL
```
Bloc à insérer :
```ada
  if P = NULL_ADDRESS then ERREUR( NO_FIX_BLK ); end if;     --| EXCEPTION SI POINTEUR NIL
```


**`GET_HANDLE_SIZE`.** Pour une poignée vide, la routine lisait une en-tête 32 octets avant l'adresse nulle. Elle rend 0. Une ressource de la ROM n'a pas d'en-tête de bloc, mais sa longueur précède ses données (`T_0`, `T_1`… de `SCHEMA_ROM_DATA`) : c'est elle qui est rendue.

`src/impl_sys/memory-impl.adb`, ligne 910 après le lot 5h. **Ancre :** `GET_HANDLE_SIZE : if ABP = null then ERR := NO_REL_BLK; end if;`

Bloc à remplacer :
```ada
  if ABP = null then ERR := NO_REL_BLK; end if;              --| EXCEPTION SI POINTEUR NIL
```
Bloc à insérer :
```ada
  if ABP = null then ERR := HDL_IS_NIL; return 0; end if;    --| LOT 6A : POIGNEE NULLE OU VIDE : TAILLE NULLE, COMME GETHANDLESIZE
  if ABP.all.ADATA = NULL_ADDRESS then return 0; end if;     --| (ON LISAIT UNE EN-TETE A L'ADRESSE -32 : VIOLATION D'ACCES)
  if ABP.all.ATTRS( INROM ) then                             --| LOT 6A : UNE RESSOURCE DE LA ROM : SA LONGUEUR PRECEDE SES DONNEES
    declare                                                  --| (IL N'Y A PAS D'EN-TETE DE BLOC)
      LONGUEUR      : LONG;
      for LONGUEUR use at OFFSET_ADDRESS( ABP.all.ADATA, -INT( LONG'SIZE / STORAGE_UNIT ) );
    begin
      return SBYTES( LONGUEUR );
    end;
  end if;
```


## 6a.2 La place libre

`CBFREE`, que rend `FREE_MEM`, compte les blocs libres, en-têtes comprises. À la création d'une zone, il retirait deux en-têtes au lieu d'une : il était faux de 32 octets dès le départ. Puis il dérivait :
- le recul d'un bloc agrandi ne décomptait pas la place prise ;
- le dégagement réussi décomptait toute la nouvelle taille au lieu de l'accroissement ;
- la réallocation ailleurs ne rendait pas l'ancien bloc ;
- un bloc purgé pendant un dégagement n'était pas compté ;
- `PURGE_SPACE`, qui ne fait que mesurer, ajoutait le gain d'une purge qu'il ne faisait pas.

Le banc compare `CBFREE` à la somme des blocs libres après chaque opération. La place libre de la zone d'origine revient exactement à sa valeur à la fin de chaque programme (trace `SEGMENT_LOADER`).

`src/impl_sys/memory-impl.adb`, ligne 612 après le lot 5h. **Ancre :** `NEW_ZONE : USABLE : constant SBYTES := S_IN_BYTES( HEAP_SSIZE - 2 );`

Bloc à remplacer :
```ada
  USABLE                      : constant SBYTES   := S_IN_BYTES( HEAP_SSIZE - 2 );  --| SBYTES DISPONIBLE EN UNITES DE STOCKAGE (ENTETES DES BLOCS FIXES RETIREES)
```
Bloc à insérer :
```ada
  USABLE                      : constant SBYTES   := S_IN_BYTES( HEAP_SSIZE - 1 );  --| LOT 6A : LA TAILLE PHYSIQUE DU BLOC LIBRE INITIAL (CBFREE COMPTE LES BLOCS LIBRES EN-TETES COMPRISES)
```

`src/impl_sys/memory-impl.adb`, ligne 1525 après le lot 5h. **Ancre :** `l'élaboration : CBFREE => S_IN_BYTES( SHDRS( RAM.CZ'LENGTH ) ),`

Bloc à remplacer :
```ada
                    CBFREE              => S_IN_BYTES( SHDRS( RAM.CZ'LENGTH ) ),  --| NOMBRE D'UNITES DE STOCKAGE LIBRES
```
Bloc à insérer :
```ada
                    CBFREE              => S_IN_BYTES( SHDRS( RAM.CZ'LAST ) - 1 ),  --| LOT 6A : LE BLOC LIBRE INITIAL (LE BLOC DE FIN EN EST RETIRE)
```


Les autres corrections de `CBFREE` sont dans `SET_SIZE` (6a.4), `DEGAGE_LES_MOBILES` (6a.5) et `GAIN_PAR_PURGE` (6a.6).

## 6a.3 `IALLOC`, le point de départ des allocations

`IALLOC` est l'indice de l'en-tête d'où `TROU_DE_BLOCS_LIBRES` commence à chercher un trou (l'`allocPtr` du Macintosh). Il doit désigner une en-tête de bloc. Or plusieurs opérations font grandir un bloc par-dessus les en-têtes qui le suivent : la fusion de blocs libres, l'agrandissement sur place, le recul d'un bloc, le dégagement. Si `IALLOC` désignait l'une d'elles, la recherche suivante partait d'une **fausse en-tête** :
- dans les données d'un bloc, elle lisait une taille quelconque, et pouvait y écrire en fusionnant de « blocs libres » ;
- dans la place que `DEGAGE_LES_MOBILES` immobilise, elle trouvait un « trou » et y allouait : **deux blocs superposés**. Le banc l'a montré sur la croissance d'une poignée de 46 à 8 646 octets : un maître désignait ensuite un bloc qui n'était plus le sien.

`RECADRE_IALLOC( Z, DEBUT, FIN )` ramène `IALLOC` sur `DEBUT` s'il tombe à l'intérieur de `[DEBUT, FIN[`. Il est appelé après chaque fusion ou agrandissement : dans `ALLOCATION_DE_BLOC` avant le découpage du trou (un trou fait par la purge compte plusieurs blocs), dans `SET_SIZE` et dans `DEGAGE_LES_MOBILES`.

`src/impl_sys/memory-impl.adb`, ligne 435 après le lot 5h. **Ancre :** `ALLOCATION_DE_BLOC : else (ON A REUSSI A ALLOUER LE BLOC)`

Bloc à remplacer :
```ada
  else                                                       --| ON A REUSSI A ALLOUER LE BLOC
```
Bloc à insérer :
```ada
  else                                                       --| ON A REUSSI A ALLOUER LE BLOC
    RECADRE_IALLOC( Z, B, B + TD );                          --| LOT 6A : UN TROU FAIT DE PLUSIEURS BLOCS (PURGE) VA ETRE DECOUPE
```


## 6a.4 La retaille : `SET_SIZE`

`SET_SIZE` garde sa structure : d'abord le libre qui suit le bloc ; puis, pour un bloc relogeable non verrouillé, le recul sur le libre qui le précède ; puis le dégagement des blocs qui suivent ; enfin, la réallocation ailleurs. Les corrections :
- **`ESPACE_VIDE`** (les octets inutilisés de la dernière en-tête) est recalculé à chaque retaille, y compris quand le nombre d'en-têtes ne change pas. `GET_HANDLE_SIZE` rendait l'ancienne taille, ce qui touchait le Resource Manager : `SIZE_RESOURCE` et l'écriture des données passent par lui ;
- **l'échec** du dégagement pour un bloc fixe ou verrouillé, ou de la réallocation, lève `STORAGE_ERROR` (procédure locale `PLEIN`). Il était muet, et l'appelant écrivait au-delà de son bloc ;
- **`CBFREE`** et **`IALLOC`** sont tenus sur tous les chemins (6a.2, 6a.3) ;
- l'agrandissement sur place est écrit une fois (`AGRANDIT_SUR_PLACE`), pour le libre qui suit comme pour le dégagement ; un bloc libre s'écrit par `LIBRE` ;
- la réallocation rend tous les attributs tels quels ; l'ancien bloc est libéré et compté ;
- une seule sortie, `<<FIN>>`, qui efface `GZ_ROOT_HDL` et `GZ_ROOT_PTR`.

`src/impl_sys/memory-impl.adb`, lignes 920–1141 après le lot 5h (la procédure entière, 222 lignes, voir le patch). **Ancre :** `procedure SET_SIZE ( Z :ZONE; ADATA :PTR; ABP :A_BP_HDR; NB_BITS :LONG ) is` … `end SET_SIZE;`

Procédure à insérer à la place :
```ada
procedure SET_SIZE ( Z :ZONE; ADATA :PTR; ABP :A_BP_HDR; NB_BITS :LONG ) is  --| RETAILLE DE BLOC (FIXE SI ABP=NULL, MOBILE SINON)
  AEB                         : A_BP_HDR                    := HDR_OF_PTR( ADATA );  --| ENTETE DU BLOC
  T_ACTUELLE                  : constant SHDRS              := AEB.all.PHY_HSIZE;  --| TAILLE PHYSIQUE ACTUELLE
  T_DEMANDEE                  : constant SHDRS              := PHY_HSIZE ( NB_BITS );  --| TAILLE PHYSIQUE EN ENTETES RESULTANT DE LA DEMANDE EN BITS
  INCREASE                    : SHDRS                       := T_DEMANDEE - T_ACTUELLE;
  BLK                         : CORPSZONE renames Z.all.CZ;  --| RENOMMAGE COMMODE
  function TO_ADDRESS         is new UNCHECKED_CONVERSION( A_BP_HDR, ADDRESS );
  OFS                         : INT                         := DIFF_ADDRESS( TO_ADDRESS(AEB) , BLK(1)'ADDRESS );
  IB                          : IHDR                        := IHDR( OFS / (BP_HDR'SIZE/STORAGE_UNIT) + 1 );  --| CALCUL DE L'INDICE DE L'ENTETE DE BLOC
  VIDE                        : constant UBYTE              := UBYTE( S_IN_BYTES( T_DEMANDEE - 1 ) - S_IN_BYTES( NB_BITS ) );  --| LOT 6A : LE VIDE DE FIN DE LA NOUVELLE TAILLE (ESPACE_VIDE N'ETAIT
                                                             --| PAS MIS A JOUR : GET_HANDLE_SIZE RENDAIT L'ANCIENNE TAILLE)
  procedure LIBRE ( I :IHDR; T :SHDRS ) is                   --| LOT 6A : ECRIRE UN BLOC LIBRE COMPLET
  begin
    BLK( I ) := (
                              TYP                 => FREE_BLK,
                              PHY_HSIZE           => T,
                              ATTRS               => (others => FALSE),
                              ESPACE_VIDE         => 0,
                              Z                   => null,
                              H_NEXT_FREE         => null,
                              ADATA               => NULL_ADDRESS
                              );
  end LIBRE;

  procedure AGRANDIT_SUR_PLACE ( LIBRE_DERRIERE :SHDRS ) is  --| LOT 6A : LE BLOC PREND INCREASE ENTETES DU LIBRE QUI LE SUIT
  begin
    BLK( IB ).PHY_HSIZE := T_DEMANDEE;
    BLK( IB ).ESPACE_VIDE := VIDE;
    if LIBRE_DERRIERE > INCREASE then
      LIBRE( IB + T_DEMANDEE, LIBRE_DERRIERE - INCREASE );   --| LE BLOC LIBRE RESTANT
    end if;
    UPD_FREE_BYTES ( Z, -INCREASE );                         --| CBFREE : LA PLACE PRISE, ET ELLE SEULE
  end AGRANDIT_SUR_PLACE;

  procedure PLEIN is                                         --| LOT 6A : ECHEC SIGNALE (IL ETAIT MUET : L'APPELANT ECRIVAIT
  begin                                                      --| ALORS AU DELA DE SON BLOC)
    GZ_ROOT_HDL := null; GZ_ROOT_PTR := NULL_ADDRESS;
    ERREUR( MEMORY_FULL );
  end PLEIN;

begin
  if INCREASE <= 0 then                                      --| LOT 6A : MEME TAILLE PHYSIQUE OU RETRECISSEMENT (CAS SIMPLE)
    if INCREASE < 0 then
      BLK( IB ).PHY_HSIZE := T_DEMANDEE;                     --| LA PARTIE BASSE GARDE LE BLOC
      LIBRE( IB + T_DEMANDEE, -INCREASE );                   --| LE BLOC LIBRE RESTANT
      UPD_FREE_BYTES ( Z, -INCREASE );                       --| MENTIONNER LES OCTETS LIBERES
    end if;
    BLK( IB ).ESPACE_VIDE := VIDE;
    return;
  end if;

--|       LE BLOC A RETAILLER DOIT ETRE AGRANDI (CAS PLUS COMPLEXE)

  GZ_ROOT_HDL := TO_HDL ( ABP );                             --| CONSERVER LES POINTEURS DE POIGNEE ET DATA A NE PAS BOUGER POUR LE CAS OÙ L'ON DEPLACERAIT DES BLOCS
  GZ_ROOT_PTR := ADATA;

ETENDRE_SUR_LIBRE:
  declare
    TO_FIND         : SHDRS;
  begin
--|       D'ABORD REGARDER S'IL Y A DE LA PLACE LIBRE DERRIERE LE BLOC POUR ETENDRE (SEUL CAS PRATICABLE SI FIXE OU MOBILE VERROUILLE
    declare
      BASE          :IHDR     := IB + T_ACTUELLE;            --| POINTER LE PREMIER BLOC SUIVANT CELUI RETAILLE
      FREE_AFTER    :SHDRS    := 0;                          --| TAILLE REPEREE LIBRE DERRIERE LE BLOC A AGRANDIR MISE A 0
      FRONT         :IHDR     := BASE;
    begin

      while BLK( FRONT ).TYP = FREE_BLK loop                 --| SI LE BLOC DE FRONT EST LIBRE
        FREE_AFTER := FREE_AFTER + BLK( FRONT ).PHY_HSIZE;   --| CUMULER
        BLK( BASE ).PHY_HSIZE := FREE_AFTER;                 --| RETAILLER LE BLOC DE BASE
        FRONT := BASE + FREE_AFTER;
      end loop;
      RECADRE_IALLOC( Z, IB, FRONT );                        --| LOT 6A : LES LIBRES SONT FUSIONNES, LE BLOC VA PEUT-ETRE LES PRENDRE

      TO_FIND := INCREASE - FREE_AFTER;                      --| COMBIEN A TROUVER ENCORE ?

      if FREE_AFTER >= INCREASE then                         --| PLUS RIEN A TROUVER, IL N'Y A PAS BESOIN DE RECULER LE BLOC
        AGRANDIT_SUR_PLACE( FREE_AFTER );
        goto FIN;
      end if;

    end;

    if (ABP = null) or else ABP.all.ATTRS( LOCKED ) then goto DEGAGER_DERRIERE; end if;  --| BLOC FIXE OU MOBILE VERROUILLE : ON VA ESSAYER DE DEPLACER DES BLOCS DERRIERE

--|       LE BLOC EST MOBILE ET PAS VERROUILLE, ESSAYER DE PRENDRE DE LA PLACE DEVANT, TENTER DE TROUVER UN TROU DEVANT PAR ASSOCIATION DE BLOC LIBRES
    declare
      BL  :IHDR     := 1;                                    --| INDICE TOUT AU DEBUT
      FL  :IHDR;
      FREE_BEFORE   :SHDRS;
      DEBUT         :IHDR;                                   --| LOT 6A : LE DEBUT DU TROU DEVANT
    begin

CONCAT_LIBRES:
      loop
FIND_FREE:                                                   --| CHERCHER UN BLOC LIBRE, DEBUT D'UN TROU
        loop
          if BL >= IB then                                   --| SI LE BLOC DE PARCOURS ARRIVE OU DEPASSE LE BLOC A RETAILLER
            goto DEGAGER_DERRIERE;                           --| ON ARRETE SANS AVOIR TROUVE DE TROU LIBRE DEVANT LE BLOC A AGRANDIR (ON CHERCHE DE L'ESPACE AVANT CE BLOC)
          end if;
          FREE_BEFORE := BLK(BL).PHY_HSIZE;                  --| LA TAILLE DU TROU SERA CELLE DE B SI LE BLOC EST EFFECTIVEMENT LIBRE
          exit when BLK(BL).TYP = FREE_BLK;                  --| SORTIR SI LE COURANT EST LIBRE
          BL := BL + FREE_BEFORE;                            --| PASSER AU BLOC SUIVANT
          FREE_BEFORE := 0;                                  --| REINITIALISE LA TAILLE A ZERO
        end loop FIND_FREE;                                  --| ET REESSAYER
CUMUL_LIBRES:                                                --| ON A TROUVE UN BLOC LIBRE
        loop
          FL := BL + FREE_BEFORE;                            --| BLOC ANTICIPE DANS FL (FRONT LIBRE)
          if FL = Z.all.EZ.IALLOC then                       --| SI L'ON RENCONTRE L'ALLOCPTR
            Z.all.EZ.IALLOC := BL;                           --| ON LE DESCEND SUR LA BASE DU TROU LIBRE EN CONCATENATION
          end if;
          exit when BLK(FL).TYP /= FREE_BLK;                 --| LE BLOC SUIVANT EST NON LIBRE, LE TROU NE VA PAS PLUS LOIN
          FREE_BEFORE := FREE_BEFORE + BLK(FL).PHY_HSIZE;    --| SINON CUMULER LA TAILLE LIBRE
        end loop CUMUL_LIBRES;
                                                            --| ON EST TOMBE SUR UN BLOC NON LIBRE
        BLK(BL).PHY_HSIZE := FREE_BEFORE;                    --| RETAILLER LE BLOC LIBRE
        exit when FL = IB;                                   --| LE FRONT LIBRE A RENCONTRE LE BLOC A AGRANDIR
        BL := FL;                                            --| MONTER BL SUR FL
      end loop CONCAT_LIBRES;                                --| ET REBOUCLER POUR TROUVER UN LIBRE

      if FREE_BEFORE >= TO_FIND then                         --| SI LA TAILLE ALIGNEE DEVANT EST SUFFISANTE
      --| IL Y A ASSEZ DE PLACE LIBRE DEVANT (AJOUTEE A LA PLACE LIBRE DERRIERE)
        DEBUT := BL;
        if FREE_BEFORE > TO_FIND then                        --| S'IL RESTE DE QUOI FAIRE UN BLOC LIBRE DEVANT LE RECUL
          FREE_BEFORE := FREE_BEFORE - TO_FIND;              --| CALCULER LA TAILLE DU BLOC LAISSE LIBRE EN BAS
          BLK(BL).PHY_HSIZE := FREE_BEFORE;                  --| ET LE RETAILLER
          BL := BL + FREE_BEFORE;                            --| MONTER BL A L'EMPLACEMENT CHOISI
        end if;

            --|     ON RECULE LE BLOC MOBILE NON VERROUILLE (CE QUI LAISSERA LA PLACE JUSTE DESIREE DERRIERE)
        ABP.all.ADATA := PTR(Z.all.CZ( BL + SHDRS(1) )'ADDRESS);  --| POINTER SUR LE NOUVEAU DEBUT DE BLOC
        BLOCK_MOVE ( Z, IB, BL, T_ACTUELLE );                --| DESCENDRE LE BLOC A RETAILLER
        BLK(BL).PHY_HSIZE := T_DEMANDEE;                     --| CHANGER SA TAILLE
        BLK(BL).ESPACE_VIDE := VIDE;                         --| LOT 6A
        UPD_FREE_BYTES ( Z, -INCREASE );                     --| LOT 6A : LA PLACE PRISE N'ETAIT PAS DECOMPTEE
        RECADRE_IALLOC( Z, DEBUT, BL + T_DEMANDEE );         --| LOT 6A : IALLOC SUR L'ANCIEN BLOC OU LE LIBRE PRIS DERRIERE
        goto FIN;
      end if;
    end;
  end ETENDRE_SUR_LIBRE;

--|       TENTER D'ALLONGER LE BLOC A ETENDRE VERS LES ADRESSES SUPERIEURES

<<DEGAGER_DERRIERE>>                                         --| IL Y A ASSEZ D'ESPACE LIBRE OU BIEN ON ESSAYE DE DEGAGER DE L'ESPACE DERRIERE

DEGAGEMENT_ARRIERE:
  declare
    IFR   :IHDR     := IB + T_ACTUELLE;                      --| POINTER LE PREMIER BLOC SUIVANT CELUI RETAILLE
    IFM   :IHDR;
    VERROU          :BOOLEAN  := FALSE;
  begin
    if ABP /= null then VERROU := ABP.all.ATTRS(LOCKED); ABP.all.ATTRS(LOCKED) := TRUE; end if;  --| S IL EST MOBILE VERROUILLER LE BLOC A RETAILLER POUR NE PAS LE BOUGER PENDANT LE DEGAGEMENT
    DEGAGE_LES_MOBILES ( IFR, IFM, INCREASE, Z );            --| ON DEGAGE AU DESSUS PAR CUMUL LIBRE OU DEPLACEMENT DE BLOCS MOBILES (SI LE REQUIS EST <0 PAS DE PB, LE BLOC VIDE DE DERRIERE EST PRIS)
    if ABP /= null then ABP.all.ATTRS(LOCKED) := VERROU; end if;  --| S IL ETAIT MOBILE REMETTRE L ETAT DE VERROUILLAGE
    if IFR /= 0 then                                         --| DEGAGEMENT DERRIERE REUSSI : UN LIBRE D'AU MOINS INCREASE ENTETES
      AGRANDIT_SUR_PLACE( BLK( IFR ).PHY_HSIZE );            --| LOT 6A : CBFREE PERDAIT T_DEMANDEE AU LIEU D'INCREASE
      RECADRE_IALLOC( Z, IB, IFR + SHDRS(1) );
      goto FIN;
    end if;
  end DEGAGEMENT_ARRIERE;

--|       DEGAGEMENT DERRIERE ECHOUE
  if (ABP = null) or else ABP.all.ATTRS(LOCKED) then         --| LE BLOC EST FIXE OU MOBILE MAIS VERROUILLE
    PLEIN;
  end if;

--|       LE BLOC EST MOBILE NON VERROUILLE PAS D'AUTRE SOLUTION QUE DE FAIRE UNE REALLOCATION AILLEURS
REALLOUER:
  declare
    ATTRS       : constant HDL_ATTRS  := ABP.all.ATTRS;      --| LOT 6A : TOUS LES ATTRIBUTS SONT RENDUS TELS QUELS
    IDATA_SRC   : constant IHDR       := IB + SHDRS(1);
    IDATA_DST   : IHDR;
  begin
    ABP.all.ATTRS(LOCKED) := TRUE;                           --| LE VERROUILLER POUR QU'IL NE PARTE PAS LORS DE L'ALLOCATION
    IDATA_DST := ALLOCATION_DE_BLOC ( NB_BITS, ABP, Z );
    ABP.all.ATTRS := ATTRS;
    if IDATA_DST = 0 then
      PLEIN;                                                 --| LOT 6A : LE BLOC RESTE TEL QUEL
    end if;
    BLOCK_MOVE ( Z, IDATA_SRC, IDATA_DST, T_ACTUELLE-1 );    --| TRANFERER LES DONNEES AU DESSUS DE L'ENTETE
    LIBRE( IB, T_ACTUELLE );                                 --| LIBERER L'ANCIEN BLOC
    UPD_FREE_BYTES ( Z, T_ACTUELLE );                        --| LOT 6A : SA PLACE EST LIBRE (ELLE N'ETAIT PAS COMPTEE)
  end REALLOUER;

<<FIN>>
  GZ_ROOT_HDL := null;                                       --| PLUS DE HDL
  GZ_ROOT_PTR := NULL_ADDRESS;                               --| NI DE ADR A NE PLUS BOUGER

end       SET_SIZE;
```

*Suite : `KALINDA_LOT_6A_SUITE.md` (6a.5 à 6a.8, essais, reste) ; le banc de torture : `KALINDA_LOT_6A_BANC.md` (6a.9).*
