# KALINDA — Lot 6f : revue de `DRAW` (5) — texte, polices, curseur, ports

Base : lot 6e (commit « Lot 6E » de Vincent, `e8744d9`). Patch : `KALINDA_LOT_6F.patch` (`git diff -M lot6e lot6f`), 5 fichiers (+676 / −251 lignes).

Les numéros de ligne se rapportent à l'état après le lot 6e. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture. Les routines nouvelles ou réécrites sont données en entier ; ce qu'elles remplacent est dans le patch. Le banc (`src/essais/essai_trace.adb`, décrit en 6f.6) est seulement dans le patch.

Le patch s'applique **depuis la racine du dépôt** : `git apply KALINDA_LOT_6F.patch`. Les sources de `DRAW` et `kalinda-fonts-impl.adb` sont en CRLF ; `kalinda-windows-impl.adb` et le banc sont en LF.

**Les applications n'ont pas à être reconstruites** : ni la spécification `kalinda.ads` ni les tables de `DRAW` et de `FONTS` ne changent.

## Le plan de la revue de `DRAW`

| Lot | Objet |
|---|---|
| 6b | Les régions et les rectangles |
| 6c | Le tracé : `GET_PIXEL`, rectangles, régions, lignes, plume, motifs, modes, découpe ; ovales et rectangles arrondis |
| 6d | Polygones, lignes obliques dans une région, arcs, `PT_TO_ANGLE` ; `MAP_*`, `SCALE_PT`, `RANDOM`, `STUFF_HEX` |
| 6e | Transferts de bits (`COPY_BITS`, `COPY_MASK`) ; le tracé dans un plan en mémoire ; `SCROLL_RECT` ; les écritures masquées du pilote vidéo |
| **6f** (ce lot) | Le texte et le gestionnaire des polices (`FM_SWAP_FONT`) ; le curseur ; les ports |

Ce lot termine la revue de `DRAW`. La suite de la revue est `TEXT_EDIT`, puis `FILES`.

## Objet

Le texte était tracé caractère par caractère, chacun par un `COPY_BITS` en `SRC_COPY`. Le mode du texte, le style, `SPACE_EXTRA` et la plume cachée n'avaient aucun effet. Le gestionnaire des polices figeait le style dans son cache, et une police absente levait `CONSTRAINT_ERROR`. Le curseur ne suivait pas la règle du Macintosh pour les points hors du masque. `MOVE_PORT_TO` déplaçait le `PORT_RECT` au lieu du cadre du plan.

| | Lot 6e | Lot 6f |
|---|---|---|
| Mode du texte (`TEXT_MODE`) | ignoré : toujours `SRC_COPY` | le mode du port (6f.1) |
| Tracé d'une chaîne | un `COPY_BITS` par caractère | la chaîne composée (les dessins en OU, leurs rectangles), puis un seul transfert |
| Styles (`TEXT_FACE`) | ignorés | gras, italique, souligné, contour, ombre, condensé, étendu, surligné |
| `SPACE_EXTRA` | ignoré | ajouté à l'avance de chaque blanc |
| Plume cachée | le texte était tracé | la plume avance sans tracer |
| Mesures (`CHAR_WIDTH`, `STRING_WIDTH`, `TEXT_WIDTH`) | la table lue sans contrôle : −1 pour un caractère absent, `CONSTRAINT_ERROR` hors de la police | le symbole manquant, comme au tracé ; style et `SPACE_EXTRA` compris : la mesure est l'avance de la plume |
| `GET_FONT_INFO` | sans le style | la largeur maximale compte le style |
| Police ou taille absente | poignée nulle : `CONSTRAINT_ERROR` | une police de remplacement (6f.2) |
| Cache des polices | style figé au premier appel ; `BOLD` sans valeur hors du gras ; plein, `CONSTRAINT_ERROR` (indice 0) | le style calculé à chaque appel ; la page la plus ancienne recyclée |
| Curseur | une écriture masquée : le dessin là où le masque vaut 1, l'écran ailleurs | la règle du Macintosh : écran inversé là où le masque vaut 0 et le dessin 1 (6f.3) |
| `MOVE_PORT_TO` | déplaçait le `PORT_RECT` | déplace le cadre du plan (Inside Macintosh) (6f.4) |
| `INIT_PORT` d'un port qui a ses régions | les perdait (remplacées par `null`) | les garde, remises au `PORT_RECT` |

![Le texte du lot 6f (programme demo6f), le banc essai_trace étendu](KALINDA_LOT_6F.png)

## 6f.1 Le texte

**La composition.** `STD_TEXT` lit la police par le gestionnaire des polices, puis construit deux plans en mémoire autour de la ligne de base :
- **l'encre** : les dessins des caractères, posés en OU ;
- **le cadre** : leurs rectangles (la hauteur de la police sur la largeur du dessin).

Le caractère `C` est dessiné à la plume courante, décalé de `KERN_MAX` et de son décalage. Puis la plume avance de sa largeur. Un caractère que la police n'a pas (hors de la table, ou noté −1, −1) prend le symbole manquant, le dernier de la police : c'était déjà la règle du tracé, et c'est maintenant aussi celle des mesures (`GLYPHE`).

**L'avance.** L'avance d'un caractère est sa largeur, plus le supplément du style (`EXTRA`, 6f.2), plus `SPACE_EXTRA` pour un blanc. `SPACE_EXTRA` est compté en pixels : `FIXED` est un entier dans KALINDA. La plume avance de la somme des avances, même cachée. `CHAR_WIDTH`, `STRING_WIDTH` et `TEXT_WIDTH` rendent cette même somme.

