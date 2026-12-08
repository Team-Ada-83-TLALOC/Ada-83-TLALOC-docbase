# KALINDA — Lot 6g, le corps de `TEXT_EDIT` (2) : les 27 routines de l'interface

Suite de `KALINDA_LOT_6G_MODULE_1.md`, mêmes conventions. De `TE_NEW` à la fin du corps.

```ada
                              --  I N I T I A L I S A T I O N   E T   A L L O C A T I O N


                                        ------
          function                      TE_NEW              ( DEST_RECT, VIEW_RECT :RECT ) return TE_HDL
                                        ------
  is
    TEXTE           : constant STRING_HDL := STRS.NEW_HANDLE ( 128 );  --| LOT 6G : ALLOUE AVANT L'AGREGAT (UNE ALLOCATION PEUT DEPLACER
    TEH             : constant TE_HDL     := TE_RECS.NEW_HANDLE( 64 );  --| LE BLOC DE L'EDITEUR PENDANT QU'ON L'ECRIT)
    FI              : constant FONT_INFO  := GET_FONT_INFO;
    PORT            : constant GRAF_PORT  := GET_PORT;
  begin
    TEXTE.all.all.E := 0;
    TEH.all.all.E :=          (
                    DEST_RECT           => DEST_RECT,
                    VIEW_RECT           => VIEW_RECT,
                    SEL_RECT            => ((0,0),(0,0)),
                    LINE_HEIGHT         => FI.ASCENT + FI.DESCENT + FI.LEADING,  --| LOT 6G : L'INTERLIGNE COMPTE (LES JAMBAGES D'UNE LIGNE ETAIENT
                    FONT_ASCENT         => FI.ASCENT + FI.LEADING,  --| RECOUVERTS PAR LA SUIVANTE) ; LA BASE RESTE OU ELLE ETAIT
                    SEL_POINT           => (0,0),
                    SEL_START           => 0,                --| LOT 6G : 0 (C'ETAIT 1, AU-DELA DU TEXTE VIDE)
                    SEL_END             => 0,
                    WORD_BREAK          => DEFAULT_WORD_BREAK'ADDRESS,
                    CLICK_LOOP          => NULL_ADDRESS,
                    CLICK_TIME          => CALENDAR.CLOCK,
                    CLICK_LOC           => -1,               --| LOT 6G : PAS DE CLIC PRECEDENT (LE PREMIER CLIC ETAIT DOUBLE)
                    CARET_TIME          => 0.2,
                    CARET_STATE         => FALSE,            --| TRAIT D'INSERTION ETEINT
                    CARET_BUSY          => FALSE,
                    ACTIVE              => FALSE,
                    TE_LENGTH           => 0,
                    JUST                => LEFT_JUST,
                    H_TEXT              => TEXTE,
                    RECAL_BACK          => -1,
                    RECAL_LINES         => 0,
                    CLICK_STUFF         => 0,
                    CR_ONLY             => 0,                --| TEXTE REPLIE AU DEST_RECT PAR DEFAUT
                    TX_FONT             => PORT.all.all.O.TX_FONT,
                    TX_FACE             => PORT.all.all.O.TX_FACE,
                    TX_MODE             => PORT.all.all.O.TX_MODE,  --| LOT 6G : LE MODE DU TEXTE (C'ETAIT CELUI DE LA PLUME)
                    TX_SIZE             => PORT.all.all.O.TX_SIZE,
                    IN_PORT             => PORT,
                    HIGH_HOOK           => DEFAULT_HIGH_HOOK'ADDRESS,
                    CARET_HOOK          => DEFAULT_CARET_HOOK'ADDRESS,
                    NLINES              => 1                 --| TOUJOURS 1 LIGNE (EVENTUELLEMENT VIDE)
                    );
    TEH.all.all.T( 1 ) := 0;                                 --| LA PREMIERE LIGNE COMMENCE TOUJOURS EN 0
    TEH.all.all.T( 2 ) := 0;                                 --| ET LE TEXTE FINIT EN 0
    return TEH;

  end     TE_NEW;
          ------


                                        ----------
          procedure                     TE_DISPOSE                    ( HTE :in out TE_HDL )
                                        ----------
  is
    use TE_RECS;
  begin
    if  HTE /= null  then
      if GLOBALES.GLOBS( GADR( CUR_TSK ) ).all.ACTIVE_TE_HDL = HTE then  --| LOT 6G : PLUS D'EDITEUR ACTIF DETRUIT
        GLOBALES.GLOBS( GADR( CUR_TSK ) ).all.ACTIVE_TE_HDL := null;
      end if;
      TE_RECS.DISPOS_HANDLE( HTE );                          --| LE TEXTE N'EST PAS DETRUIT : IL PEUT ETRE PARTAGE (DIALOGUES)
    end if;

  end     TE_DISPOSE;
          ----------




                    --  ACCES AU TEXTE D'UN ENREGISTREMENT D'EDITION

                                        -----------
          procedure                     TE_SET_TEXT         ( TEXT :STRING_HDL; HTE :in out TE_HDL )
                                        -----------
  is
    C               : CONTEXTE;
    H               : STRING_HDL        := TEXT;
  begin
    if STRS."="( H, null ) then                              --| LOT 6G : LA POIGNEE NULLE (NEW_STRING D'UNE CHAINE VIDE) EST
      H := STRS.NEW_HANDLE( 16 );                            --| UN TEXTE VIDE (CONSTRAINT_ERROR)
      H.all.all.E := 0;
    end if;
    ENTRER( HTE, C );                                        --| LOT 6G : LA SELECTION AFFICHEE EST ETEINTE (ELLE RESTAIT, SUR UN
    CACHER_MARQUES( HTE, C );                                --| TEXTE QUI N'ETAIT PLUS LE BON)
    SORTIR( HTE, C );
    HTE.all.all.E.H_TEXT    := H;                            --| LA POIGNEE TEXTE EST REMPLACEE (PARTAGEE, PAS RECOPIEE : LES
    HTE.all.all.E.SEL_START := H.all.all.E;                  --| DIALOGUES ECHANGENT AINSI LES TEXTES DE LEURS CHAMPS)
    HTE.all.all.E.SEL_END   := H.all.all.E;                  --| LE POINT D'INSERTION EN FIN DE TEXTE
    HTE.all.all.E.TE_LENGTH := H.all.all.E;
    ENTRER( HTE, C );
    CALCULER_LIGNES( HTE, C );                               --| LES LIGNES ; RIEN N'EST TRACE (TE_UPDATE LE FERA)
    SORTIR( HTE, C );

  end     TE_SET_TEXT;
          -----------


                                        -----------
          function                      TE_GET_TEXT         ( HTE :TE_HDL ) return STRING_HDL
  is
    TER   : TE_REC  renames HTE.all.all.E;
  begin
    return TER.H_TEXT;

  end     TE_GET_TEXT;
          -----------


                    --  POINT D'INSERTION ET ZONE DE SELECTION

                                        -------
          procedure                     TE_IDLE             ( HTE :TE_HDL )
                                        -------
  is
  begin
    if HTE = null then return; end if;                       --| CA NE DEVRAIT PAS ARRIVER MAIS PRUDENCE
    declare
      use CALENDAR;
      PRESENT                 : CALENDAR.TIME     := CALENDAR.CLOCK;
      INTERVALLE              : DURATION          := PRESENT - CARET_DERN_MAJ;
      C                       : CONTEXTE;
    begin
      if  INTERVALLE > CARET_INTERVAL  then                  --| TEMPS DE CLIGNOTER
        if DRAW."="( EVENTS.GET_MOUSE, SOURIS_IMMOBILE ) then  --| SOURIS IMMOBILE DEPUIS LE CLIC : CACHER LE CURSEUR JUSQU'AU
          if OBSCURCIR_AU_REPOS then                         --| PROCHAIN MOUVEMENT (IL MASQUAIT LE TRAIT, ET LE TRAIT TRACE
            DRAW.OBSCURE_CURSOR;                             --| SOUS LUI ABIMAIT SA SAUVEGARDE)
            OBSCURCIR_AU_REPOS := FALSE;
          end if;
        else
          OBSCURCIR_AU_REPOS := FALSE;                       --| LA SOURIS A BOUGE : LE CURSEUR RESTE VISIBLE
        end if;
        SOURIS_IMMOBILE := EVENTS.GET_MOUSE;
                                                             --| S'IL Y A UN POINT D'INSERTION DANS UN EDITEUR ACTIF (LOT 6G : UN EDITEUR INACTIF CLIGNOTAIT), ET S'IL N'Y A PAS
                                                             --| D'ARRET PAR LE DEROULEMENT D'UN MENU OU PAR UNE OPERATION EN COURS
        if HTE.all.all.E.ACTIVE and then HTE.all.all.E.SEL_START = HTE.all.all.E.SEL_END
           and then not( GLOBALES.CARET_MENU_STOPPED or HTE.all.all.E.CARET_BUSY ) then
          ENTRER( HTE, C );
          INVERSER_TRAIT( HTE, C );                          --| INVERSER LE TRAIT D'INSERTION
          HTE.all.all.E.CARET_STATE := not HTE.all.all.E.CARET_STATE;
          SORTIR( HTE, C );
          CARET_DERN_MAJ  := PRESENT;
        end if;
      end if;
    end;
  end     TE_IDLE;
          -------


--|#################################################################################################
--|       PROCEDURE TE_CLICK
                                        --------
          procedure                     TE_CLICK                      ( PT     :POINT;
                                                                        EXTEND :BOOLEAN;
                                                                        TEH    :TE_HDL
                                                                      )
                                        --------
  is                                                         --| LOT 6G : RECRITE. UNE ANCRE AS .. AE EST POSEE : LE POINT
    C               : CONTEXTE;                              --| CLIQUE (LE MOT AUTOUR POUR UN DOUBLE CLIC : MEME POSITION QUE
    P, Q            : NATURAL;                               --| LE CLIC PRECEDENT, DANS LE DELAI DU DOUBLE CLIC), OU POUR UN
    AS, AE          : NATURAL;                               --| CLIC ETENDU LE BOUT DE LA SELECTION LE PLUS LOIN DU POINT. LA
    NS, NE          : NATURAL;                               --| SELECTION VA DE L'ANCRE A LA POSITION DE LA SOURIS (AU MOT PRES
    MOTS            : BOOLEAN;                               --| APRES UN DOUBLE CLIC) TANT QUE LE BOUTON EST TENU ; CLICK_LOOP
                                                             --| PEUT ARRETER LE SUIVI. LE CLIC ETENDU AVANT LA SELECTION LA
                                                             --| REDUISAIT A RIEN, LES BORNES ETAIENT POSITIVE (0 : CONSTRAINT_ERROR)

    procedure MOT_AUTOUR ( P :NATURAL; S, F :out NATURAL ) is  --| LE MOT DE LA POSITION P (OU LE CARACTERE QUI LA SUIT SI ELLE EST
      E             : constant NATURAL := TEH.all.all.E.H_TEXT.all.all.E;  --| ENTRE DEUX CASSANTS)
      X, Y          : NATURAL := P;
    begin
      while X > 0 and then not CASSANT( TEH, X - 1 ) loop
        X := X - 1;
      end loop;
      while Y < E and then not CASSANT( TEH, Y ) loop
        Y := Y + 1;
      end loop;
      if X = Y and Y < E then
        Y := Y + 1;
      end if;
      S := X;
      F := Y;
    end MOT_AUTOUR;

    procedure CHOIX ( Q :NATURAL; S, F :out NATURAL ) is     --| LA SELECTION DE L'ANCRE A Q
      X, Y          : NATURAL;
    begin
      if MOTS then
        MOT_AUTOUR( Q, X, Y );
      else
        X := Q;
        Y := Q;
      end if;
      if AS < X then S := AS; else S := X; end if;
      if AE > Y then F := AE; else F := Y; end if;
    end CHOIX;

    function  BOUCLE return BOOLEAN is                       --| LA ROUTINE CLICK_LOOP DE L'EDITEUR
      function CLIC return BOOLEAN;
      pragma INTERFACE( ADA, CLIC );
      for CLIC use at TEH.all.all.E.CLICK_LOOP;
    begin
      return CLIC;
    end BOUCLE;

  begin
    ENTRER( TEH, C );
    TEH.all.all.E.SEL_POINT := PT;
    P := POSITION_DU_POINT( TEH, C, PT );
    declare
      TER           : TE_REC  renames TEH.all.all.E;
    begin
      MOTS := TER.CLICK_LOC >= 0 and then INTEGER( TER.CLICK_LOC ) = P
              and then CALENDAR."-"( CALENDAR.CLOCK, TER.CLICK_TIME ) < EVENTS.GET_DBL_TIME;
      if EXTEND then
        if P < TER.SEL_START then
          AS := TER.SEL_END;
        else
          AS := TER.SEL_START;
        end if;
        AE := AS;
      elsif MOTS then
        MOT_AUTOUR( P, AS, AE );
      else
        AS := P;
        AE := P;
      end if;
    end;
    CHOIX( P, NS, NE );
    CHANGER_SELECTION( TEH, C, NS, NE );

    while EVENTS.WAIT_MOUSE_UP loop                          --| SUIVRE LA SOURIS TANT QUE LE BOUTON EST TENU
      TEH.all.all.E.SEL_POINT := GLOBAL_TO_LOCAL( EVENTS.GET_MOUSE );
      Q := POSITION_DU_POINT( TEH, C, TEH.all.all.E.SEL_POINT );
      CHOIX( Q, NS, NE );
      if NS /= TEH.all.all.E.SEL_START or NE /= TEH.all.all.E.SEL_END then
        CHANGER_SELECTION( TEH, C, NS, NE );
      end if;
      if TEH.all.all.E.CLICK_LOOP /= NULL_ADDRESS then
        exit when not BOUCLE;                                --| FAUX : COMME SI LE BOUTON ETAIT RELACHE
      end if;
    end loop;

    TEH.all.all.E.CLICK_TIME := CALENDAR.CLOCK;              --| POUR RECONNAITRE UN DOUBLE CLIC
    if P > 32_767 then
      TEH.all.all.E.CLICK_LOC := 32_767;
    else
      TEH.all.all.E.CLICK_LOC := SHORT( P );
    end if;
    OBSCURCIR_AU_REPOS := TRUE;                              --| LE CLIC EST FINI : CACHER LE CURSEUR SI LA SOURIS NE BOUGE
    SOURIS_IMMOBILE    := EVENTS.GET_MOUSE;                  --| PLUS D'ICI LE PROCHAIN CLIGNOTEMENT
    SORTIR( TEH, C );
  end     TE_CLICK;
          --------


                                        -------------
  procedure                             TE_SET_SELECT                 ( SEL_START,
                                                                        SEL_END    :INSERT_POS;
                                                                        TEH        :TE_HDL
                                                                      )
                                        -------------
  is
    E               : constant NATURAL := TEH.all.all.E.H_TEXT.all.all.E;  --| LOT 6G : LES BORNES SONT RAMENEES AU TEXTE ET MISES DANS L'ORDRE
    S               : NATURAL          := SEL_START;
    F               : NATURAL          := SEL_END;
    C               : CONTEXTE;
  begin
    if S > E then S := E; end if;
    if F > E then F := E; end if;
    if S > F then
      S := F;
      F := SEL_START;
      if F > E then F := E; end if;
    end if;
    ENTRER( TEH, C );
    CHANGER_SELECTION( TEH, C, S, F );
    SORTIR( TEH, C );

  end     TE_SET_SELECT;
          -------------


                                        -----------
          procedure                     TE_ACTIVATE                   ( TEH :TE_HDL )
                                        -----------
  is
    C     : CONTEXTE;
  begin
    if not TEH.all.all.E.ACTIVE then                         --| SI LE TEXTE N'EST PAS DEJA ACTIVE
      GLOBALES.GLOBS ( GADR( CUR_TSK ) ).all.ACTIVE_TE_HDL := TEH;
      TEH.all.all.E.ACTIVE := TRUE;                          --| ACTIVER LE TE_REC
      OBSCURCIR_AU_REPOS := TRUE;                            --| DE MEME A L'ACTIVATION (NOUVEAU DOSSIER : NOM EN EDITION)
      SOURIS_IMMOBILE    := EVENTS.GET_MOUSE;
      ENTRER( TEH, C );
      MONTRER_MARQUES( TEH, C );                             --| LA SELECTION, OU LE TRAIT D'INSERTION
      SORTIR( TEH, C );
    end if;

  end     TE_ACTIVATE;
          -----------


                                        -------------
          procedure                     TE_DEACTIVATE                 ( TEH :TE_HDL )
                                        -------------
is
  C       : CONTEXTE;
begin
  if TEH.all.all.E.ACTIVE then                               --| SI LE TEXTE EST ACTIF
    ENTRER( TEH, C );
    CACHER_MARQUES( TEH, C );                                --| ETEINDRE LA SELECTION, OU LE TRAIT
    SORTIR( TEH, C );
    TEH.all.all.E.ACTIVE := FALSE;
    if GLOBALES.GLOBS( GADR( CUR_TSK ) ).all.ACTIVE_TE_HDL = TEH then  --| LOT 6G : SEULEMENT S'IL ETAIT L'EDITEUR ACTIF DE LA TACHE
      GLOBALES.GLOBS( GADR( CUR_TSK ) ).all.ACTIVE_TE_HDL := null;
    end if;
  end if;

end       TE_DEACTIVATE;
          -------------



                                                  --  E D I T I O N


                                        ------
          procedure                     TE_KEY              ( KEY :CHAR; TEH :in out TE_HDL )
                                        ------
  is
    FLECHEGAUCHE    : CHAR              renames ASCII.FS;    --| CODES DES FLECHES DU CLAVIER MACINTOSH : 28 A 31, COMME LES
    FLECHEDROITE    : CHAR              renames ASCII.GS;    --| DONNE LE PILOTE X11 (C'ETAIT DC1 A DC4 : LES FLECHES ETAIENT
    FLECHEHAUT      : CHAR              renames ASCII.RS;    --| INSEREES COMME DES CARACTERES)
    FLECHEBAS       : CHAR              renames ASCII.US;
    SS              : constant NATURAL  := TEH.all.all.E.SEL_START;
    SE              : constant NATURAL  := TEH.all.all.E.SEL_END;
    LONGUEUR        : constant NATURAL  := TEH.all.all.E.H_TEXT.all.all.E;
    C               : CONTEXTE;
                                                             --| - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
  procedure COMMANDE_FLECHE ( VERTIC, DIMINUE : BOOLEAN ) is  --| FLECHES GAUCHE ET DROITE : SANS MAJUSCULE, REDUIRE UNE
    NS                        : INSERT_POS        := SS;     --| SELECTION A SON BORD OU DEPLACER LE POINT D'INSERTION ;
    NE                        : INSERT_POS        := SE;     --| AVEC MAJUSCULE, DEPLACER LA FIN DE SELECTION. LOT 6G : FLECHES
    P                         : NATURAL;                     --| HAUT ET BAS : A LA MEME ABSCISSE SUR LA LIGNE D'AU-DESSUS OU
    I                         : POSITIVE;                    --| D'AU-DESSOUS (DEPUIS LE DEBUT DE LA SELECTION, OU SA FIN) ; AU
  begin                                                      --| DEBUT DU TEXTE SUR LA PREMIERE, A SA FIN SUR LA DERNIERE
    ENTRER( TEH, C );
    if VERTIC then
      if DIMINUE then P := SS; else P := SE; end if;
      I := LIGNE_DE( TEH, P );
      if DIMINUE and I = 1 then
        NS := 0;
      elsif not DIMINUE and I = TEH.all.all.E.NLINES then
        NS := LONGUEUR;
      else
        if DIMINUE then I := I - 1; else I := I + 1; end if;
        NS := POSITION_DU_POINT( TEH, C, ( H => X_DE( TEH, C, P ),
                                           V => BORNE( HAUT_DE( TEH, I ) + INTEGER( TEH.all.all.E.LINE_HEIGHT ) / 2 ) ) );
      end if;
      NE := NS;
    elsif not GLOBALES.CUR_MODIFIERS( MAJUSCULE ) then
      if NS /= NE then
        if DIMINUE then NE := NS; else NS := NE; end if;
      elsif DIMINUE then
        if NS > 0 then NS := NS - 1; NE := NS; end if;
      else
        if NE < LONGUEUR then NE := NE + 1; NS := NE; end if;
      end if;
    else
      if DIMINUE then
        if NE > NS then NE := NE - 1; elsif NS > 0 then NS := NS - 1; end if;
      else
        if NE < LONGUEUR then NE := NE + 1; end if;
      end if;
    end if;
    CHANGER_SELECTION( TEH, C, NS, NE );
    SORTIR( TEH, C );
  end COMMANDE_FLECHE;

begin
  if KEY = ASCII.NUL then
    return;
  end if;
  DRAW.OBSCURE_CURSOR;                                       --| COMME ObscureCursor : PAS DE CURSEUR SUR LE TEXTE PENDANT LA
                                                             --| FRAPPE ; IL REVIENT DES QUE LA SOURIS BOUGE
  if KEY = FLECHEDROITE then
    COMMANDE_FLECHE ( VERTIC=> FALSE, DIMINUE=> FALSE );
  elsif KEY = FLECHEGAUCHE then
    COMMANDE_FLECHE ( VERTIC=> FALSE, DIMINUE=> TRUE );
  elsif KEY = FLECHEHAUT then
    COMMANDE_FLECHE ( VERTIC=> TRUE, DIMINUE=> TRUE );
  elsif KEY = FLECHEBAS then
    COMMANDE_FLECHE ( VERTIC=> TRUE, DIMINUE=> FALSE );
  elsif KEY = ASCII.BS or KEY = ASCII.DEL then               --| EFFACEMENT (8) OU SUPPRESSION VERS L'AVANT (127) : LA SELECTION,
    if SS < SE then                                          --| SINON LE CARACTERE AVANT OU APRES LE POINT D'INSERTION
      REMPLACER( TEH, SS, SE, "", SS, SS );
    elsif KEY = ASCII.BS and SS > 0 then
      REMPLACER( TEH, SS - 1, SS, "", SS - 1, SS - 1 );
    elsif KEY = ASCII.DEL and SE < LONGUEUR then
      REMPLACER( TEH, SS, SS + 1, "", SS, SS );
    else
      ENTRER( TEH, C );                                      --| RIEN A DETRUIRE : LE TRAIT RESTE ALLUME
      MONTRER_MARQUES( TEH, C );
      SORTIR( TEH, C );
    end if;
  else
    REMPLACER( TEH, SS, SE, ( 1 => KEY ), SS + 1, SS + 1 );  --| TOUT AUTRE CARACTERE REMPLACE LA SELECTION
  end if;

  end     TE_KEY;
          ------


                                        ------
          procedure                     TE_CUT              ( TEH :in out TE_HDL )
                                        ------
  is
    SS              : constant NATURAL  := TEH.all.all.E.SEL_START;
    SE              : constant NATURAL  := TEH.all.all.E.SEL_END;
  begin
    COPIER( TEH );                                           --| LA SELECTION AU TESCRAP (VIDE S'IL N'Y EN A PAS)
    if SS < SE then
      REMPLACER( TEH, SS, SE, "", SS, SS );
    end if;

  end     TE_CUT;
          ------


                                        -------
          procedure                     TE_COPY             ( TEH :TE_HDL )
                                        -------
  is
  begin
    COPIER( TEH );

  end     TE_COPY;
          -------


                                        --------
          procedure                     TE_PASTE            ( TEH :in out TE_HDL )
                                        --------
  is
    SS              : constant NATURAL  := TEH.all.all.E.SEL_START;
    SE              : constant NATURAL  := TEH.all.all.E.SEL_END;
    L               : constant NATURAL  := TE_SCRAP.all.all.E;
    TEXTE           : constant STRING( 1 .. L ) := STRING( TE_SCRAP.all.all.T( 1 .. L ) );  --| UNE COPIE (UNE ALLOCATION PEUT DEPLACER LE TESCRAP)
  begin
    REMPLACER( TEH, SS, SE, TEXTE, SS + L, SS + L );         --| LE TESCRAP REMPLACE LA SELECTION

  end     TE_PASTE;
          --------


                                        ---------
          procedure                     TE_DELETE           ( TEH :in out TE_HDL )
                                        ---------
  is
    SS              : constant NATURAL  := TEH.all.all.E.SEL_START;
    SE              : constant NATURAL  := TEH.all.all.E.SEL_END;
  begin
    if SS < SE then
      REMPLACER( TEH, SS, SE, "", SS, SS );
    end if;

  end     TE_DELETE;
          ---------


                                        ---------
          procedure                     TE_INSERT           ( TEXT :STRING; TEH :in out TE_HDL )
                                        ---------
  is
    SS              : constant NATURAL  := TEH.all.all.E.SEL_START;
    SE              : constant NATURAL  := TEH.all.all.E.SEL_END;
    L               : constant NATURAL  := TEXT'LENGTH;
  begin
    if L = 0 then                                            --| LOT 5H : RIEN A INSERER (COMME TEINSERT)
      return;
    end if;
    REMPLACER( TEH, SS, SS, TEXT, SS + L, SE + L );          --| LOT 6G : AVANT LA SELECTION, QUI SUIT SON TEXTE (COMME TEINSERT ;
                                                             --| ELLE DEVENAIT UN POINT D'INSERTION APRES LE TEXTE INSERE)
  end     TE_INSERT;
          ---------


                              --  A F F I C H A G E   E T   D E F I L E M E N T


                                        -----------
          procedure                     TE_SET_JUST                   ( JUST :JUSTIFICATION;  TEH :TE_HDL )
                                        -----------
  is
  begin  TEH.all.all.E.JUST := JUST;                         --| RIEN N'EST RETRACE (COMME TESETJUST)

  end     TE_SET_JUST;
          -----------


                                        ---------
          procedure                     TE_UPDATE                               (
                                                                                  R_UPDATE :RECT;
                                                                                  TEH      :TE_HDL
                                                                                )
                                        ---------
  is
    C               : CONTEXTE;                              --| LOT 6G : DANS R_UPDATE INTER VIEW_RECT, TOUT EST EFFACE, LE
    SAUVE           : RGN_HDL;                               --| TEXTE TRACE PUIS LA SELECTION OU LE TRAIT (S'IL EST TRACE)
  begin                                                      --| REMIS. C'ETAIT TOUT LE TEXTE, ET LA SELECTION D'UN EDITEUR
    ENTRER( TEH, C );                                        --| INACTIF ETAIT ALLUMEE
    RESTREINDRE( R_UPDATE, SAUVE );
    declare
      TER           : TE_REC  renames TEH.all.all.E;
      SAUVE_VUE     : RGN_HDL;
    begin
      RESTREINDRE( TER.VIEW_RECT, SAUVE_VUE );
      ERASE_RECT( TER.VIEW_RECT );
      RETABLIR( SAUVE_VUE );
      TRACER_LIGNES( TEH, C, 1, TER.NLINES );
      if TER.ACTIVE then
        if TER.SEL_START < TER.SEL_END then
          INVERSER_PLAGE( TEH, C, TER.SEL_START, TER.SEL_END );
        elsif TER.CARET_STATE then
          INVERSER_TRAIT( TEH, C );
        end if;
      end if;
    end;
    RETABLIR( SAUVE );
    SORTIR( TEH, C );

  end     TE_UPDATE;
          ---------


                                        --------
          procedure                     TEXT_BOX            ( TEXT :STRING; BOX :RECT; JUST :JUSTIFICATION )
                                        --------
  is
    TEH             : TE_HDL            := TE_NEW( BOX, BOX );  --| LOT 6G : LE TEXTE EST RECOPIE DANS LA POIGNEE DE L'EDITEUR,
    H               : STRING_HDL        := TEH.all.all.E.H_TEXT;  --| PUIS DETRUIT AVEC LUI (LA POIGNEE DE TE_NEW ETAIT PERDUE, ET LE
  begin                                                      --| TEXTE RECU DETRUIT AVANT L'EDITEUR QUI LE GARDAIT)
    if STRS.GET_HANDLE_SIZE( H ) < TEXT'LENGTH then
      STRS.SET_HANDLE_SIZE( H, TEXT'LENGTH );
    end if;
    H.all.all.T( 1 .. TEXT'LENGTH ) := STRS.TABLE_ELEMENTS( TEXT );
    H.all.all.E := TEXT'LENGTH;
    TEH.all.all.E.JUST := JUST;
    TE_CAL_TEXT( TEH );
    TE_UPDATE( BOX, TEH );                                   --| LA BOITE EST EFFACEE, LE TEXTE TRACE
    STRS.DISPOS_HANDLE( H );
    TE_DISPOSE( TEH );

  end     TEXT_BOX;
          --------


                                        ---------
          procedure                     TE_SCROLL           ( DH, DV :SHORT; TEH :TE_HDL )
                                        ---------
  is
    C               : CONTEXTE;                              --| LOT 6G : LE VIEW_RECT GLISSE, LE DEST_RECT AVEC LUI ; LA PARTIE
    A_REFAIRE       : RGN_HDL           := NEW_RGN;          --| DECOUVERTE EST RETRACEE TOUT DE SUITE (COMME TESCROLL : ELLE
    SAUVE           : RGN_HDL           := NEW_RGN;          --| ETAIT INVALIDEE, CE QUI NE VAUT QUE DANS UNE FENETRE)
  begin
    ENTRER( TEH, C );
    declare
      TER           : TE_REC  renames TEH.all.all.E;
    begin
      DRAW.SCROLL_RECT( TER.VIEW_RECT, DH, DV, A_REFAIRE );
      OFFSET_RECT( TER.DEST_RECT, ( V => DV, H => DH ) );
      GET_CLIP( SAUVE );
      SECT_RGN( SAUVE, A_REFAIRE, A_REFAIRE );
      SET_CLIP( A_REFAIRE );
      ERASE_RECT( TER.VIEW_RECT );
      TRACER_LIGNES( TEH, C, 1, TER.NLINES );
      if TER.ACTIVE then
        if TER.SEL_START < TER.SEL_END then
          INVERSER_PLAGE( TEH, C, TER.SEL_START, TER.SEL_END );
        elsif TER.CARET_STATE then
          INVERSER_TRAIT( TEH, C );
        end if;
      end if;
      RETABLIR( SAUVE );
      DISPOSE_RGN( A_REFAIRE );
    end;
    SORTIR( TEH, C );

  end     TE_SCROLL;
          ---------



                              --  M A N I P U L A T I O N   D E   L A   D E C O U P E


                                        -------------
          procedure                     TE_FROM_SCRAP
  is                                                         --| PAS DE GESTIONNAIRE DU PRESSE-PAPIERS DANS KALINDA : LE
  begin null;                                                --| TESCRAP EN TIENT LIEU
  end     TE_FROM_SCRAP;
          -------------


                                        -----------
          procedure                     TE_TO_SCRAP
  is
  begin null;
  end     TE_TO_SCRAP;
          -----------


                                        ------------
          function                      TE_SCRAP_HDL                  return HDL
  is
  begin
    return STRS.TO_HDL( TE_SCRAP );
  end     TE_SCRAP_HDL;
          ------------


                                        -------------------
          function                      TE_GET_SCRAP_LENGTH           return LONG
  is
  begin
    return LONG( TE_SCRAP.all.all.E );

  end     TE_GET_SCRAP_LENGTH;
          -------------------


                                        -------------------
          procedure                     TE_SET_SCRAP_LENGTH           ( LENGTH :LONG )
  is                                                         --| LOT 6G : LA LONGUEUR DU TESCRAP (LA ROUTINE NE FAISAIT RIEN) ;
    L               : NATURAL           := 0;                --| LA POIGNEE EST AGRANDIE AU BESOIN
  begin
    if LENGTH > 0 then
      L := NATURAL( LENGTH );
    end if;
    if STRS.GET_HANDLE_SIZE( TE_SCRAP ) < L then
      STRS.SET_HANDLE_SIZE( TE_SCRAP, L );
    end if;
    TE_SCRAP.all.all.E := L;
  end     TE_SET_SCRAP_LENGTH;
          -------------------



                              --  R O U T I N E S   S P E C I A L E S


                                        --------------
          procedure                     SET_WORD_BREAK      ( W_BRK_PROC :ADDRESS; TEH :TE_HDL )
                                        --------------
  is
  begin
    if W_BRK_PROC = NULL_ADDRESS then                        --| LOT 6G : L'ADRESSE NULLE REMET LA ROUTINE PAR DEFAUT
      TEH.all.all.E.WORD_BREAK := DEFAULT_WORD_BREAK'ADDRESS;
    else
      TEH.all.all.E.WORD_BREAK := W_BRK_PROC;
    end if;

  end     SET_WORD_BREAK;
          --------------


                                        --------------
          procedure                     SET_CLICK_LOOP      ( CLICK_PROC :ADDRESS; TEH :TE_HDL )
                                        --------------
  is
  begin  TEH.all.all.E.CLICK_LOOP := CLICK_PROC;

  end     SET_CLICK_LOOP;
          --------------


                                        -----------
          procedure                     TE_CAL_TEXT         ( TEH :in out TE_HDL )
                                        -----------
  is
    C               : CONTEXTE;                              --| LOT 6G : LES LIGNES REFAITES DU DEBUT ; LA SELECTION EST RAMENEE
  begin                                                      --| AU TEXTE (IL A PU ETRE CHANGE DANS LA POIGNEE)
    declare
      TER           : TE_REC  renames TEH.all.all.E;
      E             : constant NATURAL := TER.H_TEXT.all.all.E;
    begin
      TER.TE_LENGTH := E;
      if TER.SEL_END > E then TER.SEL_END := E; end if;
      if TER.SEL_START > TER.SEL_END then TER.SEL_START := TER.SEL_END; end if;
    end;
    ENTRER( TEH, C );
    CALCULER_LIGNES( TEH, C );
    SORTIR( TEH, C );

  end     TE_CAL_TEXT;
          -----------


begin
  TE_SCRAP.all.all.E := 0;                                   --| LOT 6G : LE TESCRAP EST VIDE (NEW_HANDLE LAISSAIT 256 CARACTERES
                                                             --| QUELCONQUES, COLLES PAR UN TE_PASTE AVANT TOUTE COPIE)
  if  DISPATCH.INSTALLER_LES_IMPL  then
    DISPATCH.ADRS_TOC( DISPATCH.NUMERO_UNITE_TEXT_EDIT ) := TEXT_EDIT_TOC'ADDRESS;  --| PORTER L'ADRESSE DE TOC TEXT_EDIT DANS LA TABLE DES TOCS DU SYSTEME
  end if;
--======================================================================================================================
end IMPL;

--        1         2         3         4         5         6         7         8         9         10        11        12
```
