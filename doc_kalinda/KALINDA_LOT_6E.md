# KALINDA — Lot 6e : revue de `DRAW` (4) — transferts de bits, tracé en mémoire, défilement

Base : lot 6d. Patch : `KALINDA_LOT_6E.patch` (`git diff -M lot6d lot6e`), 4 fichiers (+497 / −476 lignes).

Les numéros de ligne se rapportent à l'état après le lot 6d. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture. Les routines nouvelles ou réécrites sont données en entier ; ce qu'elles remplacent est dans le patch. Le banc (`src/essais/essai_trace.adb`, décrit en 6e.6) est seulement dans le patch.

Le patch s'applique **depuis la racine du dépôt** : `git apply KALINDA_LOT_6E.patch`. Les deux sources de `DRAW` (`kalinda-draw-impl.adb`, `kalinda-draw-impl-std_procs.adb`) sont en CRLF ; `video_drvr.adb` et le banc sont en LF.

**Les applications n'ont pas à être reconstruites** : ni la spécification `kalinda.ads` ni la table de `DRAW` ne changent.

## Le plan de la revue de `DRAW`

| Lot | Objet |
|---|---|
| 6b | Les régions et les rectangles |
| 6c | Le tracé : `GET_PIXEL`, rectangles, régions, lignes, plume, motifs, modes, découpe ; ovales et rectangles arrondis |
| 6d | Polygones, lignes obliques dans une région, arcs, `PT_TO_ANGLE` ; `MAP_*`, `SCALE_PT`, `RANDOM`, `STUFF_HEX` |
| **6e** (ce lot) | Transferts de bits (`COPY_BITS`, `COPY_MASK`) ; le tracé dans un plan en mémoire ; `SCROLL_RECT` ; les écritures masquées du pilote vidéo |
| 6f | Texte, curseur, ports |

## Objet

Un port peut dessiner dans un plan en mémoire (`SET_PORT_BITS`). Jusqu'ici, tout allait pourtant à l'écran, aux coordonnées du plan. Les transferts de bits n'étaient écrits qu'en partie : pas de mise à l'échelle, rien d'une mémoire à une mémoire, rien au travers d'une découpe quelconque. `SCROLL_RECT` ignorait son rectangle. Ce lot écrit un seul moteur de transfert, `STD_PROCS.TRANSFERER`, qui sert `COPY_BITS`, `COPY_MASK` et `SCROLL_RECT`. Le tracé de toutes les formes passe maintenant par deux routines, `REMPLIR_RECT` et `REMPLIR_RGN`, qui écrivent aussi dans un plan en mémoire.

