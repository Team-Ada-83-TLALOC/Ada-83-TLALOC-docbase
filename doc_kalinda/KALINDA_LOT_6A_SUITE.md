# KALINDA — Lot 6a : revue de `MEMORY` (suite)

Base : lot 5h. Patch : `KALINDA_LOT_6A.patch`. Les numéros de ligne se rapportent à l'état après le lot 5h ; dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture. Début du texte : `KALINDA_LOT_6A.md`.

## 6a.5 Le dégagement : `DEGAGE_LES_MOBILES`

Elle fait de la place à partir d'un bloc `B`, en déplaçant ailleurs les blocs relogeables qui suivent, ou en les purgeant. La place dégagée est immobilisée en un bloc fixe provisoire, qui grandit au fur et à mesure, puis redevient libre. Elle sert à `RESRV_MEM` (placer un bloc fixe le plus bas possible) et à `SET_SIZE` (dégager derrière le bloc qui grandit). Les corrections :
- **en cas d'échec**, la place déjà dégagée redevient libre (`LIBERE_LA_BASE`). Elle restait un bloc fixe perdu, qui ne disparaissait jamais ;
- **le bloc qu'on déplace** est verrouillé pendant qu'on lui cherche une place : l'allocation peut compacter ou purger, et ne doit ni le bouger ni le purger. Ses attributs lui sont rendus (l'allocation les remettait à faux : un bloc purgeable déplacé ne l'était plus), ainsi que son `ESPACE_VIDE` (sa taille était arrondie à 32 octets) ;
- **`IALLOC`** est recadré à chaque agrandissement de la place immobilisée (6a.3) ;
- un bloc purgé faute de place est compté dans `CBFREE` ;
- le bloc provisoire porte sa zone.

`src/impl_sys/memory-impl.adb`, lignes 484–560 après le lot 5h (la procédure entière, 77 lignes, voir le patch). **Ancre :** `procedure DEGAGE_LES_MOBILES ( B :in out IHDR; BF :out IHDR; REQUIS :SHDRS; Z :ZONE ) is` … `end DEGAGE_LES_MOBILES;`

