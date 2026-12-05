# KALINDA — Lot 6a : le banc de torture de `MEMORY`

Base : lot 5h. Patch : `KALINDA_LOT_6A.patch`. Les numéros de ligne se rapportent à l'état après le lot 5h ; dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture. Début du texte : `KALINDA_LOT_6A.md`.

## 6a.9 Le banc de torture : `scripts/essai_memory.sh`

`scripts/essai_memory.sh [GRAINES] [OPERATIONS] [ZONE_KO]` construit `essai_memory` dans `build_essai_memory`, puis le lance sur les graines 1 à `GRAINES` (50, 4 000 opérations et 64 Ko par défaut). Il n'a besoin ni d'écran ni de volume, et il compile `MEMORY` tel qu'il est dans le système. Le banc est compilé en Ada 2012, parce que le contrôle est une unité enfant de `MEMORY` (les unités enfants n'existent pas en Ada 83) : c'est un outil de l'hôte, comme les scripts.

**Le pilote** (`src/essais/essai_memory.adb`, seulement dans le patch) crée une zone, puis tire au hasard, avec une graine fixe donc reproductible, des opérations sur 120 cases :
- poignées et blocs fixes créés, détruits, retaillés ; poignées vidées, réallouées, verrouillées, rendues purgeables ;
- une case sur quatre est une table (`MEMORY.TABLES`, l'interface typée qu'emploie le système) ;
- compaction, purge, `MAX_MEM`, `MAX_BLOCK`, `PURGE_SPACE`, `MORE_MASTERS` ;
- les tailles vont de 1 octet au sixième de la zone, qui se remplit souvent : `STORAGE_ERROR` est alors attendu, et le bloc doit rester intact ;
- les graines impaires ont une procédure de gain de place (`ESSAI_MEMORY_RGP`, de niveau bibliothèque puisqu'elle est appelée par son adresse), qui relâche un coussin ;
- d'abord, les erreurs d'usage sont essayées : exception et code attendus, zone intacte.

Un modèle témoin garde la taille et le motif de chaque bloc. Après chaque opération, chaque bloc doit avoir sa taille et son contenu, un bloc purgé doit avoir été purgeable et non verrouillé, un bloc fixe ou verrouillé ne doit pas avoir bougé. La zone doit être cohérente pour `MEMORY.CONTROLE.VERIFIE` :
- la chaîne des blocs finit exactement sur le bloc de fin, qui désigne sa zone ;
- chaque bloc relogeable a un maître alloué, qui le désigne, de la même zone ; et chaque maître alloué désigne un bloc qui le désigne en retour ;
- la liste des maîtres libres a autant d'éléments que les blocs de maîtres en contiennent ; `CHDLS` compte les maîtres alloués, et ce sont les poignées du modèle ;
- `IALLOC` est une frontière de bloc ;
- `CBFREE` est la somme des blocs libres.

Au premier défaut, il affiche l'opération, le défaut et la carte de la zone (`L` libre, `F` fixe, `R` relogeable, `V` verrouillé, `P` purgeable, suivis de la taille en en-têtes), et rend le code 1 (2 pour une exception).

```
GRAINE 13 ITERATION 126 APRES SET_HANDLE_SIZE 46 -> 8646 CASE 90
  ZONE : MAITRE EN 6 VERS UN BLOC QUI N'EST PAS LE SIEN
  IALLOC=1385 1F33 34F5 39F33 72F3 75F2 77F2 79L1 80F5 85F4 89F2 91F9 100F3 103F33 136F33 169F5 174R4 …
```

**Résultats.** Avec le `MEMORY` du lot 5h (le pilote sans la phase des erreurs, dont les constantes n'existaient pas), les dix premières graines échouent dès la création : `CBFREE` est faux de 32 octets. Ce contrôle retiré, elles échouent toutes avant la 34e opération : un bloc fixe agrandi écrase la zone (`SET_PTR_SIZE` de 13 à 82 octets, puis une en-tête de taille 1 262 763 318), `TABLES.REALLOC_HANDLE` lève `CONSTRAINT_ERROR`, la taille d'une poignée n'est pas tenue (90 au lieu de 83 octets), `GET_HANDLE_SIZE` d'une poignée vide est une violation d'accès. Avec ce lot :

| Graines | Opérations | Zone | Échecs |
|---:|---:|---:|---:|
| 300 | 5 000 | 64 Ko | 0 |
| 300 | 5 000 | 16 Ko | 0 |
| 60 | 20 000 | 256 Ko | 0 |

Soit 4,2 millions d'opérations, en dix minutes. Par exemple, la graine 7 (256 Ko, 20 000 opérations) trouve la zone pleine 1 568 fois, voit 1 152 blocs purgés et appelle 984 fois la procédure de gain de place.

Couverture (gcov, seize passages) : toutes les lignes de l'allocation, de la retaille, du dégagement, de la purge, de la compaction et de la recherche par tous moyens sont exécutées. Restent les erreurs « zone abîmée » et « ROM », `MOVE_HHI` (vide) et les routines de la zone courante.

`src/essais/memory-controle.ads` et `src/essais/memory-controle.adb` (fichiers nouveaux) :
```ada
--        MEMORY.CONTROLE               CONTROLE COMPLET D'UNE ZONE (BANC ESSAI_MEMORY, HORS SYSTEME)
--
--        UNITE ENFANT : ELLE VOIT LA PARTIE PRIVEE DE MEMORY (EN-TETES DE BLOCS, ENTETE DE ZONE). C'EST UN OUTIL DE
--        L'HOTE, COMPILE EN ADA 95 (LES UNITES ENFANTS N'EXISTENT PAS EN ADA 83) ; LE SYSTEME NE L'UTILISE PAS.

          package             MEMORY.CONTROLE     is

  function  VERIFIE             ( Z :ZONE; NB_POIGNEES :LONG := -1 )  return STRING;  --| "" SI LA ZONE EST COHERENTE, SINON LE PREMIER DEFAUT
  function  OCTETS_PAR_ENTETE                                           return LONG;  --| TAILLE D'UNE EN-TETE DE BLOC
  function  LIBRE_REEL          ( Z :ZONE )                             return SBYTES;  --| SOMME DES BLOCS LIBRES (EN-TETES COMPRISES)
  function  IMAGE_ZONE          ( Z :ZONE )                             return STRING;  --| LA SUITE DES BLOCS, POUR LE DIAGNOSTIC

end       MEMORY.CONTROLE;
```
```ada
--        MEMORY.CONTROLE               CORPS

with UNCHECKED_CONVERSION;

          package body        MEMORY.CONTROLE     is

  function  EN_A_BP_HDR         is new UNCHECKED_CONVERSION( ADDRESS, A_BP_HDR );
  function  EN_ADRESSE          is new UNCHECKED_CONVERSION( A_BP_HDR, ADDRESS );

  HB                            : constant LONG               := BP_HDR'SIZE / STORAGE_UNIT;


  function  OCTETS_PAR_ENTETE   return LONG is
  begin
    return HB;
  end OCTETS_PAR_ENTETE;


  function  IMG                 ( N :LONG ) return STRING is
    S                           : constant STRING             := LONG'IMAGE( N );
  begin
    return S( S'FIRST + 1 .. S'LAST );
  end IMG;


  function  LIBRE_REEL          ( Z :ZONE ) return SBYTES is
    I                           : IHDR                        := 1;
    S                           : SBYTES                      := 0;
  begin
    while I < Z.all.EZ.ILIMIT loop
      if Z.all.CZ( I ).TYP = FREE_BLK then
        S := S + SBYTES( Z.all.CZ( I ).PHY_HSIZE ) * SBYTES( HB );
      end if;
      I := I + IHDR( Z.all.CZ( I ).PHY_HSIZE );
    end loop;
    return S;
  end LIBRE_REEL;


  function  IMAGE_ZONE          ( Z :ZONE ) return STRING is
    function SUITE ( I :IHDR; N :NATURAL ) return STRING is
      B                         : BP_HDR                      renames Z.all.CZ( I );
      function T return STRING is
      begin
        case B.TYP is
          when FREE_BLK  => return "L";
          when FIX_BLK   => return "F";
          when REL_BLK   =>
            if B.H_NEXT_FREE /= null and then B.H_NEXT_FREE.all.ATTRS( LOCKED ) then return "V"; end if;
            if B.H_NEXT_FREE /= null and then B.H_NEXT_FREE.all.ATTRS( PURGEABLE ) then return "P"; end if;
            return "R";
          when others    => return "?";
        end case;
      end T;
    begin
      if I >= Z.all.EZ.ILIMIT or N > 400 then
        return "|" & IMG( LONG( I ) );
      end if;
      if B.PHY_HSIZE <= 0 then
        return " " & IMG( LONG( I ) ) & T & "0!";
      end if;
      return " " & IMG( LONG( I ) ) & T & IMG( LONG( B.PHY_HSIZE ) ) & SUITE( I + IHDR( B.PHY_HSIZE ), N + 1 );
    end SUITE;
  begin
    return "IALLOC=" & IMG( LONG( Z.all.EZ.IALLOC ) ) & SUITE( 1, 0 );
  end IMAGE_ZONE;


  function  VERIFIE             ( Z :ZONE; NB_POIGNEES :LONG := -1 ) return STRING is
    I                           : IHDR                        := 1;
    IALLOC_VU                   : BOOLEAN                     := Z.all.EZ.IALLOC = 0 or Z.all.EZ.IALLOC = Z.all.EZ.ILIMIT;
    LIBRE                       : SBYTES                      := 0;
    MAITRES, MAITRES_LIBRES     : LONG                        := 0;
    H                           : A_BP_HDR;
  begin
    if Z.all.EZ.ILIMIT < 2 or Z.all.EZ.ILIMIT > Z.all.LAST then
      return "ILIMIT HORS ZONE";
    end if;
    if Z.all.CZ( Z.all.EZ.ILIMIT ).TYP /= FIX_BLK or Z.all.CZ( Z.all.EZ.ILIMIT ).Z /= Z then
      return "BLOC DE FIN ABIME";
    end if;

    while I < Z.all.EZ.ILIMIT loop                           --| LES BLOCS, DE PROCHE EN PROCHE
      declare
        B                       : BP_HDR                      renames Z.all.CZ( I );
        T                       : constant LONG               := LONG( B.PHY_HSIZE );
        LIEU                    : constant STRING             := " EN " & IMG( LONG( I ) );
      begin
        if I = Z.all.EZ.IALLOC then IALLOC_VU := TRUE; end if;
        if T <= 0 or else LONG( I ) + T > LONG( Z.all.EZ.ILIMIT ) then
          return "TAILLE" & LONG'IMAGE( T ) & LIEU;
        end if;
        case B.TYP is
          when FREE_BLK =>
            LIBRE := LIBRE + SBYTES( T ) * SBYTES( HB );
          when FIX_BLK =>
            if B.Z /= Z then return "FIXE SANS SA ZONE" & LIEU; end if;
            if LONG( B.ESPACE_VIDE ) >= HB then return "VIDE FIXE" & LIEU; end if;
            declare                                          --| UN BLOC DE MAITRES ?
              TOUS                : BOOLEAN                   := T - 1 = Z.all.EZ.QUOTA;  --| UN BLOC DE QUOTA MAITRES (MORE_MASTERS)
              N, NL               : LONG                      := 0;
            begin
              for J in I + 1 .. I + IHDR( T - 1 ) loop
                if not Z.all.CZ( J ).TYP'VALID or else Z.all.CZ( J ).PHY_HSIZE /= 1 then TOUS := FALSE; exit; end if;
                case Z.all.CZ( J ).TYP is
                  when MAST      => N  := N + 1;
                  when FREE_MAST => NL := NL + 1;
                  when others    => TOUS := FALSE;
                end case;
                exit when not TOUS;
              end loop;
              if TOUS then
                MAITRES := MAITRES + N; MAITRES_LIBRES := MAITRES_LIBRES + NL;
                for J in I + 1 .. I + IHDR( T - 1 ) loop
                  declare
                    M             : BP_HDR                    renames Z.all.CZ( J );
                  begin
                    if M.TYP = MAST then
                      if M.Z /= Z then return "MAITRE SANS SA ZONE EN " & IMG( LONG( J ) ); end if;
                      if M.ADATA /= NULL_ADDRESS and not M.ATTRS( INROM ) then
                        H := EN_A_BP_HDR( OFFSET_ADDRESS( M.ADATA, -INT( HB ) ) );
                        if H.all.TYP /= REL_BLK or else EN_ADRESSE( H.all.H_NEXT_FREE ) /= Z.all.CZ( J )'ADDRESS then
                          return "MAITRE EN " & IMG( LONG( J ) ) & " VERS UN BLOC QUI N'EST PAS LE SIEN";
                        end if;
                      end if;
                    end if;
                  end;
                end loop;
              end if;
            end;
          when REL_BLK =>
            if B.Z /= Z then return "RELOGEABLE SANS SA ZONE" & LIEU; end if;
            if LONG( B.ESPACE_VIDE ) >= HB then return "VIDE RELOGEABLE" & LIEU; end if;
            H := B.H_NEXT_FREE;
            if H = null then return "RELOGEABLE SANS MAITRE" & LIEU; end if;
            if H.all.TYP /= MAST then return "MAITRE NON ALLOUE" & LIEU; end if;
            if H.all.ADATA /= Z.all.CZ( I + 1 )'ADDRESS then return "MAITRE NE POINTE PAS SUR SON BLOC" & LIEU; end if;
            if H.all.Z /= Z then return "MAITRE D'UNE AUTRE ZONE" & LIEU; end if;
          when others =>
            return "TYPE MAITRE AU NIVEAU DES BLOCS" & LIEU;
        end case;
        I := I + IHDR( T );
      end;
    end loop;
    if I /= Z.all.EZ.ILIMIT then return "CHAINE DES BLOCS NE FINIT PAS SUR ILIMIT"; end if;
    if not IALLOC_VU then return "IALLOC" & IHDR'IMAGE( Z.all.EZ.IALLOC ) & " N'EST PAS UNE FRONTIERE DE BLOC"; end if;

    declare                                                  --| LA LISTE DES MAITRES LIBRES
      N                         : LONG                        := 0;
    begin
      H := Z.all.EZ.H_LIBRE;
      while H /= null loop
        if H.all.TYP /= FREE_MAST then return "MAITRE LIBRE MAL MARQUE"; end if;
        N := N + 1;
        if N > 1_000_000 then return "LISTE DES MAITRES LIBRES EN BOUCLE"; end if;
        H := H.all.H_NEXT_FREE;
      end loop;
      if N /= MAITRES_LIBRES then
        return "MAITRES LIBRES : LISTE" & LONG'IMAGE( N ) & " /= BLOCS" & LONG'IMAGE( MAITRES_LIBRES );
      end if;
    end;
    if MAITRES /= Z.all.EZ.CHDLS then
      return "CHDLS" & LONG'IMAGE( Z.all.EZ.CHDLS ) & " /= MAITRES" & LONG'IMAGE( MAITRES );
    end if;
    if NB_POIGNEES >= 0 and MAITRES /= NB_POIGNEES then
      return "POIGNEES" & LONG'IMAGE( MAITRES ) & " /= ATTENDUES" & LONG'IMAGE( NB_POIGNEES );
    end if;
    if LIBRE /= Z.all.EZ.CBFREE then
      return "CBFREE" & SBYTES'IMAGE( Z.all.EZ.CBFREE ) & " /= LIBRE REEL" & SBYTES'IMAGE( LIBRE );
    end if;
    return "";
  end VERIFIE;

end       MEMORY.CONTROLE;
```

`src/essais/essai_memory_rgp.ads` et `.adb` (fichiers nouveaux) :
```ada
--        ESSAI_MEMORY_RGP              PROCEDURE DE GAIN DE PLACE DU BANC ESSAI_MEMORY (NIVEAU BIBLIOTHEQUE : APPELEE PAR
--                                      SON ADRESSE, ELLE N'A PAS DE LIEN STATIQUE)

with TYPES, MEMORY;
use  TYPES;

          package             ESSAI_MEMORY_RGP    is

  COUSSIN                       : MEMORY.HDL                  := null;  --| LA RESERVE QUE LA PROCEDURE RELACHE
  APPELS                        : LONG                        := 0;

  function  GAGNE_DE_LA_PLACE   ( NEED :MEMORY.SBYTES ) return MEMORY.SBYTES;  --| REND LA PLACE LIBEREE (0 SI PLUS RIEN)

end       ESSAI_MEMORY_RGP;
```
```ada
--        ESSAI_MEMORY_RGP              CORPS

          package body        ESSAI_MEMORY_RGP    is

  function  GAGNE_DE_LA_PLACE   ( NEED :MEMORY.SBYTES ) return MEMORY.SBYTES is
    use type MEMORY.HDL;
    T                           : MEMORY.SBYTES;
  begin
    APPELS := APPELS + 1;
    if COUSSIN = null or else COUSSIN = MEMORY.GZ_SAVE_HND then
      return 0;
    end if;
    T := MEMORY.GET_HANDLE_SIZE( COUSSIN );
    MEMORY.DISPOS_HANDLE( COUSSIN );                         --| UNE PROCEDURE DE GAIN DE PLACE NE FAIT QUE LIBERER
    return T;
  end GAGNE_DE_LA_PLACE;

end       ESSAI_MEMORY_RGP;
```

`scripts/essai_memory.sh` (fichier nouveau) :
```bash
#!/bin/bash
#         BANC DE TORTURE DE MEMORY (HORS SYSTEME)
#         USAGE : scripts/essai_memory.sh [NB_GRAINES] [ITERATIONS] [TAILLE_ZONE_KO]
#         CONSTRUIT essai_memory (ADA 2012 POUR LE BANC ; MEMORY TEL QU'IL EST DANS LE SYSTEME), PUIS LE LANCE SUR
#         LES GRAINES 1 .. NB_GRAINES. CODE DE SORTIE 0 SI TOUTES PASSENT.

cd $(dirname $0)/..
NB=${1:-50}; IT=${2:-4000}; KO=${3:-64}
mkdir -p build_essai_memory
( cd build_essai_memory && gnatmake -q -g -gnat2012 -gnatws \
    -aI../src/essais -aI../src -aI../src/api -aI../src/api_bdy -aI../src/impl_sys -aI../src/hide -aI../src/x86_64_linux \
    ../src/essais/essai_memory.adb -o ../essai_memory ) || exit 3
ECHECS=0
for G in $(seq 1 $NB); do
  if ! ./essai_memory $G $IT $KO > /tmp/essai_memory_$G.txt 2>&1; then
    ECHECS=$((ECHECS+1)); head -3 /tmp/essai_memory_$G.txt | cut -c1-300
  fi
done
echo "$NB graines, $IT operations, zone de $KO Ko : $ECHECS echec(s)"
[ $ECHECS = 0 ]
```