| | Lot 6d | Lot 6e |
|---|---|---|
| Tracé quand le port dessine dans un plan en mémoire | à l'écran, aux coordonnées du plan | dans le plan (6e.1) |
| `COPY_BITS` avec mise à l'échelle | rien (`SCALE_RECT_INTER_D` était vide) | la mise à l'échelle (6e.2) |
| `COPY_BITS` d'une mémoire à une mémoire | rien (la boucle de copie était en commentaire) | la copie, dans les huit modes |
| `COPY_BITS` de l'écran vers une mémoire, ou de l'écran à l'écran | toujours une copie, quel que soit le mode | les huit modes |
| `COPY_BITS` au travers d'une visibilité ou d'une découpe quelconque | d'une mémoire à l'écran : rien ; de l'écran à l'écran : seulement le rectangle englobant | la région exacte |
| `COPY_BITS` vers un plan qui n'est pas celui du port | découpé quand même par la visibilité, la découpe et le `PORT_RECT` du port | seulement par le cadre du plan et la région de masque (Inside Macintosh) |
| Région de masque de `COPY_BITS` | son rectangle englobant | la région |
| `COPY_BITS` d'une mémoire vers l'écran, quand la visibilité réduit le rectangle à un rectangle plus petit | écrivait le rectangle d'avant : par-dessus la fenêtre de devant (6e.7) | le rectangle réduit |
| Source qui déborde de son plan | destination décalée (les deux intersections n'avaient pas le même coin), parfois `CONSTRAINT_ERROR` | les pixels sans source ne changent pas |
| `COPY_MASK` | une région d'intersection jamais allouée si la découpe est quelconque ; le rectangle du masque mêlé aux coordonnées de la source ; pas de mise à l'échelle | le moteur commun (6e.2) |
| `SCROLL_RECT` | ignorait son rectangle `R` ; avec une découpe quelconque, ne déplaçait rien (test inversé, `UNPROTECTED_MOVE_RGN_HDL` vide) ; effaçait dans le mode de la plume | le défilement de `R`, découpe comprise (6e.3) |
| Écritures masquées du pilote, modes `OR`, `BIC` et leurs inverses | un pixel du masque qui ne change pas n'avançait pas : la suite de la ligne était décalée | corrigé (6e.4) |

![Les transferts du lot 6e (programme demo6e), le banc essai_trace étendu, la zone du banc pendant une graine](KALINDA_LOT_6E.png)

## 6e.1 Le tracé dans un plan en mémoire

**La règle.** Un plan en mémoire est un `BITS_PLANE` dont les indices sont les coordonnées de son cadre : la ligne `V` va de `BOUNDS.TOP_LEFT.V` à `BOUNDS.BOT_RIGHT.V − 1`, de même en `H`. Le système le lit en superposant à `BASE_ADDR` un tableau de ces bornes. `ROW_BYTES` n'est pas lu. C'est déjà ainsi que `GET_PIXEL` lit un plan en mémoire depuis le lot 6c, et que le pilote vidéo lit ses sources.

Le motif est calé sur le coin du plan : le pixel `(H, V)` prend `MOTIF( (V − coin.V) mod 8, (H − coin.H) mod 8 )`. C'est la règle de l'écran, où le pilote compte depuis le coin de l'écran.

`APPLIQUE` est la table des huit modes, pixel par pixel, comme dans le pilote. `REMPLIR_RECT` écrit à l'écran par le pilote, comme avant. Ailleurs, elle écrit directement dans le plan. `REMPLIR_RGN` passe par `REMPLIR_RECT` pour chaque intervalle et ne cache le curseur que pour l'écran.

`REMPLIR_RECT` (lignes 168 à 173) devient :

`src/impl_sys/kalinda-draw-impl-std_procs.adb`, lignes 168–173 après le lot 6d. **Ancre :** `procedure REMPLIR_RECT ( R :RECT; MO :PATTERN; MODE :TRANSFER_MODE ) is`

Bloc à remplacer :
```ada
  procedure REMPLIR_RECT        ( R :RECT; MO :PATTERN; MODE :TRANSFER_MODE ) is  --| LOT 6C : R, LOCAL, NON VIDE ET DANS LE CADRE DU PLAN
    HG                          : constant POINT              := GET_PORT.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT;
  begin
    HIDE_CURSOR;
    VIDEO_DRVR.WRITE_PAT_LINES( MO, R.TOP_LEFT - HG, NV => R.BOT_RIGHT.V - R.TOP_LEFT.V, NH => R.BOT_RIGHT.H - R.TOP_LEFT.H, MODE => MODE );
    SHOW_CURSOR;
```
Bloc à insérer :
```ada
  function  APPLIQUE            ( D, S :BOOLEAN; MODE :TRANSFER_MODE ) return BOOLEAN is  --| LOT 6E : LE PIXEL D DE LA DESTINATION ET S DE LA SOURCE (OU DU
  begin                                                      --| MOTIF), SELON LE MODE DE TRANSFERT, COMME LE PILOTE VIDEO
    case MODE is
      when SRC_COPY             => return S;
      when SRC_OR               => return D or S;
      when SRC_XOR              => return D xor S;
      when SRC_BIC              => return D and not S;
      when NOT_SRC_COPY         => return not S;
      when NOT_SRC_OR           => return D or not S;
      when NOT_SRC_XOR          => return D xor not S;
      when NOT_SRC_BIC          => return D and S;
    end case;
  end APPLIQUE;

  procedure REMPLIR_RECT        ( R :RECT; MO :PATTERN; MODE :TRANSFER_MODE ) is  --| LOT 6C : R, LOCAL, NON VIDE ET DANS LE CADRE DU PLAN. LOT 6E :
    PB                          : constant BIT_MAP            := GET_PORT.all.all.O.PORT_BITS;  --| UN PLAN EN MEMOIRE EST REMPLI DIRECTEMENT (C'ETAIT TOUJOURS
    HG                          : constant POINT              := PB.BOUNDS.TOP_LEFT;  --| L'ECRAN) ; LE MOTIF Y EST CALE SUR LE COIN DU PLAN, COMME A
  begin                                                      --| L'ECRAN
    if PB.BASE_ADDR = NULL_ADDRESS then
      HIDE_CURSOR;
      VIDEO_DRVR.WRITE_PAT_LINES( MO, R.TOP_LEFT - HG, NV => R.BOT_RIGHT.V - R.TOP_LEFT.V, NH => R.BOT_RIGHT.H - R.TOP_LEFT.H, MODE => MODE );
      SHOW_CURSOR;
      return;
    end if;
    declare
      type PLAN                 is new BITS_PLANE( PB.BOUNDS.TOP_LEFT.V .. PB.BOUNDS.BOT_RIGHT.V - 1,
                                                   PB.BOUNDS.TOP_LEFT.H .. PB.BOUNDS.BOT_RIGHT.H - 1 );
      BITS                      : PLAN;                       for BITS use at PB.BASE_ADDR;
    begin
      for V in R.TOP_LEFT.V .. R.BOT_RIGHT.V - 1 loop
        for H in R.TOP_LEFT.H .. R.BOT_RIGHT.H - 1 loop
          BITS( V, H ) := APPLIQUE( BITS( V, H ), MO( ( V - HG.V ) mod 8, ( H - HG.H ) mod 8 ), MODE );
        end loop;
      end loop;
    end;
```


Dans `REMPLIR_RGN` :

`src/impl_sys/kalinda-draw-impl-std_procs.adb`, ligne 183 après le lot 6d. **Ancre :** `CQ, CT : SEGMENTS := RGNS.NEW_HANDLE( TA ); puis la ligne HG qui suit, dans REMPLIR_RGN`

Bloc à remplacer :
```ada
      HG                        : constant POINT              := GET_PORT.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT;
```
Bloc à insérer :
```ada
      ECRAN                     : constant BOOLEAN            := GET_PORT.all.all.O.PORT_BITS.BASE_ADDR = NULL_ADDRESS;  --| LOT 6E
```

`src/impl_sys/kalinda-draw-impl-std_procs.adb`, ligne 188 après le lot 6d. **Ancre :** `CQ.all.all.T( UN ) := END_MARK; puis la ligne HIDE_CURSOR; qui suit, dans REMPLIR_RGN`

Bloc à remplacer :
```ada
      HIDE_CURSOR;
```
Bloc à insérer :
```ada
      if ECRAN then HIDE_CURSOR; end if;
```

`src/impl_sys/kalinda-draw-impl-std_procs.adb`, ligne 198 après le lot 6d. **Ancre :** `VIDEO_DRVR.WRITE_PAT_LINES( MO, ( V => V - HG.V, H => A - HG.H ), VN - V, B - A, MODE );`

Bloc à remplacer :
```ada
            VIDEO_DRVR.WRITE_PAT_LINES( MO, ( V => V - HG.V, H => A - HG.H ), VN - V, B - A, MODE );
```
Bloc à insérer :
```ada
            REMPLIR_RECT( ( ( V => V, H => A ), ( V => VN, H => B ) ), MO, MODE );  --| LOT 6E : L'ECRAN OU UN PLAN EN MEMOIRE
```

`src/impl_sys/kalinda-draw-impl-std_procs.adb`, ligne 203 après le lot 6d. **Ancre :** `la ligne SHOW_CURSOR; qui précède RGNS.DISPOS_HANDLE( CQ ); RGNS.DISPOS_HANDLE( CT ); dans REMPLIR_RGN`

Bloc à remplacer :
```ada
      SHOW_CURSOR;
```
Bloc à insérer :
```ada
      if ECRAN then SHOW_CURSOR; end if;
```


Le moteur de transfert (6e.2) libère ses copies par `UNCHECKED_DEALLOCATION` :

`src/impl_sys/kalinda-draw-impl-std_procs.adb`, ligne 1 après le lot 6d. **Ancre :** `with text_io; use text_io;`

Bloc à remplacer :
```ada
with text_io; use text_io;
```
Bloc à insérer :
```ada
with text_io; use text_io;
with UNCHECKED_DEALLOCATION;
```


## 6e.2 Le moteur des transferts

**Les règles** (Inside Macintosh, `CopyBits`).
- **La découpe.** Le résultat est découpé par le cadre du plan destination et par la région de masque, en coordonnées de la destination. Si la destination est le plan du port courant, il est découpé aussi comme tout tracé : `PORT_RECT`, visibilité, découpe (`CADRE_DE_TRACE`, puis `RESTREINDRE` si l'une des régions n'est pas un rectangle).
- **La mise à l'échelle.** Le pixel `(H, V)` de la destination prend le pixel source `(S.L + (H − D.L) × largeur S / largeur D, S.T + (V − D.T) × hauteur S / hauteur D)`, en divisions entières. Un agrandissement répète donc les pixels ; une réduction en saute.
- **Les bords.** Si ce pixel source est hors de son plan, le pixel destination ne change pas. Pour `COPY_MASK`, c'est aussi le cas si le pixel correspondant du masque est hors de son plan ou vaut 0. Le pixel du masque est au même écart du coin de `MSK_RECT` que le pixel source de celui de `SRC_RECT`.
- **Le recouvrement.** La source (et le masque) sont copiés avant toute écriture : une source qui recouvre la destination donne le même résultat qu'une source à part.
- **Les rectangles vides.** Un `SRC_RECT` ou un `DST_RECT` vide (ou retourné) ne transfère rien.

**L'écriture.** La destination utile `C` est un rectangle, ou une région si une découpe ou le masque ne sont pas rectangulaires. Elle est parcourue par lignes, ou par intervalles de bandes comme dans `REMPLIR_RGN`. Pour chaque morceau de ligne, `LIGNE` calcule les valeurs source et les pixels à changer. À l'écran, elle fait un `WRITE_LINES` si tous les pixels changent, un `WRITE_MASKED_LINES` sinon, rien s'il n'y en a aucun. En mémoire, elle applique le mode pixel par pixel. Le curseur est caché si l'écran est en jeu : source, masque ou destination.

`STD_BITS` (lignes 521 à 657) est remplacée par le moteur, `STD_BITS` réécrite sur lui et `DEFILER` (6e.3) :

`src/impl_sys/kalinda-draw-impl-std_procs.adb`, lignes 521–657 après le lot 6d (137 lignes, voir le patch). **Ancre :** `procedure STD_BITS ( SRC_BITS :BIT_MAP;`

Bloc à insérer à la place :
```ada
procedure TRANSFERER ( SRC_BITS :BIT_MAP; AVEC_MASQUE :BOOLEAN; MSK_BITS, DST_BITS :BIT_MAP;
                       SRC_RECT, MSK_RECT, DST_RECT :RECT; MODE :TRANSFER_MODE; MASK_RGN :RGN_HDL ) is
                                                             --| LOT 6E : LE MOTEUR DE COPY_BITS ET DE COPY_MASK (INSIDE
                                                             --| MACINTOSH). LE RESULTAT EST DECOUPE PAR LE CADRE DU PLAN
                                                             --| DESTINATION ET PAR MASK_RGN (EN COORDONNEES DE LA
                                                             --| DESTINATION) ; SI LA DESTINATION EST LE PLAN DU PORT COURANT,
                                                             --| COMME TOUT TRACE (PORT_RECT, VISIBILITE, DECOUPE). LE PIXEL
                                                             --| (H, V) DE LA DESTINATION PREND LE PIXEL SOURCE
                                                             --| (S.L + (H - D.L) * LARGEUR S / LARGEUR D, DE MEME EN V),
                                                             --| DIVISIONS ENTIERES : MISE A L'ECHELLE. SI CE PIXEL SOURCE
                                                             --| (OU SON PIXEL DU MASQUE) EST HORS DE SON PLAN, OU SI LE
                                                             --| MASQUE Y VAUT 0, LE PIXEL DESTINATION NE CHANGE PAS. LA
                                                             --| SOURCE ET LE MASQUE SONT D'ABORD COPIES : UN RECOUVREMENT DE
                                                             --| LA SOURCE ET DE LA DESTINATION EST SANS EFFET
  type ACCES_PLAN               is access BITS_PLANE;
  procedure LIBERER             is new UNCHECKED_DEALLOCATION( BITS_PLANE, ACCES_PLAN );
  PORT                          : GRAF_REC                    renames GET_PORT.all.all.O;
  DU_PORT                       : constant BOOLEAN            := DST_BITS = PORT.PORT_BITS;
  A_L_ECRAN                     : constant BOOLEAN            := DST_BITS.BASE_ADDR = NULL_ADDRESS or SRC_BITS.BASE_ADDR = NULL_ADDRESS
                                                                 or ( AVEC_MASQUE and then MSK_BITS.BASE_ADDR = NULL_ADDRESS );
  SW                            : constant LONG_LONG          := LONG_LONG( SRC_RECT.BOT_RIGHT.H ) - LONG_LONG( SRC_RECT.TOP_LEFT.H );
  SH                            : constant LONG_LONG          := LONG_LONG( SRC_RECT.BOT_RIGHT.V ) - LONG_LONG( SRC_RECT.TOP_LEFT.V );
  DW                            : constant LONG_LONG          := LONG_LONG( DST_RECT.BOT_RIGHT.H ) - LONG_LONG( DST_RECT.TOP_LEFT.H );
  DH                            : constant LONG_LONG          := LONG_LONG( DST_RECT.BOT_RIGHT.V ) - LONG_LONG( DST_RECT.TOP_LEFT.V );
  C, SB, MB                     : RECT;                      --| DESTINATION UTILE, SOURCE UTILE, MASQUE UTILE
  X                             : RGN_HDL                     := null;  --| LA DESTINATION UTILE, SI ELLE N'EST PAS UN RECTANGLE
  SOURCE, MASQUE                : ACCES_PLAN                  := null;

  function  COLONNE ( H :SHORT ) return SHORT is             --| LA COLONNE SOURCE DE LA COLONNE H DE LA DESTINATION
  begin
    return SHORT( LONG_LONG( SRC_RECT.TOP_LEFT.H ) + ( LONG_LONG( H ) - LONG_LONG( DST_RECT.TOP_LEFT.H ) ) * SW / DW );
  end COLONNE;

  function  RANGEE ( V :SHORT ) return SHORT is              --| LA LIGNE SOURCE DE LA LIGNE V DE LA DESTINATION
  begin
    return SHORT( LONG_LONG( SRC_RECT.TOP_LEFT.V ) + ( LONG_LONG( V ) - LONG_LONG( DST_RECT.TOP_LEFT.V ) ) * SH / DH );
  end RANGEE;

  function  SAISIR ( B :BIT_MAP; R :RECT ) return ACCES_PLAN is  --| UNE COPIE DU RECTANGLE R (DANS LE CADRE) DU PLAN B : L'ECRAN
    P                           : constant ACCES_PLAN         := new BITS_PLANE( R.TOP_LEFT.V .. R.BOT_RIGHT.V - 1,  --| EN UNE LECTURE DU PILOTE, UN PLAN EN MEMOIRE DIRECTEMENT
                                                                                 R.TOP_LEFT.H .. R.BOT_RIGHT.H - 1 );
  begin
    if B.BASE_ADDR = NULL_ADDRESS then
      VIDEO_DRVR.READ_LINES( ( P.all'ADDRESS, 0, R ), R.TOP_LEFT - B.BOUNDS.TOP_LEFT, R.TOP_LEFT,
                             R.BOT_RIGHT.V - R.TOP_LEFT.V, R.BOT_RIGHT.H - R.TOP_LEFT.H );
      return P;
    end if;
    declare
      type PLAN                 is new BITS_PLANE( B.BOUNDS.TOP_LEFT.V .. B.BOUNDS.BOT_RIGHT.V - 1,
                                                   B.BOUNDS.TOP_LEFT.H .. B.BOUNDS.BOT_RIGHT.H - 1 );
      BITS                      : PLAN;                       for BITS use at B.BASE_ADDR;
    begin
      for V in R.TOP_LEFT.V .. R.BOT_RIGHT.V - 1 loop
        for H in R.TOP_LEFT.H .. R.BOT_RIGHT.H - 1 loop P( V, H ) := BITS( V, H ); end loop;
      end loop;
    end;
    return P;
  end SAISIR;

  procedure LIGNE ( V, A, B :SHORT ) is                      --| LES PIXELS A .. B - 1 DE LA LIGNE V DE LA DESTINATION
    N                           : constant SHORT              := B - A;
    VAL, OK                     : BITS_PLANE( 0 .. 0, 0 .. N - 1 );  --| LES VALEURS SOURCE, ET LES PIXELS A CHANGER
    SV                          : constant SHORT              := RANGEE( V );
    MV                          : constant SHORT              := SV - SRC_RECT.TOP_LEFT.V + MSK_RECT.TOP_LEFT.V;
    HG                          : constant POINT              := DST_BITS.BOUNDS.TOP_LEFT;
    SC, MH                      : SHORT;
    TOUS                        : BOOLEAN                     := TRUE;
    UN                          : BOOLEAN                     := FALSE;
  begin
    if SV < SB.TOP_LEFT.V or SV >= SB.BOT_RIGHT.V then return; end if;
    for K in 0 .. N - 1 loop
      SC := COLONNE( A + K );
      OK( 0, K ) := SC >= SB.TOP_LEFT.H and SC < SB.BOT_RIGHT.H;
      if OK( 0, K ) and AVEC_MASQUE then
        MH := SC - SRC_RECT.TOP_LEFT.H + MSK_RECT.TOP_LEFT.H;
        OK( 0, K ) := PT_IN_RECT( ( V => MV, H => MH ), MB ) and then MASQUE( MV, MH );
      end if;
      if OK( 0, K ) then VAL( 0, K ) := SOURCE( SV, SC ); UN := TRUE; else VAL( 0, K ) := FALSE; TOUS := FALSE; end if;
    end loop;
    if not UN then return; end if;
    if DST_BITS.BASE_ADDR = NULL_ADDRESS then                --| L'ECRAN : UNE ECRITURE DU PILOTE, MASQUEE S'IL LE FAUT
      if TOUS then
        VIDEO_DRVR.WRITE_LINES( ( VAL'ADDRESS, 0, ( ( V => 0, H => 0 ), ( V => 1, H => N ) ) ), ( V => 0, H => 0 ),
                                ( V => V - HG.V, H => A - HG.H ), 1, N, MODE );
      else
        VIDEO_DRVR.WRITE_MASKED_LINES( ( VAL'ADDRESS, 0, ( ( V => 0, H => 0 ), ( V => 1, H => N ) ) ), ( V => 0, H => 0 ),
                                       ( V => V - HG.V, H => A - HG.H ), 1, N, MODE,
                                       ( OK'ADDRESS, 0, ( ( V => 0, H => 0 ), ( V => 1, H => N ) ) ) );
      end if;
      return;
    end if;
    declare                                                  --| UN PLAN EN MEMOIRE : DIRECTEMENT
      type PLAN                 is new BITS_PLANE( DST_BITS.BOUNDS.TOP_LEFT.V .. DST_BITS.BOUNDS.BOT_RIGHT.V - 1,
                                                   DST_BITS.BOUNDS.TOP_LEFT.H .. DST_BITS.BOUNDS.BOT_RIGHT.H - 1 );
      BITS                      : PLAN;                       for BITS use at DST_BITS.BASE_ADDR;
    begin
      for K in 0 .. N - 1 loop
        if OK( 0, K ) then BITS( V, A + K ) := APPLIQUE( BITS( V, A + K ), VAL( 0, K ), MODE ); end if;
      end loop;
    end;
  end LIGNE;

begin
  if EMPTY_RECT( SRC_RECT ) or EMPTY_RECT( DST_RECT ) then return; end if;
  C := N_RECT_INTERSECT( ( DST_RECT, DST_BITS.BOUNDS ) );
  if DU_PORT then C := CADRE_DE_TRACE( C ); end if;
  if RGNS."/="( MASK_RGN, null ) then C := N_RECT_INTERSECT( ( C, MASK_RGN.all.all.E ) ); end if;
  if EMPTY_RECT( C ) then return; end if;
  if ( DU_PORT and then not ( RECTANGULAIRE( PORT.VIS_RGN ) and RECTANGULAIRE( PORT.CLIP_RGN ) ) )
     or else not RECTANGULAIRE( MASK_RGN ) then              --| UNE DESTINATION UTILE QUI N'EST PAS UN RECTANGLE
    X := NEW_RGN; RECT_RGN( X, C );
    if DU_PORT then RESTREINDRE( X ); end if;
    if not RECTANGULAIRE( MASK_RGN ) then SECT_RGN( X, MASK_RGN, X ); end if;
    if EMPTY_RGN( X ) then DISPOSE_RGN( X ); return; end if;
    C := X.all.all.E;
    if RECTANGULAIRE( X ) then DISPOSE_RGN( X ); X := null; end if;  --| UN RECTANGLE APRES TOUT : C SUFFIT
  end if;
  SB := ( ( V => RANGEE( C.TOP_LEFT.V ), H => COLONNE( C.TOP_LEFT.H ) ),  --| LA SOURCE UTILE (LE REPORT EST CROISSANT)
          ( V => RANGEE( C.BOT_RIGHT.V - 1 ) + 1, H => COLONNE( C.BOT_RIGHT.H - 1 ) + 1 ) );
  SB := N_RECT_INTERSECT( ( SB, SRC_BITS.BOUNDS, SRC_RECT ) );
  if AVEC_MASQUE then                                        --| LE MASQUE UTILE (MEME TAILLE QUE LA SOURCE)
    MB := SB; OFFSET_RECT( MB, MSK_RECT.TOP_LEFT - SRC_RECT.TOP_LEFT );
    MB := N_RECT_INTERSECT( ( MB, MSK_BITS.BOUNDS, MSK_RECT ) );
  end if;
  if EMPTY_RECT( SB ) or ( AVEC_MASQUE and then EMPTY_RECT( MB ) ) then
    if RGNS."/="( X, null ) then DISPOSE_RGN( X ); end if;
    return;
  end if;
  if A_L_ECRAN then HIDE_CURSOR; end if;
  SOURCE := SAISIR( SRC_BITS, SB );
  if AVEC_MASQUE then MASQUE := SAISIR( MSK_BITS, MB ); end if;
  if RGNS."="( X, null ) then
    for V in C.TOP_LEFT.V .. C.BOT_RIGHT.V - 1 loop LIGNE( V, C.TOP_LEFT.H, C.BOT_RIGHT.H ); end loop;
  else
    declare                                                  --| PAR BANDES DE LA REGION, COMME REMPLIR_RGN
      UN                        : constant SHORT              := POSITIVE_SHORT'FIRST;
      TA                        : constant NATURAL            := X.all.all.T'LENGTH;
      CQ, CT                    : SEGMENTS                    := RGNS.NEW_HANDLE( TA );
      LA                        : SHORT                       := UN;
      V, VN, IC, A, B           : SHORT;
    begin
      CQ.all.all.T( UN ) := END_MARK;
      V := X.all.all.T( LA );
      while V /= END_MARK loop
        LA := LA + 1;
        XOR_ACCU( X, CQ, CT, LA, UN, UN );
        VN := X.all.all.T( LA );
        if VN /= END_MARK then
          IC := UN;
          while CQ.all.all.T( IC ) /= END_MARK loop
            A := CQ.all.all.T( IC ); B := CQ.all.all.T( IC + 1 ); IC := IC + 2;
            for VV in V .. VN - 1 loop LIGNE( VV, A, B ); end loop;
          end loop;
        end if;
        V := VN;
      end loop;
      RGNS.DISPOS_HANDLE( CQ ); RGNS.DISPOS_HANDLE( CT );
    end;
    DISPOSE_RGN( X );
  end if;
  if A_L_ECRAN then SHOW_CURSOR; end if;
  LIBERER( SOURCE );
  if MASQUE /= null then LIBERER( MASQUE ); end if;
end TRANSFERER;
--______________________________________________________________________________________________________________________

procedure STD_BITS ( SRC_BITS :BIT_MAP; DST_BITS :in out BIT_MAP; SRC_RECT, DST_RECT :RECT;  --| LOT 6E : RECRITE. LA MISE A L'ECHELLE ETAIT UN BOUCHON, UNE
                     MODE :TRANSFER_MODE; MASKRGN :RGN_HDL ) is  --| DECOUPE QUELCONQUE NE TRACAIT RIEN, ET UN PLAN EN MEMOIRE VERS
begin                                                        --| UN PLAN EN MEMOIRE NON PLUS
  TRANSFERER( SRC_BITS, FALSE, SRC_BITS, DST_BITS, SRC_RECT, SRC_RECT, DST_RECT, MODE, MASKRGN );
end       STD_BITS;
--______________________________________________________________________________________________________________________

procedure DEFILER ( R :RECT; DH, DV :SHORT; MAJ :RGN_HDL ) is  --| LOT 6E : SCROLL_RECT (INSIDE MACINTOSH). VU : LA PARTIE DE R OU
  PORT                          : GRAF_REC                    renames GET_PORT.all.all.O;  --| L'ON TRACE (CADRE DU PLAN, PORT_RECT, VISIBILITE, DECOUPE).
  VU, MU, EF                    : RGN_HDL;                   --| MU : LES PIXELS DE VU DONT LA SOURCE (A -DH, -DV) EST DANS VU ;
  X                             : RGN_HDL                     := MAJ;  --| ILS LA RECOIVENT. EF : LE RESTE DE VU, EFFACE AU MOTIF DU FOND
  D                             : RECT                        := R;  --| EN COPIE, ET RENDU DANS MAJ (SI ELLE N'EST PAS NULLE). LES
begin                                                        --| BITS SORTIS DE R SONT PERDUS
  VU := NEW_RGN; RECT_RGN( VU, CADRE_DE_TRACE( R ) ); RESTREINDRE( VU );
  MU := NEW_RGN; COPY_RGN( VU, MU ); OFFSET_RGN( MU, ( V => DV, H => DH ) ); SECT_RGN( MU, VU, MU );
  EF := NEW_RGN; DIFF_RGN( VU, MU, EF );
  OFFSET_RECT( D, ( V => DV, H => DH ) );
  if not EMPTY_RGN( MU ) and ( DH /= 0 or DV /= 0 ) then
    TRANSFERER( PORT.PORT_BITS, FALSE, PORT.PORT_BITS, PORT.PORT_BITS, R, R, D, SRC_COPY, MU );
  end if;
  if not EMPTY_RGN( EF ) then TRACER_RGN( EF, PORT.BK_PAT, SRC_COPY ); end if;
  if RGNS."/="( X, null ) then COPY_RGN( EF, X ); end if;
  DISPOSE_RGN( VU ); DISPOSE_RGN( MU ); DISPOSE_RGN( EF );
end DEFILER;
```


`COPY_BITS` ne change pas : elle appelle `STD_BITS`. `COPY_MASK` (lignes 1864 à 2003) appelle le moteur, en `SRC_COPY` et sans région de masque :

`src/impl_sys/kalinda-draw-impl.adb`, lignes 1864–2003 après le lot 6d (140 lignes, voir le patch). **Ancre :** `procedure COPY_MASK ( SRC_BITS, MSK_BITS :BIT_MAP; DST_BITS :in out BIT_MAP; SRC_RECT, MSK`

Bloc à insérer à la place :
```ada
procedure COPY_MASK ( SRC_BITS, MSK_BITS :BIT_MAP; DST_BITS :in out BIT_MAP; SRC_RECT, MSK_RECT, DST_RECT :RECT ) is  --| LOT 6E : RECRITE. LA SOURCE, SEULEMENT LA OU LE MASQUE VAUT 1,
begin                                                        --| EN COPIE ; MISE A L'ECHELLE ; DECOUPEE COMME COPY_BITS
  STD_PROCS.TRANSFERER( SRC_BITS, TRUE, MSK_BITS, DST_BITS, SRC_RECT, MSK_RECT, DST_RECT, SRC_COPY, null );  --| (INSIDE MACINTOSH)
```


La spécification de `STD_PROCS` perd les deux écritures sans protection et gagne le moteur et le défilement :

`src/impl_sys/kalinda-draw-impl.adb`, lignes 447–448 après le lot 6d. **Ancre :** `procedure UNPROTECTED_FILL_RECT ( R :RECT; MO :PATTERN);`

Bloc à remplacer :
```ada
    procedure UNPROTECTED_FILL_RECT     ( R :RECT; MO :PATTERN);  --| ECRITURE D'UN RECTANGLE A L'ECRAN SANS PROTECTION D'ADRESSAGE
    procedure UNPROTECTED_FILL_RGN      ( R: RGN_HDL; MO :PATTERN );  --| ECRITURE D'UNE REGION A L'ECRAN SANS PROTECTION D'ADRESSAGE (REGION EN COORDONNEES LOCALES DU PORT)
```
Bloc à insérer :
```ada
    procedure TRANSFERER        ( SRC_BITS :BIT_MAP; AVEC_MASQUE :BOOLEAN; MSK_BITS, DST_BITS :BIT_MAP;  --| LOT 6E : LE MOTEUR DE COPY_BITS ET DE COPY_MASK
                                  SRC_RECT, MSK_RECT, DST_RECT :RECT; MODE :TRANSFER_MODE; MASK_RGN :RGN_HDL );
    procedure DEFILER           ( R :RECT; DH, DV :SHORT; MAJ :RGN_HDL );  --| LOT 6E : SCROLL_RECT
```


## 6e.3 `SCROLL_RECT`

**La règle** (Inside Macintosh). `VU` est la partie de `R` où l'on trace : `R`, le cadre du plan, `PORT_RECT`, la visibilité et la découpe. Un pixel de `VU` dont la source `(H − DH, V − DV)` est dans `VU` la reçoit. Les autres pixels de `VU` sont effacés au motif du fond (en `SRC_COPY`) et forment la région rendue dans `UPDATE_RGN`, si elle n'est pas nulle. Les bits qui sortent de `R` sont perdus. Avec `DH = DV = 0`, rien ne change et la région rendue est vide.

`DEFILER` (donnée en 6e.2, à la fin du bloc) construit `VU`, puis `MU`, les pixels qui reçoivent (`VU` décalée, inter `VU`), puis `EF = VU − MU`. Le déplacement est un transfert du plan du port vers lui-même, de `R` à `R` décalé, avec `MU` pour région de masque. L'effacement est un tracé de `EF`.

L'ancien `SCROLL_RECT` est remplacé, avec les routines qui le précédaient (de `TRANSFERT_RGN_MASQUE_NON_PROTEGE`, ligne 1669, à `end SCROLL_RECT;`, ligne 1847 ; `COPY_BITS`, qui suit, ne change pas) :

`src/impl_sys/kalinda-draw-impl.adb`, lignes 1669–1847 après le lot 6d (179 lignes, voir le patch). **Ancre :** `procedure TRANSFERT_RGN_MASQUE_NON_PROTEGE ( R :RGN_HDL; MO :PATTERN; SRC_BITS, MSK_BITS :`

Bloc à insérer à la place :
```ada
--| LOT 6E : TRANSFERT_RGN_MASQUE_NON_PROTEGE, DEPLACE_RECT_NON_PROTEGE ET UNPROTECTED_MOVE_RGN_HDL SONT RETIREES : LES
--| TRANSFERTS PASSENT PAR STD_PROCS.TRANSFERER
--|#################################################################################################
--|       PROCEDURE SCROLL_RECT
procedure SCROLL_RECT ( R :RECT; DH, DV :SHORT; UPDATE_RGN :RGN_HDL ) is  --| LOT 6E : RECRITE. LE TEST QUI DECIDAIT DE DEPLACER ETAIT
begin                                                        --| INVERSE, L'EFFACEMENT SE FAISAIT DANS LE MODE DE LA PLUME ET
  STD_PROCS.DEFILER( R, DH, DV, UPDATE_RGN );                --| UNE DECOUPE QUELCONQUE NE DEPLACAIT RIEN
```


Les deux écritures sans protection, qui ne servaient qu'à l'ancien `SCROLL_RECT`, sont retirées de `std_procs` :

`src/impl_sys/kalinda-draw-impl-std_procs.adb`, lignes 247–250 après le lot 6d. **Ancre :** `procedure UNPROTECTED_FILL_RECT ( R :RECT; MO :PATTERN ) is`

Bloc à remplacer :
```ada
          procedure                     UNPROTECTED_FILL_RECT                             ( R :RECT; MO :PATTERN ) is  --| ECRITURE D'UN RECTANGLE A L'ECRAN SANS PROTECTION
begin                                                        --| LOT 6C : R DOIT ETRE DANS LE CADRE DU PLAN ; LE MODE DE LA PLUME
  if not EMPTY_RECT( R ) then REMPLIR_RECT( R, MO, GET_PORT.all.all.O.PN_STATE.PN_MODE ); end if;
end       UNPROTECTED_FILL_RECT;
```
Bloc à insérer :
```ada
--| LOT 6E : UNPROTECTED_FILL_RECT EST RETIREE (ELLE NE SERVAIT QU'A L'ANCIEN SCROLL_RECT)
```

`src/impl_sys/kalinda-draw-impl-std_procs.adb`, lignes 259–262 après le lot 6d. **Ancre :** `procedure UNPROTECTED_FILL_RGN ( R :RGN_HDL; MO :PATTERN ) is`

Bloc à remplacer :
```ada
procedure UNPROTECTED_FILL_RGN ( R :RGN_HDL; MO :PATTERN ) is  --| ECRITURE D'UNE REGION A L'ECRAN SANS PROTECTION D'ADRESSAGE (REGION EN COORDONNEES LOCALES DU PORT)
begin                                                        --| LOT 6C : PAR REMPLIR_RGN (LA TABLE DE TRAVAIL DE 512 VALEURS
  if not EMPTY_RGN( R ) then REMPLIR_RGN( R, MO, GET_PORT.all.all.O.PN_STATE.PN_MODE ); end if;  --| DEBORDAIT) ; LE MODE DE LA PLUME. DROITE_BRESENHAM EST RETIREE
end       UNPROTECTED_FILL_RGN;
```
Bloc à insérer :
```ada
--| LOT 6E : UNPROTECTED_FILL_RGN EST RETIREE (ELLE NE SERVAIT QU'A L'ANCIEN SCROLL_RECT)
```


Et une ligne en commentaire, dans la spécification de `STD_PROCS` :

`src/impl_sys/kalinda-draw-impl.adb`, ligne 423 après le lot 6d. **Ancre :** `--PROCEDURE TRANSFERT_REGION_MASQUE_NON_PROTEGE ( R :RGN_HDL; MO :PATTERN; SRC_BITS, MSK_B`

Bloc à supprimer :
```ada
 --PROCEDURE TRANSFERT_REGION_MASQUE_NON_PROTEGE ( R :RGN_HDL; MO :PATTERN; SRC_BITS, MSK_BITS :BIT_MAP; SRC_RECT, DST_RECT :RECT );
```

La suite (le pilote vidéo, le banc, la régression, les restes et les points à valider) est dans `KALINDA_LOT_6E_SUITE.md`.