Procédure à insérer à la place :
```ada
procedure DEGAGE_LES_MOBILES ( B :in out IHDR; BF :out IHDR; REQUIS :SHDRS; Z :ZONE ) is
  F                 :IHDR               := B;                --| LE FRONT EST AU DEBUT LA BASE
  H                 :A_BP_HDR;
  CUMUL             :SHDRS              := 0;                --| LOT 6A : NUL TANT QUE LA BASE N'EST PAS IMMOBILISEE
  TAILLE            :SHDRS;
  BLK               :CORPSZONE renames Z.all.CZ;

  procedure LIBERE_LA_BASE is                                --| LOT 6A : LA BASE IMMOBILISEE REDEVIENT LIBRE SUR TOUTE LA PLACE
  begin                                                      --| DEGAGEE, EN CAS DE SUCCES COMME D'ECHEC (UN ECHEC LAISSAIT UN
    if CUMUL /= 0 then                                       --| BLOC FIXE PERDU)
      BLK(B) := (
                    TYP                 => FREE_BLK,
                    PHY_HSIZE           => CUMUL,
                    ATTRS               => (others => FALSE),
                    ESPACE_VIDE         => 0,
                    Z                   => null,
                    H_NEXT_FREE         => null,
                    ADATA               => NULL_ADDRESS
                    );
      RECADRE_IALLOC( Z, B, B + CUMUL );
    end if;
  end LIBERE_LA_BASE;

begin
TRAITEFRONT:
  loop
    if BLK(F).TYP = FIX_BLK then                             --| ON EST TOMBE SUR UN OS (BLOQUE SUR UN FIXE AVANT D'AVOIR LA TAILLE REQUISE
      goto ECHEC;
    end if;

    TAILLE := BLK(F).PHY_HSIZE;                              --| TAILLE DU BLOC (MOBILE OU LIBRE)

    if BLK(F).TYP = REL_BLK then                             --| LE BLOC EST MOBILE
      H := BLK(F).H_NEXT_FREE;                               --| ALLER CHERCHER LE POINTEUR MAITRE
      if H.all.ATTRS(LOCKED) then                            --| SI LE BLOC EST VERROUILLE, ECHEC DU DEGAGEMENT POUR TROUVER L'ESPACE DEMANDE
        goto ECHEC;
      end if;

      declare
        ATTRS       : constant HDL_ATTRS          := H.all.ATTRS;  --| LOT 6A : GARDES (L'ALLOCATION LES REMET A FAUX : UN BLOC DEPLACE
        VIDE        : constant UBYTE              := BLK(F).ESPACE_VIDE;  --| N'ETAIT PLUS PURGEABLE) ET LA TAILLE EN OCTETS (ELLE ETAIT ARRONDIE)
        IDATA_DST   : IHDR;
      begin
        H.all.ATTRS(LOCKED) := TRUE;                         --| LOT 6A : NI DEPLACE NI PURGE PENDANT QU'ON LUI CHERCHE UNE PLACE
        IDATA_DST := ALLOCATION_DE_BLOC ( S_IN_BITS(TAILLE-1), H, Z );  --| TENTER L'ALLOCATION D'UN BLOC MOBILE DE MEME TAILLE UTILE (PLUS HAUT EN MEMOIRE, SI POSSIBLE)
        H.all.ATTRS := ATTRS;
        if IDATA_DST /= 0 then                               --| ALLOCATION REUSSIE
          BLOCK_MOVE ( Z, F+IHDR(1), IDATA_DST, TAILLE-1 );  --| TRANSFERER LES DONNEES
          BLK( IDATA_DST - SHDRS(1) ).ESPACE_VIDE := VIDE;
          UPD_FREE_BYTES ( Z, TAILLE );                      --| RENDRE LES OCTETS DEGAGES
        elsif ATTRS(PURGEABLE) then                          --| L'ALLOCATION A ECHOUE, MAIS L'ON PEUT PURGER LE BLOC
          PURGE_BLOC ( Z, H, F );
          UPD_FREE_BYTES ( Z, TAILLE );                      --| LOT 6A : LA PLACE PURGEE EST LIBRE (ELLE N'ETAIT PAS COMPTEE)
        else
          goto ECHEC;                                        --| SI L'ON NE POUVAIT PAS PURGER LE BLOC, ECHEC DU DEGAGEMENT
        end if;
      end;
    end if;

    if F = B then                                            --| AU DEBUT, LORSQUE LE FRONT EST SUR LA BASE DU DEGAGEMENT
      BLK(B) := (                                            --| LE BLOC ETAIT AMOVIBLEE, ON LE BLOQUE EN LE DECLARANT FIXE (UTILE POUR B AU DEPART SEULEMENT)
                    TYP                 => FIX_BLK,          --| ON LE BLOQUE
                    PHY_HSIZE           => TAILLE,
                    ATTRS               => (others => FALSE),  --| PAS D'ATTRIBUTS, LE BLOC A ETE DEPLACE
                    ESPACE_VIDE         => 0,
                    Z                   => Z,
                    H_NEXT_FREE         => null,             --| PAS DE REFERENCE A UN PTR MAITRE NI A UNE LISTE DE PM LIBRES
                    ADATA               => NULL_ADDRESS      --| PAS DE DONNEES SOUS PTR MAITRE
                    );
      CUMUL := TAILLE;                                       --| AU DEBUT,IINITIALISATION DU CUMUL A LA TAILLE DU BLOC DE BASE
    else                                                     --| EN COURS DE DEGAGEMENT (FRONT DIFFERENT DE LA BASE DE DEGAGEMENR)
      CUMUL := CUMUL + TAILLE;                               --| ACCUMULER LA TAILLE DEGAGEE
      BLK(B).PHY_HSIZE := CUMUL;                             --| LA BASE ENGLOBE TOUTE CETTE PLACE
    end if;
    RECADRE_IALLOC( Z, B, B + CUMUL );                       --| LOT 6A : UN BLOC DEPLACE PEUT AVOIR ETE POSE DEVANT LE FRONT, DANS
                                                             --| UN TROU QUE LA BASE VIENT D'ENGLOBER : IALLOC Y POINTAIT ENCORE, ET
                                                             --| LE DEPLACEMENT SUIVANT ALLOUAIT DANS LA BASE (BLOCS SUPERPOSES)

          --| SORTIE NORMALE DE LA BOUCLE
    exit when CUMUL >= REQUIS;                               --| SORTIE AVEC SUCCES DE LA BOUCLE DE DEGAGEMENT DE BLOCS : ASSEZ DE PLACE
    F := F + TAILLE;                                         --| SI LA PLACE EST INSUFFISANTE, MONTER LE FRONT ET LE TRAITER
  end loop TRAITEFRONT;

  LIBERE_LA_BASE;                                            --| ON EST SORTI AVEC ASSEZ DE PLACE DEGAGEE
  BF := F;                                                   --| BLOC FRONTAL A RETOURNER
  return;

<<ECHEC>>
  LIBERE_LA_BASE;
  B:= 0; BF := F + BLK(F).PHY_HSIZE;                         --| SINON, LE DEGAGEMENT A ECHOUE, INDIQUER L'ECHEC EN NILANT LA BASE ET RETOURNER LE FRONT MONTE

end DEGAGE_LES_MOBILES;
```

**`RESRV_MEM`** fait de la place en bas de la zone pour un bloc fixe, mais l'allocation qui suivait partait d'`IALLOC`, peut-être plus haut, et le bloc fixe n'allait pas dans la place réservée. `IALLOC` désigne maintenant cette place.