**Le style**, appliqué aux deux plans, dans cet ordre :
- **gras** : chaque point s'étend d'une colonne vers la droite ;
- **italique** : la ligne `V` (comptée depuis la ligne de base, négative au-dessus) est décalée de `plancher( −V / 2 )` colonnes vers la droite ;
- **contour** : l'encre devient l'encre élargie d'un point dans tous les sens, moins l'encre ; **ombre** : de même, avec en plus l'élargi décalé d'un point vers la droite et le bas ; le cadre est élargi de même ;
- **souligné** : la ligne `UL_OFFSET` (1) sous la ligne de base, de la plume de départ à la plume d'arrivée. Elle s'interrompt d'un point autour de l'encre qui la croise (les jambages) ;
- **surligné** (`OVERLINE`, propre à KALINDA) : la ligne au-dessus du rectangle de la police ;
- **condensé**, **étendu** : l'avance seulement, −1 ou +1.

**Le transfert.** L'encre est transférée au port par le moteur du lot 6e (`TRANSFERER`), avec le cadre pour masque et le mode du texte. Elle est donc découpée comme tout tracé. En `SRC_COPY`, le fond des dessins est écrit, mais pas l'intervalle entre deux dessins (le blanc n'a pas de dessin) : c'était le comportement de l'ancien tracé caractère par caractère. Dans les modes inverses (`NOT_SRC_*`), le blanc des dessins compte comme de l'encre, mais seulement dans le cadre.

**Le changement visible.** Deux dessins qui se chevauchent sont maintenant réunis en OU avant le transfert. Avant, en `SRC_COPY`, le second effaçait le premier sur le chevauchement. Aucun écran des scénarios n'en a changé (6f.7).

`STD_TEXT` et `STD_TX_MEAS` (lignes 13 à 130), et les trois fonctions qui leur sont communes (`GLYPHE`, `AVANCE`, `POLICE`), deviennent :

`src/impl_sys/kalinda-draw-impl-std_procs.adb`, lignes 13–130 après le lot 6e (118 lignes, voir le patch). **Ancre :** `procedure STD_TEXT ( BYTE_COUNT :LONG;`

Bloc à insérer à la place :
```ada
  procedure GLYPHE ( FR :FONTS.FONT_REC; C :CHAR; LOC, OFS, PAS, LARG :out SHORT ) is  --| LOT 6F : LE DESSIN DU CARACTERE C : SA COLONNE DANS L'IMAGE
    G                           : CHAR                        := C;  --| DE LA POLICE, SON DECALAGE, SON AVANCE ET SA LARGEUR (JUSQU'AU
    CS                          : CHAR;                      --| DESSIN SUIVANT, OU AU BOUT DE L'IMAGE). UN CARACTERE QUE LA
    L                           : SHORT;                     --| POLICE N'A PAS PREND LE SYMBOLE MANQUANT, LE DERNIER DE LA
  begin                                                      --| POLICE (STD_TX_MEAS LISAIT SA TABLE SANS CE CONTROLE)
    if G < FR.FIRST_CHAR or G > FR.LAST_CHAR then
      G := FR.LAST_CHAR;
    elsif FR.OW_TABLE( G ).OFFSET = -1 and FR.OW_TABLE( G ).WIDTH = -1 then
      G := FR.LAST_CHAR;
    end if;
    OFS := SHORT( FR.OW_TABLE( G ).OFFSET );
    PAS := SHORT( FR.OW_TABLE( G ).WIDTH );
    LOC := FR.LOC_TABLE( G );
    L := FR.COL - FR.LOC_TABLE( G );
    CS := G;
    while CS < FR.LAST_CHAR loop
      CS := CHAR'SUCC( CS );
      if FR.LOC_TABLE( CS ) /= -1 then L := FR.LOC_TABLE( CS ) - FR.LOC_TABLE( G ); exit; end if;
    end loop;
    if FR.LOC_TABLE( G ) < 0 or L < 0 then L := 0; end if;
    LARG := L;
  end GLYPHE;

  function  AVANCE ( FO :FONTS.FM_OUTPUT; SP_EXTRA :FIXED; C :CHAR; PAS :SHORT ) return SHORT is  --| LOT 6F : L'AVANCE DE LA PLUME : LA LARGEUR DU CARACTERE, LE
  begin                                                      --| SUPPLEMENT DU STYLE (GRAS, CONTOUR, OMBRE, ETENDU, CONDENSE) ET,
    if C = ' ' then return PAS + SHORT( FO.EXTRA ) + SHORT( SP_EXTRA ); end if;  --| POUR UN BLANC, SPACE_EXTRA (EN PIXELS)
    return PAS + SHORT( FO.EXTRA );
  end AVANCE;

  function  POLICE ( PORT :GRAF_REC; NUMER, DENOM :POINT ) return FONTS.FM_OUTPUT is  --| LOT 6F : LA POLICE DU PORT, PAR LE GESTIONNAIRE DES POLICES
  begin
    return FONTS.FM_SWAP_FONT( ( FAMILY => PORT.TX_FONT, SIZE => PORT.TX_SIZE, FACE => PORT.TX_FACE, NEED_BITS => TRUE,
                                 DEVICE => 0, NUMER => NUMER, DENOM => DENOM ) ).all;
  end POLICE;
--______________________________________________________________________________________________________________________

procedure STD_TEXT ( BYTE_COUNT :LONG; TEXT_BUF :ADDRESS; NUMER, DENOM :POINT ) is  --| LOT 6F : RECRITE. LA CHAINE EST COMPOSEE DANS DEUX PLANS : L'ENCRE
  use FONTS;                                                 --| (LES DESSINS DES CARACTERES, EN OU) ET LE CADRE (LEURS
  type CHAR_ARRAY               is array ( 1 .. BYTE_COUNT ) of CHAR;  --| RECTANGLES). LE STYLE S'Y APPLIQUE (GRAS, ITALIQUE, CONTOUR,
  type ACCES_PLAN               is access BITS_PLANE;        --| OMBRE, SOULIGNE, SURLIGNE), PUIS L'ENCRE EST TRANSFEREE AU PORT
  procedure LIBERER             is new UNCHECKED_DEALLOCATION( BITS_PLANE, ACCES_PLAN );  --| AVEC LE MODE DU TEXTE, SUR LE CADRE SEULEMENT (EN SRC_COPY, LE
  THE_CHARS                     : CHAR_ARRAY;                 for THE_CHARS use at TEXT_BUF;  --| FOND DES DESSINS EST ECRIT, PAS L'ENTRE-DEUX). LA PLUME
  PORT                          : GRAF_REC                    renames GET_PORT.all.all.O;  --| AVANCE DE LA SOMME DES AVANCES ; CACHEE, ELLE AVANCE SANS
  FO                            : constant FM_OUTPUT          := POLICE( PORT, NUMER, DENOM );  --| TRACER. C'ETAIT UN TRANSFERT PAR CARACTERE, TOUJOURS EN
  FR                            : FONT_REC                    renames FO.FNT_HDL.all.all;  --| SRC_COPY, SANS STYLE NI SPACE_EXTRA, MEME LA PLUME CACHEE
  P0                            : constant POINT              := PORT.PN_STATE.PN_LOC;
  ASC                           : constant SHORT              := FR.ASCENT;
  HT                            : constant SHORT              := FR.F_RECT_HEIGHT;
  MARGE                         : constant SHORT              := 6 + ( HT + 4 ) / 2 + SHORT( FO.BOLD );
  T                             : constant SHORT              := -ASC - 3;  --| LES LIGNES DES PLANS, PAR RAPPORT A LA LIGNE DE BASE
  B                             : constant SHORT              := HT - ASC + 3;
  TOTAL, GMIN, GMAX, X, G       : SHORT                       := 0;
  LOC, OFS, PAS, LARG           : SHORT;
  L, R                          : SHORT;
  ENCRE, CADRE                  : ACCES_PLAN                  := null;

  procedure DECALE ( P :ACCES_PLAN; V, D :SHORT ) is         --| LA LIGNE V DE P, DECALEE DE D COLONNES VERS LA DROITE
  begin
    if D > 0 then
      for H in reverse P'FIRST( 2 ) .. P'LAST( 2 ) loop
        if H - D >= P'FIRST( 2 ) then P( V, H ) := P( V, H - D ); else P( V, H ) := FALSE; end if;
      end loop;
    elsif D < 0 then
      for H in P'FIRST( 2 ) .. P'LAST( 2 ) loop
        if H - D <= P'LAST( 2 ) then P( V, H ) := P( V, H - D ); else P( V, H ) := FALSE; end if;
      end loop;
    end if;
  end DECALE;

  function  PENTE ( V :SHORT ) return SHORT is               --| LE DECALAGE DE L'ITALIQUE : PLANCHER( -V / 2 )
  begin
    if V <= 0 then return ( -V ) / 2; end if;
    return -( ( V + 1 ) / 2 );
  end PENTE;

  procedure GRAISSE ( P :ACCES_PLAN ) is                     --| CHAQUE POINT S'ETEND D'UNE COLONNE VERS LA DROITE
  begin
    for V in P'RANGE( 1 ) loop
      for H in reverse P'FIRST( 2 ) + 1 .. P'LAST( 2 ) loop P( V, H ) := P( V, H ) or P( V, H - 1 ); end loop;
    end loop;
  end GRAISSE;

  function  ELARGI ( P :ACCES_PLAN; OMBRE :BOOLEAN ) return ACCES_PLAN is  --| P ELARGI D'UN POINT DANS TOUS LES SENS ; POUR L'OMBRE, AUSSI
    Q                           : constant ACCES_PLAN         := new BITS_PLANE( P'RANGE( 1 ), P'RANGE( 2 ) );  --| DEPUIS LE POINT EN HAUT A GAUCHE (L'ELARGI DECALE D'UN POINT
    E                           : BOOLEAN;                   --| VERS LA DROITE ET LE BAS)
  begin
    for V in P'RANGE( 1 ) loop
      for H in P'RANGE( 2 ) loop
        E := FALSE;
        for DV in SHORT range -2 .. 1 loop
          for DH in SHORT range -2 .. 1 loop
            if ( ( DV >= -1 and DH >= -1 ) or ( OMBRE and DV <= 0 and DH <= 0 ) )
               and then ( V + DV in P'RANGE( 1 ) and H + DH in P'RANGE( 2 ) ) and then P( V + DV, H + DH ) then
              E := TRUE;
            end if;
          end loop;
        end loop;
        Q( V, H ) := E;
      end loop;
    end loop;
    return Q;
  end ELARGI;

begin
  X := 0; GMIN := 0; GMAX := 0;                              --| LES AVANCES, ET L'ETENDUE DES DESSINS
  for IC in 1 .. BYTE_COUNT loop
    GLYPHE( FR, THE_CHARS( IC ), LOC, OFS, PAS, LARG );
    if LARG > 0 then
      if X + FR.KERN_MAX + OFS < GMIN then GMIN := X + FR.KERN_MAX + OFS; end if;
      if X + FR.KERN_MAX + OFS + LARG > GMAX then GMAX := X + FR.KERN_MAX + OFS + LARG; end if;
    end if;
    X := X + AVANCE( FO, PORT.SP_EXTRA, THE_CHARS( IC ), PAS );
  end loop;
  TOTAL := X;
  L := GMIN - MARGE; if L > -MARGE then L := -MARGE; end if;
  R := GMAX + MARGE; if R < TOTAL + MARGE then R := TOTAL + MARGE; end if;
  if PORT.PN_VIS >= 0 and BYTE_COUNT > 0
     and LONG( P0.H ) + LONG( L ) > -32000 and LONG( P0.H ) + LONG( R ) < 32000
     and LONG( P0.V ) + LONG( T ) > -32000 and LONG( P0.V ) + LONG( B ) < 32000 then
    ENCRE := new BITS_PLANE( T .. B - 1, L .. R - 1 );
    CADRE := new BITS_PLANE( T .. B - 1, L .. R - 1 );
    for V in T .. B - 1 loop
      for H in L .. R - 1 loop ENCRE( V, H ) := FALSE; CADRE( V, H ) := FALSE; end loop;
    end loop;
    X := 0;
    for IC in 1 .. BYTE_COUNT loop                           --| LES DESSINS, EN OU, ET LEURS RECTANGLES
      GLYPHE( FR, THE_CHARS( IC ), LOC, OFS, PAS, LARG );
      G := X + FR.KERN_MAX + OFS;
      for V in 0 .. HT - 1 loop
        for K in 0 .. LARG - 1 loop
          CADRE( V - ASC, G + K ) := TRUE;
          if FR.BIT_IMAGE( V + 1, LOC + K + 1 ) then ENCRE( V - ASC, G + K ) := TRUE; end if;
        end loop;
      end loop;
      X := X + AVANCE( FO, PORT.SP_EXTRA, THE_CHARS( IC ), PAS );
    end loop;
    for K in 1 .. FO.BOLD loop GRAISSE( ENCRE ); GRAISSE( CADRE ); end loop;  --| GRAS : ETALE VERS LA DROITE
    if PORT.TX_FACE( ITALIC ) then                           --| ITALIQUE : LA LIGNE V DECALEE DE PLANCHER( -V / 2 ) VERS LA
      for V in T .. B - 1 loop                               --| DROITE (V < 0 AU-DESSUS DE LA LIGNE DE BASE)
        DECALE( ENCRE, V, PENTE( V ) ); DECALE( CADRE, V, PENTE( V ) );
      end loop;
    end if;
    if FO.SHADOW > 0 then                                    --| CONTOUR, OMBRE : L'ELARGI MOINS LE DESSIN ; LE CADRE ELARGI
      declare
        E1                      : ACCES_PLAN                  := ELARGI( ENCRE, FO.SHADOW > 1 );
        E2                      : ACCES_PLAN                  := ELARGI( CADRE, FO.SHADOW > 1 );
      begin
        for V in T .. B - 1 loop
          for H in L .. R - 1 loop ENCRE( V, H ) := E1( V, H ) and not ENCRE( V, H ); CADRE( V, H ) := E2( V, H ); end loop;
        end loop;
        LIBERER( E1 ); LIBERER( E2 );
      end;
    end if;
    if PORT.TX_FACE( UNDERLINE ) and TOTAL > 0 then          --| SOULIGNE : LA LIGNE V = UL_OFFSET SOUS LA LIGNE DE BASE, DE LA
      declare                                                --| PLUME DE DEPART A LA PLUME D'ARRIVEE, INTERROMPUE D'UN POINT
        U                       : constant SHORT              := SHORT( FO.UL_OFFSET );  --| AUTOUR DES JAMBAGES QUI LA CROISENT
        TROU                    : array ( SHORT range 0 .. TOTAL - 1 ) of BOOLEAN;
      begin
        for H in 0 .. TOTAL - 1 loop
          TROU( H ) := ENCRE( U, H ) or ( H > L and then ENCRE( U, H - 1 ) ) or ( H < R - 1 and then ENCRE( U, H + 1 ) );
        end loop;
        for H in 0 .. TOTAL - 1 loop
          if not TROU( H ) then ENCRE( U, H ) := TRUE; end if;
          CADRE( U, H ) := TRUE;
        end loop;
      end;
    end if;
    if PORT.TX_FACE( OVERLINE ) and TOTAL > 0 then           --| SURLIGNE (KALINDA) : LA LIGNE AU-DESSUS DES DESSINS
      for H in 0 .. TOTAL - 1 loop ENCRE( -ASC - 1, H ) := TRUE; CADRE( -ASC - 1, H ) := TRUE; end loop;
    end if;
    declare
      Z                         : constant RECT               := ( ( H => P0.H + L, V => P0.V + T ), ( H => P0.H + R, V => P0.V + B ) );
    begin
      TRANSFERER( ( ENCRE.all'ADDRESS, 0, Z ), TRUE, ( CADRE.all'ADDRESS, 0, Z ), PORT.PORT_BITS, Z, Z, Z, PORT.TX_MODE, null );
    end;
    LIBERER( ENCRE ); LIBERER( CADRE );
  end if;
  PORT.PN_STATE.PN_LOC.H := P0.H + TOTAL;
end       STD_TEXT;
--______________________________________________________________________________________________________________________

function STD_TX_MEAS ( BYTE_COUNT :LONG; TEXT_BUF :ADDRESS; NUMER, DENOM :POINT ) return SHORT is  --| LOT 6F : RECRITE. LA SOMME DES AVANCES DE STD_TEXT (STYLE ET
  type CHAR_ARRAY               is array ( 1 .. BYTE_COUNT ) of CHAR;  --| SPACE_EXTRA COMPRIS), BORNEE AUX SHORT. UN CARACTERE ABSENT DE
  THE_CHARS                     : CHAR_ARRAY;                 for THE_CHARS use at TEXT_BUF;  --| LA POLICE COMPTE POUR LE SYMBOLE MANQUANT (IL COMPTAIT -1)
  PORT                          : GRAF_REC                    renames GET_PORT.all.all.O;
  FO                            : constant FONTS.FM_OUTPUT    := POLICE( PORT, NUMER, DENOM );
  FR                            : FONTS.FONT_REC              renames FO.FNT_HDL.all.all;
  S                             : LONG                        := 0;
  LOC, OFS, PAS, LARG           : SHORT;
begin
  for IC in 1 .. BYTE_COUNT loop
    GLYPHE( FR, THE_CHARS( IC ), LOC, OFS, PAS, LARG );
    S := S + LONG( AVANCE( FO, PORT.SP_EXTRA, THE_CHARS( IC ), PAS ) );
  end loop;
  if S > LONG( SHORT'LAST ) then return SHORT'LAST; end if;
  if S < LONG( SHORT'FIRST ) then return SHORT'FIRST; end if;
  return SHORT( S );
```


## 6f.2 Le gestionnaire des polices

**La police trouvée.** `FM_SWAP_FONT` cherche la ressource `FONT` d'identité `famille × 128 + taille`. Elle applique ces règles de remplacement :
- la taille 0 est celle du système, 12 ;
- `APPL_FONT` (1) est Geneva (3), comme sur le Macintosh Plus ;
- sans cette taille, la taille la plus proche de la même famille (la plus petite d'abord, à écart égal), sans mise à l'échelle ;
- sans cette famille, le Chicago 12.

La ROM a le Chicago 12, le Geneva 9 et le Monaco 9. Une police de taille 0, ou en `APPL_FONT`, ou en Times, levait donc `CONSTRAINT_ERROR` au premier tracé.

**Le cache** garde la police trouvée pour une famille et une taille demandées. Plein, il recycle sa page la plus ancienne. L'ancien code cherchait cette page dans une variable locale qui en masquait une autre, et finissait par écrire à l'indice 0.

**Le style** est calculé à chaque appel, d'après `FACE` :

| Style | Champ de `FM_OUTPUT` | Supplément d'avance |
|---|---|---|
| gras | `BOLD` = 1 | +1 |
| italique | `ITALIC` = 1 | 0 |
| contour | `SHADOW` = 1 | +1 |
| ombre | `SHADOW` = 2 | +2 |
| étendu, condensé | — | +1, −1 |

`EXTRA` est la somme des suppléments, ajoutée à `WID_MAX`. `UL_OFFSET`, `UL_SHADOW` et `UL_THICK` valent 1. L'ancien code calculait le gras une seule fois pour une famille et une taille, et laissait `BOLD` sans valeur s'il n'était pas demandé.

`src/impl_sys/kalinda-fonts-impl.adb`, lignes 102–209 après le lot 6e (108 lignes, voir le patch). **Ancre :** `function FM_SWAP_FONT ( IN_REC :FM_INPUT ) return FM_OUT_PTR is`

Bloc à insérer à la place :
```ada
function FM_SWAP_FONT ( IN_REC :FM_INPUT ) return FM_OUT_PTR is  --| LOT 6F : RECRITE. LE CACHE GARDE LA POLICE TROUVEE POUR UNE
  I                             : FMO_IDX                     := FIRST_FMO;  --| FAMILLE ET UNE TAILLE ; LE STYLE EST CALCULE A CHAQUE APPEL (IL
  P                             : FMO_IDX                     := 0;  --| RESTAIT CELUI DU PREMIER APPEL, ET BOLD N'AVAIT PAS DE VALEUR
  GRAS, OMBRE, LARGEUR, PENTE   : SBYTE                       := 0;  --| HORS DU GRAS). LA POLICE ABSENTE EST REMPLACEE (ELLE LEVAIT
                                                             --| CONSTRAINT_ERROR), ET LE CACHE PLEIN RECYCLE SA PLUS ANCIENNE
  function  TROUVE ( FAMILLE, TAILLE :SHORT ) return FONT_HDL is  --| PAGE (L'INDICE RESTAIT A 0 : CONSTRAINT_ERROR). LA POLICE :
    function TO_FONT_HDL        is new UNCHECKED_CONVERSION ( MEMORY.HDL, FONT_HDL );  --| LA TAILLE 0 EST CELLE DU SYSTEME (12), APPL_FONT EST GENEVA
    FA                          : SHORT                       := FAMILLE;  --| (MACINTOSH PLUS) ; SINON LA TAILLE LA PLUS PROCHE DE LA
    TA                          : SHORT                       := TAILLE;  --| FAMILLE (SANS MISE A L'ECHELLE), SINON LE CHICAGO 12
    H                           : MEMORY.HDL;
    function  ESSAI ( F, S :SHORT ) return MEMORY.HDL is
    begin
      if F < 0 or F > 255 or S < 1 or S > 127 then return null; end if;
      return RESOURCES.GET_RESOURCE( ( 'F', 'O', 'N', 'T' ), F * 128 + S );
    end ESSAI;
  begin
    if TA <= 0 then TA := 12; end if;
    if FA = 1 then FA := 3; end if;
    H := ESSAI( FA, TA );
    for D in SHORT range 1 .. 126 loop
      exit when MEMORY."/="( H, null );
      H := ESSAI( FA, TA - D );
      if MEMORY."="( H, null ) then H := ESSAI( FA, TA + D ); end if;
    end loop;
    if MEMORY."="( H, null ) then H := ESSAI( 0, 12 ); end if;
    return TO_FONT_HDL( H );
  end TROUVE;

begin
  while I /= 0 and then ( FMO( I ).FAMILY /= IN_REC.FAMILY or FMO( I ).SIZE /= IN_REC.SIZE ) loop
    P := I;
    I := FMO( I ).NEXT;
  end loop;
  if I = 0 then                                              --| PAS DANS LE CACHE : UNE PAGE LIBRE, OU LA PLUS ANCIENNE
    if FREE_FMO /= 0 then
      I := FREE_FMO;
      FREE_FMO := FMO( I ).NEXT;
    else
      I := FIRST_FMO; P := 0;
      while FMO( I ).NEXT /= 0 loop P := I; I := FMO( I ).NEXT; end loop;
      FMO( P ).NEXT := 0;
    end if;
    FMO( I ).NEXT := FIRST_FMO;
    FIRST_FMO := I;
    FMO( I ).FAMILY := IN_REC.FAMILY;
    FMO( I ).SIZE := IN_REC.SIZE;
    FMO( I ).BLK.FNT_HDL := TROUVE( IN_REC.FAMILY, IN_REC.SIZE );
  elsif P /= 0 then                                          --| DANS LE CACHE : EN TETE (LA PLUS RECEMMENT UTILISEE)
    FMO( P ).NEXT := FMO( I ).NEXT;
    FMO( I ).NEXT := FIRST_FMO;
    FIRST_FMO := I;
  end if;
  if IN_REC.FACE( BOLD ) then GRAS := 1; end if;             --| LE STYLE : GRAS 1, ITALIQUE 1, CONTOUR 1, OMBRE 2, ETENDU +1,
  if IN_REC.FACE( ITALIC ) then PENTE := 1; end if;          --| CONDENSE -1 ; EXTRA EN EST LA SOMME (L'AVANCE DE CHAQUE
  if IN_REC.FACE( SHADOW ) then OMBRE := 2; elsif IN_REC.FACE( OUTLINE ) then OMBRE := 1; end if;  --| CARACTERE)
  if IN_REC.FACE( EXTEND ) then LARGEUR := LARGEUR + 1; end if;
  if IN_REC.FACE( CONDENSE ) then LARGEUR := LARGEUR - 1; end if;
  declare
    FR                          : FONT_REC                    renames FMO( I ).BLK.FNT_HDL.all.all;
  begin
    FMO( I ).BLK := ( FNT_HDL   => FMO( I ).BLK.FNT_HDL,
                      BOLD      => GRAS,
                      ITALIC    => PENTE,
                      UL_OFFSET => 1,
                      UL_SHADOW => 1,
                      UL_THICK  => 1,
                      SHADOW    => OMBRE,
                      EXTRA     => GRAS + OMBRE + LARGEUR,
                      ASCENT    => SBYTE( FR.ASCENT ),
                      DESCENT   => SBYTE( FR.DESCENT ),
                      WID_MAX   => SBYTE( FR.WID_MAX ) + GRAS + OMBRE + LARGEUR,
                      LEADING   => SBYTE( FR.LEADING ),
                      UNUSED    => 0,
                      NUMER     => IN_REC.NUMER,
                      DENOM     => IN_REC.DENOM );
  end;
  return TO_FM_OUT_PTR( FMO( I ).BLK'ADDRESS );
```


`GET_FONT_INFO` passe par la même fonction :

`src/impl_sys/kalinda-draw-impl.adb`, lignes 996–1016 après le lot 6e. **Ancre :** `function GET_FONT_INFO return FONT_INFO is`

Bloc à remplacer :
```ada
function GET_FONT_INFO return FONT_INFO is
  use FONTS;
  PORT    : GRAF_REC          renames GET_PORT.all.all.O;
  FMI     : constant FM_INPUT:= (
                    FAMILY    => PORT.TX_FONT,
                    SIZE      => PORT.TX_SIZE,
                    FACE      => PORT.TX_FACE,
                    NEED_BITS => FALSE,
                    DEVICE    => 0,
                    NUMER     => (1,1),
                    DENOM     => (1,1)
                    );

  FMO     : FM_OUT_PTR;
begin
  FMO := FONTS.FM_SWAP_FONT( FMI );
  return (          ASCENT    => SHORT ( FMO.ASCENT ),
          DESCENT   => SHORT ( FMO.DESCENT ),
          WID_MAX   => SHORT ( FMO.WID_MAX ),
          LEADING   => SHORT ( FMO.LEADING )
          );
```
Bloc à insérer :
```ada
function GET_FONT_INFO return FONT_INFO is                   --| LOT 6F : LES MESURES DE LA POLICE QUE LE GESTIONNAIRE DES
  PORT                          : GRAF_REC                    renames GET_PORT.all.all.O;  --| POLICES CHOISIT (SUBSTITUTION COMPRISE) ; LA LARGEUR MAXIMALE
  FO                            : constant FONTS.FM_OUTPUT    := FONTS.FM_SWAP_FONT(  --| COMPTE LE STYLE
                                       ( FAMILY => PORT.TX_FONT, SIZE => PORT.TX_SIZE, FACE => PORT.TX_FACE, NEED_BITS => FALSE,
                                         DEVICE => 0, NUMER => ( 1, 1 ), DENOM => ( 1, 1 ) ) ).all;
begin
  return ( ASCENT => SHORT( FO.ASCENT ), DESCENT => SHORT( FO.DESCENT ), WID_MAX => SHORT( FO.WID_MAX ),
           LEADING => SHORT( FO.LEADING ) );
```


## 6f.3 Le curseur

**La règle** (Inside Macintosh) : `écran := ( écran et non masque ) ou exclusif dessin`.

| Masque | Dessin | Écran |
|---|---|---|
| 1 | 1 | noir |
| 1 | 0 | blanc |
| 0 | 1 | inversé |
| 0 | 0 | inchangé |

`SHOW_CURSOR` lit déjà l'écran sous le curseur (pour le rendre à `HIDE_CURSOR`). Il calcule l'image dans `IMAGE_CURSEUR` puis l'écrit. Avant, c'était une écriture masquée du dessin, sans l'inversion. Les curseurs de la ROM ont un dessin contenu dans le masque : leur aspect ne change pas.

`src/impl_sys/kalinda-draw-impl.adb`, ligne 309 après le lot 6e. **Ancre :** `SOUS_CURS_BITS : BIT_MAP := ( SOUS_CURSEUR'ADDRESS, 2, ((0,0),(16,16)) );`

Bloc à remplacer :
```ada
  SOUS_CURS_BITS                        : BIT_MAP                     := ( SOUS_CURSEUR'ADDRESS, 2, ((0,0),(16,16)) );
```
Bloc à insérer :
```ada
  SOUS_CURS_BITS                        : BIT_MAP                     := ( SOUS_CURSEUR'ADDRESS, 2, ((0,0),(16,16)) );
  IMAGE_CURSEUR                 : BITS_PLANE( 0 .. 15, 0 .. 15 );  --| LOT 6F : LE CURSEUR POSE SUR CE QU'IL CACHE
  IMAGE_BITS                    : BIT_MAP                     := ( IMAGE_CURSEUR'ADDRESS, 2, ( ( 0, 0 ), ( 16, 16 ) ) );
```


`src/impl_sys/kalinda-draw-impl.adb`, lignes 756–761 après le lot 6e. **Ancre :** `CSE : POINT := CURSOR_LOC + CSI;` (dans `SHOW_CURSOR`)

Bloc à remplacer :
```ada
              CSE             : POINT             := CURSOR_LOC + CSI;  --| COORDONNEES DE DEBUT DE TRANSFERT
              MSK_MMP         : BIT_MAP           := (LE_CURSEUR.MASK'ADDRESS, 2, ((0,0),(16,16)));
            begin
              CURSOR_LOC := CSE;
              VIDEO_DRVR.READ_LINES        ( SOUS_CURS_BITS, CSE, CSI, NV, NH );  --| SAUVER LA LIGNE ECRAN DANS LE SOUS CURSEUR
              VIDEO_DRVR.WRITE_MASKED_LINES( CURSEUR_BITS, CSI, CSE, NV, NH, SRC_COPY, MSK_MMP );  --| ECRIRE UNE LIGNE CURSEUR
```
Bloc à insérer :
```ada
              CSE             : POINT             := CURSOR_LOC + CSI;  --| COORDONNEES DE DEBUT DE TRANSFERT
            begin
              CURSOR_LOC := CSE;
              VIDEO_DRVR.READ_LINES        ( SOUS_CURS_BITS, CSE, CSI, NV, NH );  --| SAUVER LA LIGNE ECRAN DANS LE SOUS CURSEUR
              for V in CSI.V .. CSI.V + NV - 1 loop          --| LOT 6F : LA REGLE DU MACINTOSH. MASQUE 1 : LE DESSIN (NOIR OU
                for H in CSI.H .. CSI.H + NH - 1 loop        --| BLANC) ; MASQUE 0 : L'ECRAN, INVERSE OU LE DESSIN VAUT 1 (C'ETAIT
                  IMAGE_CURSEUR( V, H ) := ( SOUS_CURSEUR( V, H ) and not LE_CURSEUR.MASK( V, H ) ) xor LE_CURSEUR.DATA( V, H );  --| UNE ECRITURE MASQUEE : SANS
                end loop;                                    --| L'INVERSION)
              end loop;
              VIDEO_DRVR.WRITE_LINES( IMAGE_BITS, CSI, CSE, NV, NH, SRC_COPY );
```


## 6f.4 Les ports

**`MOVE_PORT_TO`** (Inside Macintosh) : le cadre du plan (`PORT_BITS.BOUNDS`) est déplacé pour que le coin du `PORT_RECT` soit au point global donné. Le `PORT_RECT` ne bouge pas. Avant, c'était le `PORT_RECT` qui bougeait. Le gestionnaire des fenêtres appelle `MOVE_PORT_TO` en trois endroits :
- à la création d'une fenêtre et à son déplacement, il suit `MOVE_PORT_TO` d'un `SET_ORIGIN`, si bien que le résultat est le même avec l'une ou l'autre règle ;
- pour le port des fenêtres (le bureau sous la barre des menus), il réduisait le `PORT_RECT` à la zone grisée par `PORT_SIZE` et `MOVE_PORT_TO`. Il le pose maintenant directement : ses coordonnées restent celles de l'écran.

`src/impl_sys/kalinda-draw-impl.adb`, lignes 580–589 après le lot 6e. **Ancre :** `procedure MOVE_PORT_TO ( TOP_LEFT_GLOBAL :POINT ) is`

Bloc à remplacer :
```ada
          procedure                     MOVE_PORT_TO                  ( TOP_LEFT_GLOBAL :POINT ) is

  PORT              : GRAF_REC          renames GET_PORT.all.all.O;  --| ACCEDER AU PORT COURANT DE LA TACHE EN COURS
  PBNDS             : RECT              renames PORT.PORT_BITS.BOUNDS;
  PRECT             : RECT              renames PORT.PORT_RECT;
  HL                : POINT             := PRECT.BOT_RIGHT - PRECT.TOP_LEFT;  --| DIAGONALE HAUTEUR LARGEUR DU PORT_RECT
  TL                : POINT             := PBNDS.TOP_LEFT + TOP_LEFT_GLOBAL;  --| NOUVEAU TOP_LEFT DU PORT_RECT
begin
  PRECT := ( TL , TL + HL );                                 --| NOUVELLES COORDONNEES DU PORT_RECT

```
Bloc à insérer :
```ada
procedure MOVE_PORT_TO ( TOP_LEFT_GLOBAL :POINT ) is         --| LOT 6F : RECRITE (INSIDE MACINTOSH). LE CADRE DU PLAN EST
  PORT                          : GRAF_REC                    renames GET_PORT.all.all.O;  --| DEPLACE POUR QUE LE COIN DU PORT_RECT SOIT EN TOP_LEFT_GLOBAL
begin                                                        --| A L'ECRAN ; LE PORT_RECT NE BOUGE PAS (C'ETAIT LUI QUI BOUGEAIT)
  OFFSET_RECT( PORT.PORT_BITS.BOUNDS, PORT.PORT_RECT.TOP_LEFT - TOP_LEFT_GLOBAL - PORT.PORT_BITS.BOUNDS.TOP_LEFT );
```


`src/impl_sys/kalinda-windows-impl.adb`, lignes 1912–1913 après le lot 6e. **Ancre :** `PORT_SIZE ( RFOND.BOT_RIGHT - RFOND.TOP_LEFT );`

Bloc à remplacer :
```ada
    PORT_SIZE    ( RFOND.BOT_RIGHT - RFOND.TOP_LEFT  );      --| REDUIRE LA TAILLE DU PORT FENETRES A CELLE DE LA ZONE GRISEE
    MOVE_PORT_TO ( (H=> 0, V=> MBAR_HEIGHT) );               --| METTRE LE HAUT GAUCHE DU PORT FENETRES AU COIN DE LA ZONE GRISEE (LES COORDONNEES RESTANT GLOBALES)
```
Bloc à insérer :
```ada
    GET_PORT.all.all.O.PORT_RECT := RFOND;                   --| LOT 6F : LE PORT FENETRES REDUIT A LA ZONE GRISEE, SES COORDONNEES
                                                             --| RESTANT CELLES DE L'ECRAN (MOVE_PORT_TO, A LA REGLE D'INSIDE
                                                             --| MACINTOSH, LES DECALERAIT)
```


**`INIT_PORT`** remettait la visibilité et la découpe à `null`, ce qui perdait les régions d'un port déjà ouvert (`OPEN_PORT` d'un port existant). Il les garde maintenant, remises au `PORT_RECT`. Un port neuf a toujours des régions nulles, qui ne restreignent rien (lot 6c).

`src/impl_sys/kalinda-draw-impl.adb`, lignes 471–477 après le lot 6e. **Ancre :** `procedure INIT_PORT ( PORT :in out GRAF_PORT ) is`

Bloc à remplacer :
```ada
          procedure                     INIT_PORT                     ( PORT :in out GRAF_PORT ) is

  use GRAF_PORTS;
begin
  if PORT = null then                                        --| PAS DE PORT A INITIALISER
    PORT := GRAF_PORTS.NEW_HANDLE;                           --| EN ALLOUER UN
    MEMORY.HLOCK( GRAF_PORTS.TO_HDL( PORT ) );               --| LOT 6B : VERROUILLE, IL NE BOUGERA PAS (DRAW LE RENOMME)
```
Bloc à insérer :
```ada
procedure INIT_PORT ( PORT :in out GRAF_PORT ) is            --| LOT 6F : UN PORT QUI A DEJA SES REGIONS LES GARDE, REMISES AU
  use GRAF_PORTS;                                            --| PORT_RECT (ELLES ETAIENT PERDUES, REMPLACEES PAR NULL)
  VIS, CLIP                     : RGN_HDL                     := null;
begin
  if PORT = null then                                        --| PAS DE PORT A INITIALISER
    PORT := GRAF_PORTS.NEW_HANDLE;                           --| EN ALLOUER UN
    MEMORY.HLOCK( GRAF_PORTS.TO_HDL( PORT ) );               --| LOT 6B : VERROUILLE, IL NE BOUGERA PAS (DRAW LE RENOMME)
  else
    VIS := PORT.all.all.O.VIS_RGN; CLIP := PORT.all.all.O.CLIP_RGN;
```

`src/impl_sys/kalinda-draw-impl.adb`, lignes 484–485 après le lot 6e. **Ancre :** `VIS_RGN => null,`

Bloc à remplacer :
```ada
                    VIS_RGN             => null,             --| PAS DE RESTRICTION DE VISIBILITE
                    CLIP_RGN            => null,             --| PAS DE DECOUPE
```
Bloc à insérer :
```ada
                    VIS_RGN             => VIS,              --| NULLE : PAS DE RESTRICTION DE VISIBILITE
                    CLIP_RGN            => CLIP,             --| NULLE : PAS DE DECOUPE
```

`src/impl_sys/kalinda-draw-impl.adb`, ligne 503 après le lot 6e. **Ancre :** `la ligne ); qui ferme l'agrégat du port, dans INIT_PORT (les deux lignes nouvelles la suivent)`

Bloc à remplacer :
```ada
                    );
```
Bloc à insérer :
```ada
                    );
  if RGNS."/="( VIS, null ) then RECT_RGN( PORT.all.all.O.VIS_RGN, PORT.all.all.O.PORT_RECT ); end if;  --| LOT 6F
  if RGNS."/="( CLIP, null ) then RECT_RGN( PORT.all.all.O.CLIP_RGN, PORT.all.all.O.PORT_RECT ); end if;
```


La suite (ce qui n'a pas changé, le banc, la régression, les restes et les points à valider) est dans `KALINDA_LOT_6F_SUITE.md`.
