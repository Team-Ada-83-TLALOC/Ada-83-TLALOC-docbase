# KALINDA — Lot 2c : Control Manager et défilement des fenêtres

Base : lot 2b appliqué. Patch : `KALINDA_LOT_2C.patch`, 11 fichiers (+574 / −562 lignes, dont le module `SCROLLERS` réécrit et l'ancien `TRACK_CONTROL` de 145 lignes).

Les numéros de ligne se rapportent à l'état après le lot 2b. Plusieurs fichiers ont des fins de ligne CRLF, que le patch conserve : les fichiers du Finder, `kalinda-controls-impl.adb` et `kalinda-draw-impl.adb`. Dans les blocs, les commentaires `--|` sont ramenés en colonne 61 pour la lecture.

## Objet

| Action | Avant | Après |
|---|---|---|
| Ouvrir une fenêtre dont le contenu déborde | barres blanches, sans flèches visibles | barre active : fond gris et curseur ; barre inactive : blanche avec ses flèches |
| Cliquer une flèche | rien (clic vu « sur le bureau ») | défilement de 16 points, curseur qui suit |
| Garder une flèche enfoncée | — | défilement continu, à 30 pas par seconde, jusqu'au bout du contenu |
| Cliquer la glissière (page) | — | défilement d'une hauteur de fenêtre |
| Tirer le curseur | — | contour gris contraint à la glissière, puis défilement de l'écart |
| Déplacer une fenêtre défilée | la position de défilement était perdue (origine remise à 0) | conservée |
| Fermer puis rouvrir, même après relance | — | la fenêtre rouvre défilée, barres justes |
| Réduire ou agrandir | barres à l'ancienne taille, double trait le long des barres | barres à l'emplacement standard d'Inside Macintosh |

## Diagnostic

La chaîne entière était à reprendre, du Window Manager jusqu'au pilote vidéo. Chaque maillon cachait le suivant.

1. **Le clic ne parvenait pas au Finder.** `STD_HIT_PROC` comparait le point *global* à la `VIS_RGN`, qui est *locale*. Le résultat n'était juste que près du coin haut gauche de l'écran. Une fois la fenêtre réduite, tout clic sur ses barres tombait « sur le bureau ».
2. **`TEST_CONTROL` écartait tout contrôle actif non allumé.** Il testait `HILITE = NOTHING` au lieu de `HILITE = INACTIVE`.
3. **`TRACK_CONTROL` ignorait son paramètre `ACTION_PROC`.** L'action du Finder n'était donc jamais appelée. En plus :
   - il lisait une partie non affectée quand le relâche était immédiat ;
   - la limite basse du tirage vertical était calculée à partir du *haut* de la barre.
4. **Le CDEF standard était incomplet :**
   - `calcCRgns`, `thumbCntl` et `posCntl` étaient des bouchons ;
   - le curseur ignorait `MIN` ;
   - `INIT` divisait par `MAX − MIN`, qui peut être nul ;
   - le tracé perdait une copie de la découpe ;
   - deux `return` sautaient la restauration du port.
5. **Le Finder dessinait les barres hors de sa découpe.** Sa découpe habituelle est la zone des icônes, qui exclut précisément les barres.
6. **Rien ne glissait à l'écran.** Le transfert écran → écran du pilote vidéo, `SERV_TRANSFER_LINES`, était un bouchon. Il sert à `SCROLL_RECT` et à `COPY_BITS` d'écran à écran. Hauteur et largeur étaient en outre inversées dans l'appel de `SCROLL_RECT`.
7. **Divers défauts du Finder et du Window Manager :**
   - `MOVE_CONTROL` décalait au lieu de placer, alors que ses appelants lui donnaient une position ;
   - `RETAILLE` lisait le `PORT_RECT` avant `SIZE_WINDOW` ;
   - `MOVE_WINDOW` remettait l'origine à 0 ;
   - `ACTION_BARRE` prenait les valeurs verticales pour la barre horizontale ;
   - le tirage du curseur ajoutait l'écart deux fois ;
   - l'englobant des icônes n'était pas calculé à l'ouverture ;
   - le montage d'un volume remettait sa position de défilement à 0.

## Un choix à valider : renuméroter les barres après défilement

Dans KALINDA, une fenêtre du Finder garde son origine décalée de la position de défilement. Les contrôles suivent donc l'origine. Quand le contenu défile, les barres ne bougent pas à l'écran, mais leurs coordonnées locales changent.

Je les renumérote par `MOVE_CONTROL` sous une découpe vide, ce qui ne les efface ni ne les redessine. J'annule ensuite par `VALID_RECT` l'invalidation que `HIDE_CONTROL` a faite aux anciennes coordonnées.

L'autre voie serait celle des programmes Macintosh : revenir à l'origine (0,0) pour tracer les contrôles. Elle demanderait de reprendre tout le tracé du Finder, qui suppose l'origine décalée.

---

## 2c.1 Control Manager (`kalinda-controls-impl.adb`)

**`MOVE_CONTROL`** suit désormais `MoveControl` : le coin haut gauche est *amené* en un point. Le paramètre est renommé en conséquence, ici et dans l'API (§ 2c.2).

`src/impl_sys/kalinda-controls-impl.adb`, ligne 49 après le lot 2b. **Ancre :** `procedure MOVE_CONTROL (spécification interne)`

Bloc à remplacer :
```ada
  procedure MOVE_CONTROL                ( THE_CONTROL :CONTROL; LOCAL_VECTOR :POINT );  --| (13)
```
Bloc à insérer :
```ada
  procedure MOVE_CONTROL                ( THE_CONTROL :CONTROL; NEW_TOP_LEFT :POINT );  --| (13)
```

**Géométrie de la barre standard**, commune au tracé, au test, au calcul des régions et au tirage. Le curseur est un carré de `SCROLLER_WIDTH` dont les traits de bord se confondent avec ceux de la barre et des flèches. Il parcourt `COURSE` points ; sa position découle de `(VAL − MIN) / (MAX − MIN)`.

`src/impl_sys/kalinda-controls-impl.adb`, lignes 243–246 après le lot 2b. **Ancre :** `type THUMBCONSTRAINTS`

Bloc à remplacer :
```ada
  type THUMBCONSTRAINTS       is record
          LIMIT, SLOP         : RECT;
          AXIS      : WINDOWS.CONSTRAINT;
          end record;
```
Bloc à insérer :
```ada
  type THUMBCONSTRAINTS       is record
          LIMIT, SLOP         : RECT;
          AXIS      : WINDOWS.CONSTRAINT;
          end record;


                                        -- GEOMETRIE DE LA BARRE DE DEFILEMENT STANDARD                                 --| COMMUNE AU TRACE, AU TEST, AU CALCUL DES REGIONS
                                                             --| ET AU TIRAGE DU CURSEUR
                                        --                                                                              --| LE CURSEUR EST UN CARRE DE SCROLLER_WIDTH DONT LES TRAITS
                                        --                                                                              --| DE BORD SE CONFONDENT AVEC CEUX DE LA BARRE ET DES FLECHES

  function  VERTICALE                   ( CREC :CONTROL_REC )                   return BOOLEAN is
  begin
    return CREC.BOUNDS.BOT_RIGHT.V - CREC.BOUNDS.TOP_LEFT.V > CREC.BOUNDS.BOT_RIGHT.H - CREC.BOUNDS.TOP_LEFT.H;
  end VERTICALE;

  function  COURSE            ( CREC :CONTROL_REC )                   return SHORT is  --| PIXELS DONT LE CURSEUR PEUT SE DEPLACER
    D               : SHORT;
  begin
    if VERTICALE( CREC ) then
      D := CREC.BOUNDS.BOT_RIGHT.V - CREC.BOUNDS.TOP_LEFT.V;
    else
      D := CREC.BOUNDS.BOT_RIGHT.H - CREC.BOUNDS.TOP_LEFT.H;
    end if;
    D := D - 3*SCROLLER_WIDTH + 2;                           --| DEUX FLECHES ET LE CURSEUR, QUI PARTAGENT DEUX TRAITS
    if D < 0 then D := 0; end if;
    return D;
  end COURSE;

  function  POSITION_CURSEUR  ( CREC :CONTROL_REC )                   return SHORT is  --| DECALAGE DU CURSEUR DANS SA COURSE, SELON LA VALEUR
    AMPLITUDE       : LONG    := LONG( CREC.MAX ) - LONG( CREC.MIN );
  begin
    if AMPLITUDE <= 0 then return 0; end if;                 --| PAS DE COURSE UTILE : LE CURSEUR RESTE EN TETE
    return SHORT( ( LONG( CREC.VAL ) - LONG( CREC.MIN ) ) * LONG( COURSE( CREC ) ) / AMPLITUDE );
  end POSITION_CURSEUR;

  function  VALEUR_EN                   ( CREC :CONTROL_REC; P :SHORT )         return SHORT is  --| VALEUR CORRESPONDANT A UN DECALAGE DU CURSEUR (ARRONDI)
    D               : LONG    := LONG( COURSE( CREC ) );
  begin
    if D = 0 then return CREC.MIN; end if;
    return SHORT( LONG( CREC.MIN ) + ( LONG( P ) * ( LONG( CREC.MAX ) - LONG( CREC.MIN ) ) + D / 2 ) / D );
  end VALEUR_EN;

  function  RECT_CURSEUR      ( CREC :CONTROL_REC )                   return RECT is  --| LE CURSEUR, EN COORDONNEES LOCALES DU PORT
    P               : SHORT   := CREC.BOUNDS.TOP_LEFT.V + SCROLLER_WIDTH - 1 + POSITION_CURSEUR( CREC );  --| SON TRAIT DE TETE, A LA POSITION 0 SUR CELUI DE LA FLECHE
  begin
    if VERTICALE( CREC ) then
      return ( TOP_LEFT       => ( V=> P,                             H=> CREC.BOUNDS.TOP_LEFT.H ),
                 BOT_RIGHT    => ( V=> P + SCROLLER_WIDTH,  H=> CREC.BOUNDS.BOT_RIGHT.H ) );
    else
      P := CREC.BOUNDS.TOP_LEFT.H + SCROLLER_WIDTH - 1 + POSITION_CURSEUR( CREC );
      return ( TOP_LEFT       => ( V=> CREC.BOUNDS.TOP_LEFT.V,        H=> P ),
                 BOT_RIGHT    => ( V=> CREC.BOUNDS.BOT_RIGHT.V,       H=> P + SCROLLER_WIDTH ) );
    end if;
  end RECT_CURSEUR;
```

**`CALL_DRAW`.** Un contrôle invisible n'est pas dessiné. Sans ce garde, `SET_CTL_VALUE`, `SET_CTL_MAX` ou `HILITE_CONTROL` dessinaient un contrôle caché.

`src/impl_sys/kalinda-controls-impl.adb`, ligne 271 après le lot 2b. **Ancre :** `CALL_DRAW … begin DRAW_PROC ( C, CP ); end;`

Bloc à remplacer :
```ada
begin DRAW_PROC ( C, CP ); end;
```
Bloc à insérer :
```ada
begin
  if C.all.all.O.VISIBLE then                                --| UN CONTROLE CACHE N'EST PAS DESSINE (SET_CTL_VALUE,
    DRAW_PROC ( C, CP );                                     --| SET_CTL_MAX, HILITE_CONTROL ... SUR UN CONTROLE INVISIBLE)
  end if;
end;
```

**`CALL_THUMB`.** Le message `thumbCntl` *rend* des limites ; son paramètre devient `in out`.

`src/impl_sys/kalinda-controls-impl.adb`, lignes 307–312 après le lot 2b. **Ancre :** `procedure CALL_THUMB`

Bloc à remplacer :
```ada
procedure CALL_THUMB ( C :CONTROL; STARTPT :POINT; TC :THUMBCONSTRAINTS ) is
  OFS     : OFFSETS renames C.all.all.O.DEF_PROC.all.all.E;
  procedure THUMB_PROC ( C :CONTROL; STARTPT :POINT; TC :THUMBCONSTRAINTS );
  pragma INTERFACE ( ADA, THUMB_PROC );
  for THUMB_PROC use at OFFSET_ADDRESS( OFS'ADDRESS, OFS( OP_THUMB ) );
begin THUMB_PROC ( C, STARTPT, TC ); end;
```
Bloc à insérer :
```ada
procedure CALL_THUMB ( C :CONTROL; STARTPT :POINT; TC :in out THUMBCONSTRAINTS ) is
  OFS     : OFFSETS renames C.all.all.O.DEF_PROC.all.all.E;
  procedure THUMB_PROC ( C :CONTROL; STARTPT :POINT; TC :in out THUMBCONSTRAINTS );  --| LE CDEF REND LES LIMITES DU TIRAGE (thumbCntl)
  pragma INTERFACE ( ADA, THUMB_PROC );
  for THUMB_PROC use at OFFSET_ADDRESS( OFS'ADDRESS, OFS( OP_THUMB ) );
begin THUMB_PROC ( C, STARTPT, TC ); end;
```

**`CALL_ACTION`** reçoit l'adresse de l'action à appeler.

`src/impl_sys/kalinda-controls-impl.adb`, lignes 323–328 après le lot 2b. **Ancre :** `procedure CALL_ACTION`

Bloc à remplacer :
```ada
procedure CALL_ACTION ( C :CONTROL; CP :CONTROL_PART ) is
  CREC    : CONTROL_REC renames C.all.all.O;
  procedure ACTION_PROC ( C :CONTROL; CP :CONTROL_PART );
  pragma INTERFACE ( ADA, ACTION_PROC );
  for ACTION_PROC use at CREC.ACTION;
begin ACTION_PROC ( C, CP ); end;
```
Bloc à insérer :
```ada
procedure CALL_ACTION ( C :CONTROL; CP :CONTROL_PART; ACTION :ADDRESS ) is  --| L'ACTION DONNEE A TRACK_CONTROL, OU CELLE DU CONTROLE
  procedure ACTION_PROC ( C :CONTROL; CP :CONTROL_PART );
  pragma INTERFACE ( ADA, ACTION_PROC );
  for ACTION_PROC use at ACTION;
begin ACTION_PROC ( C, CP ); end;
```

**`STD_INIT_PROC`** : la région du curseur est posée par la géométrie commune.

`src/impl_sys/kalinda-controls-impl.adb`, lignes 336–360 après le lot 2b. **Ancre :** `STD_INIT_PROC … if CTL.VAR_CODE = SCROLL_BAR then`

Bloc à remplacer :
```ada
  if CTL.VAR_CODE = SCROLL_BAR then                          --| CAS DE "CDEF.STANDARD/SCROLLBAR"
    declare
      THUMBRGN      : RGN_HDL := NEW_RGN;
      AMPLITUDE     : SHORT   := CTL.MAX - CTL.MIN;          --| TOUJOURS POSITIVE (CONTROLE PAR LES ROUTINES MIN ET MAX
      HAUTLARG      : POINT   := CTL.BOUNDS.BOT_RIGHT - CTL.BOUNDS.TOP_LEFT;  --| LARGEUR ET HAUTEUR POUR SAVOIR SI LA BARRE EST VERTICALE
      POSTHUMB      : SHORT;
      DYNAMIQUEPIX  : SHORT;

    begin
      if HAUTLARG.V > HAUTLARG.H then                        --| BARRE VERTICALE
        DYNAMIQUEPIX := CTL.BOUNDS.BOT_RIGHT.V - CTL.BOUNDS.TOP_LEFT.V - 3*SCROLLER_WIDTH;
        POSTHUMB := SCROLLER_WIDTH + CTL.VAL * DYNAMIQUEPIX / AMPLITUDE;  --| POSITION DU COTE HAUT DU CURSEUR EN PROPORTION
        RECT_RGN ( THUMBRGN,
          ( (V=> POSTHUMB, H=> 1), (V=> POSTHUMB+SCROLLER_WIDTH, H=> SCROLLER_WIDTH-1) )  --| RGN_HDL RECTANGULAIRE DU CURSEUR
          );
      else                                                   --| BARRE HORIZONTALE
        DYNAMIQUEPIX := CTL.BOUNDS.BOT_RIGHT.H - CTL.BOUNDS.TOP_LEFT.H - 3*SCROLLER_WIDTH;  --| LIMITES GAUCHE ET DROITE POUR LE COTE GAUCHE DU CURSEUR }
        POSTHUMB:= SCROLLER_WIDTH + CTL.VAL * DYNAMIQUEPIX / AMPLITUDE;  --| POSITION DU COTE GAUCHE DU CURSEUR
        RECT_RGN ( THUMBRGN,
          ( (V=> 1, H=> POSTHUMB), (V=> SCROLLER_WIDTH-1, H=> POSTHUMB+SCROLLER_WIDTH) )  --| RGN_HDL RECTANGULAIRE DU CURSEUR
                      );
      end if;
      CTL.DATA := RGNS.TO_HDL( THUMBRGN );
    end;
  end if;
```
Bloc à insérer :
```ada
  if CTL.VAR_CODE = SCROLL_BAR then                          --| CAS DE "CDEF.STANDARD/SCROLLBAR"
    declare
      THUMBRGN      : RGN_HDL := NEW_RGN;
    begin
      RECT_RGN( THUMBRGN, RECT_CURSEUR( CTL ) );             --| REGION DU CURSEUR, TENUE A JOUR PAR LE TRACE
      CTL.DATA := RGNS.TO_HDL( THUMBRGN );                   --| (LE CALCUL DIVISAIT PAR MAX - MIN, NUL POSSIBLE)
    end;
  end if;
```

**`STD_DRAW_PROC`.** La barre ne touche pas à la découpe : la copie prise en entrée est rendue tout de suite.

`src/impl_sys/kalinda-controls-impl.adb`, ligne 396 après le lot 2b. **Ancre :** `STD_DRAW_PROC … if CREC.VAR_CODE = SCROLL_BAR then`

Bloc à remplacer :
```ada
  if CREC.VAR_CODE = SCROLL_BAR then
```
Bloc à insérer :
```ada
  if CREC.VAR_CODE = SCROLL_BAR then
    DISPOSE_RGN( SAVE_CLIP );                                --| LA BARRE NE TOUCHE PAS A LA DECOUPE (LA COPIE ETAIT PERDUE)
```

**`STD_DRAW_PROC`, glissière et curseur :**
- une barre inactive reste blanche, même pour le tracé du seul curseur ;
- le curseur est placé par `RECT_CURSEUR` ;
- les deux `return` finaux disparaissent.

`src/impl_sys/kalinda-controls-impl.adb`, lignes 513–561 après le lot 2b. **Ancre :** `STD_DRAW_PROC … FRAME_RECT( SLIDERRECT );`

Bloc à remplacer :
```ada
        FRAME_RECT( SLIDERRECT );                            --| ENCADREMENT DE LA GLISSERE
            --|     EFFACEMENT DE LA GLISSIERE
        if HILITED = INACTIVE then                           --| SI LA BARRE EST INACTIVE, PAS DE GRISE NI DE CURSEUR    }
          OFFSET_RECT( SLIDERRECT, (1,1) );                  --| RENTRER LE CONTOUR POUR FAIRE LE CONTENU DE GLISSIERE   }
          ERASE_RECT ( SLIDERRECT );                         --| EFFACER LA GLISSIERE
          goto FIN;                                          --| TERMINER
        end if;
      end if;
         --|        TRACE DU FOND DE GLISSIERE ET DU CURSEUR
      INSET_RECT( SLIDERRECT, (1,1) );                       --| RENTRER LE CONTOUR POUR FAIRE LE CONTENU
      FILL_RECT ( SLIDERRECT, PAT_LTGRAY );                  --| FOND GRIS DE LA BARRE DE DEFILEMENT
        CURSRGN := RGNS.TO_HDL( CREC.DATA );                 --| LA REGION DU CURSEUR DANS LA VARIABLE DU BLOC ENGLOBANT
          if DVDH.V > DVDH.H then                            --| (UN BLOC INTERNE LA MASQUAIT : LA SUITE TRAITAIT UNE REGION NULLE)
            RECT_RGN ( CURSRGN,( (V=> SCROLLER_WIDTH, H=> 1),
          (V=> 2*SCROLLER_WIDTH, H=> SCROLLER_WIDTH) ) );    --| REMETTRE LA REGION RECTANGULAIRE DU CURSEUR A SON ZERO
          else
            RECT_RGN( CURSRGN,( (V=> 1, H=> SCROLLER_WIDTH),
                              (V=> SCROLLER_WIDTH, H=> 2*SCROLLER_WIDTH) ) );  --| REMETTRE LA REGION RECTANGULAIRE DU CURSEUR A SON ZERO
          end if;
       declare
         AMPLITUDE                      : SHORT             := CREC.MAX - CREC.MIN;
         DYNAMIQUEPIX                   : SHORT;
       begin
        if AMPLITUDE /= 0 then
          if DVDH.V > DVDH.H then                            --| BARRE VERTICALE
            DYNAMIQUEPIX := CREC.BOUNDS.BOT_RIGHT.V - CREC.BOUNDS.TOP_LEFT.V
          - 3*SCROLLER_WIDTH;
          OFFSET_RGN ( CURSRGN,                              --| REPLACER LA REGION CURSEUR QUI EST STOCKEE RELATIVEMENT AU TOPLEFT DU CONTROLRECT
            (V=>SHORT( LONG(DYNAMIQUEPIX) * LONG(CREC.VAL) / LONG(AMPLITUDE) ), H=>0)
            );
          else                                               --| BARRE HORIZONTALE
            DYNAMIQUEPIX := CREC.BOUNDS.BOT_RIGHT.H - CREC.BOUNDS.TOP_LEFT.H
                              - 3*SCROLLER_WIDTH;
          OFFSET_RGN ( CURSRGN,                              --| REPLACER LA REGION CURSEUR QUI EST STOCKEE RELATIVEMENT AU TOPLEFT DU CONTROLRECT
            (V=> 0, H=> SHORT( LONG(DYNAMIQUEPIX) * LONG(CREC.VAL) / LONG(AMPLITUDE) ) )
            );
          end if;
        end if;
        OFFSET_RGN( CURSRGN, CREC.BOUNDS.TOP_LEFT );         --| METTRE EN COORDONNEES LOCALES
        ERASE_RGN ( CURSRGN ); FRAME_RGN( CURSRGN );         --| TRACER LE CURSEUR
        OFFSET_RGN( CURSRGN, -CREC.BOUNDS.TOP_LEFT );        --| REMETTRE EN COORDONNEES RELATIVES AU TOPLEFT DU CONTROLRECT
      end;

      if  HILITED = UP_ARROW  then  HILITE_UP_BUTTON;        --| SI LA FLECHE HAUTE/GAUCHE EST ALLUMEE, L'ETEINDRE
        return;
      end if;
      if  HILITED = DOWN_ARROW  then  HILITE_DOWN_BUTTON;    --| SI LA FLECHE BASSE/DROITE EST ALLUMEE, L'ETEINDRE
        return;
      end if;
```
Bloc à insérer :
```ada
        FRAME_RECT( SLIDERRECT );                            --| ENCADREMENT DE LA GLISSIERE
      end if;
      INSET_RECT( SLIDERRECT, (1,1) );                       --| LE CONTENU DE LA GLISSIERE
      if HILITED = INACTIVE then                             --| BARRE INACTIVE, Y COMPRIS POUR LE TRACE DU SEUL CURSEUR :
        ERASE_RECT( SLIDERRECT );                            --| GLISSIERE BLANCHE, SANS CURSEUR
      else
        FILL_RECT ( SLIDERRECT, PAT_LTGRAY );                --| FOND GRIS DE LA GLISSIERE
        CURSRGN := RGNS.TO_HDL( CREC.DATA );                 --| REGION DU CURSEUR, TENUE PAR LE CDEF
        RECT_RGN  ( CURSRGN, RECT_CURSEUR( CREC ) );         --| A LA PLACE QUE DONNE LA VALEUR, ENTRE MIN ET MAX
        ERASE_RGN ( CURSRGN ); FRAME_RGN( CURSRGN );         --| TRACER LE CURSEUR
        if CP /= THUMB then                                  --| TRACE COMPLET : LA FLECHE ALLUMEE EN DERNIER
          if HILITED = UP_ARROW then HILITE_UP_BUTTON; end if;
          if HILITED = DOWN_ARROW then HILITE_DOWN_BUTTON; end if;
        end if;
      end if;                                                --| (LES return FINAUX SAUTAIENT LA RESTAURATION DU PORT)
```

**`STD_TEST_PROC`** situe le point par rapport au curseur calculé, et non plus par rapport à la région mémorisée au dernier tracé.

`src/impl_sys/kalinda-controls-impl.adb`, lignes 705–745 après le lot 2b. **Ancre :** `STD_TEST_PROC … declare HAUTLARG`

Bloc à remplacer :
```ada
    declare
      HAUTLARG : POINT        := CREC.BOUNDS.BOT_RIGHT - CREC.BOUNDS.TOP_LEFT;  --| LARGEUR ET HAUTEUR DE LA BARRE
      DIVISION : SHORT;
    begin
      if HAUTLARG.V > HAUTLARG.H then                        --| BARRE VERTICALE
        DIVISION := CREC.BOUNDS.TOP_LEFT.V + SCROLLER_WIDTH;  --| SEPARATION ENTRE LA FLECHE HAUTE ET LE PAGE UP
        if PT.V < DIVISION then                              --| AU DESSUS DE LA SEPARATION RENDRE ENFLECHEMONTE
          return UP_ARROW;
        end if;
        DIVISION := CREC.BOUNDS.TOP_LEFT.V + RGNS.TO_HDL( CREC.DATA ).all.all.E.TOP_LEFT.V;  --| SEPARATION SUR LE BAS DU PAGE UP
        if PT.V < DIVISION then                              --| AU DESSUS DE LA SEPARATION RENDRE ENPAGEMONTE
          return PAGE_UP;
        end if;
        DIVISION := DIVISION + SCROLLER_WIDTH - 2;           --| SEPARATION SUR LE BAS DU CURSEUR
        if PT.V < DIVISION then
          return THUMB;
        end if;                                              --| AU DESSUS DE LA SEPARATION RENDRE INTHUMB
        DIVISION := CREC.BOUNDS.BOT_RIGHT.V - SCROLLER_WIDTH;  --| SEPARATION ENTRE LA FLECHE BASSE ET LE PAGE DOWN
        if PT.V < DIVISION then                              --| AU DESSUS DE LA SEPARATION RENDRE ENPAGEDESCEND
          return PAGE_DOWN;
        else
          return DOWN_ARROW;                                 --| AU DESSOUS RENDRE ENFLECHEDESCEND
        end if;
      else                                                   --| BARRE HORIZONTALE
        DIVISION := CREC.BOUNDS.TOP_LEFT.H + SCROLLER_WIDTH;  --| SEPARATION ENTRE LA FLECHE GAUCHE ET LE PAGE UP
        if PT.H < DIVISION then
          return UP_ARROW; end if;                           --| AU DESSUS DE LA SEPARATION RENDRE ENFLECHEMONTE
        DIVISION := CREC.BOUNDS.TOP_LEFT.H + RGNS.TO_HDL( CREC.DATA ).all.all.E.TOP_LEFT.H;  --| SEPARATION SUR LE BAS DU PAGE UP
        if PT.H < DIVISION then
          return PAGE_UP;  end if;                           --| AU DESSUS DE LA SEPARATION RENDRE ENPAGEMONTE
        DIVISION:= DIVISION + SCROLLER_WIDTH - 2;            --| SEPARATION SUR LE BAS DU CURSEUR
        if PT.H < DIVISION then
          return THUMB; end if;                              --| AU DESSUS DE LA SEPARATION RENDRE INTHUMB
        DIVISION:= CREC.BOUNDS.BOT_RIGHT.H - SCROLLER_WIDTH;  --| SEPARATION ENTRE LA FLECHE BASSE ET LE PAGE DOWN
        if PT.H < DIVISION then
          return PAGE_DOWN;                                  --| AU DESSUS DE LA SEPARATION RENDRE ENPAGEDESCEND
        else
          return DOWN_ARROW;                                 --| AU DESSOUS RENDRE ENFLECHEDESCEND
        end if;
      end if;
    end;
```
Bloc à insérer :
```ada
    declare
      CURSEUR       : RECT              := RECT_CURSEUR( CREC );
      BORNES        : RECT              renames CREC.BOUNDS;
    begin
      if VERTICALE( CREC ) then                              --| BARRE VERTICALE
        if    PT.V < BORNES.TOP_LEFT.V + SCROLLER_WIDTH     then return UP_ARROW;
        elsif PT.V < CURSEUR.TOP_LEFT.V                     then return PAGE_UP;
        elsif PT.V < CURSEUR.BOT_RIGHT.V                              then return THUMB;
        elsif PT.V < BORNES.BOT_RIGHT.V - SCROLLER_WIDTH    then return PAGE_DOWN;
        else                                                                 return DOWN_ARROW;
        end if;
      else                                                   --| BARRE HORIZONTALE
        if    PT.H < BORNES.TOP_LEFT.H + SCROLLER_WIDTH     then return UP_ARROW;
        elsif PT.H < CURSEUR.TOP_LEFT.H                     then return PAGE_UP;
        elsif PT.H < CURSEUR.BOT_RIGHT.H                              then return THUMB;
        elsif PT.H < BORNES.BOT_RIGHT.H - SCROLLER_WIDTH    then return PAGE_DOWN;
        else                                                                 return DOWN_ARROW;
        end if;
      end if;
    end;
```

**Les messages du CDEF standard** remplacent les bouchons :

| Message | Rôle |
|---|---|
| `calcCRgns` | région du contrôle ou du seul curseur ; `HIDE_CONTROL` s'en sert pour effacer et invalider |
| `posCntl` | nouvelle valeur après le tirage du curseur |
| `thumbCntl` | limites du tirage : `LIMIT`, `SLOP` et l'axe |

`dragCntl` reste vide, comme le CDEF standard du Macintosh qui rend 0 : le tirage standard convient. Le message `OP_TRACK` (autoTrack) reste lui aussi sans emploi.

`src/impl_sys/kalinda-controls-impl.adb`, lignes 766–790 après le lot 2b. **Ancre :** `STD_CALC_PROC … STD_TRACK_PROC`

Bloc à remplacer :
```ada
--|-------------------------------------------------------------------------------------------------
--|       PROCEDURE STD_CALC_PROC
procedure STD_CALC_PROC ( C :CONTROL; CP :CONTROL_PART; RG :in out RGN_HDL ) is
begin null;
end;
--|-------------------------------------------------------------------------------------------------
--|       PROCEDURE STD_DRAG_PROC
procedure STD_DRAG_PROC ( C :CONTROL; CP :CONTROL_PART ) is
begin null;
end;
--|-------------------------------------------------------------------------------------------------
--|       PROCEDURE STD_POSITION_PROC
procedure STD_POSITION_PROC ( C :CONTROL; OFFSET :POINT ) is
begin null;
end;
--|-------------------------------------------------------------------------------------------------
--|       PROCEDURE STD_THUMB_PROC
procedure STD_THUMB_PROC ( C :CONTROL; STARTPT :POINT; TC :THUMBCONSTRAINTS ) is
begin null;
end;
--|-------------------------------------------------------------------------------------------------
--|       PROCEDURE STD_TRACK_PROC
procedure STD_TRACK_PROC ( C :CONTROL; CP :CONTROL_PART ) is
begin null;
end;
```
Bloc à insérer :
```ada
                                        -------------
          procedure                     STD_CALC_PROC                 ( C       :CONTROL;
                                                                        CP      :CONTROL_PART;
                                                                        RG      :in out RGN_HDL )
                                        -------------
  is                                                         --| MESSAGE calcCRgns : REGION DU CONTROLE OU DU SEUL CURSEUR
    CREC  : CONTROL_REC       renames C.all.all.O;
  begin
    if CREC.VAR_CODE = SCROLL_BAR and CP = THUMB then
      RECT_RGN( RG, RECT_CURSEUR( CREC ) );
    else
      RECT_RGN( RG, CREC.BOUNDS );                           --| SERT A HIDE_CONTROL POUR EFFACER ET INVALIDER
    end if;

  end     STD_CALC_PROC;
          -------------


                                        -------------
          procedure                     STD_DRAG_PROC                 ( C       :CONTROL;
                                                                        CP      :CONTROL_PART )
                                        -------------
  is                                                         --| MESSAGE dragCntl : RIEN, LE TIRAGE STANDARD DU CONTROL MANAGER
  begin                                                      --| CONVIENT (COMME LE CDEF STANDARD QUI REND 0)
    null;

  end     STD_DRAG_PROC;
          -------------


                                        -----------------
          procedure                     STD_POSITION_PROC             ( C       :CONTROL;
                                                                        OFFSET  :POINT )
                                        -----------------
  is                                                         --| MESSAGE posCntl : APRES LE TIRAGE DU CURSEUR, EN DEDUIRE
    CREC  : CONTROL_REC       renames C.all.all.O;           --| LA NOUVELLE VALEUR ET REDESSINER LE CURSEUR
    P               : SHORT;
  begin
    if CREC.VAR_CODE /= SCROLL_BAR then return; end if;
    if VERTICALE( CREC ) then
      P := POSITION_CURSEUR( CREC ) + OFFSET.V;
    else
      P := POSITION_CURSEUR( CREC ) + OFFSET.H;
    end if;
    if P < 0 then P := 0; end if;                            --| RESTER DANS LA COURSE
    if P > COURSE( CREC ) then P := COURSE( CREC ); end if;
    CREC.VAL := VALEUR_EN( CREC, P );
    CALL_DRAW( C, THUMB );

  end     STD_POSITION_PROC;
          -----------------


                                        --------------
          procedure                     STD_THUMB_PROC                ( C       :CONTROL;
                                                                        STARTPT :POINT;
                                                                        TC      :in out THUMBCONSTRAINTS )
                                        --------------
  is                                                         --| MESSAGE thumbCntl : LIMITES DU TIRAGE DU CURSEUR
    CREC  : CONTROL_REC       renames C.all.all.O;           --| LIMIT : LE POINTEUR, DONC LE CURSEUR, RESTE DANS LA COURSE
    AVANT : SHORT             := POSITION_CURSEUR( CREC );   --| SLOP  : HORS DE CE CADRE LE TIRAGE EST ABANDONNE ; IL
    APRES : SHORT             := COURSE( CREC ) - AVANT;     --| DEBORDE DE DEUX LARGEURS SUR LES COTES, SANS LIMITE
    ECART : constant SHORT    := 2*SCROLLER_WIDTH;           --| DANS LE SENS DE LA BARRE
    LOIN  : constant SHORT    := 16384;
    B               : RECT              renames CREC.BOUNDS;
  begin
    if VERTICALE( CREC ) then
      TC.LIMIT := ( TOP_LEFT  => ( V=> STARTPT.V - AVANT,   H=> B.TOP_LEFT.H ),
                        BOT_RIGHT       => ( V=> STARTPT.V + APRES + 1,         H=> B.BOT_RIGHT.H ) );
      TC.SLOP  := ( TOP_LEFT  => ( V=> -LOIN,               H=> B.TOP_LEFT.H - ECART ),
                        BOT_RIGHT       => ( V=> LOIN,                          H=> B.BOT_RIGHT.H + ECART ) );
      TC.AXIS  := V_AXIS_ONLY;
    else
      TC.LIMIT := ( TOP_LEFT  => ( V=> B.TOP_LEFT.V,                  H=> STARTPT.H - AVANT ),
                        BOT_RIGHT       => ( V=> B.BOT_RIGHT.V,                 H=> STARTPT.H + APRES + 1 ) );
      TC.SLOP  := ( TOP_LEFT  => ( V=> B.TOP_LEFT.V - ECART,          H=> -LOIN ),
                        BOT_RIGHT       => ( V=> B.BOT_RIGHT.V + ECART,         H=> LOIN ) );
      TC.AXIS  := H_AXIS_ONLY;
    end if;

  end     STD_THUMB_PROC;
          --------------


                                        --------------
          procedure                     STD_TRACK_PROC                ( C       :CONTROL;
                                                                        CP      :CONTROL_PART )
                                        --------------
  is                                                         --| ACTION PROPRE AU CDEF (autoTrack) : LE CDEF STANDARD
  begin                                                      --| N'EN A PAS ; LE SUIVI EST FAIT PAR TRACK_CONTROL
    null;

  end     STD_TRACK_PROC;
          --------------
```

**`TRACK_CONTROL`** est réécrit selon Inside Macintosh :
- **action** : celle donnée à l'appel, à défaut celle du contrôle ;
- **port** : celui de la fenêtre du contrôle ;
- **flèches et pages** : la partie s'allume ; l'action est appelée à cadence régulière (`delay 1/30 s`) tant que le pointeur reste sur la partie et que le bouton est enfoncé ;
- **curseur** : le Control Manager envoie `thumbCntl` et `calcCRgns`, appelle `DRAG_GRAY_RGN`, puis envoie `posCntl` ;
- **résultat** : la partie de départ si le bouton y est relâché, `NOTHING` sinon.

`src/impl_sys/kalinda-controls-impl.adb`, lignes 1015–1159 (145 lignes, voir le patch). **Ancre :** `function TRACK_CONTROL`

Bloc à insérer à la place :
```ada
                                        -------------
          function                      TRACK_CONTROL                 ( THE_CONTROL       :CONTROL;
                                                                        START_PT          :POINT;
                                                                        ACTION_PROC       :ADDRESS := NULL_ADDRESS )
                                                                      return CONTROL_PART
                                        -------------
  is
    CREC            : CONTROL_REC       renames THE_CONTROL.all.all.O;
    SAVE_PORT                 : GRAF_PORT         := GET_PORT;
    ACTION                    : ADDRESS := ACTION_PROC;      --| ACTION DONNEE A L'APPEL, A DEFAUT CELLE DU CONTROLE
    PARTIE                    : CONTROL_PART;                --| PARTIE TOUCHEE AU DEPART
    RESULTAT                  : CONTROL_PART      := NOTHING;  --| PARTIE RENDUE : CELLE DU DEPART SI LE BOUTON Y EST RELACHE
    CADENCE                   : constant DURATION := 1.0 / 30.0;  --| INTERVALLE ENTRE DEUX ACTIONS (FLECHES, PAGES)
  begin
    if CREC.HILITE = INACTIVE then                           --| NE RIEN FAIRE SI LE CONTROLE EST INACTIF
      return INACTIVE;
    end if;
    SET_PORT( PORT_OF( CREC.OWNER ) );                       --| POINTS EN COORDONNEES LOCALES DE LA FENETRE DU CONTROLE
    if ACTION = NULL_ADDRESS then                            --| (ACTION_PROC ETAIT IGNORE : L'ACTION PASSEE PAR LE FINDER
      ACTION := CREC.ACTION;                                 --| N'ETAIT JAMAIS APPELEE)
    end if;
    PARTIE := CALL_TEST( THE_CONTROL, START_PT );

    if PARTIE = THUMB then                                   --| TIRER LE CURSEUR : thumbCntl, calcCRgns, DRAG_GRAY_RGN,
      declare                                                --| PUIS posCntl QUI FIXE LA VALEUR
        TC                    : THUMBCONSTRAINTS;
        RG                    : RGN_HDL := NEW_RGN;
        SAVE_CLIP   : RGN_HDL := NEW_RGN;
        SAVE_PAT    : PATTERN := GLOBALES.DRAG_PATTERN;
        DECALAGE    : POINT;
      begin
        CALL_THUMB( THE_CONTROL, START_PT, TC );
        CALL_CALC ( THE_CONTROL, THUMB, RG );
        GET_CLIP  ( SAVE_CLIP );
        CLIP_RECT ( CREC.BOUNDS );                           --| LE CONTOUR GRIS RESTE DANS LA BARRE
        GLOBALES.DRAG_PATTERN := PAT_LTGRAY;
        DECALAGE := WINDOWS.DRAG_GRAY_RGN( RG, START_PT, TC.LIMIT, TC.SLOP, TC.AXIS, NULL_ADDRESS );
        GLOBALES.DRAG_PATTERN := SAVE_PAT;
        SET_CLIP   ( SAVE_CLIP );
        DISPOSE_RGN( SAVE_CLIP );
        DISPOSE_RGN( RG );
        if DECALAGE /= ( H=> -32768, V=> -32768 ) then       --| RELACHE DANS LE CADRE SLOP
          if DECALAGE /= ( H=> 0, V=> 0 ) then
            CALL_POSITION( THE_CONTROL, DECALAGE );
          end if;
          RESULTAT := THUMB;
        end if;
      end;

    elsif PARTIE /= NOTHING and PARTIE /= INACTIVE then      --| FLECHE OU PAGE : ALLUMER, AGIR TANT QUE LE POINTEUR
      declare                                                --| RESTE SUR LA PARTIE ET QUE LE BOUTON EST ENFONCE
        PT                    : POINT;
        DEDANS      : BOOLEAN := TRUE;                       --| LE POINTEUR EST SUR LA PARTIE DE DEPART
      begin
        HILITE_CONTROL( THE_CONTROL, PARTIE );
        loop
          if DEDANS and ACTION /= NULL_ADDRESS then
            CALL_ACTION( THE_CONTROL, PARTIE, ACTION );      --| L'ACTION PEUT DEFILER : L'ORIGINE DU PORT CHANGE
          end if;
          delay CADENCE;
          exit when not EVENTS.WAIT_MOUSE_UP;                --| SORTIR AU RELACHE DU BOUTON
          PT := GLOBAL_TO_LOCAL( EVENTS.GET_MOUSE );
          if ( CALL_TEST( THE_CONTROL, PT ) = PARTIE ) /= DEDANS then  --| ENTREE OU SORTIE DE LA PARTIE
            DEDANS := not DEDANS;
            if DEDANS then
              HILITE_CONTROL( THE_CONTROL, PARTIE );
            else
              HILITE_CONTROL( THE_CONTROL, NOTHING );
            end if;
          end if;
        end loop;
        if DEDANS then                                       --| (LA PARTIE COURANTE ETAIT LUE SANS AVOIR ETE
          HILITE_CONTROL( THE_CONTROL, NOTHING );            --| AFFECTEE QUAND LE RELACHE ETAIT IMMEDIAT)
          RESULTAT := PARTIE;
        end if;
      end;
    end if;

    SET_PORT( SAVE_PORT );
    return RESULTAT;

  end     TRACK_CONTROL;
          -------------
```

**`TEST_CONTROL`.** Seul un contrôle visible peut être touché ; le CDEF rend `INACTIVE` pour un contrôle inactif.

`src/impl_sys/kalinda-controls-impl.adb`, lignes 1167–1170 après le lot 2b. **Ancre :** `TEST_CONTROL … if CREC.HILITE = NOTHING then`

Bloc à remplacer :
```ada
    if CREC.HILITE = NOTHING then ZC := NOTHING;             --| SI LE CONTROL EST INACTIF, RENDRE NONACTIVE
    elsif CREC.VISIBLE then                                  --| SI LE CONTROL EST VISIBLE
      ZC := CALL_TEST ( THE_CONTROL, LOCAL_POINT );
    end if;
```
Bloc à insérer :
```ada
    if CREC.VISIBLE then                                     --| SEUL UN CONTROLE VISIBLE PEUT ETRE TOUCHE ; LE CDEF REND
      ZC := CALL_TEST ( THE_CONTROL, LOCAL_POINT );          --| INACTIVE POUR UN CONTROLE INACTIF (LE TEST ECARTAIT TOUT
    end if;                                                  --| CONTROLE ACTIF NON ALLUME : HILITE = NOTHING)
```

`src/impl_sys/kalinda-controls-impl.adb`, lignes 1183–1188 après le lot 2b. **Ancre :** `procedure MOVE_CONTROL`

Bloc à remplacer :
```ada
procedure MOVE_CONTROL ( THE_CONTROL :CONTROL; LOCAL_VECTOR :POINT ) is
  CREC    : CONTROL_REC       renames THE_CONTROL.all.all.O;
  VISIBLE : BOOLEAN := CREC.VISIBLE;
begin
  if VISIBLE then HIDE_CONTROL ( THE_CONTROL ); end if;      --| SI LE CONTROL EST VISIBLE, ON LE CACHE
  OFFSET_RECT ( CREC.BOUNDS, LOCAL_VECTOR );                 --| ON CHANGE SON EMPLACEMENT
```
Bloc à insérer :
```ada
procedure MOVE_CONTROL ( THE_CONTROL :CONTROL; NEW_TOP_LEFT :POINT ) is  --| COMME MoveControl : LE COIN HAUT GAUCHE EST AMENE EN
  CREC    : CONTROL_REC       renames THE_CONTROL.all.all.O;  --| NEW_TOP_LEFT (LE DECALAGE RELATIF CONTREDISAIT RETAILLE
  VISIBLE : BOOLEAN := CREC.VISIBLE;                         --| ET DRAG_CONTROL, QUI DONNENT UNE POSITION)
begin
  if VISIBLE then HIDE_CONTROL ( THE_CONTROL ); end if;      --| SI LE CONTROL EST VISIBLE, ON LE CACHE
  OFFSET_RECT ( CREC.BOUNDS, NEW_TOP_LEFT - CREC.BOUNDS.TOP_LEFT );  --| ON CHANGE SON EMPLACEMENT
```

**`DRAG_CONTROL`.** Un déplacement sur un seul axe compte aussi.

`src/impl_sys/kalinda-controls-impl.adb`, ligne 1208 après le lot 2b. **Ancre :** `DRAG_CONTROL … if OFFSET /= (-32768,-32768)`

Bloc à remplacer :
```ada
        if OFFSET /= (-32768,-32768) and then ((OFFSET.H /= 0) and (OFFSET.V /= 0)) then
```
Bloc à insérer :
```ada
        if OFFSET /= (-32768,-32768) and then ((OFFSET.H /= 0) or (OFFSET.V /= 0)) then  --| UN DEPLACEMENT SUR UN SEUL AXE COMPTE AUSSI
```

**`SET_CTL_VALUE`** borne la valeur à `MIN .. MAX`, comme `SetCtlValue`.

`src/impl_sys/kalinda-controls-impl.adb`, lignes 1238–1240 après le lot 2b. **Ancre :** `SET_CTL_VALUE … if VAL /= CREC.VAL then`

Bloc à remplacer :
```ada
  if VAL /= CREC.VAL then                                    --| SI CHANGEMENT
    CREC.VAL := VAL; CALL_DRAW ( OF_CONTROL, THUMB );        --| CHANGER LE VAL ET PEINDRE L'INDICATEUR DU CONTROLE
  end if;
```
Bloc à insérer :
```ada
  if VAL /= CREC.VAL then
    CREC.VAL := VAL;                                         --| CHANGER LA VALEUR, BORNEE A MIN .. MAX COMME SetCtlValue
    if CREC.VAL > CREC.MAX then CREC.VAL := CREC.MAX; end if;
    if CREC.VAL < CREC.MIN then CREC.VAL := CREC.MIN; end if;
    CALL_DRAW ( OF_CONTROL, THUMB );                         --| PEINDRE L'INDICATEUR DU CONTROLE
  end if;
```


## 2c.2 API : nom du paramètre de `MOVE_CONTROL`

`src/api/kalinda.ads`, ligne 1027 après le lot 2b. **Ancre :** `package CONTROLS … procedure MOVE_CONTROL`

Bloc à remplacer :
```ada
  procedure MOVE_CONTROL                ( THE_CONTROL :CONTROL; LOCAL_VECTOR :POINT );
```
Bloc à insérer :
```ada
  procedure MOVE_CONTROL                ( THE_CONTROL :CONTROL; NEW_TOP_LEFT :POINT );
```

`src/api_bdy/kalinda-controls.adb`, ligne 191 après le lot 2b. **Ancre :** `procedure MOVE_CONTROL`

Bloc à remplacer :
```ada
procedure MOVE_CONTROL ( THE_CONTROL :CONTROL; LOCAL_VECTOR :POINT ) is
```
Bloc à insérer :
```ada
procedure MOVE_CONTROL ( THE_CONTROL :CONTROL; NEW_TOP_LEFT :POINT ) is
```

`src/api_bdy/kalinda-controls.adb`, ligne 195 après le lot 2b. **Ancre :** `procedure JMP_MOVE_CONTROL`

Bloc à remplacer :
```ada
  procedure JMP_MOVE_CONTROL ( THE_CONTROL :CONTROL; LOCAL_VECTOR :POINT );
```
Bloc à insérer :
```ada
  procedure JMP_MOVE_CONTROL ( THE_CONTROL :CONTROL; NEW_TOP_LEFT :POINT );
```

`src/api_bdy/kalinda-controls.adb`, ligne 198 après le lot 2b. **Ancre :** `begin JMP_MOVE_CONTROL`

Bloc à remplacer :
```ada
begin JMP_MOVE_CONTROL ( THE_CONTROL, LOCAL_VECTOR ); end MOVE_CONTROL;
```
Bloc à insérer :
```ada
begin JMP_MOVE_CONTROL ( THE_CONTROL, NEW_TOP_LEFT ); end MOVE_CONTROL;
```


## 2c.3 Window Manager (`kalinda-windows-impl.adb`)

**Case de retaille.** Son coin est placé sur les traits des barres, comme `DrawGrowIcon`. Placé un point plus haut à gauche, son trait doublait celui des barres et défilait avec le contenu.

`src/impl_sys/kalinda-windows-impl.adb`, ligne 227 après le lot 2b. **Ancre :** `STD_DRAW_GROW_ICON … HGG_CA`

Bloc à remplacer :
```ada
    HGG_CA          : POINT   := RPG.BOT_RIGHT - (SCROLLER_WIDTH, SCROLLER_WIDTH);  --| ANGLE GAUCHE HAUT GLOBAL DE LA CASE D'AGRANDISSEMENT
```
Bloc à insérer :
```ada
    HGG_CA          : POINT   := RPG.BOT_RIGHT - (SCROLLER_WIDTH -1, SCROLLER_WIDTH -1);  --| COIN DE LA CASE, SUR LES TRAITS DES BARRES (UN POINT PLUS HAUT A GAUCHE, LE TRAIT DOUBLAIT CELUI DES BARRES)
```

**`STD_HIT_PROC`.** La case de retaille est testée d'abord, puisqu'elle est dans le contenu. Le contenu est testé sur `CONT_RGN`, globale comme le point.

`src/impl_sys/kalinda-windows-impl.adb`, lignes 433–452 après le lot 2b. **Ancre :** `STD_HIT_PROC … else (au dessous de la barre de tirage)`

Bloc à remplacer :
```ada
      else                                                   --| LE POINTE EST AU DESSOUS DE LA BARRE DE TIRAGE
        declare
          SAVE_PORT           : GRAF_PORT         := GET_PORT;
          P                   : POINT   := PT;
        begin
          SET_PORT ( WPORT );
          P := GLOBAL_TO_LOCAL ( P );
          if  PT_IN_RGN ( PT, WPORT.all.all.O.VIS_RGN )  then  --| LE POINTE EST DANS LA ZONE DE CONTENU, LE RESULTAT SERA SANS DOUTE INCONTENT
            return IN_CONTENT;
          end if;
          if  (VAR_CODE  = DOCUMENT)  then
            declare D         : POINT   := SRECT.BOT_RIGHT - PT;
            begin
              if  (D.V < (SCROLLER_WIDTH -1))  and  (D.H < (SCROLLER_WIDTH -1))  then
                return IN_GROW;
              end if;
            end;
          end if;
          SET_PORT ( SAVE_PORT );
        end;
```
Bloc à insérer :
```ada
      else                                                   --| LE POINTE EST AU DESSOUS DE LA BARRE DE TIRAGE
        if  (VAR_CODE  = DOCUMENT)  then
          declare D : POINT   := SRECT.BOT_RIGHT - PT;       --| LA CASE DE RETAILLE D'ABORD : ELLE EST DANS LE CONTENU
          begin
            if  (D.V <= (SCROLLER_WIDTH +1))  and  (D.H <= (SCROLLER_WIDTH +1))  then  --| LES 16 x 16 POINTS DU COIN, TRAITS COMPRIS
              return IN_GROW;
            end if;
          end;
        end if;
        if  PT_IN_RGN ( PT, WREC.CONT_RGN )  then            --| REGION DE CONTENU, GLOBALE COMME PT (LE POINT GLOBAL ETAIT
          return IN_CONTENT;                                 --| TESTE CONTRE LA VIS_RGN LOCALE, CE QUI NE TOMBAIT JUSTE QUE
        end if;                                              --| PRES DU COIN HAUT GAUCHE ; LE PORT N'ETAIT PAS RESTAURE)
```

**`MOVE_WINDOW`** conserve l'origine locale, qui porte le défilement.

`src/impl_sys/kalinda-windows-impl.adb`, lignes 1210–1211 après le lot 2b. **Ancre :** `MOVE_WINDOW … MOVE_PORT_TO ( PT_GLOBAL );`

Bloc à remplacer :
```ada
  MOVE_PORT_TO ( PT_GLOBAL );                                --| POUR DEPLACER CE PORT A SON NOUVEAU GLOBAL
  SET_ORIGIN   ( (0,0) );                                    --| REAJUSTER L'ORIGINE
```
Bloc à insérer :
```ada
  declare
    ORIGINE         : POINT   := WREC.PORT.all.all.O.PORT_RECT.TOP_LEFT;  --| ORIGINE LOCALE, QUI PORTE LE DEFILEMENT DU CONTENU
  begin
    MOVE_PORT_TO ( PT_GLOBAL );                              --| POUR DEPLACER CE PORT A SON NOUVEAU GLOBAL
    SET_ORIGIN   ( ORIGINE );                                --| LA RETABLIR (ELLE ETAIT REMISE A (0,0) : UNE FENETRE
  end;                                                       --| DEFILEE PERDAIT SA POSITION EN ETANT DEPLACEE)
```

**`DRAG_GRAY_RGN`** rend le déplacement *du contour*, contraint par `LIMIT_RECT` et par l'axe, comme `DragGrayRgn`. Il rendait le déplacement brut du pointeur. Le tirage des fenêtres n'en change pas, puisque `LIMIT_RECT` y vaut `SLOP_RECT`.

`src/impl_sys/kalinda-windows-impl.adb`, lignes 1620–1623 après le lot 2b. **Ancre :** `DRAG_GRAY_RGN … if OUTSLOP then`

Bloc à remplacer :
```ada
  if OUTSLOP then DECALAGE := (-32768, -32768);
  else
    DECALAGE := HOTPOINT - START_PT;
  end if;
```
Bloc à insérer :
```ada
  if OUTSLOP then DECALAGE := (-32768, -32768);
  else
    DECALAGE := OLDPINPOINT - PIN_RECT ( LIMIT_RECT, START_PT );  --| DEPLACEMENT DU CONTOUR, CONTRAINT PAR LIMIT_RECT ET
    if AXIS = H_AXIS_ONLY then DECALAGE.V := 0; end if;      --| PAR L'AXE, COMME DragGrayRgn (C'ETAIT LE DEPLACEMENT
    if AXIS = V_AXIS_ONLY then DECALAGE.H := 0; end if;      --| BRUT DU POINTEUR)
  end if;
```


## 2c.4 QuickDraw et pilote vidéo : le transfert écran → écran

**`DEPLACE_RECT_NON_PROTEGE`** (utilisé par `SCROLL_RECT`) : la hauteur et la largeur étaient inversées.

`src/impl_sys/kalinda-draw-impl.adb`, lignes 1744–1745 après le lot 2b. **Ancre :** `DEPLACE_RECT_NON_PROTEGE … TRSF_HEI =>`

Bloc à remplacer :
```ada
          TRSF_HEI => R.BOT_RIGHT.H - R.TOP_LEFT.H,
          TRSF_WID => R.BOT_RIGHT.V - R.TOP_LEFT.V,
```
Bloc à insérer :
```ada
          TRSF_HEI => R.BOT_RIGHT.V - R.TOP_LEFT.V,          --| HAUTEUR : ECART VERTICAL (HAUTEUR ET LARGEUR
          TRSF_WID => R.BOT_RIGHT.H - R.TOP_LEFT.H,          --| ETAIENT INVERSEES)
```

**`SERV_TRANSFER_LINES`** (pilote vidéo, partie portable `hide/`) était un bouchon. Il recopie maintenant ligne par ligne, par les seules primitives du `FRAME_BUFFER`. Chaque ligne source est lue en entier avant d'écrire, et les lignes sont prises de bas en haut quand la copie descend. Les recouvrements sont ainsi traités dans les deux sens.

`src/hide/video_drvr.adb`, lignes 623–627 après le lot 2b. **Ancre :** `SERV_TRANSFER_LINES … is`

Bloc à remplacer :
```ada
is

  pragma INLINE( SERV_TRANSFER_LINES );                      --| UTILISE UNE SEULE FOIS DANS L APPEL DE ACCEPT
begin
  null;
```
Bloc à insérer :
```ada
is                                                           --| RECOPIER UN RECTANGLE DE L'ECRAN EN UN AUTRE LIEU DE L'ECRAN
                                                             --| (SCROLL_RECT, COPY_BITS ECRAN VERS ECRAN) ; SEUL SRC_COPY EST
  pragma INLINE( SERV_TRANSFER_LINES );                      --| EMPLOYE. C'ETAIT UN BOUCHON : RIEN NE DEFILAIT
  LIGNE                       : array ( 1 .. TRSF_WID ) of BOOLEAN;  --| UNE LIGNE SOURCE, LUE EN ENTIER AVANT D'ECRIRE
  PREMIERE                    : SHORT             := 0;      --| (RECOUVREMENT HORIZONTAL)
  PAS                         : SHORT             := 1;
  L                           : SHORT;
begin
  if DST_LOC.V > SRC_LOC.V then                              --| DESCENTE : LES LIGNES DU BAS D'ABORD, POUR NE PAS
    PREMIERE := TRSF_HEI - 1;                                --| LIRE UNE LIGNE DEJA RECOUVERTE (RECOUVREMENT VERTICAL)
    PAS      := -1;
  end if;
  for N in 0 .. TRSF_HEI - 1 loop
    L := PREMIERE + PAS * N;
    MOVETO( SRC_LOC.V + L, SRC_LOC.H );
    for K in LIGNE'RANGE loop
      LIGNE( K ) := PIX_READ;
    end loop;
    MOVETO( DST_LOC.V + L, DST_LOC.H );
    for K in LIGNE'RANGE loop
      if LIGNE( K ) then PIX_NOIR; else PIX_BLANC; end if;
    end loop;
  end loop;
```


## 2c.5 Finder : géométrie, activation, retaille, ouverture

**Deux fonctions nouvelles** dans `LISTS` :
- `ZONE_ICONES` : le `PORT_RECT` sans les barres ;
- `CADRE_BARRE` : l'emplacement standard d'une barre, dont les traits extérieurs se confondent avec le cadre de la fenêtre et qui empiète de 15 points dans le port.

`src/finder/finder_code.adb`, ligne 306 après le lot 2b. **Ancre :** `package LISTS … procedure ACTIVATE_SCROLLERS`

Bloc à remplacer :
```ada
  procedure ACTIVATE_SCROLLERS          ( FOR_WINDOW :WINDOW );  --| ACTIVE LES BARRES DE DEROULEMENT
```
Bloc à insérer :
```ada
  procedure ACTIVATE_SCROLLERS          ( FOR_WINDOW :WINDOW );  --| ACTIVE LES BARRES DE DEROULEMENT
  function  ZONE_ICONES                 ( PR :RECT )                                      return RECT;  --| LE PORT_RECT PR SANS LES BARRES DE DEFILEMENT
  function  CADRE_BARRE                 ( PR :RECT; VERTICALE :BOOLEAN )        return RECT;  --| EMPLACEMENT STANDARD D'UNE BARRE DANS LE PORT_RECT PR
```

**Montage d'un volume** : la position de défilement lue au catalogue n'est plus effacée.

`src/finder/finder_code.adb`, ligne 503 après le lot 2b. **Ancre :** `NEW_MOUNT_PLACE_ICON … FLE.INFO.SCROLL_POS := (0,0);`

Bloc à remplacer :
```ada
          FLE.INFO.SCROLL_POS := (0,0);                      --| PAS DE DEROULEMENT
```
Bloc à insérer :
```ada
                                                             --| LA POSITION DE DEFILEMENT EST CELLE DU CATALOGUE (frScroll) :
                                                             --| ELLE ETAIT REMISE A (0,0) A CHAQUE MONTAGE
```

**Mise à jour d'une fenêtre dossier** : la découpe se fait par `ZONE_ICONES`.

`src/finder/finder_code.adb`, ligne 1353 après le lot 2b. **Ancre :** `MAJ_WINDOW … RECT_CLIP.BOT_RIGHT := RECT_CLIP.BOT_RIGHT`

Bloc à remplacer :
```ada
          RECT_CLIP.BOT_RIGHT := RECT_CLIP.BOT_RIGHT - (SCROLLER_WIDTH +1, SCROLLER_WIDTH +1);  --| REAJUSTER POUR EXCLURE LES BARRES DE DEFILEMENT
```
Bloc à insérer :
```ada
          RECT_CLIP := ZONE_ICONES( RECT_CLIP );             --| REAJUSTER POUR EXCLURE LES BARRES DE DEFILEMENT
```

**`RETAILLE`** place les barres d'après le `PORT_RECT` lu *après* `SIZE_WINDOW`.

`src/finder/finder_code.adb`, lignes 1428–1454 après le lot 2b. **Ancre :** `RETAILLE … declare PORT_RECT`

Bloc à remplacer :
```ada
        declare
          PORT_RECT           : RECT              := WPORT.all.all.O.PORT_RECT;  --| RECTANGLE DU PORT APRES RETAILLE
        begin
          INVAL_RECT ( RECT_RETAILLE );                      --| INVALIDER CE CARRE POUR LA MISE A JOUR
          SIZE_WINDOW( F, SIZESPT, TRUE );                   --| REDESSINER LA FENETRE A LA NOUVELLE TAILLE

          SIZE_CONTROL( HBARREHORIZ,                         --| REDIMENSIONNER LA BARRE
               PORT_RECT.BOT_RIGHT.H - PORT_RECT.TOP_LEFT.H - SCROLLER_WIDTH +3,
               SCROLLER_WIDTH );
          MOVE_CONTROL( HBARREHORIZ,                         --| DEPLACER LA BARRE
               ( PORT_RECT.TOP_LEFT.H -1,
                 PORT_RECT.BOT_RIGHT.V - SCROLLER_WIDTH +1 )
             );
          INVAL_RECT( BOX_OF( HBARREHORIZ ) );               --| ACCUMULER LE RECTANGLE DE LA NOUVELLE BARRE DE DEFILEMENT HORIZONTAL POUR SON DESSIN A LA MISE A JOUR

          SIZE_CONTROL( HBARREVERTIC,                        --| REDIMENSIONNER LA BARRE
               SCROLLER_WIDTH,
               PORT_RECT.BOT_RIGHT.V - PORT_RECT.TOP_LEFT.V - SCROLLER_WIDTH +3);
          MOVE_CONTROL( HBARREVERTIC,                        --| DEPLACER LA BARRE
               ( PORT_RECT.BOT_RIGHT.H- SCROLLER_WIDTH +1,
                 PORT_RECT.TOP_LEFT.V -1)
             );
          INVAL_RECT( BOX_OF ( HBARREVERTIC ) );             --| ACCUMULER LE RECTANGLE DE LA NOUVELLE BARRE DE DEFILEMENT VERTICAL POUR SON DESSIN A LA MISE A JOUR

          RECT_RETAILLE := ( PORT_RECT.BOT_RIGHT - (SCROLLER_WIDTH +1,SCROLLER_WIDTH +1), PORT_RECT.BOT_RIGHT);
          INVAL_RECT( RECT_RETAILLE );                       --| INVALIDER CE CARRE POUR LA MISE A JOUR
        end;
```
Bloc à insérer :
```ada
        INVAL_RECT ( RECT_RETAILLE );                        --| INVALIDER L'ANCIEN CARRE DE RETAILLE
        SIZE_WINDOW( F, SIZESPT, TRUE );                     --| REDESSINER LA FENETRE A LA NOUVELLE TAILLE
        declare
          PR                  : RECT              := WPORT.all.all.O.PORT_RECT;  --| PORT_RECT APRES RETAILLE (IL ETAIT LU AVANT SIZE_WINDOW :
                                                             --| LES BARRES GARDAIENT L'ANCIENNE TAILLE)
          procedure PLACE ( BARRE :CONTROL; VERTICALE :BOOLEAN ) is  --| REDIMENSIONNER ET DEPLACER UNE BARRE CACHEE, PUIS
            R       : RECT    := CADRE_BARRE( PR, VERTICALE );  --| INVALIDER SA PLACE POUR QUE LA MISE A JOUR LA TRACE
          begin
            SIZE_CONTROL( BARRE, R.BOT_RIGHT.H - R.TOP_LEFT.H, R.BOT_RIGHT.V - R.TOP_LEFT.V );
            MOVE_CONTROL( BARRE, R.TOP_LEFT );
            INVAL_RECT  ( R );
          end PLACE;
        begin
          PLACE( HBARREHORIZ,  FALSE );
          PLACE( HBARREVERTIC, TRUE );
          RECT_RETAILLE := ( PR.BOT_RIGHT - (SCROLLER_WIDTH +1,SCROLLER_WIDTH +1), PR.BOT_RIGHT);
          INVAL_RECT( RECT_RETAILLE );                       --| INVALIDER LE NOUVEAU CARRE DE RETAILLE
        end;
```

**`ACTIVATE_SCROLLERS`** trace sous une découpe étendue au port, puis la restaure. Une barre sans rien à défiler est rendue inactive et ramenée à 0.

`src/finder/finder_code-lists.adb`, lignes 564–606 après le lot 2b. **Ancre :** `procedure ACTIVATE_SCROLLERS`

Bloc à remplacer :
```ada
          procedure                     ACTIVATE_SCROLLERS            ( FOR_WINDOW :WINDOW )
is
  use CONTROLS;
  HBARREHORIZ                 : CONTROL           := CONTROL_LIST_OF( FOR_WINDOW );
  HBARREVERTIC                : CONTROL           := NEXT_OF( HBARREHORIZ );
  HCTLVAL, HCTLMAX            : SHORT;
  VCTLVAL, VCTLMAX            : SHORT;
begin
  CALCCTLVALS:
  declare
    PORT                      : GRAF_PORT         := PORT_OF ( FOR_WINDOW );
    PR                        : RECT              := PORT.all.all.O.PORT_RECT;  --| PORT DE LA FENETRE
    BX                        : RECT              := LIST_OF ( FOR_WINDOW ).all.all.E.BOX;  --| ENGLOBANT DES ELEMENTS FENETRE
    DEROULHAUT                : SHORT             := PR.TOP_LEFT.V - BX.TOP_LEFT.V;
    DEROULGAUCHE              : SHORT             := PR.TOP_LEFT.H - BX.TOP_LEFT.H;
    DEROULBAS                 : SHORT             := BX.BOT_RIGHT.V - PR.BOT_RIGHT.V + SCROLLER_WIDTH -1;
    DEROULDROITE              : SHORT             := BX.BOT_RIGHT.H - PR.BOT_RIGHT.H + SCROLLER_WIDTH -1;
  begin
    if DEROULHAUT < 0 then DEROULHAUT:= 0; end if;
    if DEROULGAUCHE < 0 then DEROULGAUCHE:= 0; end if;
    if DEROULBAS < 0 then DEROULBAS:= 0; end if;
    if DEROULDROITE < 0 then DEROULDROITE:= 0; end if;
    HCTLVAL := DEROULGAUCHE; HCTLMAX := DEROULGAUCHE + DEROULDROITE;
    VCTLVAL := DEROULHAUT; VCTLMAX := DEROULHAUT + DEROULBAS;
  end CALCCTLVALS;

  if HCTLMAX <= 0 then
    HILITE_CONTROL( HBARREHORIZ, INACTIVE );                 --| PAS BESOIN DE CURSEUR SI PAS DE DEROULEMENT
  else
    SET_CTL_MAX   ( HBARREHORIZ, HCTLMAX ); SET_CTL_VALUE( HBARREHORIZ, HCTLVAL );
    HILITE_CONTROL( HBARREHORIZ, NOTHING );                  --| PAS D'EXERGUE MAIS ACTIVE
  end if;
  SHOW_CONTROL( HBARREHORIZ );

  if VCTLMAX <= 0 then
    HILITE_CONTROL( HBARREVERTIC, INACTIVE );                --| PAS BESOIN DE CURSEUR SI PAS DE DEROULEMENT
  else
    SET_CTL_MAX( HBARREVERTIC, VCTLMAX ); SET_CTL_VALUE( HBARREVERTIC, VCTLVAL );
    HILITE_CONTROL( HBARREVERTIC, NOTHING );                 --| PAS D'EXERGUE MAIS ACTIVE
  end if;
  SHOW_CONTROL( HBARREVERTIC );

end ACTIVATE_SCROLLERS;
```
Bloc à insérer :
```ada
          function                      ZONE_ICONES                             ( PR :RECT )                                      return RECT
is                                                           --| LE PORT_RECT PR SANS LES BARRES DE DEFILEMENT,
begin                                                        --| QUI EMPIETENT DE SCROLLER_WIDTH - 1 SUR SA DROITE ET SON BAS
  return ( PR.TOP_LEFT, PR.BOT_RIGHT - ( H=> SCROLLER_WIDTH - 1, V=> SCROLLER_WIDTH - 1 ) );
end ZONE_ICONES;


          function                      CADRE_BARRE                             ( PR :RECT; VERTICALE :BOOLEAN )        return RECT
is                                                           --| EMPLACEMENT STANDARD D'UNE BARRE (INSIDE MACINTOSH) : SES
begin                                                        --| TRAITS EXTERIEURS SE CONFONDENT AVEC LE CADRE DE LA FENETRE
  if VERTICALE then
    return ( ( H=> PR.BOT_RIGHT.H - SCROLLER_WIDTH + 1,     V=> PR.TOP_LEFT.V - 1 ),
               ( H=> PR.BOT_RIGHT.H + 1,                              V=> PR.BOT_RIGHT.V - SCROLLER_WIDTH + 2 ) );
  else
    return ( ( H=> PR.TOP_LEFT.H - 1,                       V=> PR.BOT_RIGHT.V - SCROLLER_WIDTH + 1 ),
               ( H=> PR.BOT_RIGHT.H - SCROLLER_WIDTH + 2,   V=> PR.BOT_RIGHT.V + 1 ) );
  end if;
end CADRE_BARRE;


          procedure                     ACTIVATE_SCROLLERS            ( FOR_WINDOW :WINDOW )
is
  use CONTROLS;
  HBARREHORIZ                 : CONTROL           := CONTROL_LIST_OF( FOR_WINDOW );
  HBARREVERTIC                : CONTROL           := NEXT_OF( HBARREHORIZ );
  PORT                        : GRAF_PORT                   := PORT_OF( FOR_WINDOW );
  SAVE_PORT                   : GRAF_PORT                   := GET_PORT;
  SAVE_CLIP                   : RGN_HDL           := NEW_RGN;
  HCTLVAL, HCTLMAX  : SHORT;
  VCTLVAL, VCTLMAX  : SHORT;

  procedure REGLE ( BARRE :CONTROL; VAL, MAX :SHORT ) is     --| ACTIVE AVEC SON CURSEUR S'IL Y A A DEFILER, INACTIVE SINON
  begin
    if MAX <= 0 then
      HILITE_CONTROL( BARRE, INACTIVE );                     --| PAS BESOIN DE CURSEUR SI PAS DE DEROULEMENT
      SET_CTL_MAX   ( BARRE, 0 );                            --| VALEUR RAMENEE A 0 (SANS TRACE : BARRE INACTIVE)
    else
      SET_CTL_MAX   ( BARRE, MAX );
      SET_CTL_VALUE ( BARRE, VAL );
      HILITE_CONTROL( BARRE, NOTHING );                      --| PAS D'EXERGUE MAIS ACTIVE
    end if;
    SHOW_CONTROL( BARRE );
  end REGLE;

begin
  SET_PORT ( PORT );
  GET_CLIP ( SAVE_CLIP );                                    --| LES BARRES SONT HORS DE LA DECOUPE HABITUELLE (ZONE DES
  CLIP_RECT( PORT.all.all.O.PORT_RECT );                     --| ICONES) : ELLES ETAIENT TRACEES SANS EFFET
  CALCCTLVALS:
  declare
    Z                         : RECT              := ZONE_ICONES( PORT.all.all.O.PORT_RECT );  --| PARTIE VISIBLE DU CONTENU
    BX                        : RECT              := LIST_OF ( FOR_WINDOW ).all.all.E.BOX;  --| ENGLOBANT DES ELEMENTS FENETRE
    DEROULHAUT                : SHORT             := Z.TOP_LEFT.V - BX.TOP_LEFT.V;
    DEROULGAUCHE    : SHORT             := Z.TOP_LEFT.H - BX.TOP_LEFT.H;
    DEROULBAS                 : SHORT             := BX.BOT_RIGHT.V - Z.BOT_RIGHT.V;
    DEROULDROITE    : SHORT             := BX.BOT_RIGHT.H - Z.BOT_RIGHT.H;
  begin
    if DEROULHAUT < 0 then DEROULHAUT:= 0; end if;
    if DEROULGAUCHE < 0 then DEROULGAUCHE:= 0; end if;
    if DEROULBAS < 0 then DEROULBAS:= 0; end if;
    if DEROULDROITE < 0 then DEROULDROITE:= 0; end if;
    HCTLVAL := DEROULGAUCHE; HCTLMAX := DEROULGAUCHE + DEROULDROITE;
    VCTLVAL := DEROULHAUT; VCTLMAX := DEROULHAUT + DEROULBAS;
  end CALCCTLVALS;

  REGLE( HBARREHORIZ,  HCTLVAL, HCTLMAX );
  REGLE( HBARREVERTIC, VCTLVAL, VCTLMAX );
  SET_CLIP   ( SAVE_CLIP );
  DISPOSE_RGN( SAVE_CLIP );
  SET_PORT   ( SAVE_PORT );

end ACTIVATE_SCROLLERS;
```

**`CREE_BARRES`** pose les barres à l'emplacement standard.

`src/finder/finder_code-lists.adb`, lignes 1031–1050 après le lot 2b. **Ancre :** `CREE_BARRES … PR_TOP`

Bloc à remplacer :
```ada
      PR_TOP                  : SHORT             renames HW_PORT_RECT.TOP_LEFT.V;
      PR_LEFT                 : SHORT             renames HW_PORT_RECT.TOP_LEFT.H;
      PR_BOT                  : SHORT             renames HW_PORT_RECT.BOT_RIGHT.V;
      PR_RIGHT                : SHORT             renames HW_PORT_RECT.BOT_RIGHT.H;
    begin
      declare
        CONTROL_BOUNDS        : RECT    := (
                                        TOP_LEFT=> ( V=> PR_TOP,      H=> PR_RIGHT -SCROLLER_WIDTH ),
                                        BOT_RIGHT=>( V=> PR_BOT -SCROLLER_WIDTH, H=> PR_RIGHT )
                                        );
        BARRE_VERTICALE       : CONTROL := NEW_CONTROL( HW, CONTROL_BOUNDS, "", SCROLL_BAR, VISIBLE=> FALSE );
      begin null; end;

      declare
        CONTROL_BOUNDS        : RECT    := (
                                        TOP_LEFT=> ( V=> PR_BOT - SCROLLER_WIDTH, H=> PR_LEFT ),
                                        BOT_RIGHT=>( V=> PR_BOT, H=>  PR_RIGHT - SCROLLER_WIDTH )
                                        );
        BARRE_HORIZONTALE     : CONTROL := NEW_CONTROL( HW, CONTROL_BOUNDS, "", SCROLL_BAR, VISIBLE=> FALSE );
      begin null; end;
```
Bloc à insérer :
```ada
    begin
      declare                                                --| BARRES A L'EMPLACEMENT STANDARD, CACHEES JUSQU'A LA MISE A JOUR
        BARRE_VERTICALE       : CONTROL := NEW_CONTROL( HW, CADRE_BARRE( HW_PORT_RECT, TRUE ),  "", SCROLL_BAR, VISIBLE=> FALSE );
        BARRE_HORIZONTALE     : CONTROL := NEW_CONTROL( HW, CADRE_BARRE( HW_PORT_RECT, FALSE ), "", SCROLL_BAR, VISIBLE=> FALSE );  --| CREEE EN DERNIER : TETE DE LA LISTE DES CONTROLES
      begin null; end;
```

**`CREE_FENETRE`.** La région de mise à jour d'une fenêtre est en coordonnées *locales* dans KALINDA, alors qu'elle est globale sur le Macintosh. Posée à l'origine (0,0) par `NEW_WINDOW`, elle est donc reposée sur le `PORT_RECT` défilé.

`src/finder/finder_code-lists.adb`, ligne 1075 après le lot 2b. **Ancre :** `CREE_FENETRE … SET_ORIGIN( POUR_EL.INFO.SCROLL_POS );`

Bloc à remplacer :
```ada
      SET_ORIGIN( POUR_EL.INFO.SCROLL_POS );                 --| PLACER LE PORTRECT EN FONCTION DE LA POSITION DE DEROULEMENT POUR LE TRACE
```
Bloc à insérer :
```ada
      SET_ORIGIN( POUR_EL.INFO.SCROLL_POS );                 --| PLACER LE PORTRECT EN FONCTION DE LA POSITION DE DEROULEMENT POUR LE TRACE
      INVAL_RECT( PORT_OF( NW ).all.all.O.PORT_RECT );       --| LA REGION DE MISE A JOUR, EN COORDONNEES LOCALES, A ETE POSEE
                                                             --| A L'ORIGINE (0,0) : LA REPOSER SUR LE PORT_RECT DEFILE
```

**`TRAITE_FOLDER`** calcule l'englobant des icônes de la liste construite. Sans lui, les barres restaient inactives à l'ouverture.

`src/finder/finder_code-lists.adb`, ligne 1213 après le lot 2b. **Ancre :** `TRAITE_FOLDER … SHOW_OPENED ( (DL,NELT) );`

Bloc à remplacer :
```ada
                SHOW_OPENED ( (DL,NELT) );                   --| INDIQUER L'OUVERTURE (AVANT DE CREER LA FENETRE CE QUI CHANGE DE PORT)
```
Bloc à insérer :
```ada
                CALC_BOX    ( LB );                          --| ENGLOBANT DES ICONES DE LA LISTE CONSTRUITE (IL N'ETAIT
                                                             --| CALCULE QU'APRES UNE CREATION : BARRES INACTIVES A L'OUVERTURE)
                SHOW_OPENED ( (DL,NELT) );                   --| INDIQUER L'OUVERTURE (AVANT DE CREER LA FENETRE CE QUI CHANGE DE PORT)
```


## 2c.6 Finder : le module `SCROLLERS`, réécrit

Le corps de `finder_code-scrollers.adb` est remplacé en entier ; seul l'en-tête de quatre lignes est conservé. Il garde la même spécification (`TEST_ET_ACTION_BARRES`).

| Sous-programme | Rôle |
|---|---|
| `GLISSE_LISTE` | fait glisser l'image (`SCROLL_RECT`), suit avec l'origine, trace la bande découverte avec la liste de *la fenêtre* (c'était `CUR_LIST`), renumérote les barres (voir le choix ci-dessus) et mémorise la position de défilement |
| `ACTION_BARRE` | action des flèches (16 points) et des pages (hauteur de la zone visible), bornée au contenu, dans le sens de la barre touchée ; le curseur suit |
| `TEST_ET_ACTION_BARRES` | suit la barre sous une découpe étendue au port ; pour le curseur, défile de l'écart de valeur, déjà fixée par `TRACK_CONTROL` ; recale enfin les barres par `ACTIVATE_SCROLLERS` |

`src/finder/finder_code-scrollers.adb`, lignes 5–179 (175 lignes, voir le patch). **Ancre :** `separate(FINDER_CODE) … END SCROLLERS;`

Bloc à insérer à la place :
```ada
separate( FINDER_CODE )


                    package body                  SCROLLERS                     is


  use DRAW, CONTROLS;

  PAS                         : constant SHORT    := 16;     --| DEFILEMENT PAR LES FLECHES, EN PIXELS


  function  VERTICALE                   ( BARRE :CONTROL )            return BOOLEAN is  --| SENS D'UNE BARRE, D'APRES SON CADRE
    R                         : RECT              := BOX_OF( BARRE );
  begin
    return R.BOT_RIGHT.V - R.TOP_LEFT.V > R.BOT_RIGHT.H - R.TOP_LEFT.H;
  end VERTICALE;


                                        ------------
          procedure                     GLISSE_LISTE                            ( F :WINDOW; DH, DV :SHORT )
                                        ------------
  is                                                         --| DEFILER LE CONTENU DE F DE DH, DV PIXELS : L'IMAGE GLISSE,
    PORT            : GRAF_PORT         := PORT_OF( F );     --| L'ORIGINE DU PORT SUIT, LA BANDE DECOUVERTE EST TRACEE ;
    PR                        : RECT              := PORT.all.all.O.PORT_RECT;  --| EN SORTIE, DECOUPE SUR TOUT LE PORT
    ZONE            : RECT              := ZONE_ICONES( PR );
    DECALAGE                  : POINT             := ( H=> DH, V=> DV );
    MAJ                       : RGN_HDL;
    BARRE_H                   : CONTROL := CONTROL_LIST_OF( F );
    BARRE_V                   : CONTROL := NEXT_OF( BARRE_H );
    CADRE_H                   : RECT              := BOX_OF( BARRE_H );
    CADRE_V                   : RECT              := BOX_OF( BARRE_V );
    LISTE           : FLIST             := LIST_OF( F );
  begin
    if DH = 0 and DV = 0 then return; end if;
    MAJ := NEW_RGN;
    SET_PORT   ( PORT );
    CLIP_RECT  ( ZONE );
    SCROLL_RECT( ZONE, -DH, -DV, MAJ );                      --| GLISSER L'IMAGE ; MAJ RECOIT LA BANDE DECOUVERTE
    SET_ORIGIN ( PR.TOP_LEFT + DECALAGE );                   --| L'ORIGINE SUIT LE DEFILEMENT
    OFFSET_RGN ( MAJ, DECALAGE );                            --| LA BANDE EN COORDONNEES NOUVELLES
    SET_CLIP   ( MAJ );
    DO_DRAW    ( LISTE );                                    --| LA LISTE DE F (C'ETAIT CUR_LIST)

    RECT_RGN   ( MAJ, ( (0,0), (0,0) ) );                    --| LES BARRES N'ONT PAS BOUGE A L'ECRAN MAIS LEURS COORDONNEES
    SET_CLIP   ( MAJ );                                      --| LOCALES ONT CHANGE AVEC L'ORIGINE : LES RENUMEROTER SOUS UNE
    MOVE_CONTROL( BARRE_H, CADRE_H.TOP_LEFT + DECALAGE );    --| DECOUPE VIDE, SANS LES EFFACER NI LES REDESSINER
    MOVE_CONTROL( BARRE_V, CADRE_V.TOP_LEFT + DECALAGE );
    VALID_RECT ( CADRE_H );                                  --| ET ANNULER L'INVALIDATION QUE HIDE_CONTROL A FAITE
    VALID_RECT ( CADRE_V );                                  --| AUX ANCIENNES COORDONNEES
    CLIP_RECT  ( PORT.all.all.O.PORT_RECT );                 --| DECOUPE SUR TOUT LE PORT POUR LE TRACE DES BARRES QUI SUIT
    DISPOSE_RGN( MAJ );

    declare                                                  --| MEMORISER LA POSITION DE DEFILEMENT DANS L'ELEMENT
      PARENTE                 : FLIST             := LISTE.all.all.NEXT;  --| DE LA LISTE PARENTE
      IDX           : FELT_IDX          := LISTE.all.all.E.ORIG_ELT_IDX;
    begin
      PARENTE.all.all.T( IDX ).INFO.SCROLL_POS := PORT.all.all.O.PORT_RECT.TOP_LEFT;
    end;

  end     GLISSE_LISTE;
          ------------


                                        ------------
          procedure                     ACTION_BARRE                            ( BARRE :CONTROL; ZC :CONTROL_PART )
                                        ------------
  is                                                         --| ACTION DE TRACK_CONTROL SUR LES FLECHES ET LES PAGES :
    F                         : WINDOW  := WINDOW_OF( BARRE );  --| DEFILER D'UN PAS OU D'UNE PAGE, SANS DEPASSER LE CONTENU,
    PORT            : GRAF_PORT         := PORT_OF( F );     --| ET FAIRE SUIVRE LE CURSEUR
    SAVE_PORT                 : GRAF_PORT         := GET_PORT;
    ZONE            : RECT              := ZONE_ICONES( PORT.all.all.O.PORT_RECT );
    BX                        : RECT              := LIST_OF( F ).all.all.E.BOX;  --| ENGLOBANT DU CONTENU
    AVANT, APRES    : SHORT;                                 --| PIXELS DEFILABLES VERS LE HAUT (LA GAUCHE), LE BAS (LA DROITE)
    PAGE            : SHORT;                                 --| HAUTEUR (LARGEUR) DE LA ZONE VISIBLE
    D                         : SHORT;
  begin
    if VERTICALE( BARRE ) then
      AVANT := ZONE.TOP_LEFT.V  - BX.TOP_LEFT.V;
      APRES := BX.BOT_RIGHT.V   - ZONE.BOT_RIGHT.V;
      PAGE  := ZONE.BOT_RIGHT.V - ZONE.TOP_LEFT.V;
    else                                                     --| (LA BARRE HORIZONTALE PRENAIT LES VALEURS VERTICALES)
      AVANT := ZONE.TOP_LEFT.H  - BX.TOP_LEFT.H;
      APRES := BX.BOT_RIGHT.H   - ZONE.BOT_RIGHT.H;
      PAGE  := ZONE.BOT_RIGHT.H - ZONE.TOP_LEFT.H;
    end if;
    case ZC is
      when UP_ARROW => D := -PAS;
      when DOWN_ARROW         => D :=  PAS;
      when PAGE_UP  => D := -PAGE;
      when PAGE_DOWN          => D :=  PAGE;
      when others   => D :=  0;
    end case;
    if D < 0 then                                            --| BORNER AU CONTENU
      if AVANT <= 0 then D := 0; elsif -D > AVANT then D := -AVANT; end if;
    elsif D > 0 then
      if APRES <= 0 then D := 0; elsif D > APRES then D := APRES; end if;
    end if;
    if D /= 0 then
      if VERTICALE( BARRE ) then
        GLISSE_LISTE( F, 0, D );
      else
        GLISSE_LISTE( F, D, 0 );
      end if;
      SET_CTL_VALUE( BARRE, GET_CTL_VALUE( BARRE ) + D );    --| LE CURSEUR SUIT ; ACTIVATE_SCROLLERS RECALE EN FIN DE SUIVI
    end if;
    SET_PORT( SAVE_PORT );

  end     ACTION_BARRE;
          ------------


                                        ---------------------
          function                      TEST_ET_ACTION_BARRES                   ( PT :POINT; F :WINDOW )      return BOOLEAN
                                        ---------------------
  is                                                         --| CLIC EN PT (COORDONNEES LOCALES DE F) : S'IL TOUCHE UNE
    PORT            : GRAF_PORT         := PORT_OF( F );     --| BARRE, LA SUIVRE ET DEFILER ; VRAI SI LE CLIC EST TRAITE
    SAVE_PORT                 : GRAF_PORT         := GET_PORT;
    BARRE           : CONTROL;
    ZC                        : CONTROL_PART;
  begin
    FIND_CONTROL( PT, F, BARRE, ZC );                        --| FAIRE LA RECHERCHE D'UN CONTROLE TOUCHE
    if ZC = NOTHING then return FALSE; end if;               --| HORS DES BARRES
    if ZC = INACTIVE then return TRUE; end if;               --| BARRE INACTIVE : CLIC SANS EFFET

    declare
      AVANT                   : SHORT             := GET_CTL_VALUE( BARRE );  --| VALEUR AVANT LE SUIVI, POUR LE TIRAGE DU CURSEUR
      D                       : SHORT;
    begin
      SET_PORT ( PORT );
      CLIP_RECT( PORT.all.all.O.PORT_RECT );                 --| LES BARRES SONT HORS DE LA DECOUPE PAR DEFAUT
      if TRACK_CONTROL( BARRE, PT, ACTION_BARRE'ADDRESS ) = THUMB then  --| FLECHES ET PAGES : ACTION_BARRE, A CADENCE REGULIERE
        D := GET_CTL_VALUE( BARRE ) - AVANT;                 --| CURSEUR TIRE : DEFILER DE L'ECART DE VALEUR (EN PIXELS) ;
        if VERTICALE( BARRE ) then                           --| LA VALEUR EST DEJA FIXEE PAR TRACK_CONTROL (ELLE ETAIT
          GLISSE_LISTE( F, 0, D );                           --| AJOUTEE UNE SECONDE FOIS)
        else
          GLISSE_LISTE( F, D, 0 );
        end if;
      end if;
      CLIP_RECT( ZONE_ICONES( PORT.all.all.O.PORT_RECT ) );  --| DECOUPE PAR DEFAUT : LA ZONE DES ICONES
      SET_PORT ( SAVE_PORT );
    end;
    ACTIVATE_SCROLLERS( F );                                 --| RECALER VALEURS ET BORNES DES BARRES SUR LE CONTENU
    return TRUE;

  end     TEST_ET_ACTION_BARRES;
          ---------------------


end SCROLLERS;
```


## 2c.7 Banc d'essai

`scripts/essai_x11.sh` gagne :
- **la primitive `appui X Y SECONDES`** : bouton tenu ;
- **le scénario `defilement`**, mentionné dans `README.md`. Il crée trois dossiers et réduit la fenêtre. Il clique ensuite deux fois la flèche basse, la flèche haute et la page basse, tient la flèche haute une seconde et tire le curseur. Il déplace enfin la fenêtre défilée, la ferme et la rouvre.

---

## Validation

J'ai appliqué la chaîne complète sur un clone neuf de `main` : lots 0, 1, 2, 2b et 2c. Les sources sont identiques à ma branche, et les deux cibles se construisent.

| Essai | Résultat |
|---|---|
| les 12 scénarios interactifs (`bureau` à `corbeille`) | vivant, sans exception ; CPU au repos 1 % |
| `arret` | terminé, code 0 |
| persistance du lot 2b (renommage, fenêtre déplacée) | inchangée, codes 0 |
| **persistance du défilement**, en deux sessions | voir ci-dessous |

L'essai de persistance du défilement se déroule ainsi :
- **Session 1.** Je crée trois dossiers, je réduis la fenêtre, je la défile jusqu'en bas en tirant le curseur, je la ferme et je fais Shutdown (code 0).
- **Session 2.** La fenêtre rouvre réduite et défilée jusqu'en bas, avec la barre active et le curseur en bas (code 0).

## Limites connues

- **Région de mise à jour en coordonnées locales.** Le Macintosh la garde en coordonnées globales. Tout `SET_ORIGIN` laisse donc mal placée une mise à jour en attente. Le Finder compense aux deux endroits où cela arrive (`CREE_FENETRE`, `GLISSE_LISTE`). La vraie correction est à faire dans le Window Manager : `INVAL_*`, `VALID_*`, `BEGIN_UPDATE` et le calcul des régions découvertes.
- **Défilement d'une fenêtre partiellement recouverte.** `SCROLL_RECT` ne déplace pas les pixels d'une région non rectangulaire (`UNPROTECTED_MOVE_RGN_HDL` est un bouchon) : toute la zone est effacée et redessinée. Le résultat est juste, mais plus lent.
- **Défilement horizontal.** Le code est symétrique, mais le banc ne l'exerce pas : les icônes s'alignent en colonne.
- **Fenêtre passée à l'arrière-plan.** Ses barres ne sont pas vidées comme sur le Macintosh ; ce lot ne le traite pas.
- **Sélection d'un nom.** Le surlignage laisse deux marges noires de part et d'autre du nom, et un nom sélectionné redessiné après défilement apparaît non sélectionné. Ce défaut du tracé des icônes du Finder existait avant ce lot.
- **`GET_MOUSE`** rend des coordonnées globales, alors que Inside Macintosh les veut locales. `TRACK_CONTROL` et `DRAG_GRAY_RGN` convertissent ; un changement d'interface est à décider plus tard.