`src/impl_sys/memory-impl.adb`, ligne 1346 après le lot 5h. **Ancre :** `RESRV_MEM : goto CHERCHE_TROU; end if; (avant return; ON A REUSSI A FAIRE LA RESERVE)`

Bloc à remplacer :
```ada
      goto CHERCHE_TROU; end if;                             --| LE DEGAGEMENT A ECHOUE, ON RECOMMENCE AU FRONT MONTE PAR DEGAGELESMOBILES
```
Bloc à insérer :
```ada
      goto CHERCHE_TROU; end if;                             --| LE DEGAGEMENT A ECHOUE, ON RECOMMENCE AU FRONT MONTE PAR DEGAGELESMOBILES
    Z.all.EZ.IALLOC := B;                                    --| LOT 6A : L'ALLOCATION QUI SUIT PARTIRA DE CE TROU BAS (ELLE PARTAIT
                                                             --| D'IALLOC, PEUT-ETRE PLUS HAUT : LE BLOC FIXE N'Y ALLAIT PAS)
```


## 6a.6 La purge et la recherche par tous moyens

**`GAIN_PAR_PURGE`.** Un bloc purgé ne comptait pas dans l'espace contigu qu'elle mesure : il était traité comme un bloc fixe, sans même remettre le cumul à zéro. Il y compte, et la purge s'arrête dès qu'elle a fait un trou assez grand. `CBFREE` n'est modifié que si l'on purge vraiment.

`src/impl_sys/memory-impl.adb`, ligne 296 après le lot 5h. **Ancre :** `GAIN_PAR_PURGE : goto OK; (après if PURGER then PURGE_BLOC ( Z, H, F ); end if;)`

Bloc à remplacer :
```ada
          goto OK;
```
Bloc à insérer :
```ada
        CUMUL := CUMUL + T;                                  --| LOT 6A : LE BLOC PURGE PREND PART A L'ESPACE CONTIGU (IL ETAIT
        if CUMUL >= NEED and PURGER then                     --| COMPTE COMME UN BLOC FIXE, SANS RAMENER LE CUMUL A ZERO)
          BV := B; CONTIG := CUMUL;
          goto FIN;
        end if;
        goto OK;
```

`src/impl_sys/memory-impl.adb`, ligne 310 après le lot 5h. **Ancre :** `GAIN_PAR_PURGE : UPD_FREE_BYTES ( Z, GAIN );`

Bloc à remplacer :
```ada
  UPD_FREE_BYTES ( Z, GAIN );                                --| S'IL Y A EU GAIN PAR PURGE, MENTIONNER LES OCTETS LIBERES
```
Bloc à insérer :
```ada
  if PURGER then UPD_FREE_BYTES ( Z, GAIN ); end if;         --| LOT 6A : SEULEMENT SI L'ON A PURGE (PURGE_SPACE, QUI NE FAIT QUE MESURER, GONFLAIT CBFREE)
```


