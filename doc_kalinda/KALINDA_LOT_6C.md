# KALINDA — Lot 6c : revue de `DRAW` (2) — le tracé

Base : lot 6b. Patch : `KALINDA_LOT_6C.patch` (`git diff -M lot6b lot6c`), 7 fichiers (+1235 / −571 lignes), dont deux fichiers nouveaux : le banc `scripts/essai_trace.sh` et son source `src/essais/essai_trace.adb`.

Les numéros de ligne se rapportent à l'état après le lot 6b. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture. Le tracé de `std_procs` est réécrit : les routines nouvelles ou réécrites sont données en entier, avec la plage qu'elles remplacent. Sont seulement dans le patch : `.gitignore` (l'exécutable du banc), le script et le source du banc (décrits en 6c.8).

Le patch s'applique **depuis la racine du dépôt** : `git apply KALINDA_LOT_6C.patch`. Les sources de `DRAW` et `video_drvr.adb` sont en CRLF ; les fichiers nouveaux sont en LF.

**Les applications n'ont pas à être reconstruites** : la spécification `kalinda.ads` et la table de `DRAW` ne changent pas. `STD_RRECT`, qui gagne la taille des coins, est interne à l'implémentation.

## Le plan de la revue de `DRAW`, revu

Les arcs (`FRAME_ARC` et ses sœurs) passent au lot 6d, avec `PT_TO_ANGLE`, parce qu'ils ont le même besoin : des angles mesurés sur le rectangle, comme le fait le Macintosh, et des sinus sans bibliothèque mathématique en Ada 83. Les polygones, du lot 6d, demandent le même tracé des côtés obliques que les lignes obliques dans une région (`SAVE_IN_RGN`), qui passent donc aussi au lot 6d.

| Lot | Objet |
|---|---|
| 6b | Les régions et les rectangles |
| **6c** (ce lot) | Le tracé : `GET_PIXEL`, les rectangles, les régions, les lignes, la plume, les motifs et les modes, la découpe ; les ovales et les rectangles arrondis |
| 6d | Polygones, lignes obliques dans une région, arcs, `PT_TO_ANGLE` ; `MAP_*`, `SCALE_PT`, `RANDOM`, `STUFF_HEX` |
| 6e | Transferts de bits ; le tracé dans un plan en mémoire ; `SCROLL_RECT` |
| 6f | Texte, curseur, ports |

## Objet

Pour tester le tracé, il faut relire l'écran : le lot commence donc par **`GET_PIXEL`**, qui rendait toujours FAUX. Le banc **`essai_trace`** (6c.8) trace au hasard dans une zone de l'écran et garde un modèle des pixels d'une aire qui l'entoure. Il relit les pixels par `GET_PIXEL` après chaque tracé.

Les opérations tirées au hasard :
- les cinq verbes (cadre, peinture, effacement, inversion, remplissage) sur des rectangles, des ovales, des rectangles arrondis et des régions ;
- des lignes ;
- la taille, le motif et le mode de la plume, le motif du fond ;
- des découpes et des visibilités rectangulaires ou quelconques ;
- la plume cachée ;
- des cadres pendant `OPEN_RGN`.

Avec le `DRAW` du lot 6b (et le seul `GET_PIXEL` de ce lot), les 30 graines jouées échouent toutes. Avec ce lot, **12 graines et 7 200 opérations** passent, soit 42 millions de pixels relus. Tout le nouveau code de tracé est exécuté par le banc, et les huit modes du pilote vidéo aussi.

Plutôt que de corriger routine par routine, le lot donne au tracé **un cœur commun**. Chaque forme devient une région en coordonnées locales. Cette région est réduite au cadre du plan, au `PORT_RECT`, à la visibilité et à la découpe, puis remplie avec le motif et le mode du verbe. Les régions sont sûres depuis le lot 6b ; le tracé repose maintenant sur elles.

| | Lot 6b | Lot 6c |
|---|---|---|
| `GET_PIXEL` | toujours FAUX | le pixel de l'écran (par le pilote) ou d'un plan en mémoire |
| Lignes | pentes calculées en `FIXED`, qui est un **entier** : divisions entières, lignes fausses, et `CONSTRAINT_ERROR` | segment de Bresenham, chaque pixel élargi de la plume |
| `FRAME_RECT` découpé | la taille de la plume comparée au rectangle **découpé** : un cadre découpé devenait un rectangle plein | quatre côtés, chacun découpé |
| Ovales | `STD_OVAL` : une ébauche qui ne traçait rien | tracés : les pixels dont le centre est dans l'ellipse |
| Rectangles arrondis | `STD_RRECT` vide, et la taille des coins perdue en chemin | tracés : l'ovale des coins promené dans le rectangle |
| Cadre d'une région | ne tenait compte ni du `PORT_RECT` ni du cadre du plan | découpé comme le reste |
| Remplissage d'une région | une table de travail de 512 valeurs : débordement sur une région un peu riche | à la mesure de la région |
| Cadres pendant `OPEN_RGN` | seuls les rectangles et les lignes entraient dans la région | aussi les ovales, les rectangles arrondis et les régions (`FRAME_RGN`) |
| Port fait par `INIT_PORT` seul (visibilité et découpe nulles) | tout tracé déréférençait une région nulle | une région nulle ne restreint rien |
| Mode `NOT_SRC_BIC` du pilote | le motif lu sans le modulo 8 : `CONSTRAINT_ERROR` | correct |

![Le banc essai_trace sur le lot 6b et sur le lot 6c ; la zone du banc pendant une graine](KALINDA_LOT_6C.png)

## 6c.1 `GET_PIXEL`

`GET_PIXEL( H, V )` rend VRAI si le pixel `(H, V)` du plan du port courant est noir. Les coordonnées sont locales, et le pixel est FAUX hors du cadre du plan. Comme sur le Macintosh, la routine ne cache pas le curseur : un programme qui relit l'écran cache le curseur d'abord (le banc le fait).
- **L'écran** est reconnu à son adresse nulle (celle de `SCREEN_BITMAP`). Le pixel est lu par le pilote vidéo (`READ_LINES`) dans un plan d'un seul pixel.
- **Un plan en mémoire** est lu à son adresse : c'est un `BITS_PLANE` aux bornes du plan, rangé comme le pilote le range. `ROW_BYTES` n'est pas utilisé, ni ici ni par le pilote.

`src/impl_sys/kalinda-draw-impl.adb`, lignes 2165–2167 après le lot 6b. **Ancre :** `function GET_PIXEL ( H, V :SHORT ) return BOOLEAN is`

Bloc à remplacer :
```ada
function GET_PIXEL ( H, V :SHORT ) return BOOLEAN is
begin
  return FALSE;
```
Bloc à insérer :
```ada
function GET_PIXEL ( H, V :SHORT ) return BOOLEAN is         --| LOT 6C : VRAI SI LE PIXEL (H, V) DU PLAN DU PORT COURANT EST
  PB                            : constant BIT_MAP            := GET_PORT.all.all.O.PORT_BITS;  --| NOIR (COORDONNEES LOCALES ; FAUX HORS DU PLAN). C'ETAIT
begin                                                        --| TOUJOURS FAUX
  if not PT_IN_RECT( ( H => H, V => V ), PB.BOUNDS ) then return FALSE; end if;
  if PB.BASE_ADDR = SCREEN_BITMAP.BASE_ADDR then             --| L'ECRAN : LU PAR LE PILOTE DANS UN PLAN D'UN PIXEL
    declare
      PIXEL                     : BITS_PLANE( 0 .. 0, 0 .. 0 );
      UN_PIXEL                  : constant BIT_MAP            := ( PIXEL'ADDRESS, 1, ( ( 0, 0 ), ( 1, 1 ) ) );
    begin
      VIDEO_DRVR.READ_LINES( UN_PIXEL, ( H => H, V => V ) - PB.BOUNDS.TOP_LEFT, ( 0, 0 ), 1, 1 );
      return PIXEL( 0, 0 );
    end;
  end if;
  declare                                                    --| UN PLAN EN MEMOIRE
    type PLAN                   is new BITS_PLANE( PB.BOUNDS.TOP_LEFT.V .. PB.BOUNDS.BOT_RIGHT.V - 1,
                                                   PB.BOUNDS.TOP_LEFT.H .. PB.BOUNDS.BOT_RIGHT.H - 1 );
    BITS                        : PLAN;                       for BITS use at PB.BASE_ADDR;
  begin
    return BITS( V, H );
  end;
```


## 6c.2 Le cœur commun du tracé

Ces routines sont nouvelles. Le bloc remplace `UNPROTECTED_FILL_RECT`, de `procedure UNPROTECTED_FILL_RECT` (ligne 135 après le lot 6b) jusqu'à `end UNPROTECTED_FILL_RECT;` (ligne 146). `UNPROTECTED_FILL_RECT` devient une enveloppe, à la fin du bloc.

- `CADRE_DE_TRACE( R )` donne R réduit au cadre du plan (`PORT_BITS.BOUNDS`), au `PORT_RECT` et aux cadres de la visibilité et de la découpe. Une région nulle ne restreint rien : c'est le cas d'un port fait par `INIT_PORT` seul. Le Macintosh, lui, lui donne des régions « grandes ouvertes ».
- `RESTREINDRE( X )` intersecte X avec la visibilité et la découpe quand elles ne sont pas rectangulaires.
- `TRACER_RECT` et `TRACER_RGN` tracent une forme, découpe comprise. Le cas le plus courant (tout rectangulaire) reste un simple rectangle rempli, sans allocation.
- `REMPLIR_RECT` et `REMPLIR_RGN` écrivent à l'écran une forme déjà découpée. `REMPLIR_RGN` parcourt les bandes de la région avec le cumul de ses lignes (`XOR_ACCU`). Sa table de travail est à la mesure de la région, alors que l'ancien `UNPROTECTED_FILL_RGN` avait une table de 512 valeurs.
- `CHOISIR` donne le motif et le mode de chaque verbe (Inside Macintosh I-153) :

  | Verbe | Motif | Mode |
  |---|---|---|
  | cadre, peinture | de la plume | de la plume |
  | effacement | du fond | copie |
  | inversion | noir | OU exclusif |
  | remplissage | donné | copie |
- `PLUME_NULLE` : une plume de largeur ou de hauteur nulle ne trace ni ligne ni cadre.

```ada
  function  RECTANGULAIRE       ( R :RGN_HDL ) return BOOLEAN is  --| LOT 6C : SANS EFFET DE DECOUPE AU-DELA DE SON CADRE (NULLE
  begin                                                      --| OU SANS DONNEES)
    return RGNS."="( R, null ) or else RGNS."="( R.all, null ) or else R.all.all.T'LENGTH = 0;
  end RECTANGULAIRE;

  function  CADRE_DE_TRACE      ( R :RECT ) return RECT is   --| LOT 6C : R REDUIT AU CADRE DU PLAN, AU PORT_RECT ET AUX CADRES
    PORT                        : GRAF_REC                    renames GET_PORT.all.all.O;  --| DE LA VISIBILITE ET DE LA DECOUPE (UNE REGION NULLE NE
    C                           : RECT                        := N_RECT_INTERSECT( ( PORT.PORT_BITS.BOUNDS,  --| RESTREINT RIEN : PORT FAIT PAR INIT_PORT SEUL)
                                                                                     PORT.PORT_RECT, R ) );
  begin
    if not RGNS."="( PORT.VIS_RGN, null ) then C := N_RECT_INTERSECT( ( C, PORT.VIS_RGN.all.all.E ) ); end if;
    if not RGNS."="( PORT.CLIP_RGN, null ) then C := N_RECT_INTERSECT( ( C, PORT.CLIP_RGN.all.all.E ) ); end if;
    return C;
  end CADRE_DE_TRACE;

  procedure RESTREINDRE         ( X :in out RGN_HDL ) is     --| LOT 6C : X INTERSECTE LA VISIBILITE ET LA DECOUPE QUAND ELLES
    PORT                        : GRAF_REC                    renames GET_PORT.all.all.O;  --| NE SONT PAS RECTANGULAIRES
  begin
    if not RECTANGULAIRE( PORT.VIS_RGN ) then SECT_RGN( X, PORT.VIS_RGN, X ); end if;
    if not RECTANGULAIRE( PORT.CLIP_RGN ) then SECT_RGN( X, PORT.CLIP_RGN, X ); end if;
  end RESTREINDRE;

  procedure CHOISIR             ( VERB :GRAF_VERB; MO :out PATTERN; MODE :out TRANSFER_MODE ) is  --| LOT 6C : LE MOTIF ET LE MODE DE CHAQUE VERBE (INSIDE MACINTOSH
    PORT                        : GRAF_REC                    renames GET_PORT.all.all.O;  --| I-153) : CADRE ET PEINTURE AVEC LA PLUME, EFFACEMENT AVEC LE
  begin                                                      --| FOND EN COPIE, INVERSION PAR OU EXCLUSIF DU NOIR, REMPLISSAGE
    case VERB is                                             --| AVEC LE MOTIF DONNE EN COPIE
      when VFRAME | VPAINT      => MO := PORT.PN_STATE.PN_PAT; MODE := PORT.PN_STATE.PN_MODE;
      when VERASE               => MO := PORT.BK_PAT;          MODE := SRC_COPY;
      when VINVERT              => MO := PAT_BLACK;            MODE := SRC_XOR;
      when VFILL                => MO := PORT.FILL_PAT;        MODE := SRC_COPY;
    end case;
  end CHOISIR;

  procedure REMPLIR_RECT        ( R :RECT; MO :PATTERN; MODE :TRANSFER_MODE ) is  --| LOT 6C : R, LOCAL, NON VIDE ET DANS LE CADRE DU PLAN
    HG                          : constant POINT              := GET_PORT.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT;
  begin
    HIDE_CURSOR;
    VIDEO_DRVR.WRITE_PAT_LINES( MO, R.TOP_LEFT - HG, NV => R.BOT_RIGHT.V - R.TOP_LEFT.V, NH => R.BOT_RIGHT.H - R.TOP_LEFT.H, MODE => MODE );
    SHOW_CURSOR;
  end REMPLIR_RECT;

  procedure REMPLIR_RGN         ( S :RGN_HDL; MO :PATTERN; MODE :TRANSFER_MODE ) is  --| LOT 6C : S, LOCALE, NON VIDE ET DANS LE CADRE DU PLAN. CHAQUE
    UN                          : constant SHORT              := POSITIVE_SHORT'FIRST;  --| BANDE ENTRE DEUX LIGNES DE LA REGION EST REMPLIE PAR SES
  begin                                                      --| INTERVALLES (LE CUMUL DES LIGNES)
    if RECTANGULAIRE( S ) then REMPLIR_RECT( S.all.all.E, MO, MODE ); return; end if;
    declare
      TA                        : constant NATURAL            := S.all.all.T'LENGTH;  --| UN CUMUL A MOINS DE TA VALEURS
      CQ, CT                    : SEGMENTS                    := RGNS.NEW_HANDLE( TA );
      HG                        : constant POINT              := GET_PORT.all.all.O.PORT_BITS.BOUNDS.TOP_LEFT;
      LA                        : SHORT                       := UN;
      V, VN, IC, A, B           : SHORT;
    begin
      CQ.all.all.T( UN ) := END_MARK;
      HIDE_CURSOR;
      V := S.all.all.T( LA );
      while V /= END_MARK loop
        LA := LA + 1;
        XOR_ACCU( S, CQ, CT, LA, UN, UN );                   --| LE CONTENU DES LIGNES V .. VN - 1
        VN := S.all.all.T( LA );
        if VN /= END_MARK then
          IC := UN;
          while CQ.all.all.T( IC ) /= END_MARK loop
            A := CQ.all.all.T( IC ); B := CQ.all.all.T( IC + 1 ); IC := IC + 2;
            VIDEO_DRVR.WRITE_PAT_LINES( MO, ( V => V - HG.V, H => A - HG.H ), VN - V, B - A, MODE );
          end loop;
        end if;
        V := VN;
      end loop;
      SHOW_CURSOR;
      RGNS.DISPOS_HANDLE( CQ ); RGNS.DISPOS_HANDLE( CT );
    end;
  end REMPLIR_RGN;

  procedure TRACER_RECT         ( R :RECT; MO :PATTERN; MODE :TRANSFER_MODE ) is  --| LOT 6C : TRACER LE RECTANGLE R (LOCAL), DECOUPE COMPRISE
    PORT                        : GRAF_REC                    renames GET_PORT.all.all.O;
    C                           : constant RECT               := CADRE_DE_TRACE( R );
    X                           : RGN_HDL;
  begin
    if EMPTY_RECT( C ) then return; end if;
    if RECTANGULAIRE( PORT.VIS_RGN ) and RECTANGULAIRE( PORT.CLIP_RGN ) then
      REMPLIR_RECT( C, MO, MODE );
    else
      X := NEW_RGN; RECT_RGN( X, C );
      RESTREINDRE( X );
      if not EMPTY_RGN( X ) then REMPLIR_RGN( X, MO, MODE ); end if;
      DISPOSE_RGN( X );
    end if;
  end TRACER_RECT;

  procedure TRACER_RGN          ( F :RGN_HDL; MO :PATTERN; MODE :TRANSFER_MODE ) is  --| LOT 6C : TRACER LA REGION F (LOCALE), DECOUPE COMPRISE ; F
    C                           : RECT;                      --| N'EST PAS MODIFIEE
    X                           : RGN_HDL;
  begin
    if EMPTY_RGN( F ) then return; end if;
    if F.all.all.T'LENGTH = 0 then TRACER_RECT( F.all.all.E, MO, MODE ); return; end if;
    C := CADRE_DE_TRACE( F.all.all.E );
    if EMPTY_RECT( C ) then return; end if;
    X := NEW_RGN; RECT_RGN( X, C );
    SECT_RGN( X, F, X );
    RESTREINDRE( X );
    if not EMPTY_RGN( X ) then REMPLIR_RGN( X, MO, MODE ); end if;
    DISPOSE_RGN( X );
  end TRACER_RGN;

  function  PLUME_NULLE         return BOOLEAN is            --| LOT 6C : UNE PLUME DE LARGEUR OU DE HAUTEUR NULLE NE TRACE
    PORT                        : GRAF_REC                    renames GET_PORT.all.all.O;  --| NI LIGNE NI CADRE
  begin
    return PORT.PN_STATE.PN_SIZE.H <= 0 or PORT.PN_STATE.PN_SIZE.V <= 0;
  end PLUME_NULLE;

--______________________________________________________________________________________________________________________

          procedure                     UNPROTECTED_FILL_RECT                             ( R :RECT; MO :PATTERN ) is  --| ECRITURE D'UN RECTANGLE A L'ECRAN SANS PROTECTION
begin                                                        --| LOT 6C : R DOIT ETRE DANS LE CADRE DU PLAN ; LE MODE DE LA PLUME
  if not EMPTY_RECT( R ) then REMPLIR_RECT( R, MO, GET_PORT.all.all.O.PN_STATE.PN_MODE ); end if;
end       UNPROTECTED_FILL_RECT;
```

`UNPROTECTED_FILL_RGN` devient aussi une enveloppe de `REMPLIR_RGN`. Elle ne sert plus qu'à `SCROLL_RECT`. `DROITE_BRESENHAM`, qui suit, est retirée. Le bloc remplace donc tout, de `procedure UNPROTECTED_FILL_RGN` (ligne 256) jusqu'à `end DROITE_BRESENHAM;` (ligne 376) ; `SAVE_IN_RGN`, qui vient ensuite, est gardée :

```ada
procedure UNPROTECTED_FILL_RGN ( R :RGN_HDL; MO :PATTERN ) is  --| ECRITURE D'UNE REGION A L'ECRAN SANS PROTECTION D'ADRESSAGE (REGION EN COORDONNEES LOCALES DU PORT)
begin                                                        --| LOT 6C : PAR REMPLIR_RGN (LA TABLE DE TRAVAIL DE 512 VALEURS
  if not EMPTY_RGN( R ) then REMPLIR_RGN( R, MO, GET_PORT.all.all.O.PN_STATE.PN_MODE ); end if;  --| DEBORDAIT) ; LE MODE DE LA PLUME. DROITE_BRESENHAM EST RETIREE
end       UNPROTECTED_FILL_RGN;
```

## 6c.3 Les formes construites comme des régions

Ces procédures sont nouvelles, dans `DRAW_RGNS`, à la fin, avant `END DRAW_RGNS;`. Elles construisent des régions par lignes : `REGION_DE_RANGEES` reçoit, pour chaque ligne V, un intervalle de pixels `G( V ) <= H < D( V )`. Elle en fait une région en forme normale : chaque ligne de la région est le OU exclusif de l'intervalle et de celui de la ligne d'avant.

**L'ovale** (`OVALE`) contient les pixels dont le **centre** est dans l'ellipse inscrite dans le rectangle. En entiers, avec `X = 2H + 1 − (L + R)`, `Y = 2V + 1 − (T + B)`, `W = R − L` et `HT = B − T`, la condition s'écrit :

`X² · HT² + Y² · W² ≤ W² · HT²`

`LIGNE_OVALE` en tire, pour chaque ligne, le plus grand X qui convient, avec la bonne parité. Le calcul se fait en `LONG_LONG`, avec une racine carrée entière. Le Macintosh trace ses ovales à peu près ainsi, mais au pixel près, son algorithme n'est pas connu.

**Le rectangle arrondi** (`RECT_ARRONDI`) est l'ovale de ses coins (largeur × hauteur), promené dans le rectangle : c'est une somme de Minkowski. Ses coins sont donc des quarts de cet ovale, et ses côtés sont droits. Une largeur ou une hauteur plus grande que le rectangle y est ramenée ; une largeur ou une hauteur nulle donne le rectangle.

Seules les lignes visibles sont construites (paramètres `VMIN` et `VMAX`). Un ovale qui déborde largement de l'écran ne coûte donc que ses lignes visibles.

`AJOUTE_REGION` ajoute une région à la région en construction (`OPEN_RGN`). Ses points d'inversion vont au collecteur, en OU exclusif, comme ceux d'un cadre de rectangle.

```ada
--|  PROCEDURE REGION_DE_RANGEES
PROCEDURE REGION_DE_RANGEES ( R :IN OUT RGN_HDL; G, D :TABLE_RANGEES ) IS  --| LOT 6C : LA REGION DONT LA LIGNE V A LES PIXELS G( V ) <= H <
  NB                            : CONSTANT LONG               := LONG( G'LENGTH );  --| D( V ) (AUCUN SI D( V ) <= G( V )). CHAQUE LIGNE DE LA REGION
  TAILLE                        : CONSTANT LONG               := 6 * ( NB + 1 ) + 1;  --| EST LE OU EXCLUSIF DE L'INTERVALLE ET DE CELUI DE LA LIGNE
  IQ                            : SHORT                       := POSITIVE_SHORT'FIRST;  --| D'AVANT : AU PLUS 4 H, LE V ET LA MARQUE
  PG, PD                        : SHORT                       := 0;  --| L'INTERVALLE DE LA LIGNE PRECEDENTE (VIDE SI PD <= PG)
  CG, CD                        : SHORT;
  HAUT, BAS                     : SHORT                       := 0;
  GAUCHE                        : SHORT                       := SHORT'LAST;
  DROITE                        : SHORT                       := SHORT'FIRST;
  PREMIERE                      : BOOLEAN                     := TRUE;
  VAL                           : ARRAY ( 1 .. 4 ) OF SHORT;
  NV                            : NATURAL;
BEGIN
  IF RGNS."="( R, NULL ) THEN R := NEW_RGN; END IF;
  IF TAILLE > LONG( POSITIVE_SHORT'LAST ) - 1 THEN RAISE STORAGE_ERROR; END IF;  --| REGION TROP GRANDE (rgnTooBigErr)
  RGNS.SET_HANDLE_SIZE( R, NATURAL( TAILLE ) );
  DECLARE
    OS                          : RGNS.OBJET                  RENAMES R.ALL.ALL;
  BEGIN
    FOR K IN 0 .. NB LOOP                                    --| LA LIGNE APRES LA DERNIERE REFERME LA REGION
      IF K < NB THEN
        CG := G( G'FIRST + SHORT( K ) ); CD := D( D'FIRST + SHORT( K ) );
      ELSE
        CG := 0; CD := 0;
      END IF;
      NV := 0;
      IF PG < PD THEN VAL( 1 ) := PG; VAL( 2 ) := PD; NV := 2; END IF;
      IF CG < CD THEN
        VAL( NV + 1 ) := CG; VAL( NV + 2 ) := CD; NV := NV + 2;
        IF CG < GAUCHE THEN GAUCHE := CG; END IF;
        IF CD > DROITE THEN DROITE := CD; END IF;
      END IF;
      FOR A IN 2 .. NV LOOP                                  --| TRI PAR INSERTION
        FOR B IN REVERSE 2 .. A LOOP
          EXIT WHEN VAL( B - 1 ) <= VAL( B );
          CG := VAL( B ); VAL( B ) := VAL( B - 1 ); VAL( B - 1 ) := CG;
        END LOOP;
      END LOOP;
      DECLARE                                                --| DEUX VALEURS EGALES S'ANNULENT (PILE)
        S                       : NATURAL                     := 0;
      BEGIN
        FOR A IN 1 .. NV LOOP
          IF S > 0 AND THEN VAL( S ) = VAL( A ) THEN S := S - 1; ELSE S := S + 1; VAL( S ) := VAL( A ); END IF;
        END LOOP;
        NV := S;
      END;
      IF NV > 0 THEN                                         --| UNE LIGNE DE CHANGEMENT EN V
        BAS := G'FIRST + SHORT( K );
        IF PREMIERE THEN HAUT := BAS; PREMIERE := FALSE; END IF;
        OS.T( IQ ) := BAS; IQ := IQ + 1;
        FOR A IN 1 .. NV LOOP OS.T( IQ ) := VAL( A ); IQ := IQ + 1; END LOOP;
        OS.T( IQ ) := END_MARK; IQ := IQ + 1;
      END IF;
      IF K < NB THEN PG := G( G'FIRST + SHORT( K ) ); PD := D( D'FIRST + SHORT( K ) ); END IF;
    END LOOP;
    OS.T( IQ ) := END_MARK;
    IF PREMIERE THEN OS.E := ( ( 0, 0 ), ( 0, 0 ) );         --| AUCUN PIXEL
    ELSE OS.E := ( ( V => HAUT, H => GAUCHE ), ( V => BAS, H => DROITE ) ); END IF;
  END;
  RGNS.SET_HANDLE_SIZE( R, NATURAL( IQ ) );
  NORMALISER( R );
END REGION_DE_RANGEES;
--|#############################################################################################################################################################
--|  FUNCTION RACINE
FUNCTION RACINE ( N :LONG_LONG ) RETURN LONG_LONG IS         --| LOT 6C : LA PARTIE ENTIERE DE LA RACINE CARREE (NEWTON)
  X                             : LONG_LONG                   := N;
  Y                             : LONG_LONG;
BEGIN
  IF N <= 0 THEN RETURN 0; END IF;
  Y := ( X + 1 ) / 2;
  WHILE Y < X LOOP
    X := Y; Y := ( X + N / X ) / 2;
  END LOOP;
  RETURN X;
END RACINE;
--|#############################################################################################################################################################
--|  PROCEDURE LIGNE_OVALE
PROCEDURE LIGNE_OVALE ( CADRE :RECT; V :SHORT; G, D :OUT SHORT ) IS  --| LOT 6C : UN PIXEL EST DANS L'OVALE SI SON CENTRE EST DANS
  L                             : CONSTANT LONG_LONG          := LONG_LONG( CADRE.TOP_LEFT.H );  --| L'ELLIPSE INSCRITE : AVEC X = 2H + 1 - (L + R),
  T                             : CONSTANT LONG_LONG          := LONG_LONG( CADRE.TOP_LEFT.V );  --| Y = 2V + 1 - (T + B), W = R - L, H = B - T :
  RR                            : CONSTANT LONG_LONG          := LONG_LONG( CADRE.BOT_RIGHT.H );  --| X*X*H*H + Y*Y*W*W <= W*W*H*H.
  B                             : CONSTANT LONG_LONG          := LONG_LONG( CADRE.BOT_RIGHT.V );  --| SUR LA LIGNE V, LE PLUS GRAND X (DE LA PARITE DE L + R + 1)
  W                             : CONSTANT LONG_LONG          := RR - L;  --| DONNE LES DEUX BOUTS
  H                             : CONSTANT LONG_LONG          := B - T;
  Y                             : CONSTANT LONG_LONG          := 2 * LONG_LONG( V ) + 1 - ( T + B );
  K                             : LONG_LONG;
  X                             : LONG_LONG;
BEGIN
  G := CADRE.TOP_LEFT.H; D := CADRE.TOP_LEFT.H;              --| VIDE A PRIORI
  IF W <= 0 OR H <= 0 OR Y * Y >= H * H THEN RETURN; END IF;
  K := W * W * ( H * H - Y * Y );
  X := RACINE( K / ( H * H ) );
  WHILE ( X + 1 ) * ( X + 1 ) * H * H <= K LOOP X := X + 1; END LOOP;
  WHILE X > 0 AND THEN X * X * H * H > K LOOP X := X - 1; END LOOP;
  IF X MOD 2 /= ( L + RR + 1 ) MOD 2 THEN X := X - 1; END IF;  --| X = 2H + 1 - (L + R) A LA PARITE DE L + R + 1
  IF X < 0 THEN RETURN; END IF;
  G := SHORT( ( L + RR - 1 - X ) / 2 );
  D := SHORT( ( L + RR - 1 + X ) / 2 + 1 );
END LIGNE_OVALE;
--|#############################################################################################################################################################
--|  PROCEDURE OVALE
PROCEDURE OVALE ( CADRE :RECT; R :IN OUT RGN_HDL; VMIN :SHORT := SHORT'FIRST; VMAX :SHORT := SHORT'LAST ) IS  --| LOT 6C : L'OVALE INSCRIT DANS LE CADRE, RESTREINT AUX LIGNES
  V1                            : SHORT                       := CADRE.TOP_LEFT.V;  --| VMIN .. VMAX - 1 (LE TRACE N'A BESOIN QUE DES LIGNES VISIBLES)
  V2                            : SHORT                       := CADRE.BOT_RIGHT.V;
BEGIN
  IF V1 < VMIN THEN V1 := VMIN; END IF;
  IF V2 > VMAX THEN V2 := VMAX; END IF;
  IF EMPTY_RECT( CADRE ) OR V1 >= V2 THEN RECT_RGN( R, ( ( 0, 0 ), ( 0, 0 ) ) ); RETURN; END IF;
  DECLARE
    GA, DA                      : TABLE_RANGEES( V1 .. V2 - 1 );
  BEGIN
    FOR V IN GA'RANGE LOOP LIGNE_OVALE( CADRE, V, GA( V ), DA( V ) ); END LOOP;
    REGION_DE_RANGEES( R, GA, DA );
  END;
END OVALE;
--|#############################################################################################################################################################
--|  PROCEDURE RECT_ARRONDI
PROCEDURE RECT_ARRONDI ( CADRE :RECT; LARGEUR, HAUTEUR :SHORT; R :IN OUT RGN_HDL;  --| LOT 6C : LE RECTANGLE ARRONDI EST L'OVALE DE LARGEUR X
                         VMIN :SHORT := SHORT'FIRST; VMAX :SHORT := SHORT'LAST ) IS  --| HAUTEUR PROMENE DANS LE CADRE (SOMME DE MINKOWSKI) : SES COINS
  L                             : CONSTANT SHORT              := CADRE.TOP_LEFT.H;  --| SONT DES QUARTS D'OVALE, SES COTES DROITS. LARGEUR ET HAUTEUR
  T                             : CONSTANT SHORT              := CADRE.TOP_LEFT.V;  --| SONT RAMENEES A CELLES DU CADRE ; NULLES, C'EST LE RECTANGLE
  W                             : CONSTANT SHORT              := CADRE.BOT_RIGHT.H - CADRE.TOP_LEFT.H;
  H                             : CONSTANT SHORT              := CADRE.BOT_RIGHT.V - CADRE.TOP_LEFT.V;
  OW                            : SHORT                       := LARGEUR;
  OH                            : SHORT                       := HAUTEUR;
  V1                            : SHORT                       := CADRE.TOP_LEFT.V;
  V2                            : SHORT                       := CADRE.BOT_RIGHT.V;
BEGIN
  IF V1 < VMIN THEN V1 := VMIN; END IF;
  IF V2 > VMAX THEN V2 := VMAX; END IF;
  IF EMPTY_RECT( CADRE ) OR V1 >= V2 THEN RECT_RGN( R, ( ( 0, 0 ), ( 0, 0 ) ) ); RETURN; END IF;
  IF OW > W THEN OW := W; END IF;
  IF OH > H THEN OH := H; END IF;
  IF OW <= 0 OR OH <= 0 THEN                                 --| COINS CARRES
    RECT_RGN( R, ( ( V => V1, H => L ), ( V => V2, H => CADRE.BOT_RIGHT.H ) ) );
    RETURN;
  END IF;
  DECLARE
    PETIT                       : CONSTANT RECT               := ( ( V => T, H => L ), ( V => T + OH, H => L + OW ) );  --| L'OVALE DES COINS, EN HAUT A GAUCHE
    AO, BO                      : TABLE_RANGEES( T .. T + OH - 1 );
    GA, DA                      : TABLE_RANGEES( V1 .. V2 - 1 );
    LO, HI                      : SHORT;
  BEGIN
    FOR V IN AO'RANGE LOOP LIGNE_OVALE( PETIT, V, AO( V ), BO( V ) ); END LOOP;
    FOR V IN GA'RANGE LOOP                                   --| LA LIGNE V REUNIT LES LIGNES V - DY DE L'OVALE,
      LO := V - ( H - OH ); IF LO < T THEN LO := T; END IF;  --| 0 <= DY <= H - OH, ALLONGEES DE W - OW A DROITE
      HI := V; IF HI > T + OH - 1 THEN HI := T + OH - 1; END IF;
      GA( V ) := SHORT'LAST; DA( V ) := SHORT'FIRST;
      FOR VO IN LO .. HI LOOP
        IF AO( VO ) < BO( VO ) THEN
          IF AO( VO ) < GA( V ) THEN GA( V ) := AO( VO ); END IF;
          IF BO( VO ) + ( W - OW ) > DA( V ) THEN DA( V ) := BO( VO ) + ( W - OW ); END IF;
        END IF;
      END LOOP;
      IF DA( V ) <= GA( V ) THEN GA( V ) := L; DA( V ) := L; END IF;
    END LOOP;
    REGION_DE_RANGEES( R, GA, DA );
  END;
END RECT_ARRONDI;
--|#############################################################################################################################################################
--|  PROCEDURE AJOUTE_REGION
PROCEDURE AJOUTE_REGION ( R :RGN_HDL ) IS                    --| LOT 6C : SES POINTS D'INVERSION VONT AU COLLECTEUR DE LA
  E                             : RECT;                      --| REGION EN CONSTRUCTION (OU EXCLUSIF, COMME LES CADRES)
BEGIN
  IF EMPTY_RGN( R ) THEN RETURN; END IF;
  E := R.ALL.ALL.E;
  IF R.ALL.ALL.T'LENGTH = 0 THEN                             --| UN RECTANGLE : SES QUATRE COINS
    AJOUTE_SEGMENT( E.TOP_LEFT, ( V => E.TOP_LEFT.V, H => E.BOT_RIGHT.H ) );
    AJOUTE_SEGMENT( ( V => E.BOT_RIGHT.V, H => E.TOP_LEFT.H ), E.BOT_RIGHT );
    RETURN;
  END IF;
  DECLARE
    POINTS                      : COLLECTEUR;
    NP                          : SHORT;
  BEGIN
    DEVELOPPE_EN_POINTS( R, POINTS );
    NP := POINTS.ALL.ALL.T'FIRST;
    WHILE NP < POINTS.ALL.ALL.E LOOP                         --| PAR PAIRES (CHAQUE LIGNE A UN NOMBRE PAIR DE H)
      AJOUTE_SEGMENT( DECOMPOSE( POINTS.ALL.ALL.T( NP ) ), DECOMPOSE( POINTS.ALL.ALL.T( NP + 1 ) ) );
      NP := NP + 2;
    END LOOP;
    COLLECTEURS.DISPOS_HANDLE( POINTS );
  END;
END AJOUTE_REGION;
--|----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
END DRAW_RGNS;
```

Elles sont déclarées dans la spécification de `DRAW_RGNS`, avec le type `TABLE_RANGEES` :

`src/impl_sys/kalinda-draw-impl.adb`, ligne 377 après le lot 6b. **Ancre :** `procedure TRANSFEREREGION ( S :SEGMENTS; IFIN :SHORT; R :in out RGN_HDL );`

Bloc à remplacer :
```ada
    procedure TRANSFEREREGION   ( S :SEGMENTS; IFIN :SHORT; R :in out RGN_HDL );  --| LOT 6B : COPIE S( 1 .. IFIN ) DANS R, CADRE ET FORME NORMALE
```
Bloc à insérer :
```ada
    procedure TRANSFEREREGION   ( S :SEGMENTS; IFIN :SHORT; R :in out RGN_HDL );  --| LOT 6B : COPIE S( 1 .. IFIN ) DANS R, CADRE ET FORME NORMALE
    type TABLE_RANGEES          is array ( SHORT range <> ) of SHORT;  --| LOT 6C : UNE VALEUR PAR LIGNE V
    procedure REGION_DE_RANGEES ( R :in out RGN_HDL; G, D :TABLE_RANGEES );  --| LOT 6C : LA LIGNE V A LES PIXELS G( V ) <= H < D( V )
    procedure OVALE             ( CADRE :RECT; R :in out RGN_HDL;  --| LOT 6C : L'OVALE INSCRIT DANS LE CADRE, LIGNES VMIN .. VMAX-1
                                  VMIN :SHORT := SHORT'FIRST; VMAX :SHORT := SHORT'LAST );
    procedure RECT_ARRONDI      ( CADRE :RECT; LARGEUR, HAUTEUR :SHORT; R :in out RGN_HDL;  --| LOT 6C : COINS EN QUARTS D'OVALE LARGEUR X HAUTEUR
                                  VMIN :SHORT := SHORT'FIRST; VMAX :SHORT := SHORT'LAST );
    procedure AJOUTE_REGION     ( R :RGN_HDL );              --| LOT 6C : AJOUTE R A LA REGION EN CONSTRUCTION (OPEN_RGN)
```


## 6c.4 Les lignes

**Le défaut.** `STD_LINE` calculait la pente, son inverse et l'élargissement dû à la plume en `FIXED`. Or `FIXED` est déclaré `new LONG` : c'est un entier, et toutes ces divisions étaient entières. Les lignes obliques étaient fausses, et la découpe du segment par le rectangle visible levait parfois `CONSTRAINT_ERROR`.

**La définition retenue.** Les pixels de la ligne sont ceux du segment de Bresenham. Il est parcouru depuis son bout le plus haut, ou le plus à gauche si la ligne est horizontale : les deux sens donnent ainsi les mêmes pixels. Chaque pixel est élargi de la plume : le rectangle de la plume a son coin haut gauche sur le pixel, comme sur le Macintosh. Ligne par ligne, le résultat est un intervalle, d'où une région (`REGION_DE_RANGEES`). Elle est tracée avec le motif et le mode de la plume. Seules les lignes visibles sont construites. Une plume cachée ou nulle ne trace rien, mais la plume avance.

La région en construction (`OPEN_RGN`) reçoit la ligne comme avant (`SAVE_IN_RGN`). Pour une ligne oblique, `SAVE_IN_RGN` calcule encore en `FIXED` ; elle sera reprise au lot 6d avec les polygones.

*Suite : `KALINDA_LOT_6C_SUITE.md` (6c.5 à 6c.9, et les restes).*