**`TROU_PAR_TOUS_MOYENS`** suit maintenant l'ordre du Memory Manager : compaction ; purge, dont le trou est pris s'il suffit (on rendait le gain total et l'indice nul de la compaction) ; compaction de nouveau si la purge a libéré des blocs épars ; enfin la procédure de gain de place, qui n'était appelée que si la purge avait gagné quelque chose.

`src/impl_sys/memory-impl.adb`, lignes 379–382 après le lot 5h. **Ancre :** `TROU_PAR_TOUS_MOYENS : if GAIN >= NEED then (après GAIN_PAR_COMPACTION)`

Bloc à remplacer :
```ada
    if GAIN >= NEED then                                     --| ASSEZ D'ESPACE, C'EST BON
      goto FIN; end if;

    if (GAIN /= 0) and (Z.all.EZ.ARGP /= NULL_ADDRESS) then  --| PAS ENCORE ASSEZ DE PLACE BIEN QUE L'ON AIT GAGNE UN PEU, ON ESSAYE LA RGP S'IL Y EN A UNE
```
Bloc à insérer :
```ada
    if BV /= 0 then                                          --| LOT 6A : LA PURGE A FAIT UN TROU CONTIGU ASSEZ GRAND : C'EST LUI
      B := BV; GAIN := CONTIG;                               --| (ON RENDAIT LE GAIN TOTAL ET LE BLOC DE LA COMPACTION, NUL)
      goto FIN; end if;
    if GAIN /= 0 then                                        --| LOT 6A : DES BLOCS PURGES EPARS : COMPACTER DE NOUVEAU
      GAIN_PAR_COMPACTION ( NEED, Z, B, TRUE, GAIN );
      if GAIN >= NEED then
        goto FIN; end if;
    end if;

    if Z.all.EZ.ARGP /= NULL_ADDRESS then                    --| LOT 6A : LA RGP, QU'IL Y AIT EU UN GAIN PAR PURGE OU NON
```


**`TROU_DE_BLOCS_LIBRES`** prend un trou de la taille exacte : `DECOUPEBLK` le sait depuis le lot 5f.

`src/impl_sys/memory-impl.adb`, ligne 355 après le lot 5h. **Ancre :** `TROU_DE_BLOCS_LIBRES : if TAILLE > REQUIS then`

Bloc à remplacer :
```ada
          if TAILLE > REQUIS then
```
Bloc à insérer :
```ada
          if TAILLE >= REQUIS then                           --| LOT 6A : A LA TAILLE EXACTE AUSSI
```


## 6a.7 Les entrées

**`SET_HANDLE_SIZE`** avait `H :in out HDL` dans l'implantation et `H :HDL` dans la spécification. Les tables de sauts ne vérifient pas les profils. Pour une poignée nulle, le `NEW_HANDLE` fait sur place était perdu. Le profil suit la spécification, et une poignée nulle est une erreur. Une poignée vide reçoit un bloc et garde ses attributs (une ressource purgée et rechargée reste purgeable). Un bloc verrouillé peut grandir sur place.

`src/impl_sys/memory-impl.adb`, ligne 27 après le lot 5h. **Ancre :** `procedure SET_HANDLE_SIZE ( H :in out HDL; NB_BITS :LONG ); --| (10)`

Bloc à remplacer :
```ada
  procedure SET_HANDLE_SIZE             ( H :in out HDL; NB_BITS :LONG );  --| (10)
```
Bloc à insérer :
```ada
  procedure SET_HANDLE_SIZE             ( H :HDL; NB_BITS :LONG );  --| (10) LOT 6A : H EN MODE IN, COMME LA SPECIFICATION
```

`src/impl_sys/memory-impl.adb`, ligne 1146 après le lot 5h. **Ancre :** `procedure SET_HANDLE_SIZE ( H :in out HDL;`

Bloc à remplacer :
```ada
          procedure                               SET_HANDLE_SIZE                         ( H :in out HDL;
```
Bloc à insérer :
```ada
          procedure                               SET_HANDLE_SIZE                         ( H :HDL;
```

`src/impl_sys/memory-impl.adb`, lignes 1156–1174 après le lot 5h. **Ancre :** `SET_HANDLE_SIZE : if ABP = null then --| SI LA POIGNEE EST NIL`

Bloc à remplacer :
```ada
  if ABP = null then                                         --| SI LA POIGNEE EST NIL
    H := NEW_HANDLE( NB_BITS );                              --| LE SET_HANDLE_SIZE REVIENT A FAIRE UN NEW_HANDLE
    return;                                                  --| VITE FAIT
  end if;
  PROLOGUE_HDL( ABP, Z );                                    --| VERIFIER LE BLOC, RETOURNER L'ADRESSE DU MAITRE ET LA ZONE
  if (ABP.all.ATTRS( LOCKED ) or else ABP.all.ATTRS( INROM )) then  --| PAS DE RETAILLE DES BLOCS ROM OU VERROUILLES
    ERR := BLK_IS_LOCKED;
  end if;

  declare
    BLK             : CORPSZONE         renames Z.all.CZ;
  begin
   if ABP.all.ADATA = NULL_ADDRESS then                      --| LA POIGNEE EST VIDE
     IDATA := ALLOCATION_DE_BLOC( NB_BITS, ABP, Z );         --| TENTER D'ALLOUER LE BLOC DEMANDE
     ABP.all.ADATA := PTR( BLK( IDATA )'ADDRESS );           --| SI ON A REUSSI, METTRE L'ADRESSE DE LA PARTIE DONNEES DANS LE ADATA DU MAITRE
   else                                                      --| LA POIGNEE N'EST PAS VIDE
     SET_SIZE( Z, ABP.all.ADATA, ABP, NB_BITS );             --| LA RETAILLER
   end if;
 end;
```
Bloc à insérer :
```ada
  if ABP = null then                                         --| LOT 6A : POIGNEE NULLE : ERREUR (LE NEW_HANDLE FAIT ICI ETAIT PERDU,
    ERREUR( HDL_IS_NIL );                                    --| H ETANT EN MODE IN DANS LA SPECIFICATION)
  end if;
  PROLOGUE_HDL( ABP, Z );                                    --| VERIFIER LE BLOC, RETOURNER L'ADRESSE DU MAITRE ET LA ZONE
  if ABP.all.ATTRS( INROM ) then                             --| PAS DE RETAILLE DES BLOCS ROM ; UN BLOC VERROUILLE PEUT
    ERREUR( BLK_IS_LOCKED );                                 --| CROITRE SUR PLACE (SET_SIZE)
  end if;

  if ABP.all.ADATA = NULL_ADDRESS then                       --| LA POIGNEE EST VIDE
    declare
      ATTRS         : constant HDL_ATTRS          := ABP.all.ATTRS;  --| LOT 6A : GARDES (L'ALLOCATION LES REMET A FAUX)
    begin
      IDATA := ALLOCATION_DE_BLOC( NB_BITS, ABP, Z );        --| TENTER D'ALLOUER LE BLOC DEMANDE (QUI REMPLIT LE MAITRE)
      ABP.all.ATTRS := ATTRS;
    end;
    if IDATA = 0 then ERREUR( MEMORY_FULL ); end if;         --| LOT 6A : (BLK( 0 ) : CONSTRAINT_ERROR)
  else                                                       --| LA POIGNEE N'EST PAS VIDE
    SET_SIZE( Z, ABP.all.ADATA, ABP, NB_BITS );              --| LA RETAILLER
```


**Allocations impossibles.** `NEW_HANDLE` rendait `null` (aucun appelant ne le teste), `NEW_PTR`, `NEW_ZONE` et `REALLOC_HANDLE` prenaient l'adresse de `CZ( 0 )`, et `CORPS_HDL_SUPPLEMENTAIRES` (`MORE_MASTERS`) chaînait des maîtres à partir de l'indice 0. Tous lèvent `STORAGE_ERROR`. `REALLOC_HANDLE` vide la poignée avant d'allouer : elle désignait le bloc libéré si l'allocation échouait.

`src/impl_sys/memory-impl.adb`, ligne 806 après le lot 5h. **Ancre :** `NEW_HANDLE : return null;`

Bloc à remplacer :
```ada
    return null;                                             --| RETOURNER UN POINTEUR VIDE
```
Bloc à insérer :
```ada
    ERREUR( MEMORY_FULL );                                   --| LOT 6A : STORAGE_ERROR (LA POIGNEE NULLE RENDUE N'ETAIT TESTEE
                                                             --| NULLE PART : L'APPELANT LA DEREFERENCAIT)
```

`src/impl_sys/memory-impl.adb`, ligne 1238 après le lot 5h. **Ancre :** `NEW_PTR : IB := ALLOCATION_DE_BLOC ( NB_BITS, null, Z );`

Bloc à remplacer :
```ada
  IB := ALLOCATION_DE_BLOC ( NB_BITS, null, Z );             --| ALLOUER LE BLOC DEMAND
```
Bloc à insérer :
```ada
  IB := ALLOCATION_DE_BLOC ( NB_BITS, null, Z );             --| ALLOUER LE BLOC DEMAND
  if IB = 0 then ERREUR( MEMORY_FULL ); end if;              --| LOT 6A : (CZ( 0 ) : CONSTRAINT_ERROR)
```

`src/impl_sys/memory-impl.adb`, ligne 623 après le lot 5h. **Ancre :** `NEW_ZONE : IZ := ALLOCATION_DE_BLOC( NB_BITS, null, CUR_ZONE );`

Bloc à remplacer :
```ada
  IZ     := ALLOCATION_DE_BLOC( NB_BITS, null, CUR_ZONE );   --| FAIRE L'ALLOCATION DU BLOC FIXE POUR CETTE ZONE
```
Bloc à insérer :
```ada
  IZ     := ALLOCATION_DE_BLOC( NB_BITS, null, CUR_ZONE );   --| FAIRE L'ALLOCATION DU BLOC FIXE POUR CETTE ZONE
  if IZ = 0 then ERREUR( MEMORY_FULL ); end if;              --| LOT 6A
```

`src/impl_sys/memory-impl.adb`, ligne 586 après le lot 5h. **Ancre :** `CORPS_HDL_SUPPLEMENTAIRES : IPMX := ALLOCATION_DE_BLOC ( NB_BITS, null, Z );`

Bloc à remplacer :
```ada
  IPMX := ALLOCATION_DE_BLOC ( NB_BITS, null, Z );           --| FAIRE L'ALLOCATION DU BLOC (EXCEPTION MEMORY_FULL SI ECHEC)
```
Bloc à insérer :
```ada
  IPMX := ALLOCATION_DE_BLOC ( NB_BITS, null, Z );           --| FAIRE L'ALLOCATION DU BLOC (EXCEPTION MEMORY_FULL SI ECHEC)
  if IPMX = 0 then ERREUR( MEMORY_FULL ); end if;            --| LOT 6A : C'EST FAIT (FREEPM( Z, 0 ) : CONSTRAINT_ERROR)
```

`src/impl_sys/memory-impl.adb`, lignes 1217–1224 après le lot 5h. **Ancre :** `REALLOC_HANDLE : if ABP = null then ERR := NO_REL_BLK; end if;`

Bloc à remplacer :
```ada
  if ABP = null then ERR := NO_REL_BLK; end if;              --| SI LA POIGNEE EST NIL, UNE ERREUR SE PRODUIT
  PROLOGUE_HDL ( ABP, Z );                                   --| VERIFIER LE BLOC, RETOURNER LA ZONE
  if ABP.all.ATTRS(LOCKED) or else ABP.all.ATTRS(INROM) then  --| POUR UNE POIGNEE POINTANT UN BLOC DE ROM OU.LOCKED
    ERR := BLK_IS_LOCKED;                                    --| PAS DE REALLOCATION POSSIBLE
  end if;
  if ABP.all.ADATA /= NULL_ADDRESS then DETRUIRE_BLK ( ABP.all.ADATA, Z ); end if;  --| S'IL EXISTE DES DONNEES DERRIERE, LES DETRUIRE
  IB := ALLOCATION_DE_BLOC ( NB_BITS, ABP, Z );
  ABP.all.ADATA := PTR( Z.all.CZ(IB)'ADDRESS );              --| TENTER D'ALLOUER LE BLOC DEMANDE
```
Bloc à insérer :
```ada
  if ABP = null then ERREUR( HDL_IS_NIL ); end if;           --| SI LA POIGNEE EST NIL, UNE ERREUR SE PRODUIT
  PROLOGUE_HDL ( ABP, Z );                                   --| VERIFIER LE BLOC, RETOURNER LA ZONE
  if ABP.all.ATTRS(LOCKED) or else ABP.all.ATTRS(INROM) then  --| POUR UNE POIGNEE POINTANT UN BLOC DE ROM OU.LOCKED
    ERREUR( BLK_IS_LOCKED );                                 --| PAS DE REALLOCATION POSSIBLE
  end if;
  if ABP.all.ADATA /= NULL_ADDRESS then                      --| S'IL EXISTE DES DONNEES DERRIERE, LES DETRUIRE
    DETRUIRE_BLK ( ABP.all.ADATA, Z );
    ABP.all.ADATA := NULL_ADDRESS;                           --| LOT 6A : POIGNEE VIDE SI L'ALLOCATION ECHOUE (ELLE DESIGNAIT LE BLOC LIBERE)
  end if;
  IB := ALLOCATION_DE_BLOC ( NB_BITS, ABP, Z );              --| TENTER D'ALLOUER LE BLOC DEMANDE (QUI REMPLIT LE MAITRE)
  if IB = 0 then ERREUR( MEMORY_FULL ); end if;              --| LOT 6A : (CZ( 0 ) : CONSTRAINT_ERROR)
```


**`NEW_EMPTY_HANDLE`** faisait sa validation de déverminage après le `return` (avertissement « code inaccessible »).

`src/impl_sys/memory-impl.adb`, lignes 774–776 après le lot 5h. **Ancre :** `NEW_EMPTY_HANDLE : return TO_HDL( H );`

Bloc à remplacer :
```ada
  return TO_HDL( H );                                        --| ON RETOURNE LE POINTEUR D ENTETE SOUS FORME DE HDL (ACCES PTR)

  if DEBUG then VALIDATION_ZONE( CUR_ZONE, "NEW_EMPTY_HANDLE SORTIE" ); end if;
```
Bloc à insérer :
```ada
  Z.all.EZ.CHDLS := Z.all.EZ.CHDLS + 1;                      --| UNE POIGNEE DE PLUS

  if DEBUG then VALIDATION_ZONE( CUR_ZONE, "NEW_EMPTY_HANDLE SORTIE" ); end if;  --| LOT 6A : AVANT LE RETURN (ELLE ETAIT APRES, JAMAIS FAITE)

  return TO_HDL( H );                                        --| ON RETOURNE LE POINTEUR D ENTETE SOUS FORME DE HDL (ACCES PTR)
```


**`MAX_BLOCK`, `MAX_MEM`, `COMPACT_MEM`** rendaient la taille du plus grand bloc libre, en-tête comprise. Ils rendent la taille allouable : `NEW_HANDLE( MAX_MEM )` réussit.

`src/impl_sys/memory-impl.adb`, ligne 1296 après le lot 5h. **Ancre :** `MAX_BLOCK : return S_IN_BITS( GAIN );`

Bloc à remplacer :
```ada
  return S_IN_BITS( GAIN );
```
Bloc à insérer :
```ada
  if GAIN = 0 then return 0; end if;
  return S_IN_BITS( GAIN - 1 );                              --| LOT 6A : LA TAILLE ALLOUABLE, SANS L'EN-TETE DU BLOC
```

`src/impl_sys/memory-impl.adb`, ligne 1305 après le lot 5h. **Ancre :** `MAX_MEM : NB_BITS := S_IN_BITS( GAIN );`

Bloc à remplacer :
```ada
  NB_BITS := S_IN_BITS( GAIN );
```
Bloc à insérer :
```ada
  if GAIN = 0 then NB_BITS := 0; else NB_BITS := S_IN_BITS( GAIN - 1 ); end if;  --| LOT 6A : LA TAILLE ALLOUABLE
```

`src/impl_sys/memory-impl.adb`, ligne 1315 après le lot 5h. **Ancre :** `COMPACT_MEM : return S_IN_BITS( GAIN );`

Bloc à remplacer :
```ada
  return S_IN_BITS( GAIN );
```
Bloc à insérer :
```ada
  if GAIN = 0 then return 0; end if;
  return S_IN_BITS( GAIN - 1 );                              --| LOT 6A : LA TAILLE ALLOUABLE
```


## 6a.8 L'interface : `memory.adb`

**`TABLES.SET_HANDLE_SIZE`** passait par `REALLOC_HANDLE` pour une table vide (purgée) : c'était refusé si elle était verrouillée, et ses attributs étaient remis à faux. Elle appelle toujours `SET_HANDLE_SIZE`.

`src/api_bdy/memory.adb`, lignes 717–721 après le lot 5h. **Ancre :** `TABLES.SET_HANDLE_SIZE : if H.all = null then --| HDL VIDE`

Bloc à remplacer :
```ada
    if H.all = null then                                     --| HDL VIDE
      MEMORY.REALLOC_HANDLE ( TEMP, OBJ'SIZE );              --| REALLOCATION PLUTOT QUE RETAILLE
    else                                                     --| HDL NON VIDE
      MEMORY.SET_HANDLE_SIZE( TEMP, OBJ'SIZE );              --| RETAILLE
    end if;
```
Bloc à insérer :
```ada
    MEMORY.SET_HANDLE_SIZE( TEMP, OBJ'SIZE );                --| LOT 6A : RETAILLE, OU ALLOCATION D'UNE POIGNEE VIDE (PURGEE) QUI
                                                             --| GARDE SES ATTRIBUTS (REALLOC_HANDLE ETAIT REFUSE SI ELLE ETAIT
                                                             --| VERROUILLEE, ET UNE RESSOURCE RECHARGEE N'ETAIT PLUS PURGEABLE)
```


**`TABLES.REALLOC_HANDLE`** détruisait la poignée (`DISPOS_HANDLE` : son maître retournait à la liste libre) avant de la réallouer. Personne ne l'appelait encore. `REALLOC_HANDLE` libère lui-même les anciennes données.

`src/api_bdy/memory.adb`, lignes 746–749 après le lot 5h. **Ancre :** `TABLES.REALLOC_HANDLE : if H.all /= null then --| LA HDL N'EST PAS VIDE`

Bloc à remplacer :
```ada
    if H.all /= null then                                    --| LA HDL N'EST PAS VIDE
      MEMORY.DISPOS_HANDLE ( TEMP );                         --| S'EN DEBARRASSER SANS SE PREOCCUPER DU CONTENU
    end if;
    MEMORY.REALLOC_HANDLE ( TEMP, OBJ'SIZE );                --| REALLOUER A LA TAILLE NECESSAIRE
```
Bloc à insérer :
```ada
    MEMORY.REALLOC_HANDLE ( TEMP, OBJ'SIZE );                --| LOT 6A : REALLOC_HANDLE LIBERE LUI-MEME LES ANCIENNES DONNEES ;
                                                             --| DISPOS_HANDLE, AVANT, RENDAIT LE MAITRE A LA LISTE LIBRE
```


**`GZ_SAVE_HND`** (le bloc qu'une procédure de gain de place ne doit pas libérer) lisait `GZ_ROOT_HDL` dans la partie privée de la spécification. Dans une application, c'est une copie qui restait nulle : sa procédure de gain de place aurait pu libérer le bloc en cours de retaille. Il passe par la table de sauts, entrée 29.

`src/api/memory.ads`, ligne 103 après le lot 5h. **Ancre :** `function GZ_SAVE_HND return HDL;`

Bloc à remplacer :
```ada
  function  GZ_SAVE_HND                                                                   return HDL;  --| BLOC RELOGEABLE A NE PAS BOUGER AVEC GROW_ZONE
```
Bloc à insérer :
```ada
  function  GZ_SAVE_HND                                                                   return HDL;  --| (29) BLOC RELOGEABLE A NE PAS BOUGER AVEC GROW_ZONE (LOT 6A : PAR LA TABLE)
```

`src/api_bdy/memory.adb`, ligne 12 après le lot 5h. **Ancre :** `subtype MEMORY_TOC is DISPATCH.TOC ( 0..28 );`

Bloc à remplacer :
```ada
  subtype MEMORY_TOC                    is DISPATCH.TOC ( 0..28 );  --|  MODELE DE LA TABLE DES SAUTS POUR L UNITE MEMORY
```
Bloc à insérer :
```ada
  subtype MEMORY_TOC                    is DISPATCH.TOC ( 0..29 );  --|  MODELE DE LA TABLE DES SAUTS POUR L UNITE MEMORY
```

`src/api_bdy/memory.adb`, lignes 508–511 après le lot 5h. **Ancre :** `function GZ_SAVE_HND return HDL is`

Bloc à remplacer :
```ada
function GZ_SAVE_HND return HDL is
begin
  return GZ_ROOT_HDL;
end GZ_SAVE_HND;
```
Bloc à insérer :
```ada
function GZ_SAVE_HND return HDL is                           --| (29) LOT 6A : PAR LA TABLE ; DANS UNE APPLICATION,
                                                             --| GZ_ROOT_HDL EST UNE COPIE QUI RESTAIT NULLE
  JMP_TBL : MEMORY_TOC; for JMP_TBL use at ADRS_TOC( NUMERO_UNITE_MEMORY );

  function JMP_GZ_SAVE_HND return HDL;
  pragma INTERFACE ( ADA, JMP_GZ_SAVE_HND ); for JMP_GZ_SAVE_HND use at JMP_TBL( 29 );

begin return JMP_GZ_SAVE_HND; end GZ_SAVE_HND;
pragma INLINE( GZ_SAVE_HND );
```

`src/impl_sys/memory-impl.adb`, ligne 50 après le lot 5h. **Ancre :** `procedure MOVE_HHI ( H :HDL ); --| (28)`

Bloc à remplacer :
```ada
  procedure MOVE_HHI                    ( H :HDL );          --| (28)
```
Bloc à insérer :
```ada
  procedure MOVE_HHI                    ( H :HDL );          --| (28)
  function  GZ_SAVE_HND                                                                   return HDL;  --| (29) LOT 6A
```

`src/impl_sys/memory-impl.adb`, ligne 55 après le lot 5h. **Ancre :** `MEMORY_TOC :constant DISPATCH.TOC ( 0..28 ) := (`

Bloc à remplacer :
```ada
  MEMORY_TOC        :constant DISPATCH.TOC ( 0..28 ) := (    --| TABLE DE SAUT
```
Bloc à insérer :
```ada
  MEMORY_TOC        :constant DISPATCH.TOC ( 0..29 ) := (    --| TABLE DE SAUT
```

`src/impl_sys/memory-impl.adb`, ligne 70 après le lot 5h. **Ancre :** `28 => IMPL.MOVE_HHI'ADDRESS`

Bloc à remplacer :
```ada
                    28 => IMPL.MOVE_HHI'ADDRESS
```
Bloc à insérer :
```ada
                    28 => IMPL.MOVE_HHI'ADDRESS,            29 => IMPL.GZ_SAVE_HND'ADDRESS  --| LOT 6A
```


## Essais

- **`scripts/essai_memory.sh`** : la campagne de 6a.9, sur le code livré.
- **`tout.sh`** : les 40 scénarios (`arret`, `barres` et `refus` finissent sur le code 0, les autres restent vivants), les persistances 2 à 7 (code 0 aux deux sessions) et le catalogue (63 puis 11 contrôles réussis).
- **Consoles** : seules les deux exceptions voulues de Bonjour (touche E, scénarios `application` et `multiprogramme`) ; aucune alerte `BUREAU :`, aucun message de `VALIDATION_ZONE`.
- **Place libre** : après le lancement et la fin de Bonjour, la zone d'origine retrouve exactement sa place libre (`ZONE ORIGINE : 15558720 -> 15558720 OCTETS LIBRES`, scénario `application`).

## Reste

- **`MOVE_HHI`** est vide. `MoveHHi` monte un bloc relogeable en haut de la zone avant qu'on le verrouille longtemps, pour ne pas la morceler. Personne ne l'appelle.
- **La procédure d'avertissement de purge** (`PURGE_PROC`) n'est jamais appelée. Le Resource Manager du Macintosh s'en sert pour écrire une ressource modifiée avant qu'elle soit purgée. À vérifier à la revue de `RESOURCES` : une ressource purgeable modifiée peut-elle perdre ses modifications ?
- **`MEM_ERROR`** (la `MemError` du Macintosh) n'existe pas : une application ne peut pas lire `ERR`. Les exceptions suffisent pour l'instant ; l'ajouter supposerait de remettre `ERR` à `NO_ERR` à chaque entrée.
- **Unités** : `GET_PTR_SIZE` et `MAX_BLOCK` rendent des bits, `GET_HANDLE_SIZE` et `FREE_MEM` des octets (c'est la spécification d'origine).
- **`VALIDATION_ZONE`** (déverminage, `DEBUG`) contrôle peu de choses : on pourrait y reprendre les contrôles de `MEMORY.CONTROLE`.
- `IALLOC` reste une indication fragile par nature : toute nouvelle opération qui fait grandir un bloc doit appeler `RECADRE_IALLOC`. Le banc le vérifie après chaque opération.
- L'avertissement GNAT sur `RAM use at RAM_BASE` (§ 6 de l'état des lieux) est inchangé.
